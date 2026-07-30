-- ============================================================================
-- 1. FULGORA ROSTER
-- ============================================================================

local fulgora_loco = table.deepcopy(data.raw["locomotive"]["locomotive"])
fulgora_loco.name = "fulgora-electric-locomotive"
fulgora_loco.minable.result = "fulgora-electric-locomotive"
fulgora_loco.color = {r = 0.0, g = 0.9, b = 1.0, a = 1.0} -- Radiant Cyan/Blue
-- Physics tweak for an electric vehicle: Very high acceleration, capped top speed
fulgora_loco.weight = 2000
fulgora_loco.max_speed = 0.4 

local fulgora_tender = table.deepcopy(data.raw["cargo-wagon"]["cargo-wagon"])
fulgora_tender.name = "fulgora-battery-tender"
fulgora_tender.minable.result = "fulgora-battery-tender"
fulgora_tender.inventory_size = 0 
fulgora_tender.color = {r = 0.2, g = 0.6, b = 0.8, a = 1.0}

-- Natively inject an electric power buffer directly into the wagon's base data tree.
-- This creates an invisible energy storage pool inside the wagon entity that scripts can read.
fulgora_tender.energy_source = {
  type = "electric",
  buffer_capacity = "50MJ",
  input_flow_limit = "5MW",
  output_flow_limit = "0MW",
  usage_priority = "secondary-input"
}

data:extend({fulgora_loco, fulgora_tender})

-- ============================================================================
-- 2. VULCANUS ROSTER
-- ============================================================================

local vulcanus_loco = table.deepcopy(data.raw["locomotive"]["locomotive"])
vulcanus_loco.name = "vulcanus-heavy-locomotive"
vulcanus_loco.minable.result = "vulcanus-heavy-locomotive"
vulcanus_loco.color = {r = 1.0, g = 0.4, b = 0.0, a = 1.0} 
vulcanus_loco.front_joint_category = "default"
vulcanus_loco.rear_joint_category = "default"
-- Bolster the engine stats to handle the harsh industrial environment
vulcanus_loco.max_health = 3000 -- Extra durable against Demolishers
vulcanus_loco.weight = 6000     -- Extremely heavy; increases crushing ram damage
vulcanus_loco.braking_force = 15 -- Takes longer to accelerate, but brakes hard when needed


local vulcanus_tender = table.deepcopy(data.raw["fluid-wagon"]["fluid-wagon"])
vulcanus_tender.name = "vulcanus-fluid-tender"
vulcanus_tender.minable.result = "vulcanus-fluid-tender"
vulcanus_tender.front_joint_category = "default"
vulcanus_tender.rear_joint_category = "default"

data:extend({vulcanus_loco, vulcanus_tender})

-- ============================================================================
-- 3. GLEBA ROSTER
-- ============================================================================

local gleba_loco = table.deepcopy(data.raw["locomotive"]["locomotive"])
gleba_loco.name = "gleba-bio-locomotive"
gleba_loco.minable.result = "gleba-bio-locomotive"
gleba_loco.color = {r = 0.3, g = 0.7, b = 0.1, a = 1.0} -- Olive/Swamp Green
-- Express physics: Extremely lightweight means incredible acceleration and top speed
gleba_loco.weight = 1200 
gleba_loco.max_speed = 0.5 

local gleba_tender = table.deepcopy(data.raw["cargo-wagon"]["cargo-wagon"])
gleba_tender.name = "gleba-bio-tender"
gleba_tender.minable.result = "gleba-bio-tender"
gleba_tender.inventory_size = 0 -- It acts as a reactor, not normal storage
gleba_tender.color = {r = 0.4, g = 0.6, b = 0.2, a = 1.0}

data:extend({gleba_loco, gleba_tender})

-- ============================================================================
-- 4. AQUILO ROSTER
-- ============================================================================

local aquilo_chassis = table.deepcopy(data.raw["locomotive"]["mini-locomotive"])
aquilo_chassis.name = "aquilo-modular-chassis"
aquilo_chassis.minable.result = "aquilo-modular-chassis"
aquilo_chassis.max_speed = 0.15 
aquilo_chassis.front_joint_category = "default"
aquilo_chassis.rear_joint_category = "default"

local fusion_tender = table.deepcopy(data.raw["cargo-wagon"]["cargo-wagon"])
fusion_tender.name = "fusion-tender"
fusion_tender.minable.result = "fusion-tender"
fusion_tender.inventory_size = 0 
fusion_tender.color = {r = 0.0, g = 0.8, b = 1.0, a = 1.0} 
fusion_tender.front_joint_category = "default"
fusion_tender.rear_joint_category = "default"

data:extend({aquilo_chassis, fusion_tender})