-- Tech tree surgery: remove military, park content whose region does not exist yet,
-- pull rail forward, and tie first-stage volcanic recipes to the refinery.
local tech = data.raw.technology
local recipe = data.raw.recipe

local function set(list)
  local result = {}
  for _, name in pairs(list) do result[name] = true end
  return result
end

---- 1. Military -------------------------------------------------------------
local military = set{
  "military", "military-2", "military-3", "military-4", "military-science-pack", "uranium-ammo", "atomic-bomb",
  "stone-wall", "gate", "heavy-armor", "gun-turret", "land-mine", "flamethrower", "rocketry", "explosive-rocketry",
  "tank", "laser", "laser-turret", "energy-shield-equipment", "energy-shield-mk2-equipment",
  "personal-laser-defense-equipment", "discharge-defense-equipment", "defender", "distractor", "destroyer",
  "artillery", "railgun", "tesla-weapons", "rocket-turret", "captivity", "health",
  "biter-egg-handling", "captive-biter-spawner"
}
local combat_effects = set{"ammo-damage", "turret-attack", "gun-speed", "artillery-range", "maximum-following-robots-count"}
for name, prototype in pairs(tech) do
  local effects = prototype.effects or {}
  local only_combat = #effects > 0
  for _, effect in pairs(effects) do only_combat = only_combat and combat_effects[effect.type] end
  if only_combat then military[name] = true end
end

---- 2. Tech changes ----------------------------------------------------------
local frontiers = {["planet-discovery-vulcanus"] = "rw-volcanic-frontier", ["planet-discovery-fulgora"] = "rw-ruins-frontier",
                   ["planet-discovery-gleba"] = "rw-jungle-frontier", ["planet-discovery-aquilo"] = "rw-frozen-frontier",
                   -- Combat techs whose successors now depend on the jungle instead
                   ["biter-egg-handling"] = "agricultural-science-pack", ["rocket-turret"] = "carbon-fiber"}
for _, prototype in pairs(tech) do
  for index, name in pairs(prototype.prerequisites or {}) do
    prototype.prerequisites[index] = frontiers[name] or name
  end
