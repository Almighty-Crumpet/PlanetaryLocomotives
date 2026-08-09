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
            end
            -- 2. STATIONARY STATE: Recharge from grid poles
            if train.speed == 0 then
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

            -- 3. GLOBAL UI REFRESH
            for _, player in pairs(game.players) do
                if player.opened and (player.opened_gui_type == defines.gui_type.entity) then
                    local opened_entity = player.opened
                    
                    if opened_entity.train and opened_entity.train.id == id then
                        local panel = player.gui.relative["electric_tender_panel"]
                        if panel then
                            -- A. Refresh Locomotive Elements
                            local loco = train.locomotives.front_movers[1] or train.locomotives.back_movers[1]
                            if loco and loco.valid and loco.burner and panel["loco_charge_bar"] then
                                local c_loco = loco.burner.remaining_burning_fuel
                                panel["loco_charge_bar"].value = c_loco / 500000000
                                panel["loco_charge_text"].caption = string.format("%d MJ / 500 MJ", math.floor(c_loco / 1000000))
                            end

                            -- B. Refresh Tender Elements (If Rendered)
                            if panel["tender_charge_bar"] and panel["tender_charge_text"] then
                                local c_tender = tracking_data.charge or 0
                                local pct_tender = c_tender / 500000000
                                panel["tender_charge_bar"].value = pct_tender
                                panel["tender_charge_text"].caption = string.format("%d MJ / 500 MJ (%d%%)", math.floor(c_tender / 1000000), math.floor(pct_tender * 100))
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

-- ============================================================================
-- 6. INTERFACE OVERHAUL: Definitive Left-Side Map & Menu Layout Channeling
-- ============================================================================

-- Safely builds or locates the frame container on the left panel tray
local function ensure_tender_gui_shell(player)
    local left_gui = player.gui.left
    
    if left_gui["electric_tender_panel"] then
        return left_gui["electric_tender_panel"]
    end

    local main_frame = left_gui.add{
        type = "frame",
        name = "electric_tender_panel",
        direction = "vertical"
    }
    
    -- Push down slightly to align beneath standard map overlay components
    main_frame.style.top_margin = 12
    main_frame.style.minimal_width = 210
    main_frame.style.padding = 8

    -- Skeletons
    local label_loco = main_frame.add{type = "label", caption = "Locomotive Battery Status"}
    label_loco.style.font = "default-bold"

    main_frame.add{type = "progressbar", name = "loco_charge_bar", value = 0}
    main_frame.add{type = "label", name = "loco_charge_text", caption = "0 MJ / 0 MJ"}

    local tender_flow = main_frame.add{type = "flow", name = "tender_flow", direction = "vertical"}
    tender_flow.add{type = "line", name = "divider", direction = "horizontal"}.style.top_margin = 6
    
    local label_tender = tender_flow.add{type = "label", caption = "Auxiliary Tender Status"}
    label_tender.style.font = "default-bold"

    tender_flow.add{type = "progressbar", name = "tender_charge_bar", value = 0}
    tender_flow.add{type = "label", name = "tender_charge_text", caption = "0 MJ / 0 MJ (0%)"}

    return main_frame
end

-- Safely modifies internal widget values without disturbing the root placement
local function update_tender_gui_values(player, train, tracking_data)
    local main_frame = ensure_tender_gui_shell(player)
    if not main_frame or not main_frame.valid then return end

    -- SECURE READ: Safely grab a physical locomotive entity out of the train array
    local loco_list = train.locomotives.front_movers
    if not loco_list or #loco_list == 0 then loco_list = train.locomotives.back_movers end
    
    -- Pull the first locomotive entity item from the indexed array table safely
    local loco = loco_list and loco_list[1]

    local current_loco = 0
    if loco and loco.valid and loco.burner then
        current_loco = loco.burner.remaining_burning_fuel
    end
    
    local max_loco = 500000000 -- 500 MJ
    local pct_loco = current_loco / max_loco

    local current_tender = tracking_data.charge or 0
    local max_tender = 500000000 -- 500 MJ
    local pct_tender = current_tender / max_tender

    -- Update display values inside the left container panel
    if main_frame["loco_charge_bar"] then 
        main_frame["loco_charge_bar"].value = pct_loco 
        main_frame["loco_charge_bar"].style.color = {r = 0.9, g = 0.4, b = 0.1}
    end
    if main_frame["loco_charge_text"] then 
        main_frame["loco_charge_text"].caption = string.format("%d MJ / %d MJ", math.floor(current_loco / 1000000), math.floor(max_loco / 1000000))
    end

    -- Dynamic validation for battery tender wagon coupling state
    local has_tender = false
    if train.carriages then
        for _, carriage in pairs(train.carriages) do
            if carriage.valid and carriage.name == "fulgora-battery-tender" then
                has_tender = true
                break
            end
        end
    end

    local tender_flow = main_frame["tender_flow"]
    if tender_flow then
        tender_flow.visible = has_tender
        if has_tender then
            if tender_flow["tender_charge_bar"] then 
                tender_flow["tender_charge_bar"].value = pct_tender 
                tender_flow["tender_charge_bar"].style.color = {r = 0.12, g = 0.73, b = 0.9}
            end
            if tender_flow["tender_charge_text"] then 
                tender_flow["tender_charge_text"].caption = string.format("%d MJ / %d MJ (%d%%)", math.floor(current_tender / 1000000), math.floor(max_tender / 1000000), math.floor(pct_tender * 100))
            end
        end
    end
end

-- ============================================================================
-- CENTRAL RECONCILIATION TICK MONITOR
-- ============================================================================
script.on_nth_tick(5, function()
    if not storage.electric_trains then return end

    for _, player in pairs(game.players) do
        if player.valid then
            local opened_target = player.opened
            local selected_target = player.selected
            local train = nil

            -- 1. DETECT CONTEXT A: Train Schedule UI Window is explicitly active
            if opened_target and opened_target.valid then
                -- Check if player.opened is a LuaTrain object directly
                if opened_target.object_name == "LuaTrain" then
                    train = opened_target
                -- Check if it's an individual locomotive/wagon entity inside standard views
                elseif opened_target.train then
                    train = opened_target.train
                end
            end

            -- 2. DETECT CONTEXT B: Remote View cursor map selection or mouse hover
            if not train and selected_target and selected_target.valid then
                if selected_target.train then
                    train = selected_target.train
                end
            end

            -- 3. PROCESS VALIDATION: Execute if an electric train profile matches registry
            if train and train.valid then
                local tracking_data = storage.electric_trains[train.id]
                if tracking_data then
                    -- Wipe any lingering relative window attempts to ensure clean layout delivery
                    if player.gui.relative["electric_tender_panel"] then
                        player.gui.relative["electric_tender_panel"].destroy()
                    end

                    update_tender_gui_values(player, train, tracking_data)
                    goto continue
                end
            end

            -- 4. CLEANUP: Wipe UI elements from layout space if focus is broken
            if player.gui.left["electric_tender_panel"] then
                player.gui.left["electric_tender_panel"].destroy()
            end

            ::continue::
        end
    end
end)

-- Structural close window hotkey callback fallbacks
script.on_event(defines.events.on_gui_closed, function(event)
    local player = game.get_player(event.player_index)
    if player and player.gui.left["electric_tender_panel"] then
        player.gui.left["electric_tender_panel"].destroy()
    end
end)