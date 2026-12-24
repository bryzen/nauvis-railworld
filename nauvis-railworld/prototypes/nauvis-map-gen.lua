-- Moves other planets' terrain generators into their regions of Nauvis.
local nauvis = data.raw.planet.nauvis.map_gen_settings
local regions =
{
  {
    name = "volcanic", planet = "vulcanus", expressions = {"^vulcanus_", "^mountain_", "^volcano_"},
    liquids = {["lava"] = 16, ["lava-hot"] = 16}, controls = {"vulcanus_coal", "sulfuric_acid_geyser", "tungsten_ore", "calcite", "vulcanus_volcanism"},
    -- A temperate rim keeps water away from lava
    elevation = "lerp(30, vulcanus_elevation, clamp(rw_volcanic_edge / 40, 0, 1))",
    aux = "vulcanus_aux", moisture = "vulcanus_moisture", temperature = "vulcanus_temperature"
  },
  {
    name = "ruins", planet = "fulgora", expressions = {"^fulgora_"},
    liquids = {["oil-ocean-shallow"] = 12, ["oil-ocean-shallow-2"] = 12},
    controls = {"scrap", "fulgora_islands"},
    elevation = "fulgora_elevation",
    aux = "aux_basic", moisture = "moisture_basic", temperature = "temperature_basic"
  },
  {
    name = "jungle", planet = "gleba", expressions = {"^gleba_"},
    liquids = {["gleba-deep-lake"] = 8}, controls = {"gleba_stone", "gleba_plants", "gleba_water"},
    -- Dry rim, so rails can enter anywhere
    elevation = "lerp(12, gleba_elevation, clamp(rw_jungle_edge / 40, 0, 1))",
    aux = "gleba_aux", moisture = "gleba_moisture", temperature = "gleba_temperature"
  },
  {
    name = "frozen", planet = "aquilo",
    expressions = {"^aquilo_", "^ammoniacal_ocean", "^brash_ice$", "^icebergs$", "^snow_", "^ice_"},
    liquids = {["ammoniacal-ocean"] = 8, ["ammoniacal-ocean-2"] = 8, ["brash-ice"] = 8},
    controls = {"lithium_brine", "fluorine_vent", "aquilo_crude_oil"},
    elevation = "lerp(12, aquilo_elevation, clamp(rw_frozen_edge / 40, 0, 1))",
    aux = "aquilo_aux", moisture = "moisture_basic", temperature = "aquilo_temperature"
  }
}
for _, region in pairs(regions) do
  region.edge = "rw_" .. region.name .. "_edge"
  region.settings = data.raw.planet[region.planet].map_gen_settings
end

-- Rail supports can't stand in deep oil and nothing here can fill it, so the sea is shallow.
regions[2].settings.autoplace_settings.tile.settings["oil-ocean-deep"] = nil
regions[2].settings.autoplace_settings.tile.settings["oil-ocean-deep-2"] = nil
-- More land than on Fulgora: hubs need room.
data.raw["noise-expression"].fulgora_natural.expression = "fulgora_basis * 2 * slider_rescale(control:fulgora_islands:size, 2) - 0.7"
data.raw["noise-expression"].fulgora_sprawl.expression = "(fulgora_cells > 0.42) - fulgora_mesa"
-- Landfill works on oil as it does on water
local landfill = data.raw.item.landfill.place_as_tile.tile_condition
if landfill then
  table.insert(landfill, "oil-ocean-shallow")
  table.insert(landfill, "oil-ocean-shallow-2")
end

-- Ice normally melts under hot machines. Heat plays no part here.
for _, name in pairs{"ice-rough", "ice-smooth", "ice-platform"} do data.raw.tile[name].collision_mask.layers.meltable = nil end
data.raw.tile["ice-platform"].collision_mask.layers.rw_frozen_ground = true

-- Planets may give a prototype that others also use their own distribution. (Coal is handled below.)
local overrides = {}
for _, region in pairs(regions) do
  for key, expression in pairs(region.settings.property_expression_names or {}) do
    local category, name, field = key:match("^(%a+):(.+):(%a+)$")
    if category then
      overrides[category .. ":" .. name] = overrides[category .. ":" .. name] or {edge = region.edge, fields = {}}
      overrides[category .. ":" .. name].fields[field] = expression
    end
  end
end

---- 1. Recentre each planet's noise expressions on its region.
local function recentre(expression, prefix)
  if type(expression) ~= "string" then return expression end
  local replacements =
  {
    x = prefix .. "_x", x_from_start = prefix .. "_x",
    y = prefix .. "_y", y_from_start = prefix .. "_y",
    distance = prefix .. "_distance",
    starting_spot_at_angle = prefix .. "_spot"
  }
  return (expression:gsub("([%a_][%w_:]*)(%s*=?)", function(id, tail)
    if tail:find("=", 1, true) then return end -- argument name, as in "x = ..."
    local new = replacements[id]
    return new and (new .. tail)
  end))
end
for _, region in pairs(regions) do
  for _, kind in pairs{"noise-expression", "noise-function"} do
    for name, prototype in pairs(data.raw[kind]) do
      local owned = false
      for _, pattern in pairs(region.expressions) do owned = owned or name:find(pattern) end
      if owned then
        prototype.expression = recentre(prototype.expression, "rw_" .. region.name)
        for key, value in pairs(prototype.local_expressions or {}) do
          prototype.local_expressions[key] = recentre(value, "rw_" .. region.name)
        end
      end
    end
  end
end
-- The Vulcanus starting patches are meant for a first landing. These have to feed a whole hub.
data.raw["noise-expression"].vulcanus_starting_area_multiplier.expression =
  "lerp(1, 0.3, clamp(0.5 + vulcanus_starting_circle, 0, 1))"

