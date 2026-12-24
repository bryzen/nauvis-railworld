-- City hubs and the buildings that appear around them. scripts/cities.lua runs them.
local cities = require("prototypes.city-data")

local function tint_layers(layers, tint)
  for _, layer in pairs(layers) do if not layer.draw_as_shadow then layer.tint = tint end end
  return layers
end

local HUB = "__base__/graphics/entity/cargo-hubs/hubs/planet-hub-"
local function hub_picture(tint)
  local layers = {util.sprite_load(HUB .. "shadow", {scale = 0.5, draw_as_shadow = true})}
  for _, part in ipairs{"0-A", "0-B", "0-C", "0-D", "1-A", "1-B", "1-C", "2", "3"} do
    layers[#layers + 1] = util.sprite_load(HUB .. part, {scale = 0.5})
  end
  return {layers = tint_layers(layers, tint)}
end

---- Buildings borrow machine graphics at a smaller scale
local base = "__base__/graphics/entity/"
local house_sprites =
{
  ["storage-tank"] = {file = base .. "storage-tank/storage-tank", width = 219, height = 235, shadow = {291, 153}, scale = 0.36, half = 0.95, drop = {0.5, 0.15}},
  reactor = {file = base .. "nuclear-reactor/reactor", width = 302, height = 318, shadow = {525, 323}, scale = 0.32, half = 1.35, drop = {1, 0}},
  furnace = {file = base .. "steel-furnace/steel-furnace", width = 171, height = 174, shadow = {277, 85}, scale = 0.5, half = 0.9, drop = {0.6, 0.35}},
  roboport = {file = base .. "roboport/roboport-base", width = 228, height = 277, shadow_file = base .. "roboport/roboport-shadow", shadow = {294, 201}, scale = 0.38, half = 1.2, drop = {0.6, 0.4}},
  accumulator = {file = base .. "accumulator/accumulator", width = 130, height = 189, shadow = {234, 106}, scale = 0.45, half = 0.9, drop = {0.8, 0.2}},
  igloo = {file = "__space-age__/graphics/entity/cryogenic-plant/cryogenic-plant-main", width = 380, height = 396, shadow_file = "__space-age__/graphics/entity/cryogenic-plant/cryogenic-plant-shadow", shadow = {462, 310}, scale = 0.28, half = 1.35, drop = {0.4, 0.2}},
  greenhouse = {file = "__space-age__/graphics/entity/biochamber/biochamber", width = 238, height = 268, shadow = {268, 190}, scale = 0.42, half = 1.3, drop = {0.4, 0.2}},
  biolab = {file = "__space-age__/graphics/entity/biolab/biolab-anim", width = 366, height = 404, shadow_file = "__space-age__/graphics/entity/biolab/biolab-shadow", shadow = {476, 262}, scale = 0.28, half = 1.35, drop = {0.5, 0.3}},
  -- Old Fulgoran buildings, with their shadows already in the picture
  ["ruin-dome"] = {file = "__space-age__/graphics/decorative/fulgoran-ruin/fulgoran-ruin-big", width = 448, height = 320, x = 448, y = 320, scale = 0.42, half = 1.3},
  ["ruin-hall"] = {file = "__space-age__/graphics/decorative/fulgoran-ruin/fulgoran-ruin-big", width = 448, height = 320, x = 896, y = 320, scale = 0.42, half = 1.3}
}
local function house(region, kind, tint)
  local source = house_sprites[kind]
  local name = "rw-house-" .. region .. "-" .. kind
  local s = source.scale
  local layers = {{filename = source.file .. ".png", width = source.width, height = source.height, x = source.x, y = source.y, scale = s, shift = {0, -0.1}, tint = tint}}
  if source.shadow then
    table.insert(layers, 1, {filename = (source.shadow_file or source.file .. "-shadow") .. ".png", width = source.shadow[1], height = source.shadow[2],
      scale = s, shift = source.drop, draw_as_shadow = true})
  end
  data:extend{{
    type = "simple-entity-with-owner", name = name,
    localised_name = {"entity-name.rw-house"}, localised_description = {"entity-description.rw-house"},
    icons = {{icon = data.raw.item.lab.icon, icon_size = data.raw.item.lab.icon_size or 64, tint = tint}},
    flags = {"placeable-neutral", "placeable-player", "not-blueprintable", "not-repairable"},
    hidden_in_factoriopedia = true, subgroup = "train-transport",
    max_health = 200, minable = {mining_time = 0.5},
    collision_box = {{-source.half, -source.half}, {source.half, source.half}},
    selection_box = {{-source.half - 0.1, -source.half - 0.1}, {source.half + 0.1, source.half + 0.1}},
    render_layer = "object",
    picture = {layers = layers}
  }}
end

local lamp = table.deepcopy(data.raw.lamp["small-lamp"])
lamp.name = "rw-city-lamp"
lamp.minable = {mining_time = 0.1}
lamp.energy_source = {type = "void"}
lamp.flags = {"placeable-neutral", "not-blueprintable", "not-repairable"}
lamp.fast_replaceable_group = nil
lamp.next_upgrade = nil
lamp.hidden_in_factoriopedia = true
data:extend{lamp}

---- One city hub per region, on that region's ground only
local pad = data.raw["cargo-landing-pad"]["cargo-landing-pad"]
for index, region in ipairs(cities.order) do
  local city = cities.regions[region]
  local name = "rw-city-" .. region
  local pad_item = data.raw.item["cargo-landing-pad"]
  local icons = {{icon = pad_item.icon, icon_size = pad_item.icon_size or 64, tint = city.tint}}
  local rail_group = "train-transport"
  data:extend{
    {
      type = "container", name = name, icons = icons,
      flags = {"placeable-neutral", "placeable-player", "player-creation"},
      minable = {mining_time = 1, result = name}, max_health = 1000,
      collision_box = {{-3.9, -3.9}, {3.9, 3.9}}, selection_box = {{-4, -4}, {4, 4}},
      tile_buildability_rules = {
        {area = {{-3.9, -3.9}, {3.9, 3.9}}, required_tiles = {layers = {["rw_" .. region .. "_ground"] = true}}, remove_on_collision = false}
      },
      inventory_size = 100, inventory_type = "with_filters_and_bar", quality_affects_inventory_size = false,
      picture = hub_picture(city.tint),
      open_sound = pad.open_sound, close_sound = pad.close_sound, impact_category = pad.impact_category
    },
    {type = "item", name = name, icons = icons, subgroup = rail_group, order = "z[hub]-b" .. index, place_result = name, stack_size = 1, weight = 1000000},
    {
      type = "recipe", name = name, enabled = false, energy_required = 20,
      ingredients = {
        {type = "item", name = "rw-hub", amount = 1}, {type = "item", name = "steel-plate", amount = 100}, {type = "item", name = "concrete", amount = 200},
        {type = "item", name = "electronic-circuit", amount = 100}, {type = "item", name = "advanced-circuit", amount = 20}
      },
      results = {{type = "item", name = name, amount = 1}}
    }
  }
  for _, kind in ipairs(city.houses) do house(region, kind, city.tint) end
end

data:extend{
  {type = "custom-input", name = "rw-trade", key_sequence = "CONTROL + SHIFT + T", action = "lua"},
  {type = "shortcut", name = "rw-trade", action = "lua", associated_control_input = "rw-trade", technology_to_unlock = "automated-rail-transportation",
    icon = pad.icon, icon_size = pad.icon_size or 64, small_icon = pad.icon, small_icon_size = pad.icon_size or 64}
}
