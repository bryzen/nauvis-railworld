local function tech(name, icon_from, prerequisites, count, time, packs, effects)
  local source = data.raw.technology[icon_from]
  local ingredients = {}
  for _, pack in ipairs(packs) do ingredients[#ingredients + 1] = {pack .. "-science-pack", 1} end
  local list = {}
  for _, name in ipairs(effects) do list[#list + 1] = {type = "unlock-recipe", recipe = name} end
  data:extend{{
    type = "technology", name = name,
    icon = source.icon, icon_size = source.icon_size, icons = table.deepcopy(source.icons),
    prerequisites = prerequisites, effects = list,
    unit = {count = count, time = time, ingredients = ingredients}
  }}
end
tech("rw-track-crew", "personal-roboport-equipment", {"railway", "solar-energy"}, 100, 15, {"automation", "logistic"},
  {"rw-crew-harness", "rw-crew-roboport", "rw-track-drone", "solar-panel-equipment"})
tech("rw-express-travel", "braking-force-1", {"automated-rail-transportation", "logistic-science-pack"}, 100, 15, {"automation", "logistic"}, {"rw-express"})
tech("rw-volcanic-frontier", "planet-discovery-vulcanus", {"automated-rail-transportation", "fluid-wagon", "concrete", "chemical-science-pack"}, 300, 30,
  {"automation", "logistic", "chemical"}, {"rw-volcanic-refinery"})
tech("rw-tungsten-trains", "railway", {"metallurgic-science-pack", "electric-engine", "processing-unit", "fluid-wagon"}, 500, 30,
  {"automation", "logistic", "chemical", "metallurgic"}, {"rw-tungsten-locomotive", "rw-heavy-cargo-wagon", "rw-heavy-fluid-wagon"})
tech("rw-ruins-frontier", "planet-discovery-fulgora", {"elevated-rail", "chemical-science-pack"}, 300, 30,
  {"automation", "logistic", "chemical"}, {"rw-scrap-breaker"})
tech("rw-superconducting-trains", "electromagnetic-plant", {"rw-tungsten-trains", "electromagnetic-science-pack"}, 1000, 30,
  {"automation", "logistic", "chemical", "metallurgic", "electromagnetic"}, {"rw-superconducting-locomotive", "rw-empty-cell", "rw-charge-cell"})

tech("rw-jungle-frontier", "planet-discovery-gleba", {"automated-rail-transportation", "landfill", "chemical-science-pack"}, 300, 30,
  {"automation", "logistic", "chemical"}, {})
tech("rw-fiber-wagons", "carbon-fiber", {"rw-tungsten-trains", "carbon-fiber", "low-density-structure"}, 1000, 30,
  {"automation", "logistic", "chemical", "metallurgic", "agricultural"}, {"rw-fiber-cargo-wagon", "rw-fiber-fluid-wagon"})
tech("rw-frozen-frontier", "planet-discovery-aquilo", {"elevated-rail", "metallurgic-science-pack", "electromagnetic-science-pack", "agricultural-science-pack"}, 1000, 30,
  {"automation", "logistic", "chemical", "metallurgic", "electromagnetic", "agricultural"},
  {"rw-ammonia-works", "ammoniacal-solution-separation", "ice-platform", "ice-melting", "solid-fuel-from-ammonia", "ammonia-rocket-fuel"})
tech("rw-fusion-trains", "fusion-reactor", {"rw-superconducting-trains", "fusion-reactor"}, 2000, 30,
  {"automation", "logistic", "chemical", "metallurgic", "electromagnetic", "agricultural", "cryogenic"}, {"rw-fusion-locomotive"})