end
local function retune(name, prerequisites, count, time, packs)
  local ingredients = {}
  for _, pack in ipairs(packs) do ingredients[#ingredients + 1] = {pack .. "-science-pack", 1} end
  tech[name].prerequisites = prerequisites
  tech[name].unit = {count = count, time = time, ingredients = ingredients}
end
retune("engine", {"steel-processing"}, 50, 10, {"automation"})
retune("railway", {"engine", "logistics"}, 50, 15, {"automation"})
retune("automated-rail-transportation", {"railway", "radar"}, 50, 15, {"automation"})
retune("fluid-wagon", {"railway", "fluid-handling"}, 75, 15, {"automation", "logistic"})
retune("braking-force-1", {"railway", "logistic-science-pack"}, 100, 30, {"automation", "logistic"})
retune("braking-force-2", {"braking-force-1", "chemical-science-pack"}, 150, 30, {"automation", "logistic", "chemical"})
retune("cliff-explosives", {"explosives"}, 100, 15, {"automation", "logistic"})
retune("elevated-rail", {"automated-rail-transportation", "concrete"}, 100, 30, {"automation", "logistic"})
table.insert(tech["automated-rail-transportation"].effects, {type = "unlock-recipe", recipe = "rw-hub"})

-- Ground techs reward the region directly, without a detour through orbit
retune("turbo-transport-belt", {"logistics-3", "metallurgic-science-pack"}, 500, 30, {"automation", "logistic", "chemical", "production", "metallurgic"})
retune("coal-liquefaction", {"metallurgic-science-pack"}, 300, 30, {"automation", "logistic", "chemical", "metallurgic"})
retune("carbon-fiber", {"agricultural-science-pack"}, 300, 30, {"automation", "logistic", "chemical", "agricultural"})
table.insert(tech["asteroid-reprocessing"].prerequisites, "space-science-pack")

---- 3. Cheaper rail ----------------------------------------------------------
recipe.rail.results[1].amount = 6
data.raw["rail-planner"].rail.stack_size = 200
recipe.locomotive.ingredients = {
  {type = "item", name = "engine-unit", amount = 10},
  {type = "item", name = "electronic-circuit", amount = 10},
  {type = "item", name = "steel-plate", amount = 15}
}
recipe["cargo-wagon"].ingredients = {
  {type = "item", name = "iron-gear-wheel", amount = 10},
  {type = "item", name = "iron-plate", amount = 20},
  {type = "item", name = "steel-plate", amount = 10}
}
recipe["solar-panel-equipment"].ingredients = {
  {type = "item", name = "solar-panel", amount = 1},
  {type = "item", name = "electronic-circuit", amount = 5},
  {type = "item", name = "steel-plate", amount = 5}
}

---- 4. Regional recipes ------------------------------------------------------
for _, name in pairs{"molten-iron-from-lava", "molten-copper-from-lava", "tungsten-carbide", "tungsten-plate"} do
  recipe[name].categories = {"rw-volcanic-processing"}
end
for _, name in pairs{"ammoniacal-solution-separation", "lithium"} do recipe[name].categories = {"rw-frozen-processing"} end
-- By hand still works anywhere, but only a breaker does it at scale
recipe["scrap-recycling"].categories = {"rw-ruins-processing", "hand-crafting"}
for _, name in pairs{"metallurgic-science-pack", "acid-neutralisation", "foundry", "big-mining-drill",
                     "turbo-transport-belt", "turbo-underground-belt", "turbo-splitter",
                     "recycler", "electromagnetic-plant", "electromagnetic-science-pack",
                     "cryogenic-plant", "cryogenic-science-pack", "quantum-processor", "fusion-reactor", "fusion-generator"} do
  recipe[name].surface_conditions = nil
end

require("prototypes.jungle-recipes")
require("prototypes.city-industry")

---- 5. Remove military and not-yet-reachable techs ---------------------------
local future = set{"space-platform-thruster", "planet-discovery-gleba", "planet-discovery-fulgora", "planet-discovery-aquilo",
                   "planet-discovery-vulcanus", "stellar-discovery-solar-system-edge", "lightning-collector", "rail-support-foundations", "heating-tower"}
local packs = set{"automation-science-pack", "logistic-science-pack", "chemical-science-pack", "production-science-pack",
                  "utility-science-pack", "space-science-pack", "metallurgic-science-pack", "electromagnetic-science-pack",
                  "agricultural-science-pack", "cryogenic-science-pack"}

-- A removed military prerequisite is replaced by that tech's own prerequisites.
local function surviving(name, into, seen)
  if seen[name] then return end
  seen[name] = true
  if military[name] then
    for _, parent in pairs(tech[name].prerequisites or {}) do surviving(parent, into, seen) end
  else
    into[name] = true
  end
end
for name, prototype in pairs(tech) do
  if not military[name] then
    if prototype.unit and prototype.unit.ingredients then
      for index = #prototype.unit.ingredients, 1, -1 do
        if prototype.unit.ingredients[index][1] == "military-science-pack" then table.remove(prototype.unit.ingredients, index) end
      end
    end
    local kept, seen = {}, {}
    for _, parent in pairs(prototype.prerequisites or {}) do surviving(parent, kept, seen) end
    local list = {}
    for parent in pairs(kept) do list[#list + 1] = parent end
    table.sort(list)
    prototype.prerequisites = list
  end
end
local changed = true
while changed do
  changed = false
  for name, prototype in pairs(tech) do
    if not future[name] and not military[name] then
      local blocked = false
      for _, parent in pairs(prototype.prerequisites or {}) do blocked = blocked or future[parent] end
      for _, ingredient in pairs(prototype.unit and prototype.unit.ingredients or {}) do blocked = blocked or not packs[ingredient[1]] end
      if blocked then future[name] = true changed = true end
    end
  end
end

-- In vanilla, reaching a planet implied space science. Here it has to be spelled out.
for name, prototype in pairs(tech) do
  if not military[name] and not future[name] then
    local present = set(prototype.prerequisites or {})
    for _, ingredient in pairs(prototype.unit and prototype.unit.ingredients or {}) do
      if ingredient[1] ~= name and not present[ingredient[1]] then table.insert(prototype.prerequisites, ingredient[1]) end
    end
  end
end

-- Substitution leaves redundant links; drop prerequisites implied by another one.
local ancestor_cache = {}
local function ancestors(name)
  if ancestor_cache[name] then return ancestor_cache[name] end
  local result = {}
  ancestor_cache[name] = result
  for _, parent in pairs(tech[name] and tech[name].prerequisites or {}) do
    result[parent] = true
    for grandparent in pairs(ancestors(parent)) do result[grandparent] = true end
  end
  return result
end
local reduced = {}
for name, prototype in pairs(tech) do
  if not military[name] and not future[name] then
    local list = {}
    for _, parent in pairs(prototype.prerequisites or {}) do
      local implied = false
      for _, other in pairs(prototype.prerequisites) do implied = implied or (other ~= parent and ancestors(other)[parent]) end
      if not implied then list[#list + 1] = parent end
    end
    reduced[name] = list
  end
end
for name, list in pairs(reduced) do tech[name].prerequisites = list end

local removed_recipes = set{"pistol", "firearm-magazine", "light-armor", "shotgun-shell", "shotgun"}
for name, prototype in pairs(tech) do
  if military[name] or future[name] then
    prototype.enabled = false
    prototype.hidden = true
    prototype.visible_when_disabled = false
    -- The engine insists some lab accepts every tech, hidden or not
    local ingredients = prototype.unit and prototype.unit.ingredients
    for index = #(ingredients or {}), 1, -1 do
      if not packs[ingredients[index][1]] then table.remove(ingredients, index) end
    end
    for _, effect in pairs(prototype.effects or {}) do
      if effect.type == "unlock-recipe" then removed_recipes[effect.recipe] = true end
    end
  end
end
for name, prototype in pairs(tech) do
  if not (military[name] or future[name]) then
    for _, effect in pairs(prototype.effects or {}) do
      if effect.type == "unlock-recipe" then removed_recipes[effect.recipe] = nil end
    end
  end
end

---- 6. Hide what can no longer be obtained -----------------------------------
local item_types = {}
for item_type in pairs(defines.prototypes.item) do item_types[#item_types + 1] = item_type end
local function hide_item(name)
  for _, item_type in pairs(item_types) do
    local prototype = data.raw[item_type] and data.raw[item_type][name]
    if prototype then
      prototype.hidden = true
      local entity = prototype.place_result
      for entity_type in pairs(entity and defines.prototypes.entity or {}) do
        local placed = data.raw[entity_type] and data.raw[entity_type][entity]
        if placed then placed.hidden = true end
      end
    end
  end
end
-- Productivity research shouldn't list recipes that are gone
for _, prototype in pairs(tech) do
  for index = #(prototype.effects or {}), 1, -1 do
    local effect = prototype.effects[index]
    if effect.type == "change-recipe-productivity" and removed_recipes[effect.recipe] then table.remove(prototype.effects, index) end
  end
end
local produced = {}
for name, prototype in pairs(recipe) do
  if removed_recipes[name] then
    prototype.enabled = false
    prototype.hidden = true
  elseif not prototype.hidden then
    for _, result in pairs(prototype.results or {}) do produced[result.name] = true end
  end
end
-- Anything that can be mined on Nauvis stays visible, even if some removed recipe also makes it
local function count_mined(prototype)
  local minable = prototype and prototype.minable
  if not minable then return end
  if minable.result then produced[minable.result] = true end
  for _, result in pairs(minable.results or {}) do produced[result.name] = true end
end
local placed = data.raw.planet.nauvis.map_gen_settings.autoplace_settings.entity.settings
for entity_type in pairs(defines.prototypes.entity) do
  for name, prototype in pairs(data.raw[entity_type] or {}) do
    if placed[name] or entity_type == "tree" then count_mined(prototype) end
  end
end

for name in pairs(removed_recipes) do
  -- Recycling returns ingredients, so it says nothing about whether an item is obtainable
  local results = not name:find("%-recycling$") and recipe[name] and recipe[name].results or {}
  for _, result in pairs(results) do
    if not produced[result.name] then
      hide_item(result.name)
      if result.type == "fluid" and data.raw.fluid[result.name] then data.raw.fluid[result.name].hidden = true end
    end
  end
end
for _, name in pairs{"spoilage", "biter-egg", "promethium-asteroid-chunk"} do hide_item(name) end

-- Nothing left to shoot
data.raw.car.car.guns = nil
data.raw["spider-vehicle"].spidertron.guns = nil
for _, lab in pairs(data.raw.lab) do
  local inputs = {}
  for _, pack in ipairs(lab.inputs) do if packs[pack] then inputs[#inputs + 1] = pack end end
  lab.inputs = inputs
end

-- Vanilla cliff explosives need a grenade and Vulcanus calcite. Rail needs them early.
recipe["cliff-explosives"].ingredients = {
  {type = "item", name = "explosives", amount = 10},
  {type = "item", name = "iron-plate", amount = 5},
  {type = "item", name = "barrel", amount = 1}
}
for _, name in pairs{"discharge-defense-remote", "artillery-targeting-remote"} do hide_item(name) end
for _, name in pairs{"give-discharge-defense-remote", "give-artillery-targeting-remote"} do
  if data.raw.shortcut[name] then data.raw.shortcut[name] = nil end
end

---- 7. Recycling --------------------------------------------------------------
-- These were generated from the vanilla ingredients, before the changes above.
local recycling = require("__recycler__.recycling")
for _, name in pairs{"rail", "locomotive", "cargo-wagon", "solar-panel-equipment", "cliff-explosives", "electromagnetic-plant", "agricultural-tower", "biolab",
                     "efficiency-module-3", "productivity-module-3", "spidertron", "overgrowth-yumako-soil", "overgrowth-jellynut-soil"} do
  local unlocks = tech.recycling.effects
  local count = #unlocks
  recycling.generate_recycling_recipe(recipe[name])
  while #unlocks > count do table.remove(unlocks) end -- already unlocked by the original entry
end
recipe["nutrients-recycling"].results = {{type = "item", name = "nutrients", amount = 1, independent_probability = 0.25}}
