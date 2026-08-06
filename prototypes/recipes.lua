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

data:extend({loco_recipe, tender_recipe,charger_recipe})