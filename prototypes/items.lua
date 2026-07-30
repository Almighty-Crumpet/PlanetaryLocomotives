-- 1. Explicitly define the Aquilo Modular Chassis Item (No deepcopy needed)
local chassis_item = {
  type = "item",
  name = "aquilo-modular-chassis",
  icon = "__Mini_Trains__/data/icons/cab64.png",
  icon_size = 64,
  subgroup = "transport",
  order = "a[train-system]-a[aquilo-chassis]",
  place_result = "aquilo-modular-chassis",
  stack_size = 5
}

-- 2. Explicitly define the Fusion Tender Item (No deepcopy needed)
local tender_item = {
  type = "item",
  name = "fusion-tender",
  icon = "__base__/graphics/icons/cargo-wagon.png",
  icon_size = 64,
  subgroup = "transport",
  order = "a[train-system]-b[fusion-tender]",
  place_result = "fusion-tender",
  stack_size = 5
}

-- 3. Explicitly define the Vulcanus Heavy Locomotive Item
local vulcanus_loco_item = {
  type = "item",
  name = "vulcanus-heavy-locomotive",
  icon = "__base__/graphics/icons/locomotive.png",
  icon_size = 64,
  subgroup = "transport",
  order = "a[train-system]-c[vulcanus-loco]",
  place_result = "vulcanus-heavy-locomotive",
  stack_size = 5
}

-- 4. Explicitly define the Vulcanus Fluid Tender Item
local vulcanus_tender_item = {
  type = "item",
  name = "vulcanus-fluid-tender",
  icon = "__base__/graphics/icons/fluid-wagon.png",
  icon_size = 64,
  subgroup = "transport",
  order = "a[train-system]-d[vulcanus-tender]",
  place_result = "vulcanus-fluid-tender",
  stack_size = 5
}

-- 5. Fulgora Electric Locomotive Item
local fulgora_loco_item = {
  type = "item",
  name = "fulgora-electric-locomotive",
  icon = "__base__/graphics/icons/locomotive.png",
  icon_size = 64,
  subgroup = "transport",
  order = "a[train-system]-e[fulgora-loco]",
  place_result = "fulgora-electric-locomotive",
  stack_size = 5
}

-- 6. Fulgora Battery Tender Item
local fulgora_tender_item = {
  type = "item",
  name = "fulgora-battery-tender",
  icon = "__base__/graphics/icons/cargo-wagon.png",
  icon_size = 64,
  subgroup = "transport",
  order = "a[train-system]-f[fulgora-tender]",
  place_result = "fulgora-battery-tender",
  stack_size = 5
}

-- 7. Gleba Bio-Locomotive Item
local gleba_loco_item = {
  type = "item",
  name = "gleba-bio-locomotive",
  icon = "__base__/graphics/icons/locomotive.png",
  icon_size = 64,
  subgroup = "transport",
  order = "a[train-system]-g[gleba-loco]",
  place_result = "gleba-bio-locomotive",
  stack_size = 5
}

-- 8. Gleba Bio-Reactor Tender Item
local gleba_tender_item = {
  type = "item",
  name = "gleba-bio-tender",
  icon = "__base__/graphics/icons/cargo-wagon.png",
  icon_size = 64,
  subgroup = "transport",
  order = "a[train-system]-h[gleba-tender]",
  place_result = "gleba-bio-tender",
  stack_size = 5
}

-- Register both cleanly to the game data table
data:extend({chassis_item, tender_item, vulcanus_loco_item, vulcanus_tender_item, fulgora_loco_item, fulgora_tender_item, gleba_loco_item, gleba_tender_item})
-- 11. Hidden Script Token (Locks manual user input, unlocks LuaBurner calculations)
local power_token = {
  type = "item",
  name = "power-charge-token",
  icon = "__base__/graphics/icons/battery.png",
  icon_size = 64,
  -- FIX: Changed flags array to the modern explicit hidden boolean
  hidden = true, 
  subgroup = "intermediate-product",
  fuel_category = "chemical",
  fuel_value = "10MJ", 
  stack_size = 1
}

data:extend({power_token})
