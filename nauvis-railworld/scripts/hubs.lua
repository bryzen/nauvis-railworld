-- Named hubs: ownership of an area, production and train traffic statistics.
local events = require("scripts.events")
local hubs = {}

local NAME = "rw-hub"
local MACHINES = {"assembling-machine", "furnace"}
local LABEL_HEIGHT = {container = -5.2} -- city hubs are containers, and taller than a marker

local function distance_squared(a, b) return (a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 end
local function add(totals, key, amount) if amount ~= 0 then totals[key] = (totals[key] or 0) + amount end end

function hubs.radius() return settings.global["rw-hub-radius"].value end
function hubs.all() return storage.hubs end
function hubs.of(entity) return storage.hubs[entity.unit_number] end
local renamed = {}
function hubs.on_renamed(handler) renamed[#renamed + 1] = handler end

local function init()
  storage.hubs = storage.hubs or {}
  storage.machines = storage.machines or {} -- unit number -> last products_finished
  storage.docked = storage.docked or {}     -- train id -> cargo on arrival
  storage.hub_cursor = storage.hub_cursor
end
events.on("init", init)
events.on("configuration", init)

---- The hub that owns a position: nearest one within range, or nil.
function hubs.at(surface, position, force)
  local best, best_distance = nil, hubs.radius() ^ 2
  for _, hub in pairs(storage.hubs) do
    local entity = hub.entity
    if entity.valid and entity.surface == surface and entity.force == force then
      local distance = distance_squared(entity.position, position)
      if distance <= best_distance then best, best_distance = hub, distance end
    end
  end
  return best
end

---- Labels -------------------------------------------------------------------
local function refresh_label(hub)
  local entity = hub.entity
  if hub.label and hub.label.valid then
    hub.label.text = hub.name
  else
    hub.label = rendering.draw_text{text = hub.name, surface = entity.surface, target = {entity = entity, offset = {0, LABEL_HEIGHT[entity.type] or -3.6}},
      color = {0.8, 0.93, 1}, scale = 2, alignment = "center", forces = {entity.force}, scale_with_zoom = false}
  end
  if hub.tag and hub.tag.valid then
    if hub.tag.text ~= hub.name then hub.tag.text = hub.name end
  else
    hub.tag = entity.force.add_chart_tag(entity.surface, {position = entity.position, text = hub.name, icon = {type = "item", name = entity.name}})
  end
end

function hubs.rename(hub, name)
  name = name:match("^%s*(.-)%s*$")
  if name == "" or not hub.entity.valid then return end
  hub.name = name
  if hub.entity.backer_name ~= nil and hub.entity.backer_name ~= name then hub.entity.backer_name = name end
  refresh_label(hub)
  for _, handler in ipairs(renamed) do handler(hub) end
end

local STARTS = {"Iron", "Copper", "Cinder", "Ash", "Stone", "Coal", "Steam", "Rail", "Signal", "Ember", "North", "West", "Oak", "Gear", "Slate", "Amber", "River", "High", "Long", "Black"}
local ENDS = {"ton", "ville", "ford", "field", "haven", "bridge", "stead", "gate", "burg", "dale", "port", "mouth", "wick", "ridge", "junction"}
local function town_name()
  local taken = {}
  for _, hub in pairs(storage.hubs) do taken[hub.name] = true end
  local name
  for _ = 1, 20 do
    local ending = ENDS[math.random(#ENDS)]
    name = STARTS[math.random(#STARTS)] .. (ending == "junction" and " Junction" or ending)
    if not taken[name] then break end
  end
  return name
end

local function register(entity, name)
  if storage.hubs[entity.unit_number] then return end
  local hub = {entity = entity, unit = entity.unit_number, produced = {}, delivered = {}, shipped = {}, arrivals = 0, founded = game.tick}
  hub.name = name or town_name()
  storage.hubs[entity.unit_number] = hub
  hubs.rename(hub, hub.name)
  script.register_on_object_destroyed(entity)
end
hubs.register = register

events.on({defines.events.on_built_entity, defines.events.on_robot_built_entity, defines.events.script_raised_built, defines.events.script_raised_revive}, function(event)
  if event.entity.valid and event.entity.name == NAME then register(event.entity) end
end)
events.on(defines.events.on_entity_cloned, function(event)
  if event.destination.name == NAME then register(event.destination) end
end)
events.on(defines.events.on_object_destroyed, function(event)
  local hub = storage.hubs[event.useful_id]
  if event.type == defines.target_type.entity and hub then
    if hub.tag and hub.tag.valid then hub.tag.destroy() end
    storage.hubs[event.useful_id] = nil
  end
end)
events.on(defines.events.on_entity_renamed, function(event)
  local hub = event.entity.name == NAME and storage.hubs[event.entity.unit_number]
  if hub and hub.name ~= event.entity.backer_name then hubs.rename(hub, event.entity.backer_name) end
end)

---- Production ---------------------------------------------------------------
-- Drills keep no count of what they dig, so it is worked out from their speed while they run.
local function count_drill(hub, drill, seconds)
  local target = drill.status == defines.entity_status.working and drill.mining_target
  if not target then return end
  local mined = target.prototype.mineable_properties
  local speed = drill.prototype.mining_speed * (1 + drill.speed_bonus) * (1 + drill.productivity_bonus)
  if target.prototype.infinite_resource then speed = speed * target.amount / target.prototype.normal_resource_amount end
  for _, product in pairs(mined.products or {}) do
    add(hub.produced, product.type .. "/" .. product.name, seconds * speed / mined.mining_time * hubs.average_amount(product))
  end
end
events.on(defines.events.on_tower_mined_plant, function(event)
  local tower = event.tower
  local hub = hubs.at(tower.surface, tower.position, tower.force)
  if not hub then return end
  for _, stack in pairs(event.buffer.get_contents()) do add(hub.produced, "item/" .. stack.name, stack.count) end
end)

local function average_amount(product)
  local amount = product.amount or ((product.amount_min or 0) + (product.amount_max or 0)) / 2
  return amount * (product.independent_probability or product.probability or 1)
end

hubs.average_amount = average_amount

function hubs.count_production(hub)
  local entity = hub.entity
  local seconds = (game.tick - (hub.scanned or game.tick)) / 60
  hub.scanned = game.tick
  for _, drill in pairs(entity.surface.find_entities_filtered{position = entity.position, radius = hubs.radius(), type = "mining-drill", force = entity.force}) do
    if hubs.at(entity.surface, drill.position, entity.force) == hub then count_drill(hub, drill, seconds) end
  end
  local machines = entity.surface.find_entities_filtered{position = entity.position, radius = hubs.radius(), type = MACHINES, force = entity.force}
  for _, machine in pairs(machines) do
    local owner = hubs.at(entity.surface, machine.position, entity.force)
    if owner == hub then
      local finished = machine.products_finished
      local before = storage.machines[machine.unit_number]
      if not before then script.register_on_object_destroyed(machine) end
      storage.machines[machine.unit_number] = finished
      local crafts = finished - (before or finished)
      if crafts > 0 then
        local recipe = machine.get_recipe()
        if not recipe and machine.type == "furnace" and machine.previous_recipe then
          recipe = prototypes.recipe[machine.previous_recipe.name.name or machine.previous_recipe.name]
        end
        for _, product in pairs(recipe and recipe.products or {}) do
          if product.name then add(hub.produced, product.type .. "/" .. product.name, crafts * average_amount(product)) end
        end
      end
    end
  end
end
events.on(defines.events.on_object_destroyed, function(event)
  if event.type == defines.target_type.entity then storage.machines[event.useful_id] = nil end
end)

-- One hub every half second keeps the cost flat however many hubs there are.
events.every(30, function()
  local cursor = storage.hub_cursor
  if cursor and not storage.hubs[cursor] then cursor = nil end
  local unit, hub = next(storage.hubs, cursor)
  storage.hub_cursor = unit
  if hub and hub.entity.valid then
    refresh_label(hub)
    hubs.count_production(hub)
  end
end)

---- Train traffic ------------------------------------------------------------
local function cargo_of(train)
  local cargo = {}
  for _, stack in pairs(train.get_contents()) do add(cargo, "item/" .. stack.name, stack.count) end
  for name, amount in pairs(train.get_fluid_contents()) do add(cargo, "fluid/" .. name, amount) end
  return cargo
end

events.on(defines.events.on_train_changed_state, function(event)
  local train = event.train
  local waiting = defines.train_state.wait_station
  if train.state == waiting and event.old_state ~= waiting then
    local stop = train.station
    local hub = stop and hubs.at(stop.surface, stop.position, stop.force)
    if hub then
      hub.arrivals = hub.arrivals + 1
      storage.docked[train.id] = {hub = hub.unit, cargo = cargo_of(train)}
    end
  elseif event.old_state == waiting and train.state ~= waiting then
    local docked = storage.docked[train.id]
    storage.docked[train.id] = nil
    local hub = docked and storage.hubs[docked.hub]
    if hub then
      local now = cargo_of(train)
      for key, amount in pairs(docked.cargo) do
        if amount > (now[key] or 0) then add(hub.delivered, key, amount - (now[key] or 0)) end
      end
      for key, amount in pairs(now) do
        if amount > (docked.cargo[key] or 0) then add(hub.shipped, key, amount - (docked.cargo[key] or 0)) end
      end
    end
  end
end)
-- Coupling or removing wagons creates a new train with a new id.
events.on(defines.events.on_train_created, function(event)
  for _, id in pairs{event.old_train_id_1, event.old_train_id_2} do storage.docked[id] = nil end
end)

return hubs
