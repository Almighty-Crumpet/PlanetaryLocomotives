local CHARGE_COST = 500000000 -- 500MJ in Joules
local SEARCH_RADIUS = 5       -- Tile radius from loco to look for a charger

-- Refills a single locomotive from an adjacent charger
local function try_charge_locomotive(loco, surface)
  if not loco.valid or not loco.burner then return end
  local loco_inv = loco.get_fuel_inventory()
  if not loco_inv or not loco_inv.is_empty() then return end

  -- Find charging poles nearby
  local chargers = surface.find_entities_filtered({
    name = "fulgora-charging-station",
    position = loco.position,
    radius = SEARCH_RADIUS
  })

  for _, charger in pairs(chargers) do
    if charger.energy >= CHARGE_COST then
      charger.energy = charger.energy - CHARGE_COST
      -- If the fuel gauge falls below 450 Megajoules
      if loco.burner.remaining_burning_fuel < 450000000 then
        -- 1. FORCE the engine to treat your hidden item as the active burning item
        -- This satisfies the backend requirement without using an actual inventory slot!
        if not loco.burner.currently_burning then
            loco.burner.currently_burning = "fulgora-battery-charge"
        end
        
        -- 2. Inject the energy directly into the burner buffer gauge (e.g., 500 MJ)
        loco.burner.remaining_burning_fuel = 500000000 
      end
      
      -- Render a quick spark visual anchor effect on successful charge
      rendering.draw_light({
        sprite = "utility/light_medium",
        scale = 2,
        intensity = 1,
        target = loco,
        surface = surface,
        time_to_live = 30
      })
      break 
    end
  end
end

-- Refills the tender's internal charge from any attached charging stations
local function try_charge_tender(tracking_data, surface)
    if not tracking_data then return end

    local train = tracking_data.train
    if not train or not train.valid then return end

    local MAX_TENDER_ENERGY = 500000000 -- 500 MJ Max Capacity
    if tracking_data.charge >= MAX_TENDER_ENERGY then return end

    local lead_carriage = train.front_stock
    if not lead_carriage or not lead_carriage.valid then return end
    local train_position = lead_carriage.position

    local chargers = surface.find_entities_filtered({
        name = "fulgora-charging-station",
        position = train_position,
        radius = SEARCH_RADIUS
    })

    for _, charger in pairs(chargers) do
        -- Check how much energy the tender needs to reach 100% full
        local energy_needed = MAX_TENDER_ENERGY - tracking_data.charge
        -- We will transfer up to 50 MJ per tick, or whatever is needed to top it off
        local transfer_amount = math.min(50000000, energy_needed)

        if charger.energy >= transfer_amount then
            charger.energy = charger.energy - transfer_amount
            tracking_data.charge = tracking_data.charge + transfer_amount
            break -- Successfully absorbed power for this tick
        end
    end
end

-- Refills a single locomotive from any attached battery tenders
local function try_tender_refuel(loco, tracking_data)
    if not loco.valid or not loco.burner or not tracking_data then return end

    -- Locomotive burner max capacity is 500 MJ
    local MAX_LOCO_ENERGY = 500000000 
    local current_loco_energy = loco.burner.remaining_burning_fuel

    -- If the locomotive is already full, don't drain the tender
    if current_loco_energy >= MAX_LOCO_ENERGY then return end
    -- If the tender has no virtual energy stored, it can't help
    if tracking_data.charge <= 0 then return end

    -- Calculate exactly how many Joules the locomotive needs to hit 100%
    local energy_needed = MAX_LOCO_ENERGY - current_loco_energy
    -- Transfer either what the loco needs, or whatever total energy the tender has left
    local transfer_amount = math.min(tracking_data.charge, energy_needed)

    -- Force the engine to recognize our hidden item profile before injecting raw energy
    if not loco.burner.currently_burning then
        loco.burner.currently_burning = "fulgora-battery-charge"
    end

    -- Perform the virtual transfer
    tracking_data.charge = tracking_data.charge - transfer_amount
    loco.burner.remaining_burning_fuel = current_loco_energy + transfer_amount
