-- ============================================================================
-- 1. VULCANUS UNLOCKS (FIXED: Target the correct Metallurgy node)
-- ============================================================================
if data.raw["technology"]["tungsten-steel"] then
  table.insert(data.raw["technology"]["tungsten-steel"].effects, {
    type = "unlock-recipe",
    recipe = "vulcanus-heavy-locomotive"
  })
  table.insert(data.raw["technology"]["tungsten-steel"].effects, {
    type = "unlock-recipe",
    recipe = "vulcanus-fluid-tender"
  })
end

-- ============================================================================
-- 2. FULGORA UNLOCKS (Tied directly to Electromagnetic Plant research)
-- ============================================================================
if data.raw["technology"]["electromagnetic-plant"] then
  table.insert(data.raw["technology"]["electromagnetic-plant"].effects, {
    type = "unlock-recipe",
    recipe = "fulgora-electric-locomotive"
  })
  table.insert(data.raw["technology"]["electromagnetic-plant"].effects, {
    type = "unlock-recipe",
    recipe = "fulgora-battery-tender"
  })
end

-- ============================================================================
-- 3. AQUILO UNLOCKS (Tied directly to Cryogenic Science pack research)
-- ============================================================================
if data.raw["technology"]["cryogenic-science-pack"] then
  table.insert(data.raw["technology"]["cryogenic-science-pack"].effects, {
    type = "unlock-recipe",
    recipe = "aquilo-modular-chassis"
  })
end

-- ============================================================================
-- 4. ENDGAME UNLOCKS (Tied directly to Core Fusion Reactor tech nodes)
-- ============================================================================
if data.raw["technology"]["fusion-reactor"] then
  table.insert(data.raw["technology"]["fusion-reactor"].effects, {
    type = "unlock-recipe",
    recipe = "fusion-tender"
  })
end

-- ============================================================================
-- 5. GLEBA UNLOCKS (Tied directly to Carbon Fiber research)
-- ============================================================================
if data.raw["technology"]["carbon-fiber"] then
  table.insert(data.raw["technology"]["carbon-fiber"].effects, {
    type = "unlock-recipe",
    recipe = "gleba-bio-locomotive"
  })
  table.insert(data.raw["technology"]["carbon-fiber"].effects, {
    type = "unlock-recipe",
    recipe = "gleba-bio-tender"
  })
end