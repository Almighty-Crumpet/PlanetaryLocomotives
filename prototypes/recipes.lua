data:extend({
  {
    type = "recipe",
    name = "aquilo-modular-chassis",
    enabled = false, -- Will be unlocked via technology
    categories = {"crafting-with-fluid"},
    ingredients = {
      {type = "item", name = "lithium-plate", amount = 20},
      {type = "fluid", name = "fluoroketone-cold", amount = 50},
      {type = "item", name = "processing-unit", amount = 10}
    },
    results = {{type = "item", name = "aquilo-modular-chassis", amount = 1}}
  },

  {
    type = "recipe",
    name = "fusion-tender",
    enabled = false,
    categories = {"crafting"},
    ingredients = {
      {type = "item", name = "fusion-reactor", amount = 1},
      {type = "item", name = "superconductor", amount = 30},
      {type = "item", name = "lithium-plate", amount = 50}
    },
    results = {{type = "item", name = "fusion-tender", amount = 1}}
  },
  
  {
    type = "recipe",
    name = "vulcanus-heavy-locomotive",
    enabled = false, -- Unlocked via Vulcanus Metallurgic tech
    categories = {"crafting-with-fluid"}, 
    ingredients = {
      {type = "item", name = "tungsten-plate", amount = 30},
      {type = "fluid", name = "lava", amount = 100},
      {type = "item", name = "electric-engine-unit", amount = 20}
    },
    results = {{type = "item", name = "vulcanus-heavy-locomotive", amount = 1}}
  },

  {
    type = "recipe",
    name = "vulcanus-fluid-tender",
    enabled = false,
    categories = {"crafting-with-fluid"},
    ingredients = {
      {type = "item", name = "tungsten-plate", amount = 20},
      {type = "item", name = "pipe", amount = 10},
      {type = "item", name = "steel-plate", amount = 20},
      {type = "fluid", name = "lava", amount = 50}
    },
    results = {{type = "item", name = "vulcanus-fluid-tender", amount = 1}}
  },

  {
    type = "recipe",
    name = "fulgora-electric-locomotive",
    enabled = false, -- Unlocked via Holmium/Advanced electronics tech
    categories = {"crafting"},
    ingredients = {
      {type = "item", name = "holmium-plate", amount = 25},
      {type = "item", name = "superconductor", amount = 15},
      {type = "item", name = "processing-unit", amount = 10}
    },
    results = {{type = "item", name = "fulgora-electric-locomotive", amount = 1}}
  },

  {
    type = "recipe",
    name = "fulgora-battery-tender",
    enabled = false,
    categories = {"crafting"},
    ingredients = {
      {type = "item", name = "holmium-plate", amount = 15},
      {type = "item", name = "accumulator", amount = 4},
      {type = "item", name = "superconductor", amount = 10}
    },
    results = {{type = "item", name = "fulgora-battery-tender", amount = 1}}
  },

  {
    type = "recipe",
    name = "gleba-bio-locomotive",
    enabled = false, -- Unlocked via technology
    categories = {"crafting"},
    ingredients = {
      {type = "item", name = "carbon-fiber", amount = 20},
      {type = "item", name = "plastic-bar", amount = 30},
      {type = "item", name = "electric-engine-unit", amount = 10}
    },
    results = {{type = "item", name = "gleba-bio-locomotive", amount = 1}}
  },

  {
    type = "recipe",
    name = "gleba-bio-tender",
    enabled = false,
    categories = {"crafting"},
    ingredients = {
      {type = "item", name = "carbon-fiber", amount = 10},
      {type = "item", name = "plastic-bar", amount = 20},
      {type = "item", name = "spoilage", amount = 50} -- Flavor: using spoilage to start the bio-reactor cultures!
    },
    results = {{type = "item", name = "gleba-bio-tender", amount = 1}}
  }
})