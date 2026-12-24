local function clone(kind, source, name)
  local prototype = table.deepcopy(data.raw[kind][source])
  prototype.name = name
  if prototype.minable then prototype.minable.result = name end
  prototype.factoriopedia_simulation = nil
  prototype.next_upgrade = nil
  return prototype
end
local function tinted_icon(source, tint)
  return {{icon = source.icon, icon_size = source.icon_size or 64, tint = tint}}
end
local function item(kind, source, name, tint, overrides)
  local prototype = clone(kind, source, name)
  prototype.icons = tinted_icon(prototype, tint)
  prototype.icon = nil
  if prototype.place_result then prototype.place_result = name end
  for key, value in pairs(overrides or {}) do prototype[key] = value end
  return prototype
end
local function entity(kind, source, name, tint, overrides)
  local prototype = clone(kind, source, name)
  prototype.icons = tinted_icon(prototype, tint)
  prototype.icon = nil
  for key, value in pairs(overrides or {}) do prototype[key] = value end
  return prototype
end
-- Tint every sprite layer that is neither shadow nor light.
local function tint_sprites(node, tint)
  if type(node) ~= "table" then return end
  if (node.filename or node.filenames or node.stripes) and not node.draw_as_shadow and not node.draw_as_glow and not node.draw_as_light then
    node.tint = tint
  end
  for _, child in pairs(node) do tint_sprites(child, tint) end
end

data:extend{{type = "recipe-category", name = "rw-volcanic-processing"}}

---- Volcanic refinery: first-stage volcanic recipes, volcanic ground only
local refinery_tint = {1, 0.62, 0.5}
local refinery = entity("assembling-machine", "foundry", "rw-volcanic-refinery", refinery_tint,
{
  crafting_categories = {"rw-volcanic-processing"},
  crafting_speed = 2,
  energy_usage = "1500kW",
  effect_receiver = {base_effect = {productivity = 0}},
  tile_buildability_rules =
  {
    {area = {{-2.4, -2.4}, {2.4, 2.4}}, required_tiles = {layers = {rw_volcanic_ground = true}}, remove_on_collision = false}
  }
})
tint_sprites(refinery.graphics_set, refinery_tint)
data:extend{refinery, item("item", "foundry", "rw-volcanic-refinery", refinery_tint, {order = "d[foundry]-0", default_import_location = "nauvis"})}

---- Scrap breaker: scrap recycling, ruins ground only
data:extend{{type = "recipe-category", name = "rw-ruins-processing"}}
local breaker_tint = {0.85, 0.7, 1}
local breaker = entity("furnace", "recycler", "rw-scrap-breaker", breaker_tint,
{
  crafting_categories = {"rw-ruins-processing"},
  crafting_speed = 1,
  energy_usage = "300kW",
  tile_buildability_rules =
  {
    {area = {{-0.9, -1.9}, {0.9, 1.9}}, required_tiles = {layers = {rw_ruins_ground = true}}, remove_on_collision = false}
  }
})
tint_sprites(breaker.graphics_set, breaker_tint)
tint_sprites(breaker.graphics_set_flipped, breaker_tint)
data:extend{breaker, item("item", "recycler", "rw-scrap-breaker", breaker_tint, {default_import_location = "nauvis"})}

-- The breaker only sorts scrap, so the ruins' finished goods get a building of their own
data:extend{{type = "recipe-category", name = "rw-ruins-industry"}}
local ruins_workshop = entity("assembling-machine", "electromagnetic-plant", "rw-ruins-workshop", breaker_tint,
{
  crafting_categories = {"rw-ruins-industry"},
  crafting_speed = 2,
  energy_usage = "1000kW",
  effect_receiver = {base_effect = {productivity = 0}},
  tile_buildability_rules =
  {
    {area = {{-1.9, -1.9}, {1.9, 1.9}}, required_tiles = {layers = {rw_ruins_ground = true}}, remove_on_collision = false}
  }
})
tint_sprites(ruins_workshop.graphics_set, breaker_tint)
data:extend{ruins_workshop, item("item", "electromagnetic-plant", "rw-ruins-workshop", breaker_tint, {default_import_location = "nauvis"})}

---- Jungle workshop: runs on electricity, so it needs no nutrients
data:extend{{type = "recipe-category", name = "rw-jungle-industry"}}
local jungle_tint = {0.75, 1, 0.65}
local jungle_workshop = entity("assembling-machine", "biochamber", "rw-jungle-workshop", jungle_tint,
{
  crafting_categories = {"rw-jungle-industry"},
  crafting_speed = 2,
  energy_usage = "500kW",
  energy_source = {type = "electric", usage_priority = "secondary-input"},
  effect_receiver = {base_effect = {productivity = 0}},
  tile_buildability_rules =
  {
    {area = {{-1.4, -1.4}, {1.4, 1.4}}, required_tiles = {layers = {rw_jungle_ground = true}}, remove_on_collision = false}
  }
})
tint_sprites(jungle_workshop.graphics_set, jungle_tint)
data:extend{jungle_workshop, item("item", "biochamber", "rw-jungle-workshop", jungle_tint, {default_import_location = "nauvis"})}