-- The brine runs out, so the central field has to last. Other fields may start closer in.
data.raw["noise-expression"].aquilo_lithium_brine_richness.expression =
  "3 * (" .. data.raw["noise-expression"].aquilo_lithium_brine_richness.expression .. ")"
data.raw["noise-expression"].aquilo_starting_mask.expression = "clamp((rw_frozen_distance - 220) / 40, -1, 1)"

-- Aquilo is nearly all sea. Raise it for larger islands, since hubs need room.
data.raw["noise-expression"].aquilo_elevation.expression = "lerp(blended, maxed, 0.4) + 7"
  .. " + max(0, 10 * multioctave_noise{x = rw_frozen_x, y = rw_frozen_y, seed0 = map_seed, seed1 = 77041, octaves = 4, persistence = 0.6, input_scale = 1/60})"

---- 2. Blend the climate and height properties.
local function blend(name, property, outside)
  local prototype = data.raw["noise-expression"][name]
  local base = table.deepcopy(prototype)
  base.name = "rw_base_" .. name
  base.intended_property = nil
  data:extend{base}
  local expression = outside:gsub("BASE", base.name)
  if property then
    for _, region in pairs(regions) do
      expression = "if(" .. region.edge .. " > 0, " .. region[property] .. ", " .. expression .. ")"
    end
  end
  prototype.expression = expression
  prototype.local_expressions = nil
  prototype.local_functions = nil
end
for name, prototype in pairs(table.deepcopy(data.raw["noise-expression"])) do
  if name == "elevation" or (prototype.intended_property == "elevation" and not name:find("^rw_")) then
    -- Dry strip of Nauvis along every border
    blend(name, "elevation", "lerp(BASE, max(BASE, 12), clamp(1 + rw_any_edge / 40, 0, 1))")
  end
end
blend("aux", "aux", "BASE")
blend("moisture", "moisture", "BASE")
blend("temperature", "temperature", "BASE")
blend("cliffiness", nil, "if(rw_any_edge > -20, 0, BASE)")

---- 3. Restrict autoplace to its own ground.
local function restrict(prototype, region, nothing)
  local autoplace = prototype.autoplace
  if not autoplace or not autoplace.probability_expression then return end
  local expression = "(" .. tostring(autoplace.probability_expression) .. ")"
  autoplace.probability_expression = region
    and ("if(" .. region.edge .. " > 0, " .. expression .. ", " .. nothing .. ")")
    or ("if(rw_any_edge > 0, " .. nothing .. ", " .. expression .. ")")
end

local owner = {} -- category -> prototype name -> region
for _, region in pairs(regions) do
  for category, group in pairs(region.settings.autoplace_settings) do
    owner[category] = owner[category] or {}
    for name in pairs(group.settings) do owner[category][name] = region end
  end
end
for name, region in pairs(owner.tile) do
  local tile = data.raw.tile[name]
  local inset = region.liquids[name]
  if inset then
    tile.autoplace.probability_expression =
      "if(" .. region.edge .. " > " .. inset .. ", " .. tile.autoplace.probability_expression .. ", -1000000)"
  else
    tile.collision_mask.layers["rw_" .. region.name .. "_ground"] = true
  end
  restrict(tile, region, "-1000000")
end
for name in pairs(nauvis.autoplace_settings.tile.settings) do
  restrict(data.raw.tile[name], nil, "-1000000")
end

-- Coal exists on both sides of the volcanic border, with a different distribution on each.
local coal = data.raw.resource.coal.autoplace
for _, field in pairs{"probability", "richness"} do
  coal[field .. "_expression"] = "if(rw_volcanic_edge > 0, vulcanus_coal_" .. field .. ", if(rw_any_edge > 0, 0, " .. coal[field .. "_expression"] .. "))"
end
for name, prefix in pairs{["tungsten-ore"] = "vulcanus_tungsten_ore", calcite = "vulcanus_calcite", ["sulfuric-acid-geyser"] = "vulcanus_sulfuric_acid_geyser"} do
  local autoplace = data.raw.resource[name].autoplace
  autoplace.probability_expression = prefix .. "_probability"
  autoplace.richness_expression = prefix .. "_richness"
end

for type_name, prototypes in pairs(data.raw) do
  local category = type_name == "optimized-decorative" and "decorative" or "entity"
  if type_name ~= "tile" then
    local temperate = nauvis.autoplace_settings[category].settings
    for name, prototype in pairs(prototypes) do
      local control = type(prototype.autoplace) == "table" and prototype.autoplace.control
      local override = overrides[category .. ":" .. name]
      if name == "coal" then -- done above
      elseif override and prototype.autoplace then
        for field, expression in pairs(override.fields) do
          local outside = temperate[name] and prototype.autoplace[field .. "_expression"] or 0
          prototype.autoplace[field .. "_expression"] =
            "if(" .. override.edge .. " > 0, " .. expression .. ", if(rw_any_edge > 0, 0, " .. outside .. "))"
        end
      elseif control == "gleba_plants" then restrict(prototype, regions[3], "0")
      elseif owner[category][name] then restrict(prototype, owner[category][name], "0")
      elseif temperate[name] or control == "trees" or control == "rocks" then restrict(prototype, nil, "0")
      end
    end
  end
end

---- 4. Let Nauvis place all of it.
for _, region in pairs(regions) do
  for category, group in pairs(region.settings.autoplace_settings) do
    for name in pairs(group.settings) do nauvis.autoplace_settings[category].settings[name] = {} end
  end
  for _, control in pairs(region.controls) do nauvis.autoplace_controls[control] = {} end
end
