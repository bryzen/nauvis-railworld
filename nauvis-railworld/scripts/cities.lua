-- Region cities: a hub that uses up goods, grows while it is supplied, and boosts its region's industry.
-- Shortages pause growth and the boost. Nothing is ever lost, even if the hub is moved.
local data = require("prototypes.city-data")
local events = require("scripts.events")
local hubs = require("scripts.hubs")
local cities = {}

local PREFIX = "rw-city-"
local CYCLE = 60 -- seconds between meals
local STOCK_MINUTES = 15 -- room in the hub for this much of each good
local BLOCK = 4 -- buildings stand on a grid of blocks this wide

local by_entity = {}
for _, region in ipairs(data.order) do by_entity[PREFIX .. region] = region end

local function init()
  storage.cities = storage.cities or {}         -- force index -> region -> city
  storage.city_bonus = storage.city_bonus or {} -- force index -> recipe -> bonus currently added by its city
end

---- City record; kept when the hub is gone. -------------------------------------
function cities.get(force, region)
  local list = storage.cities[force.index]
  return list and list[region]
end
local function founded(city) return city and city.entity and city.entity.valid end
cities.founded = founded

function cities.of_entity(entity)
  local region = by_entity[entity.name]
  local city = region and cities.get(entity.force, region)
  return city and city.entity == entity and city or nil
end