---- Ammonia works: ammonia and lithium, frozen ground only
data:extend{{type = "recipe-category", name = "rw-frozen-processing"}}
local works_tint = {0.7, 0.9, 1}
local works = entity("assembling-machine", "cryogenic-plant", "rw-ammonia-works", works_tint,
{
  crafting_categories = {"rw-frozen-processing"},
  crafting_speed = 2,
  energy_usage = "1000kW",
  tile_buildability_rules =
  {
    {area = {{-2.4, -2.4}, {2.4, 2.4}}, required_tiles = {layers = {rw_frozen_ground = true}}, remove_on_collision = false}
  }
})
tint_sprites(works.graphics_set, works_tint)
data:extend{works, item("item", "cryogenic-plant", "rw-ammonia-works", works_tint, {default_import_location = "nauvis"})}

---- Hub marker
local hub_tint = {0.55, 0.8, 1}
local hub = entity("radar", "radar", "rw-hub", hub_tint,
{
  energy_source = {type = "void"},
  max_distance_of_nearby_sector_revealed = 4,
  max_distance_of_sector_revealed = 4,
  fast_replaceable_group = "rw-hub"
})
tint_sprites(hub.pictures, hub_tint)
data:extend{hub, item("item", "radar", "rw-hub", hub_tint, {subgroup = "train-transport", order = "z[hub]"})}

---- Trains
local tungsten_tint = {0.72, 0.62, 0.95}
data:extend{
  entity("locomotive", "locomotive", "rw-tungsten-locomotive", tungsten_tint,
    {max_speed = 1.7, max_power = "1500kW", weight = 2500, braking_force = 25, color = {0.45, 0.3, 0.8, 1}}),
  item("item-with-entity-data", "locomotive", "rw-tungsten-locomotive", tungsten_tint, {order = "c[rolling-stock]-a[locomotive]-b"}),
  entity("cargo-wagon", "cargo-wagon", "rw-heavy-cargo-wagon", tungsten_tint,
    {inventory_size = 80, weight = 1500, braking_force = 6, max_speed = 2.5, color = {0.45, 0.3, 0.8, 1}}),
  item("item-with-entity-data", "cargo-wagon", "rw-heavy-cargo-wagon", tungsten_tint, {order = "c[rolling-stock]-b[cargo-wagon]-b"}),
  entity("fluid-wagon", "fluid-wagon", "rw-heavy-fluid-wagon", tungsten_tint,
    {capacity = 100000, weight = 1500, braking_force = 6, max_speed = 2.5, color = {0.45, 0.3, 0.8, 1}}),
  item("item-with-entity-data", "fluid-wagon", "rw-heavy-fluid-wagon", tungsten_tint, {order = "c[rolling-stock]-c[fluid-wagon]-b"}),
}
local charge_tint = {1, 0.55, 0.85}
data:extend{
  {type = "fuel-category", name = "rw-charge"},
  {type = "item", name = "rw-empty-cell", icons = {{icon = data.raw.item.supercapacitor.icon, tint = {0.5, 0.5, 0.55}}},
    subgroup = "train-transport", order = "y[cell]-a", stack_size = 50},
  {type = "item", name = "rw-charge-cell", icons = {{icon = data.raw.item.supercapacitor.icon, tint = charge_tint}},
    subgroup = "train-transport", order = "y[cell]-b", stack_size = 50, fuel_categories = {"rw-charge"}, fuel_value = "50MJ",
    fuel_acceleration_multiplier = 1.5, fuel_top_speed_multiplier = 1.1, burnt_result = "rw-empty-cell"},
}
local charged = entity("locomotive", "locomotive", "rw-superconducting-locomotive", charge_tint,
  {max_speed = 2.2, max_power = "3MW", weight = 2500, braking_force = 45, color = {0.9, 0.25, 0.65, 1}})
charged.energy_source.fuel_categories = {"chemical", "rw-charge"}
charged.energy_source.burnt_inventory_size = 2
data:extend{charged, item("item-with-entity-data", "locomotive", "rw-superconducting-locomotive", charge_tint, {order = "c[rolling-stock]-a[locomotive]-bb"})}

-- Runs on the cells that feed fusion reactors, so one load lasts for ages
local fusion_tint = {1, 0.8, 0.45}
local fusion = entity("locomotive", "locomotive", "rw-fusion-locomotive", fusion_tint,
  {max_speed = 2.8, max_power = "8MW", weight = 3000, braking_force = 90, color = {1, 0.7, 0.2, 1}})
