-- Moves the Vulcanus terrain generator into the volcanic region of Nauvis.
local vulcanus = data.raw.planet.vulcanus.map_gen_settings
local nauvis = data.raw.planet.nauvis.map_gen_settings
local INSIDE = "rw_volcanic_edge > 0"

---- 1. Recentre every Vulcanus noise expression on the region.
local replacements =
{
  x = "rw_volcanic_x",
  y = "rw_volcanic_y",
  distance = "rw_volcanic_distance",
  starting_spot_at_angle = "rw_volcanic_spot"
}
local function recentre(expression)
  if type(expression) ~= "string" then return expression end
  return (expression:gsub("([%a_][%w_:]*)(%s*=?)", function(id, tail)
    if tail:find("=", 1, true) then return end -- argument name, as in "x = ..."
    local new = replacements[id]
    return new and (new .. tail)
  end))
end
for _, kind in pairs{"noise-expression", "noise-function"} do
  for name, prototype in pairs(data.raw[kind]) do
    if name:find("^vulcanus_") or name:find("^mountain_") or name:find("^volcano_") then
      prototype.expression = recentre(prototype.expression)
      for key, value in pairs(prototype.local_expressions or {}) do
        prototype.local_expressions[key] = recentre(value)
      end
    end
  end
end
-- The Vulcanus starting patches are meant for a first landing. These have to feed a whole hub.
data.raw["noise-expression"].vulcanus_starting_area_multiplier.expression =
  "lerp(1, 0.3, clamp(0.5 + vulcanus_starting_circle, 0, 1))"

---- 2. Blend the climate and height properties.
local function blend(name, inside)
  local prototype = data.raw["noise-expression"][name]
  if not prototype then return end
  local base = table.deepcopy(prototype)
  base.name = "rw_base_" .. name
  base.intended_property = nil
  data:extend{base}
  prototype.expression = inside:gsub("BASE", base.name)
  prototype.local_expressions = nil
  prototype.local_functions = nil
end
for name, prototype in pairs(table.deepcopy(data.raw["noise-expression"])) do
  if name == "elevation" or (prototype.intended_property == "elevation" and not name:find("^rw_")) then
    -- Keep a dry strip of Nauvis along the border so water never touches lava.
    blend(name, "if(" .. INSIDE .. ", lerp(30, vulcanus_elevation, clamp(rw_volcanic_edge / 40, 0, 1)), lerp(BASE, max(BASE, 12), clamp(1 + rw_volcanic_edge / 40, 0, 1)))")
  end
end
blend("aux", "if(" .. INSIDE .. ", vulcanus_aux, BASE)")
blend("moisture", "if(" .. INSIDE .. ", vulcanus_moisture, BASE)")
blend("temperature", "if(" .. INSIDE .. ", vulcanus_temperature, BASE)")
blend("cliffiness", "if(rw_volcanic_edge > -20, 0, BASE)")

---- 3. Restrict each planet's autoplace to its own ground.
local function restrict(prototype, inside, nothing)
  local autoplace = prototype.autoplace
  if not autoplace or not autoplace.probability_expression then return end
  local expression = "(" .. tostring(autoplace.probability_expression) .. ")"
  autoplace.probability_expression = inside
    and ("if(" .. INSIDE .. ", " .. expression .. ", " .. nothing .. ")")
    or ("if(" .. INSIDE .. ", " .. nothing .. ", " .. expression .. ")")
end

for name in pairs(vulcanus.autoplace_settings.tile.settings) do
  local tile = data.raw.tile[name]
  if name == "lava" or name == "lava-hot" then
    tile.autoplace.probability_expression =
      "if(rw_volcanic_edge > 16, " .. tile.autoplace.probability_expression .. ", -1000000)"
  end
  restrict(tile, true, "-1000000")
  if not tile.collision_mask.layers.lava_tile then
    tile.collision_mask.layers.rw_volcanic_ground = true
  end
end
for name in pairs(nauvis.autoplace_settings.tile.settings) do
  restrict(data.raw.tile[name], false, "-1000000")
end

-- Coal exists on both sides, with a different distribution on each.
local coal = data.raw.resource.coal.autoplace
for _, field in pairs{"probability", "richness"} do
  coal[field .. "_expression"] = "if(" .. INSIDE .. ", vulcanus_coal_" .. field .. ", " .. coal[field .. "_expression"] .. ")"
end
for name, prefix in pairs{["tungsten-ore"] = "vulcanus_tungsten_ore", calcite = "vulcanus_calcite", ["sulfuric-acid-geyser"] = "vulcanus_sulfuric_acid_geyser"} do
  local autoplace = data.raw.resource[name].autoplace
  autoplace.probability_expression = prefix .. "_probability"
  autoplace.richness_expression = prefix .. "_richness"
end

for type_name, prototypes in pairs(data.raw) do
  local category = type_name == "optimized-decorative" and "decorative" or "entity"
  if type_name ~= "tile" then
    local volcanic = vulcanus.autoplace_settings[category].settings
    local temperate = nauvis.autoplace_settings[category].settings
    for name, prototype in pairs(prototypes) do
      local control = type(prototype.autoplace) == "table" and prototype.autoplace.control
      if name == "coal" then -- done above
      elseif volcanic[name] then restrict(prototype, true, "0")
      elseif temperate[name] or control == "trees" or control == "rocks" then restrict(prototype, false, "0")
      end
    end
  end
end

---- 4. Let Nauvis place all of it.
for category, group in pairs(vulcanus.autoplace_settings) do
  for name in pairs(group.settings) do nauvis.autoplace_settings[category].settings[name] = {} end
end
for control in pairs(vulcanus.autoplace_controls) do nauvis.autoplace_controls[control] = {} end