---- Needs: item -> amount per minute at the city's current level
function cities.needs(city)
  local list = {}
  local scale = (1 + data.growth * city.level) * settings.global["rw-city-demand"].value / 100
  for _, good in ipairs(data.regions[city.region].goods) do
    if city.level >= good[3] then
      list[#list + 1] = {name = good[1], amount = math.max(1, math.ceil(good[2] * scale)), returns = good.returns}
    end
  end
  return list
end
function cities.minutes_to_grow(city) return data.minutes[city.level + 1] end
function cities.bonus(city) return founded(city) and city.supplied and city.level * data.bonus or 0 end

---- Slots are reserved per good, so one long train can't crowd out the rest.
local function reserve_slots(city)
  local inventory = city.entity.get_inventory(defines.inventory.chest)
  local contents = inventory.get_contents()
  inventory.clear()
  for index = 1, #inventory do inventory.set_filter(index, nil) end
  local wanted, total = {}, 0
  local function want(name, amount)
    local slots = math.max(2, math.ceil(amount * STOCK_MINUTES / prototypes.item[name].stack_size))
    wanted[#wanted + 1] = {name = name, slots = slots}
    total = total + slots
  end
  for _, need in ipairs(cities.needs(city)) do
    want(need.name, need.amount)
    if need.returns then want(need.returns, need.amount) end
  end
  local shrink = math.min(1, (#inventory - #wanted) / total)
  local index = 1
  for _, entry in ipairs(wanted) do
    for _ = 1, math.max(1, math.floor(entry.slots * shrink)) do
      inventory.set_filter(index, entry.name)
      index = index + 1
    end
  end
  -- Slots left over hold nothing, or trains would fill them with whatever comes first
  inventory.set_bar(math.min(index, #inventory + 1))
  for _, stack in pairs(contents) do
    local left = stack.count - inventory.insert(stack)
    if left > 0 then
      city.entity.surface.spill_item_stack{position = city.entity.position, stack = {name = stack.name, quality = stack.quality, count = left}, force = city.entity.force, allow_belts = false}
    end
  end
end

---- Productivity boost. Only the difference is applied, so research and other mods keep theirs.
local function apply_bonuses(force)
  local applied = storage.city_bonus[force.index] or {}
  storage.city_bonus[force.index] = applied
  for _, region in ipairs(data.order) do
    local city = cities.get(force, region)
    local bonus = city and cities.bonus(city) or 0
    for _, name in ipairs(data.regions[region].boosted) do
      local recipe = force.recipes[name]
      if recipe and bonus ~= (applied[name] or 0) then
        recipe.productivity_bonus = recipe.productivity_bonus + bonus - (applied[name] or 0)
        applied[name] = bonus
      end
    end
  end
end
events.on(defines.events.on_technology_effects_reset, function(event)
  storage.city_bonus[event.force.index] = nil
  apply_bonuses(event.force)
end)

---- What the city looks like ----------------------------------------------------
local PAVING = {"stone-path", "concrete", "concrete", "refined-concrete", "refined-concrete"}
local RAILS = {"straight-rail", "half-diagonal-rail", "curved-rail-a", "curved-rail-b", "train-stop", "rail-signal", "rail-chain-signal"}

local function pave(city, tiles, x, y, name)
  local tile = city.entity.surface.get_tile(x, y)
  if tile.valid and tile.collides_with("rw_" .. city.region .. "_ground") then tiles[#tiles + 1] = {name = name, position = {x, y}} end
end

-- Each level paves a ring around the hub and adds one square ring of blocks. The middle of every
-- side stays open, so trains can reach the hub.
local function build_level(city, level)
  local entity = city.entity
  local surface, center = entity.surface, entity.position
  local tiles = {}
  local inner, outer = level == 1 and 0 or 5 + level, 6 + level
  for dx = -outer, outer - 1 do
    for dy = -outer, outer - 1 do
      local distance = math.max(math.abs(dx + 0.5), math.abs(dy + 0.5))
      if distance > inner then pave(city, tiles, math.floor(center.x + dx), math.floor(center.y + dy), PAVING[level]) end
    end
  end

  local ring, blocks = level + 2, {}
  for bx = -ring, ring do
    for by = -ring, ring do
      if math.max(math.abs(bx), math.abs(by)) == ring and math.min(math.abs(bx), math.abs(by)) > 1 then
        table.insert(blocks, math.random(#blocks + 1), {x = center.x + bx * BLOCK, y = center.y + by * BLOCK})
      end
    end
  end
  local function place(name, position)
    if not surface.can_place_entity{name = name, position = position, force = entity.force, build_check_type = defines.build_check_type.manual} then return end
    local building = surface.create_entity{name = name, position = position, force = entity.force}
    if building then city.buildings[#city.buildings + 1] = building end
    return building
  end
  local houses = data.regions[city.region].houses
  for index, position in ipairs(blocks) do
    if surface.count_entities_filtered{position = position, radius = 5, type = RAILS, limit = 1} == 0
      and place("rw-house-" .. city.region .. "-" .. houses[index % #houses + 1], position) then
      for dx = -2, 1 do for dy = -2, 1 do pave(city, tiles, math.floor(position.x + dx), math.floor(position.y + dy), PAVING[level]) end end
      if index % 3 == 0 then place("rw-city-lamp", {x = position.x + 1.5, y = position.y + 1.5}) end
    end
  end
  surface.set_tiles(tiles, true, false, true, true)
end

---- Growth ----------------------------------------------------------------------
local function set_level(city, level)
  local old = city.level
  city.level, city.progress = level, 0
  if founded(city) then
    for step = old + 1, level do build_level(city, step) end
    reserve_slots(city)
  end
end

local function feed(city)
  local inventory = city.entity.get_inventory(defines.inventory.chest)
  local needs = cities.needs(city)
  city.short = {}
  for _, need in ipairs(needs) do
    if inventory.get_item_count(need.name) < need.amount then city.short[need.name] = true end
  end
  local supplied = next(city.short) == nil
  if supplied then
    for _, need in ipairs(needs) do
      inventory.remove{name = need.name, count = need.amount}
      if need.returns then inventory.insert{name = need.returns, count = need.amount} end
    end
    if city.level < data.max_level then
      city.progress = city.progress + 1
      if city.progress >= cities.minutes_to_grow(city) then
        set_level(city, city.level + 1)
        city.entity.force.print({"rw.city-grew", hubs.of(city.entity).name, {"rw.city-level-" .. city.level}, string.format("%d", city.level * data.bonus * 100)},
          {sound_path = "utility/research_completed"})
      end
    end
  elseif city.supplied then
    city.entity.force.print({"rw.city-short", hubs.of(city.entity).name})
  end
  city.supplied = supplied
end

events.every(60, function()
  for index, list in pairs(storage.cities) do
    local force = game.forces[index]
    local fed = false
    for _, city in pairs(force and list or {}) do
      if founded(city) then
        city.clock = city.clock + 1
        if city.clock >= CYCLE then
          city.clock = 0
          feed(city)
          fed = true
          local p = city.entity.position
          force.chart(city.entity.surface, {{p.x - 96, p.y - 96}, {p.x + 96, p.y + 96}})
        end
      end
    end
    if fed then apply_bonuses(force) end
  end
end)

---- Founding and removing -------------------------------------------------------
local function refuse(entity, event, region)
  local stack = {name = entity.name, quality = entity.quality.name, count = 1}
  local surface, position, force = entity.surface, entity.position, entity.force
  entity.destroy()
  local player = event.player_index and game.get_player(event.player_index)
  if not (player and player.insert(stack) == 1) then
    surface.spill_item_stack{position = position, stack = stack, force = force, allow_belts = false}
  end
  (player or force).print({"rw.city-exists", {"entity-name." .. PREFIX .. region}})
end

events.on({defines.events.on_built_entity, defines.events.on_robot_built_entity, defines.events.script_raised_built, defines.events.script_raised_revive}, function(event)
  local entity = event.entity
  local region = entity and entity.valid and by_entity[entity.name]
  if not region then return end
  local force = entity.force
  local city = cities.get(force, region)
  if founded(city) then return refuse(entity, event, region) end
  if not city then
    city = {region = region, level = 0, progress = 0}
    storage.cities[force.index] = storage.cities[force.index] or {}
    storage.cities[force.index][region] = city
  end
  city.entity, city.clock, city.short, city.supplied, city.buildings = entity, 0, {}, false, {}
  hubs.register(entity, city.name)
  script.register_on_object_destroyed(entity)
  city.unit = entity.unit_number
  for level = 1, city.level do build_level(city, level) end
  reserve_slots(city)
end)

events.on(defines.events.on_object_destroyed, function(event)
  if event.type ~= defines.target_type.entity then return end
  for index, list in pairs(storage.cities) do
    for _, city in pairs(list) do
      if city.unit == event.useful_id then
        city.unit, city.entity, city.supplied = nil, nil, false
        for _, building in pairs(city.buildings) do if building.valid then building.destroy() end end
        city.buildings = {}
        if game.forces[index] then apply_bonuses(game.forces[index]) end
      end
    end
  end
end)
-- The name moves with the city
hubs.on_renamed(function(hub)
  local city = hub.entity.valid and cities.of_entity(hub.entity)
  if city then city.name = hub.name end
end)

events.on(defines.events.on_runtime_mod_setting_changed, function(event)
  if event.setting ~= "rw-city-demand" then return end
  for _, list in pairs(storage.cities) do for _, city in pairs(list) do if founded(city) then reserve_slots(city) end end end
end)

---- Saves from before cities: finished research gains what it unlocks now.
events.on("init", init)
events.on("configuration", function()
  init()
  for _, force in pairs(game.forces) do
    for _, region in ipairs(data.order) do
      for _, technology in pairs{data.regions[region].frontier} do
        if force.technologies[technology].researched then
          for _, effect in pairs(prototypes.technology[technology].effects) do
            if effect.type == "unlock-recipe" then force.recipes[effect.recipe].enabled = true end
          end
        end
      end
    end
    apply_bonuses(force)
  end
  for _, list in pairs(storage.cities) do for _, city in pairs(list) do if founded(city) then reserve_slots(city) end end end
end)

cities.max_level = data.max_level
function cities.set_level(city, level)
  set_level(city, level)
  if founded(city) then apply_bonuses(city.entity.force) end
end

return cities
