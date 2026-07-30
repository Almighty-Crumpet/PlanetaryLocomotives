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

script.on_nth_tick(60, function(event)
    if not game or not game.train_manager then return end
    storage.tender_power = storage.tender_power or {}
    
    for _, train in pairs(game.train_manager.get_trains({})) do
        if train.valid and train.manual_mode == false then
            
            local front_locos = train.locomotives.front_movers
            -- FIX: Check if the array exists and has at least 1 engine inside it, 
            -- then safely index the first locomotive [1] to find its force.
            if front_locos and #front_locos > 0 and front_locos[1].force.name == "player" then
                
                local is_electric = false
                local active_engine = nil
                for _, loco in pairs(front_locos) do
                    if loco.name == "fulgora-electric-locomotive" then
                        is_electric = true
                        active_engine = loco
                        break
                    end
                end
                
                if is_electric and active_engine then
                    -- Verify the presence of the Battery Tender
                    local has_tender = false
                    for _, carriage in pairs(train.carriages) do
                        if carriage.name == "fulgora-battery-tender" then
                            has_tender = true
                            break
                        end
                    end
                    
                    if has_tender then
                        local id = tostring(train.id)
                        storage.tender_power[id] = storage.tender_power[id] or 0
                        
                        -- CHARGING ENGINE: Siphon electricity when parked next to any power lines
                        if train.state == defines.train_state.arrive_station or train.state == defines.train_state.wait_station then
                            local poles = active_engine.surface.find_entities_filtered{
                                position = active_engine.position,
                                radius = 8,
                                type = "electric-pole"
                            }
                            if #poles > 0 then
                                storage.tender_power[id] = math.min(50000000, storage.tender_power[id] + 10000000) -- Recharges 10MJ/sec
                            end
                        end
                        
                        -- PROPULSION LOOP
                        if storage.tender_power[id] > 0 then
                            -- Assign currently_burning to unlock the C++ burner calculations layer natively
                            active_engine.burner.currently_burning = "power-charge-token"
                            active_engine.burner.remaining_burning_fuel = 10000000 -- Maintain 10MJ buffer
                            
                            -- Drain virtual battery bank if the locomotive is actively cruising down tracks
                            if train.speed ~= 0 then
                                storage.tender_power[id] = math.max(0, storage.tender_power[id] - 500000) -- Consumes 500kJ per cycle
                            end
                        else
                            -- Force custom crawl if battery data falls to 0
                            active_engine.burner.currently_burning = nil
                            train.speed = math.min(train.speed, 0.05)
                        end
                        
                    end
                end
            end
        end
    end
end)