fusion.energy_source.fuel_categories = {"fusion"}
fusion.energy_source.fuel_inventory_size = 1
fusion.energy_source.smoke = nil
data:extend{fusion, item("item-with-entity-data", "locomotive", "rw-fusion-locomotive", fusion_tint, {order = "c[rolling-stock]-a[locomotive]-bc"})}

-- Carbon fiber wagons: jungle product, half the weight of the tungsten ones and half as much again inside
local fiber_tint = {0.55, 0.85, 0.5}
data:extend{
  entity("cargo-wagon", "cargo-wagon", "rw-fiber-cargo-wagon", fiber_tint,
    {inventory_size = 120, weight = 750, braking_force = 9, max_speed = 3, color = {0.25, 0.6, 0.2, 1}}),
  item("item-with-entity-data", "cargo-wagon", "rw-fiber-cargo-wagon", fiber_tint, {order = "c[rolling-stock]-b[cargo-wagon]-c"}),
  entity("fluid-wagon", "fluid-wagon", "rw-fiber-fluid-wagon", fiber_tint,
    {capacity = 150000, weight = 750, braking_force = 9, max_speed = 3, color = {0.25, 0.6, 0.2, 1}}),
  item("item-with-entity-data", "fluid-wagon", "rw-fiber-fluid-wagon", fiber_tint, {order = "c[rolling-stock]-c[fluid-wagon]-c"}),
}

local express_tint = {0.5, 0.9, 1}
data:extend{
  entity("locomotive", "locomotive", "rw-express", express_tint,
    {max_speed = 1.7, max_power = "1200kW", weight = 1200, braking_force = 25, energy_source = {type = "void"}, color = {0.1, 0.6, 0.9, 1}}),
  item("item-with-entity-data", "locomotive", "rw-express", express_tint, {order = "c[rolling-stock]-a[locomotive]-c"}),
}

---- Track crew: early drones that need no power, meant for laying rail
local crew_tint = {1, 0.85, 0.4}
local drone = entity("construction-robot", "construction-robot", "rw-track-drone", crew_tint,
  {energy_per_move = "0J", energy_per_tick = "0J", speed = 0.05, max_payload_size = 1})
local harness = item("armor", "modular-armor", "rw-crew-harness", crew_tint, {equipment_grid = "rw-crew-grid", resistances = {}, order = "a[crew-harness]"})
local crew_port = clone("roboport-equipment", "personal-roboport-equipment", "rw-crew-roboport")
crew_port.take_result = "rw-crew-roboport"
crew_port.robot_limit = 15
crew_port.construction_radius = 20
crew_port.energy_source = {type = "electric", buffer_capacity = "1MJ", input_flow_limit = "200kW", usage_priority = "secondary-input"}
crew_port.charging_energy = "50kW"
local crew_port_item = item("item", "personal-roboport-equipment", "rw-crew-roboport", crew_tint, {order = "e[robotics]-a[crew-roboport]"})
crew_port_item.place_as_equipment_result = "rw-crew-roboport"
data:extend{
  {type = "equipment-grid", name = "rw-crew-grid", width = 4, height = 4, equipment_categories = {"armor"}},
  drone, item("item", "construction-robot", "rw-track-drone", crew_tint, {order = "a[robot]-a[track-drone]"}),
  harness, crew_port, crew_port_item
}
-- Worn armour picks its character sprites from this list.
for _, animation in pairs(data.raw.character.character.animations) do
  for _, armor in pairs(animation.armors or {}) do
    if armor == "modular-armor" then table.insert(animation.armors, "rw-crew-harness") break end
  end
end
for _, corpse in pairs(data.raw["character-corpse"]) do
  local map = corpse.armor_picture_mapping
  if map and map["modular-armor"] then map["rw-crew-harness"] = map["modular-armor"] end
end

---- Express controls
local locomotive_icon = data.raw["item-with-entity-data"].locomotive.icon
local hub_icon = data.raw.item.radar.icon
data:extend{
  {type = "custom-input", name = "rw-call-express", key_sequence = "CONTROL + SHIFT + E", action = "lua"},
  {type = "custom-input", name = "rw-hub-directory", key_sequence = "CONTROL + SHIFT + H", action = "lua"},
  {type = "shortcut", name = "rw-call-express", action = "lua", associated_control_input = "rw-call-express", technology_to_unlock = "rw-express-travel", icon = locomotive_icon, icon_size = 64, small_icon = locomotive_icon, small_icon_size = 64},
  {type = "shortcut", name = "rw-hub-directory", action = "lua", associated_control_input = "rw-hub-directory", technology_to_unlock = "automated-rail-transportation", icon = hub_icon, icon_size = 64, small_icon = hub_icon, small_icon_size = 64},
}
