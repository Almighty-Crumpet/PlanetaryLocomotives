require("prototypes.entities")
require("prototypes.items")
require("prototypes.recipes")

-- 1. Create a custom fuel category so these trains don't burn coal or wood
data:extend({
  {
    type = "fuel-category",
    name = "fulgora-electric"
  }
})
-- data.lua or data-updates.lua
data.raw["locomotive"]["fulgora-electric-locomotive"].localised_description = {"", 
    {"entity-description.fulgora-electric-locomotive"}, "\n",
    "[color=orange]__1__[/color]"
}