-- Peaceful world setup, and revealing a region when its technology finishes.
local events = require("scripts.events")

local REGIONS = {["rw-volcanic-frontier"] = {prefix = "rw_volcanic", icon = "tungsten-ore", name = {"rw.region-volcanic"}, tag = "Volcanic region"},
  ["rw-ruins-frontier"] = {prefix = "rw_ruins", icon = "scrap", name = {"rw.region-ruins"}, tag = "Scrap ruins"},
  ["rw-jungle-frontier"] = {prefix = "rw_jungle", icon = "yumako", name = {"rw.region-jungle"}, tag = "Jungle"},
  ["rw-frozen-frontier"] = {prefix = "rw_frozen", icon = "lithium", name = {"rw.region-frozen"}, tag = "Frozen region"}}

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
  storage.regions = {}
  for technology in pairs(REGIONS) do storage.regions[technology] = true end
  if remote.interfaces.freeplay then
    remote.call("freeplay", "set_created_items", {["iron-plate"] = 8, ["wood"] = 1, ["burner-mining-drill"] = 1, ["stone-furnace"] = 1})
    remote.call("freeplay", "set_respawn_items", {})
    remote.call("freeplay", "set_ship_items", {["iron-plate"] = 20, ["iron-gear-wheel"] = 10})
    remote.call("freeplay", "set_custom_intro_message", {"rw.intro"})
  end
end)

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

---- Saves from before a region existed ---------------------------------------
-- Adds terrain the surface does not know about yet, then clears chunks of the new
-- region that were explored but never used, so they generate afresh.
local function update_map_settings(surface)
  local current, wanted = surface.map_gen_settings, prototypes.space_location.nauvis.map_gen_settings
  for control in pairs(wanted.autoplace_controls) do
    current.autoplace_controls[control] = current.autoplace_controls[control] or {frequency = 1, size = 1, richness = 1}
  end
  for category, group in pairs(wanted.autoplace_settings) do
    for name, setting in pairs(group.settings) do
      if not current.autoplace_settings[category].settings[name] then current.autoplace_settings[category].settings[name] = setting end
    end
  end
  surface.map_gen_settings = current
end

local function clear_unused_chunks(surface, prefix)
  local edge = prefix .. "_edge"
  local chunks, positions, protected = {}, {}, {}
  local function protect(position)
    local cx, cy = math.floor(position.x / 32), math.floor(position.y / 32)
    for dx = -2, 2 do for dy = -2, 2 do protected[(cx + dx) .. "," .. (cy + dy)] = true end end
  end
  for chunk in surface.get_chunks() do
    chunks[#chunks + 1] = {x = chunk.x, y = chunk.y}
    positions[#positions + 1] = {chunk.x * 32 + 16, chunk.y * 32 + 16}
  end
  if #chunks == 0 then return 0 end
  local inside = surface.calculate_tile_properties({edge}, positions)[edge]
  for _, player in pairs(game.players) do
    if player.physical_surface == surface then protect(player.physical_position) end
  end
  local candidates = {}
  for index, chunk in ipairs(chunks) do
    if inside[index] > -64 then
      candidates[#candidates + 1] = chunk
      local area = {{chunk.x * 32, chunk.y * 32}, {chunk.x * 32 + 32, chunk.y * 32 + 32}}
      for _, force in pairs(game.forces) do
        if #force.players > 0 or force.name == "player" then
          local used = surface.find_entities_filtered{area = area, force = force, limit = 1}[1]
          if used then protect(used.position) break end
        end
      end
    end
  end
  local cleared = 0
  for _, chunk in ipairs(candidates) do
    if not protected[chunk.x .. "," .. chunk.y] then
      surface.delete_chunk(chunk)
      cleared = cleared + 1
    end
  end
  return cleared
end

events.on("configuration", function()
  make_peaceful()
  storage.regions = storage.regions or {["rw-volcanic-frontier"] = true} -- 0.1 had one region
  local nauvis = game.surfaces.nauvis
  for technology, region in pairs(REGIONS) do
    if not storage.regions[technology] then
      storage.regions[technology] = true
      update_map_settings(nauvis)
      log("Nauvis Railworld: added " .. technology .. ", cleared " .. clear_unused_chunks(nauvis, region.prefix) .. " unused chunks")
      game.print({"rw.region-added", prototypes.technology[technology].localised_name})
    end
  end
end)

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
      local tag = pending.force.add_chart_tag("nauvis", {position = pending.center, icon = {type = "item", name = pending.region.icon}, text = pending.region.tag})
      if tag then table.remove(storage.pending_regions, index) end
    end
  end
end)

return {region_center = region_center}
