local CHARGE_COST = 500000000 -- 500MJ in Joules
local SEARCH_RADIUS = 5       -- Tile radius from loco to look for a charger

-- Refills a single locomotive from an adjacent charger
local function try_charge_locomotive(loco, surface)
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
      loco_inv.insert({name = "fulgora-battery-charge", count = 1})
      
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

-- Refills a single locomotive from any attached battery tenders
local function try_tender_refuel(loco, train)
  local loco_inv = loco.get_fuel_inventory()
  if not loco_inv or not loco_inv.is_empty() then return end

  for _, carriage in pairs(train.carriages) do
    if carriage.name == "fulgora-battery-tender" then
      local tender_inv = carriage.get_inventory(defines.inventory.cargo_wagon)
      if tender_inv and tender_inv.get_item_count("fulgora-battery-charge") > 0 then
        tender_inv.remove({name = "fulgora-battery-charge", count = 1})
        loco_inv.insert({name = "fulgora-battery-charge", count = 1})
        break 
      end
    end
  end
end

-- 1. UTILITY: Check if a train contains our specific locomotive
local function is_electric_train(train)
  if not train.valid then return false end
  for _, loco in pairs(train.locomotives.front_movers) do
    if loco.name == "fulgora-electric-locomotive" then return true end
  end
  for _, loco in pairs(train.locomotives.back_movers) do
    if loco.name == "fulgora-electric-locomotive" then return true end
  end
  return false
end

-- 2. LIFECYCLE: Add to registry
local function register_train(train)
  if is_electric_train(train) then
    -- FIXED: Use 'storage' instead of 'global'
    storage.electric_trains[train.id] = train
  end
end

-- 3. BOOTSTRAP: Initialize global table
script.on_init(function()
  storage.electric_trains = {}
  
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
  -- FIXED: Iterate through 'storage'
  if not storage.electric_trains then return end

  for id, train in pairs(storage.electric_trains) do
    if train.valid then
      -- LOGIC: Train is healthy, try to refuel it
      if train.state == defines.train_state.on_the_path or train.state == defines.train_state.arrive_station then
        
        for _, loco in pairs(train.locomotives.front_movers) do
           if loco.name == "fulgora-electric-locomotive" then try_tender_refuel(loco, train) end
        end
        for _, loco in pairs(train.locomotives.back_movers) do
           if loco.name == "fulgora-electric-locomotive" then try_tender_refuel(loco, train) end
        end
        
      -- LOGIC: Train is stopped at station, try to charge from grid
      elseif train.state == defines.train_state.wait_station then
         local surface = train.front_stock and train.front_stock.surface
         if surface then
             for _, loco in pairs(train.locomotives.front_movers) do
               if loco.name == "fulgora-electric-locomotive" then try_charge_locomotive(loco, surface) end
             end
             for _, loco in pairs(train.locomotives.back_movers) do
               if loco.name == "fulgora-electric-locomotive" then try_charge_locomotive(loco, surface) end
             end
         end
      end

    else
      -- PRUNING: Train no longer exists
      storage.electric_trains[id] = nil
    end
  end
end)