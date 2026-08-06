-- 2. Create the internal "Battery Charge" item
-- This represents 500 Megajoules of energy per charge
data:extend({
  {
    type = "item",
    name = "fulgora-battery-charge",
    icon = "__base__/graphics/icons/battery.png", -- Vanilla icon proxy
    icon_size = 64,
    hidden = true, -- Hidden from crafting menus
    flags = {"not-stackable"}, -- Hidden from crafting menus, stacks to 1
    subgroup = "raw-material",
    order = "g[battery]",
    stack_size = 1,
    fuel_category = "fulgora-electric",
    fuel_value = "500MJ" -- High internal buffer value
  }
})
-- Add locomotive item
local loco_item = {
  type = "item-with-entity-data", -- Factorio 2.0 uses this for vehicles to save fuel/grid data
  name = "fulgora-electric-locomotive",
  icon = "__base__/graphics/icons/locomotive.png",
  icon_size = 64,
  subgroup = "transport",
  order = "a[train-system]-a[locomotive]-e[electric]",
  place_result = "fulgora-electric-locomotive",
  stack_size = 5
}

local tender_item = {
  type = "item-with-entity-data", -- Factorio 2.0 vehicle standard
  name = "fulgora-battery-tender",
  icon = "__base__/graphics/icons/cargo-wagon.png",
  icon_size = 64,
  subgroup = "transport",
  order = "a[train-system]-b[cargo-wagon]-e[electric-tender]",
  place_result = "fulgora-battery-tender",
  stack_size = 5
}

local charger_item = {
  type = "item",
  name = "fulgora-charging-station",
  icon = "__base__/graphics/icons/substation.png",
  icon_size = 64,
  subgroup = "transport",
  order = "a[train-system]-b[charger]",
  place_result = "fulgora-charging-station",
  stack_size = 10
}

data:extend({loco_item, tender_item, charger_item})