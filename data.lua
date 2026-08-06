-- 1. Create a custom fuel category so these trains don't burn coal or wood
data:extend({
  {
    type = "fuel-category",
    name = "fulgora-electric"
  }
})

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

-- 3. The Electric Locomotive
local loco = table.deepcopy(data.raw["locomotive"]["locomotive"])
loco.name = "fulgora-electric-locomotive"
loco.minable.result = "fulgora-electric-locomotive"
loco.color = {r = 0.1, g = 0.6, b = 0.9, a = 1.0} -- Distinct electric blue tint
loco.energy_source = {
  type = "burner",
  fuel_categories = {"fulgora-electric"},
  effectivity = 1,
  fuel_inventory_size = 0, -- Holds exactly 1 active charge at a time
  smoke = {} -- Clean energy, no exhaust smoke
}
loco.inoperable = true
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
-- Add locomotive recipe
local loco_recipe = {
  type = "recipe",
  name = "fulgora-electric-locomotive",
  enabled = true, -- Available immediately for testing (lock behind tech later)
  ingredients = {
    {type = "item", name = "holmium-plate", amount = 25},
    {type = "item", name = "superconductor", amount = 15},
    {type = "item", name = "processing-unit", amount = 10}
  },
  results = {{type = "item", name = "fulgora-electric-locomotive", amount = 1}}
}

-- 4. The Battery Tender (Cargo Wagon restricted to battery items)
local tender = table.deepcopy(data.raw["cargo-wagon"]["cargo-wagon"])
tender.name = "fulgora-battery-tender"
tender.minable.result = "fulgora-battery-tender"
tender.color = {r = 0.1, g = 0.6, b = 0.9, a = 1.0}
tender.inventory_size = 0
tender.flags = tender.flags or {}
table.insert(tender.flags, "no-automated-item-removal")
table.insert(tender.flags, "no-automated-item-insertion")
-- This locks the inventory interaction entirely:
tender.interactable_by_robots = false
tender.inoperable = true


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

local tender_recipe = {
  type = "recipe",
  name = "fulgora-battery-tender",
  enabled = true,
  ingredients = {
    {type = "item", name = "cargo-wagon", amount = 1},
    {type = "item", name = "accumulator", amount = 10}
  },
  results = {{type = "item", name = "fulgora-battery-tender", amount = 1}}
}

-- 5. The Charging Station (An ElectricEnergyInterface acting as a substation)
local charger = table.deepcopy(data.raw["electric-energy-interface"]["electric-energy-interface"])
charger.name = "fulgora-charging-station"
charger.minable = {mining_time = 0.5, result = "fulgora-charging-station"}
charger.icon = "__base__/graphics/icons/substation.png"
charger.icon_size = 64
charger.gui_mode = "none" -- Hides complex EEI settings from players
charger.energy_source = {
  type = "electric",
  buffer_capacity = "1000MJ", -- Big buffer to snap-charge trains quickly
  usage_priority = "secondary-input", -- Draws from the main power grid
  input_flow_limit = "100MW", -- Max speed it can pull from your grid
  output_flow_limit = "0W" -- Purely consumes power
}
-- Visual look of a substation
charger.picture = data.raw["electric-pole"]["substation"].pictures
charger.collision_box = {{-0.5, -0.5}, {0.5, 0.5}}
charger.selection_box = {{-1, -1}, {1, 1}}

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
local charger_recipe = {
  type = "recipe",
  name = "fulgora-charging-station",
  enabled = true,
  ingredients = {
    {type = "item", name = "substation", amount = 1},
    {type = "item", name = "supercapacitor", amount = 2}
  },
  results = {{type = "item", name = "fulgora-charging-station", amount = 1}}
}

data:extend({
  loco, loco_item, loco_recipe,
  tender, tender_item, tender_recipe,
  charger, charger_item, charger_recipe
})