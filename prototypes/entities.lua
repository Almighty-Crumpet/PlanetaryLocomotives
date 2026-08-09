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
  smoke = {}, -- Clean energy, no exhaust smoke
  burnt_patch_lifetime = 360000 -- An hours worth of backup fuel to avoid trains getting stranded
}
loco.inoperable = true
loco.pictures = {
  rotated = {
    filename = "__PlanetaryLocomotives__/graphics/locomotive/0.png",
    width = 256,
    height = 256,
    direction_count = 64,
    line_length = 8,
    scale = 1
  }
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

data:extend({loco, tender, charger})