end

-- 1. UTILITY: Check if a train contains our specific locomotive
local function is_electric_train(train)
    if not train.valid then return false end
    
    -- Scan every single rolling stock piece in the train
    for _, carriage in pairs(train.carriages) do
        if carriage.name == "fulgora-electric-locomotive" or carriage.name == "fulgora-battery-tender" then 
            return true 
        end
    end
    return false
end

-- 2. LIFECYCLE: Add to registry
local function register_train(train)
  if is_electric_train(train) then
    if not storage.electric_trains[train.id] then
      storage.electric_trains[train.id] = {
        train = train,
        charge = 0
      }
    end
  end
end

-- 3. BOOTSTRAP: Initialize global table
script.on_init(function()
  storage.electric_trains = storage.electric_trains or {}
  
  -- Scan existing trains (in case mod is added to save with trains already)
    for _, train in pairs(game.train_manager.get_trains({})) do
        register_train(train)
    end

end)

script.on_configuration_changed(function(data)
  -- FIXED: Ensure table exists
  storage.electric_trains = storage.electric_trains or {}
  
  -- Re-scan to catch anything missed during updates
    for _, train in pairs(game.train_manager.get_trains({})) do
        register_train(train)
    end

end)

-- 4. EVENT: Handle Creation & Merging
script.on_event(defines.events.on_train_created, function(event)
  local train = event.train
  register_train(train)
end)

-- 5. EVENT: The Loop (Refuel + Prune)
script.on_nth_tick(120, function(event)
    if not storage.electric_trains then return end

    for id, tracking_data in pairs(storage.electric_trains) do
        local train = tracking_data.train

        if train and train.valid then
            -- 1. DRIVING STATE: Refuel from tender buffer
            if train.state == defines.train_state.on_the_path or train.state == defines.train_state.arrive_station then
                
                for _, loco in pairs(train.locomotives.front_movers) do
                    if loco.name == "fulgora-electric-locomotive" then try_tender_refuel(loco, tracking_data) end
                end
                for _, loco in pairs(train.locomotives.back_movers) do
                    if loco.name == "fulgora-electric-locomotive" then try_tender_refuel(loco, tracking_data) end
                end

            -- 2. STATIONARY STATE: Recharge from grid poles
            elseif train.state == defines.train_state.wait_station then
                local surface = train.front_stock and train.front_stock.surface
                if surface then
                    for _, loco in pairs(train.locomotives.front_movers) do
                        if loco.name == "fulgora-electric-locomotive" then try_charge_locomotive(loco, surface) end
                    end
                    for _, loco in pairs(train.locomotives.back_movers) do
                        if loco.name == "fulgora-electric-locomotive" then try_charge_locomotive(loco, surface) end
                    end

                    -- Tender station charging
                    local has_tender = false
                    for _, carriage in pairs(train.carriages) do
                        if carriage.name == "fulgora-battery-tender" then
                            has_tender = true
                            break
                        end
                    end
                    if has_tender then
                        try_charge_tender(tracking_data, surface)
                    end
                end
            end

            -- 3. GLOBAL UI REFRESH (Pushed to base scope inside train validation loop)
            -- This guarantees the custom bar ticks up/down visually regardless of train movement states
            for _, player in pairs(game.players) do
                if player.opened and (player.opened_gui_type == defines.gui_type.entity) then
                    local opened_entity = player.opened
                    
                    if opened_entity.train and opened_entity.train.id == id then
                        local panel = player.gui.relative["electric_tender_panel"]
                        if panel then
                          local current_charge = tracking_data.charge or 0
                          local max_charge = 500000000 -- 500 MJ
                          local progress_percentage = current_charge / max_charge

                          -- CONVERSION FIX: Calculate the explicit MJ numbers so they aren't nil!
                          local current_mj = math.floor(current_charge / 1000000)
                          local max_mj = math.floor(max_charge / 1000000)

                          if panel["tender_charge_bar"] then panel["tender_charge_bar"].value = progress_percentage end
                          if panel["tender_charge_text"] then
                              panel["tender_charge_text"].caption = string.format("%d MJ / %d MJ (%d%%)", current_mj, max_mj, math.floor(progress_percentage * 100))
                          end
                        end
                    end
                end
            end

        else
            -- PRUNING: Train no longer exists
            storage.electric_trains[id] = nil
        end
    end
end)

