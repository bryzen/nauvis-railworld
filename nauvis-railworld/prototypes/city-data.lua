-- What each region's city needs, makes and looks like. Shared by the prototypes and the scripts.
-- goods: {item, amount per minute at level 0, level at which the city starts asking for it}
-- industry: recipes that only run in the region. boosted: recipes the city's level makes more productive.
local cities =
{
  max_level = 5,
  minutes = {10, 20, 30, 45, 60}, -- fully supplied minutes to reach each level
  growth = 0.5,                   -- each level adds this share of the base amount to every need
  bonus = 0.1,                    -- productivity per level
  order = {"volcanic", "ruins", "jungle", "frozen"},
  regions = {}
}

cities.regions.volcanic =
{
  frontier = "rw-volcanic-frontier", icon = "tungsten-ore", tint = {1, 0.78, 0.68},
  goods = {
    {"water-barrel", 4, 0, returns = "barrel"}, {"plastic-bar", 20, 0}, {"electronic-circuit", 30, 0},
    {"advanced-circuit", 8, 2}, {"superconductor", 4, 3}, {"carbon-fiber", 4, 4}
  },
  machine = "rw-volcanic-processing",
  industry = {"metallurgic-science-pack", "foundry", "big-mining-drill"},
  boosted = {"metallurgic-science-pack", "tungsten-carbide", "tungsten-plate", "molten-iron-from-lava", "molten-copper-from-lava"},
  exports = {"metallurgic-science-pack", "tungsten-plate", "tungsten-carbide", "foundry", "big-mining-drill"},
  houses = {"storage-tank", "reactor", "furnace", "roboport"}
}

cities.regions.ruins =
{
  frontier = "rw-ruins-frontier", icon = "scrap", tint = {0.88, 0.76, 1},
  goods = {
    {"plastic-bar", 20, 0}, {"copper-plate", 40, 0}, {"steel-plate", 15, 0},
    {"electric-engine-unit", 4, 2}, {"tungsten-plate", 4, 3}, {"bioflux", 4, 4}
  },
  machine = "rw-ruins-industry",
  industry = {"electromagnetic-science-pack", "superconductor", "electromagnetic-plant"},
  boosted = {"electromagnetic-science-pack", "superconductor", "scrap-recycling"},
  exports = {"electromagnetic-science-pack", "superconductor", "electromagnetic-plant", "holmium-plate", "supercapacitor"},
  houses = {"ruin-dome", "accumulator", "ruin-hall", "roboport"}
}

cities.regions.jungle =
{
  frontier = "rw-jungle-frontier", icon = "yumako", tint = {0.8, 1, 0.76},
  goods = {
    {"steel-plate", 15, 0}, {"concrete", 40, 0}, {"electronic-circuit", 30, 0},
    {"advanced-circuit", 8, 2}, {"tungsten-carbide", 4, 3}, {"superconductor", 4, 4}
  },
  machine = "rw-jungle-industry",
  industry = {"agricultural-science-pack", "carbon-fiber", "bioflux"},
  boosted = {"agricultural-science-pack", "carbon-fiber", "bioflux"},
  exports = {"agricultural-science-pack", "carbon-fiber", "bioflux", "yumako", "jellynut"},
  houses = {"greenhouse", "storage-tank", "biolab", "greenhouse"}
}

cities.regions.frozen =
{
  frontier = "rw-frozen-frontier", icon = "lithium", tint = {0.78, 0.92, 1},
  goods = {
    {"steel-plate", 20, 0}, {"concrete", 40, 0}, {"copper-plate", 40, 0},
    {"plastic-bar", 20, 2}, {"carbon-fiber", 4, 3}, {"tungsten-plate", 4, 4}
  },
  machine = "rw-frozen-processing",
  industry = {"cryogenic-science-pack", "quantum-processor", "fusion-power-cell"},
  boosted = {"cryogenic-science-pack", "quantum-processor", "fusion-power-cell", "lithium", "ammoniacal-solution-separation"},
  exports = {"cryogenic-science-pack", "quantum-processor", "fusion-power-cell", "lithium", "lithium-plate"},
  houses = {"igloo", "storage-tank", "reactor", "accumulator"}
}

return cities
