-- For other mods, and for trying things out from the console
local hubs = require("scripts.hubs")
local cities = require("scripts.cities")
local trade = require("scripts.trade")

remote.add_interface("nauvis-railworld", {
  get_city = function(force, region)
    local city = cities.get(game.forces[force], region)
    return city and {level = city.level, progress = city.progress, supplied = city.supplied or false, short = city.short,
      needs = cities.needs(city), bonus = cities.bonus(city), entity = city.entity, buildings = #(city.buildings or {}), name = city.name}
  end,
  set_city_level = function(force, region, level)
    local city = cities.get(game.forces[force], region)
    if city and level >= city.level and level <= cities.max_level then
      cities.set_level(city, level)
    end
  end,
  get_hub = function(entity)
    local hub = hubs.of(entity)
    return hub and {name = hub.name, produced = hub.produced, delivered = hub.delivered, shipped = hub.shipped}
  end,
  toggle_trade_window = function(player_index) trade.toggle(game.get_player(player_index)) end
})