-- 6. CUSTOM INTERFACE: Battery Charge Gauge Rendering
local function draw_tender_gui(player, train, tracking_data, opened_gui_type)
    -- Remove any old instance of our custom interface frame first
    if player.gui.relative["electric_tender_panel"] then
        player.gui.relative["electric_tender_panel"].destroy()
    end

    -- FIXED ANCHORING: Adapts dynamically to whichever layout window is currently open
    local anchor = {
        gui = opened_gui_type,
        position = defines.relative_gui_position.left -- Locks it flush alongside the left side
    }

    -- Create the main outer styling container frame
    local frame = player.gui.relative.add{
        type = "frame",
        name = "electric_tender_panel",
        anchor = anchor,
        direction = "vertical"
    }
    
    -- STYLING FIX: Tweaks layout metrics so it aligns smoothly right over the left edge bounds
    frame.style.horizontal_align = "center"
    frame.style.minimal_width = 180   -- Slightly narrower profile fits the left stack frame perfectly
    frame.style.padding = 6
    frame.style.top_padding = 12       -- Pushes the bar down slightly to align horizontally with the top area maps

    -- Add a clear text title label
    local label = frame.add{
        type = "label",
        caption = "Tender Battery"
    }
    label.style.font = "default-bold"

    -- Calculate current capacity metrics (Scale: 10 max charges = 100% capacity)
    local current_charge = tracking_data.charge or 0
    local max_charge = 500000000 -- 500 MJ
    local progress_percentage = current_charge / max_charge
        
    -- Update the text caption to display beautiful Megajoule readouts:
    local current_mj = math.floor(current_charge / 1000000)
    local max_mj = math.floor(max_charge / 1000000)

    -- Create a visual progress status gauge bar
    local progress_bar = frame.add{
        type = "progressbar",
        name = "tender_charge_bar",
        value = progress_percentage
    }
    progress_bar.style.color = {r = 0.12, g = 0.73, b = 0.9} -- Electric Neon Blue
    progress_bar.style.horizontally_stretchable = true
    progress_bar.style.minimal_height = 14

    -- Add a numeric text counter under the gauge (e.g., "7 / 10 (70%)")
    frame.add{
        type = "label",
        name = "tender_charge_text",
        caption = string.format("%d MJ / %d MJ (%d%%)", current_mj, max_mj, math.floor(progress_percentage * 100))
    }
end

-- Hook into Factorio's interface opening event loop
script.on_event(defines.events.on_gui_opened, function(event)
    local player = game.get_player(event.player_index)
    if not player or not event.entity then return end

    local entity = event.entity
    local train = nil
    local target_gui_type = nil

    -- DETECTION FIX: Maps the corresponding entity interface category code
    if entity.type == "locomotive" and entity.name == "fulgora-electric-locomotive" then
        train = entity.train
        target_gui_type = defines.relative_gui_type.train_gui
    elseif entity.type == "cargo-wagon" and entity.name == "fulgora-battery-tender" then
        train = entity.train
        target_gui_type = defines.relative_gui_type.cargo_wagon_gui
    end

    if train and train.valid and target_gui_type then
        local tracking_data = storage.electric_trains[train.id]
        if tracking_data then
            draw_tender_gui(player, train, tracking_data, target_gui_type)
        end
    end
end)