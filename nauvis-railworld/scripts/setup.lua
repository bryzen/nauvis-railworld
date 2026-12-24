-- Peaceful world setup, and revealing a region when its technology finishes.
local events = require("scripts.events")

local REGIONS = {["rw-volcanic-frontier"] = {prefix = "rw_volcanic", icon = "tungsten-ore", name = {"rw.region-volcanic"}}}

local function make_peaceful()
  storage.pending_regions = storage.pending_regions or {}
  game.map_settings.enemy_evolution.enabled = false
  game.map_settings.enemy_expansion.enabled = false
  game.map_settings.pollution.enabled = false
  local nauvis = game.surfaces.nauvis
  if nauvis then
    nauvis.peaceful_mode = true
    nauvis.no_enemies_mode = true
  end
end

events.on("init", function()
  make_peaceful()
  if remote.interfaces.freeplay then
    remote.call("freeplay", "set_created_items", {["iron-plate"] = 8, ["wood"] = 1, ["burner-mining-drill"] = 1, ["stone-furnace"] = 1})
    remote.call("freeplay", "set_respawn_items", {})
    remote.call("freeplay", "set_ship_items", {["iron-plate"] = 20, ["iron-gear-wheel"] = 10})
    remote.call("freeplay", "set_custom_intro_message", {"rw.intro"})
  end
end)
events.on("configuration", make_peaceful)

local function region_center(surface, prefix)
  local names = {prefix .. "_center_x", prefix .. "_center_y"}
  local values = surface.calculate_tile_properties(names, {{0, 0}})
  local spawn = {x = 0, y = 0}
  return {x = spawn.x + values[names[1]][1], y = spawn.y + values[names[2]][1]}
end

local function reveal(force, region)
  local surface = game.surfaces.nauvis
  local center = region_center(surface, region.prefix)
  force.chart(surface, {{center.x - 160, center.y - 160}, {center.x + 160, center.y + 160}})
  table.insert(storage.pending_regions, {force = force, region = region, center = center})
  force.print({"rw.region-found", region.name, string.format("[gps=%d,%d,nauvis]", center.x, center.y)})
end

events.on(defines.events.on_research_finished, function(event)
  local region = REGIONS[event.research.name]
  if region then reveal(event.research.force, region) end
end)

-- Map tags only stick to charted chunks, and charting takes a while.
events.every(61, function()
  for index = #storage.pending_regions, 1, -1 do
    local pending = storage.pending_regions[index]
    if not pending.force.valid then
      table.remove(storage.pending_regions, index)
    else
      local tag = pending.force.add_chart_tag("nauvis", {position = pending.center, icon = {type = "item", name = pending.region.icon}, text = pending.region.tag or "Volcanic region"})
      if tag then table.remove(storage.pending_regions, index) end
    end
  end
end)

return {region_center = region_center}
