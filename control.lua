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
-- 6. CUSTOM INTERFACE: Battery Charge Gauge Rendering (Moveable Windows Style)
-- ============================================================================
local function draw_tender_gui(player, train, tracking_data)
    -- Clean up any existing panels cleanly first
    if player.gui.screen["electric_tender_panel"] then
        player.gui.screen["electric_tender_panel"].destroy()
    end

    -- Construct the main frame under player.gui.screen to allow free movement
    local frame = player.gui.screen.add{
        type = "frame",
        name = "electric_tender_panel",
        direction = "vertical"
    }

    -- Auto-center it on the very first open, but let users drag it away later
    frame.auto_center = true

    -- CRITICAL STEP FOR DRAGGING: Build a titlebar flow that acts as the handle
    local titlebar = frame.add{type = "flow", name = "titlebar", direction = "horizontal"}
    titlebar.style.horizontal_spacing = 8
    titlebar.style.vertical_align = "center"

    -- Title text
    local title_label = titlebar.add{
        type = "label", 
        caption = "Locomotive Battery Monitor", 
        style = "frame_title"
    }
    title_label.ignored_by_interaction = true -- Let click-drags pass through to the flow

    -- Add a drag handler widget spacer to make the whole top bar draggable
    local drag_handle = titlebar.add{type = "empty-widget", style = "draggable_space_header"}
    drag_handle.style.horizontally_stretchable = true
    drag_handle.style.vertically_stretchable = true
    drag_handle.style.height = 24

    -- Link the entire outer frame to this draggable header section
    drag_handle.drag_target = frame

    -- Add a close button to the top-right corner of the window
    local close_btn = titlebar.add{
        type = "sprite-button",
        name = "electric_tender_close_button",
        style = "frame_action_button",
        sprite = "utility/close"
    }

    -- ----------------========================================================
    -- SECTION A: LOCOMOTIVE METERS
    -- ----------------========================================================
    local loco = train.locomotives.front_movers[1] or train.locomotives.back_movers[1]
    local current_loco = (loco and loco.valid and loco.burner) and loco.burner.remaining_burning_fuel or 0
    local max_loco = 500000000 -- 500 MJ Example Capacity
    local pct_loco = current_loco / max_loco

    local loco_title = frame.add{type = "label", caption = "Locomotive Core"}
    loco_title.style.font = "default-bold"
    
    local bar_loco = frame.add{type = "progressbar", name = "loco_charge_bar", value = pct_loco}
    bar_loco.style.color = {r = 0.9, g = 0.4, b = 0.1} -- Vivid Orange hue
    bar_loco.style.horizontally_stretchable = true
    bar_loco.style.minimal_height = 12

    frame.add{
        type = "label",
        name = "loco_charge_text",
        caption = string.format("%d MJ / %d MJ", math.floor(current_loco / 1000000), math.floor(max_loco / 1000000))
    }

    -- ----------------========================================================
    -- SECTION B: TENDER METERS (Dynamic Wagon Validation)
    -- ----------------========================================================
    local has_tender = false
    for _, carriage in pairs(train.carriages) do
        if carriage.name == "fulgora-battery-tender" then
            has_tender = true
            break
        end
    end

    if has_tender then
        frame.add{type = "line", direction = "horizontal"}.style.top_margin = 8

        local tender_title = frame.add{type = "label", caption = "Tender Auxiliary"}
        tender_title.style.font = "default-bold"

        local current_tender = tracking_data.charge or 0
        local max_tender = 500000000 -- 500 MJ
        local pct_tender = current_tender / max_tender

        local bar_tender = frame.add{type = "progressbar", name = "tender_charge_bar", value = pct_tender}
        bar_tender.style.color = {r = 0.12, g = 0.73, b = 0.9} -- Electric Blue
        bar_tender.style.horizontally_stretchable = true
        bar_tender.style.minimal_height = 12

        frame.add{
            type = "label",
            name = "tender_charge_text",
            caption = string.format("%d MJ / %d MJ (%d%%)", math.floor(current_tender / 1000000), math.floor(max_tender / 1000000), math.floor(pct_tender * 100))
        }
    end
end

-- ============================================================================
-- LIFECYCLE EVENT HANDLERS (Ensures instantaneous updates when switching views)
-- ============================================================================

-- Unified function to scan what entity the player is actively looking at
local function check_and_update_gui(player)
    local target = player.opened or player.selected
    
    -- If nothing is open, check if they are looking through Remote View selection instead
    if not target and player.controller_type == defines.controllers.remote then
        target = player.selected
    end

    if not target or not target.valid then
        -- If they closed out of everything, destroy the panel completely
        if player.gui.screen["electric_tender_panel"] then
            player.gui.screen["electric_tender_panel"].destroy()
        end
        return
    end

    -- Dig down to resolve the train reference object
    local train = nil
    if target.type == "locomotive" or target.type == "cargo-wagon" then
        train = target.train
    elseif target.type == "train" then
        train = target
    end

    if train and train.valid then
        local tracking_data = storage.electric_trains[train.id]
        if tracking_data then
            -- Re-draw instantly with the fresh target variables
            draw_tender_gui(player, train, tracking_data)
            return
        end
    end

    -- If the current selected thing isn't an electric train, clear the old panel
    if player.gui.screen["electric_tender_panel"] then
        player.gui.screen["electric_tender_panel"].destroy()
    end
end

-- Hook 1: Standard GUI opened trigger
script.on_event(defines.events.on_gui_opened, function(event)
    local player = game.get_player(event.player_index)
    if player then check_and_update_gui(player) end
end)

-- Hook 2: Capture when a player clicks a new locomotive directly inside Remote View map mode
script.on_event(defines.events.on_selected_entity_changed, function(event)
    local player = game.get_player(event.player_index)
    if player then check_and_update_gui(player) end
end)

-- Hook 3: Close button handler routine
script.on_event(defines.events.on_gui_click, function(event)
    if event.element.name == "electric_tender_close_button" then
        local player = game.get_player(event.player_index)
        if player and player.gui.screen["electric_tender_panel"] then
            player.gui.screen["electric_tender_panel"].destroy()
        end
    end
end)