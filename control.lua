-- Register what your script considers valid, safe Tenders
local valid_tenders = {
    ["fusion-tender"] = true,
    ["vulcanus-fluid-tender"] = true,
    ["fulgora-battery-tender"] = true,
    ["gleba-bio-tender"] = true
}

-- Register your custom restricted engine entities
local modular_engines = {
    ["aquilo-modular-chassis"] = true,
    ["vulcanus-heavy-locomotive"] = true,
    ["fulgora-electric-locomotive"] = true,
    ["gleba-bio-locomotive"] = true
}

script.on_event(defines.events.on_train_created, function(event)
    local train = event.train
    if not train or not train.valid then return end
    
    local carriages = train.carriages
    if #carriages < 2 then return end -- Single vehicles are fine

    -- Loop through every car in the train array to look for custom configurations
    for i, carriage in ipairs(carriages) do
        if modular_engines[carriage.name] then
            
            -- Check the vehicle immediately to the Left/Front in the train chain
            if i > 1 then
                local neighbor_front = carriages[i - 1]
                if not valid_tenders[neighbor_front.name] and not modular_engines[neighbor_front.name] then
                    -- ILLEGAL CONNECTION DETECTED!
                    trigger_disconnect_and_error(carriage, i, "front")
                    return
                end
            end

            -- Check the vehicle immediately to the Right/Rear in the train chain
            if i < #carriages then
                local neighbor_rear = carriages[i + 1]
                if not valid_tenders[neighbor_rear.name] and not modular_engines[neighbor_rear.name] then
                    -- ILLEGAL CONNECTION DETECTED!
                    trigger_disconnect_and_error(carriage, i, "rear")
                    return
                end
            end

        end
    end
end)

-- Function to break the coupling physically and text-flash the engineer
function trigger_disconnect_and_error(locomotive, index, direction)
    -- Play a warning error sound at the train site
    locomotive.surface.play_sound{
        path = "utility/cannot_build",
        position = locomotive.position
    }

    -- FIX: Replaced find_nearest_player with game.print
    -- This guarantees sandbox god-mode testing will print the alert directly 
    -- to the left-hand text chat overlay without tracking physical bodies.
    game.print("⚠️ Connection Failed: Engines require a Tender before Cargo Wagons!", {r = 1.0, g = 0.3, b = 0.3})

    -- Native API decoupling call
    if direction == "front" then
        locomotive.disconnect_rolling_stock(defines.rail_direction.front)
    else
        locomotive.disconnect_rolling_stock(defines.rail_direction.back)
    end
    
    -- Failsafe: Force both couplers open to ensure a clean visual disconnect
    locomotive.disconnect_rolling_stock(defines.rail_direction.front)
    locomotive.disconnect_rolling_stock(defines.rail_direction.back)
end

-- ============================================================================
-- 5. FULGORA TENDER LOGIC: STATION CHARGING & CONSUMPTION LOOP
-- ============================================================================

script.on_nth_tick(60, function(event)
    -- Safety check: Ensure the global game data managers are fully loaded
    if not game or not game.train_manager then return end
    
    -- Request all active trains from the 2.1 global manager via an empty filter
    for _, train in pairs(game.train_manager.get_trains({})) do
        if train.valid and train.manual_mode == false then
            
            -- Fetch the locomotive array
            local front_locos = train.locomotives.front_movers
            
            -- FIX: Check the FORCE property on the LOCOMOTIVE instead of the train array
            -- This bypasses the LuaTrain key error safely.
            if front_locos and #front_locos > 0 and front_locos[1].force.name == "player" then
                
                local matches_electric = false
                for _, loco in pairs(front_locos) do
                    if loco.name == "fulgora-electric-locomotive" then
                        matches_electric = true
                        break
                    end
                end
                
                if matches_electric then
                    -- Scan the train carriages to check energy levels inside the battery tender
                    local has_power = false
                    
                    for _, carriage in pairs(train.carriages) do
                        if carriage.name == "fulgora-battery-tender" then
                            -- Check if the electric energy buffer property has charge remaining
                            if carriage.energy and carriage.energy > 0 then
                                has_power = true
                                
                                -- Simulate battery drain while traveling down the rail grid
                                if train.speed ~= 0 then
                                    -- Drains 50kJ per second while actively in motion
                                    carriage.energy = math.max(0, carriage.energy - 50000) 
                                end
                                break
                            end
                        end
                    end

                    -- ENERGY ENFORCEMENT: If the tender runs bone-dry, force your crawl mode!
                    if not has_power then
                        train.speed = math.min(train.speed, 0.05) -- Forces the engine to crawl
                    end

                end
            end
        end
    end
end)
