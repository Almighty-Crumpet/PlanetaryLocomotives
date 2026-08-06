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