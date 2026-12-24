-- The orbital ring: four quarters, each built from one region's products plus frames from home.
-- Ring docks on a space platform turn parts into finished sections; scripts/ring.lua counts them.
local foundation = data.raw.item["space-platform-foundation"]
local function part_icons(icon)
  local source = data.raw.item[icon]
  return {
    {icon = foundation.icon, icon_size = foundation.icon_size or 64, tint = {0.8, 0.85, 1}},
    {icon = source.icon, icon_size = source.icon_size or 64, scale = 0.3, shift = {5, 5}}
  }
end

data:extend{{type = "recipe-category", name = "rw-ring"}}

---- Parts. Ten fill a rocket, and one section takes ten.
local function part(name, order, icon, time, ingredients)
  local list = {}
  for _, entry in ipairs(ingredients) do list[#list + 1] = {type = "item", name = entry[1], amount = entry[2]} end
  data:extend{
    {type = "item", name = name, icons = part_icons(icon), subgroup = foundation.subgroup, order = "z[ring]-b" .. order,
      stack_size = 10, weight = 100000},
    {type = "recipe", name = name, enabled = false, energy_required = time, allow_productivity = false,
      ingredients = list, results = {{type = "item", name = name, amount = 1}}}
  }
end
part("rw-ring-frame", "a", "low-density-structure", 20, {{"low-density-structure", 10}, {"steel-plate", 20}, {"processing-unit", 5}})
part("rw-ring-girder", "b", "tungsten-plate", 20, {{"tungsten-plate", 20}, {"tungsten-carbide", 10}})
part("rw-ring-coil", "c", "superconductor", 20, {{"superconductor", 10}, {"supercapacitor", 5}, {"holmium-plate", 10}})
part("rw-ring-tether", "d", "carbon-fiber", 20, {{"carbon-fiber", 30}, {"plastic-bar", 20}, {"bioflux", 5}})
part("rw-ring-drive", "e", "quantum-processor", 20, {{"quantum-processor", 5}, {"fusion-power-cell", 1}, {"lithium-plate", 20}})

---- Sections. They produce no item: the finished craft itself is the progress.
for quarter, component in pairs{volcanic = "rw-ring-girder", ruins = "rw-ring-coil", jungle = "rw-ring-tether", frozen = "rw-ring-drive"} do
  data:extend{{
    type = "recipe", name = "rw-ring-section-" .. quarter, enabled = false, energy_required = 30, categories = {"rw-ring"},
    icons = table.deepcopy(data.raw.item[component].icons), subgroup = foundation.subgroup, order = "z[ring]-c" .. data.raw.item[component].order,
    ingredients = {{type = "item", name = "rw-ring-frame", amount = 6}, {type = "item", name = component, amount = 4}},
    results = {}, allow_productivity = false, auto_recycle = false, hide_from_player_crafting = true
  }}
end

---- Ring dock
local tint = {1, 0.85, 0.55}
local function tint_sprites(node)
  if type(node) ~= "table" then return end
  if (node.filename or node.filenames or node.stripes) and not node.draw_as_shadow and not node.draw_as_glow and not node.draw_as_light then node.tint = tint end
  for _, child in pairs(node) do tint_sprites(child) end
end
local dock = table.deepcopy(data.raw["assembling-machine"]["electromagnetic-plant"])
dock.name = "rw-ring-dock"
dock.minable.result = "rw-ring-dock"
dock.icons = {{icon = dock.icon, icon_size = dock.icon_size or 64, tint = tint}}
dock.icon = nil
dock.crafting_categories = {"rw-ring"}
dock.crafting_speed = 1
dock.energy_usage = "2MW"
dock.effect_receiver = nil
dock.allowed_effects = {"speed", "consumption"}
dock.surface_conditions = {{property = "gravity", min = 0, max = 0}}
dock.factoriopedia_simulation = nil
dock.next_upgrade = nil
dock.fast_replaceable_group = nil
tint_sprites(dock.graphics_set)
data:extend{
  dock,
  {type = "item", name = "rw-ring-dock", icons = table.deepcopy(dock.icons), subgroup = foundation.subgroup, order = "z[ring]-a",
    place_result = "rw-ring-dock", stack_size = 10, weight = 200000},
  {type = "recipe", name = "rw-ring-dock", enabled = false, energy_required = 20,
    ingredients = {{type = "item", name = "low-density-structure", amount = 50}, {type = "item", name = "tungsten-plate", amount = 50},
      {type = "item", name = "electric-engine-unit", amount = 50}, {type = "item", name = "processing-unit", amount = 50}},
    results = {{type = "item", name = "rw-ring-dock", amount = 1}}},
  {type = "custom-input", name = "rw-ring", key_sequence = "CONTROL + SHIFT + O", action = "lua"},
  {type = "shortcut", name = "rw-ring", action = "lua", associated_control_input = "rw-ring", technology_to_unlock = "rw-orbital-ring",
    icon = foundation.icon, icon_size = foundation.icon_size or 64, small_icon = foundation.icon, small_icon_size = foundation.icon_size or 64}
}
