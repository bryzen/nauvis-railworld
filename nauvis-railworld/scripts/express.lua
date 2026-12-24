-- Personal express railcars: call one, ride it to any hub.
local events = require("scripts.events")
local hubs = require("scripts.hubs")
local express = {}

local NAME = "rw-express"
local RAILS = {"straight-rail", "half-diagonal-rail", "curved-rail-a", "curved-rail-b"}
local PICKUP_RADIUS = 100
local IDLE_TICKS = 60 * 60

local function init() storage.express = storage.express or {} end
events.on("init", init)
events.on("configuration", init)

local function distance_squared(a, b) return (a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 end

function express.register(entity)
  storage.express[entity.unit_number] = {entity = entity, idle_since = game.tick}
end
events.on({defines.events.on_built_entity, defines.events.on_robot_built_entity, defines.events.script_raised_built, defines.events.script_raised_revive}, function(event)
  if event.entity.valid and event.entity.name == NAME then express.register(event.entity) end
end)

-- Railcars coupled to freight are left alone.
local function is_railcar_train(train)
  for _, carriage in pairs(train.carriages) do if carriage.name ~= NAME then return false end end
  return true
end
express.is_railcar_train = is_railcar_train

---- Where to stop near a position: "Express" stations first, then any station, then bare track.
function express.find_destination(surface, force, position, radius, allow_track)
  local best, best_score
  for _, stop in pairs(surface.find_entities_filtered{type = "train-stop", force = force, position = position, radius = radius}) do
    if stop.connected_rail then
      local score = distance_squared(stop.position, position)
      if not stop.backer_name:find("^Express") then score = score + 1e9 end
      if not best or score < best_score then best, best_score = stop, score end
    end
  end
  if best then return {rail = best.connected_rail, direction = best.connected_rail_direction, stop = best} end
  if not allow_track then return end
  local rails = surface.find_entities_filtered{type = RAILS, force = force, position = position, radius = radius}
  local rail = rails[1] and surface.get_closest(position, rails)
  return rail and {rail = rail}
end

local function try_send(train, destination)
  local record = {rail = destination.rail, rail_direction = destination.direction, temporary = true,
                  wait_conditions = {{type = "time", ticks = 60}}}
  train.schedule = {current = 1, records = {record}}
  train.manual_mode = false
  train.recalculate_path()
  local state = train.state
  if train.has_path or state == defines.train_state.wait_station then return true end
  train.manual_mode = true
  train.schedule = nil
  return false
end

local function occupied(train)
  if #train.passengers > 0 then return true end
  for _, carriage in pairs(train.carriages) do if carriage.get_driver() then return true end end
  return false
end

-- Automatic trains only drive forwards. A lone railcar may turn on the spot, so
-- it can go both ways along a single track.
function express.send(entity, destination)
  if try_send(entity.train, destination) then return true end
  if #entity.train.carriages > 1 or entity.train.speed ~= 0 then return false end
  if not entity.rotate() then return false end
  if try_send(entity.train, destination) then return true end
  entity.rotate()
  return false
end

---- Returns true, or a localised reason.
function express.call(surface, force, position)
  local destination = express.find_destination(surface, force, position, PICKUP_RADIUS, true)
  if not destination then return {"rw.no-track", PICKUP_RADIUS} end
  local candidates = {}
  for _, car in pairs(storage.express) do
    local entity = car.entity
    if entity.valid and entity.surface == surface and entity.force == force and not car.busy
      and is_railcar_train(entity.train) and not occupied(entity.train) then
      candidates[#candidates + 1] = {car = car, distance = distance_squared(entity.position, position)}
    end
  end
  if #candidates == 0 then return {"rw.no-railcar"} end
  table.sort(candidates, function(a, b) return a.distance < b.distance end)
  for _, candidate in ipairs(candidates) do
    if express.send(candidate.car.entity, destination) then
      candidate.car.busy = "pickup"
      candidate.car.idle_since = game.tick
      return true
    end
  end
  return {"rw.no-path"}
end

---- Ride to a hub. Returns true, or a localised reason.
function express.travel(vehicle, hub)
  local train = vehicle.train
  if not is_railcar_train(train) then return {"rw.coupled"} end
  local entity = hub.entity
  local destination = express.find_destination(entity.surface, entity.force, entity.position, hubs.radius(), false)
  if not destination then return {"rw.no-station", hub.name} end
  if not express.send(vehicle, destination) then return {"rw.no-path"} end
  for _, carriage in pairs(vehicle.train.carriages) do
    local car = storage.express[carriage.unit_number]
    if car then car.busy = "travel" end
  end
  return true
end

events.on(defines.events.on_train_changed_state, function(event)
  local train = event.train
  if event.old_state ~= defines.train_state.wait_station and train.state ~= defines.train_state.wait_station then return end
  if train.state ~= defines.train_state.wait_station then return end
  for _, carriage in pairs(train.carriages) do
    local car = storage.express[carriage.unit_number]
    if car and car.busy then
      car.busy = nil
      car.idle_since = game.tick
      car.park = true -- handing control back is done outside this event
    end
  end
end)

local function send_to_depot(car)
  local entity = car.entity
  local best, best_distance
  for _, stop in pairs(game.train_manager.get_train_stops{surface = entity.surface, force = entity.force, station_name = "Express Depot"}) do
    if stop.connected_rail and not stop.get_stopped_train() then
      local distance = distance_squared(stop.position, entity.position)
      if not best or distance < best_distance then best, best_distance = stop, distance end
    end
  end
  if best and best_distance > 15 ^ 2 and express.send(entity, {rail = best.connected_rail, direction = best.connected_rail_direction}) then
    car.busy = "depot"
  end
end

events.every(29, function(event)
  for unit, car in pairs(storage.express) do
    if not car.entity.valid then
      storage.express[unit] = nil
    else
      local train = car.entity.train
      if car.park then
        car.park = nil
        if not car.busy and is_railcar_train(train) then
          train.manual_mode = true
          train.schedule = nil
        end
      elseif car.busy and train.manual_mode then
        car.busy = nil -- the passenger took over
      end
      if occupied(train) then
        car.idle_since = event.tick
      elseif not car.busy and event.tick - car.idle_since > IDLE_TICKS then
        car.idle_since = event.tick
        local stop = car.entity.surface.find_entities_filtered{type = "train-stop", name = "train-stop", position = car.entity.position, radius = 8, limit = 1}[1]
        if is_railcar_train(train) and not (stop and stop.backer_name == "Express Depot") then send_to_depot(car) end
      end
    end
  end
end)

return express
