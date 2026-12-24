-- The orbital ring: counts finished sections, rewards each quarter and ends the game.
local events = require("scripts.events")

local QUARTERS = {
  {name = "volcanic", part = "rw-ring-girder"}, {name = "ruins", part = "rw-ring-coil"},
  {name = "jungle", part = "rw-ring-tether"}, {name = "frozen", part = "rw-ring-drive"}
}
local COLORS = {volcanic = {1, 0.5, 0.25}, ruins = {0.8, 0.5, 1}, jungle = {0.45, 0.9, 0.35}, frozen = {0.45, 0.8, 1}}
local SECTION = "rw-ring-section-"
local DOCK, WINDOW, PANEL = "rw-ring-dock", "rw_ring_window", "rw_ring_panel"
local SUNLIGHT = 0.5 -- added to Nauvis' solar output by each finished quarter
local RADIUS = 48

local function target() return settings.global["rw-ring-sections"].value end
local function init()
  storage.ring = storage.ring or {}      -- force index -> {sections = {quarter -> count}, done = {quarter -> true}, won}
  storage.docks = storage.docks or {}    -- unit number -> {entity, finished, quarter}
  storage.ring_art = storage.ring_art or {} -- platform hub unit number -> {hub, arcs}
end
events.on("init", init)
events.on("configuration", init)

local function ring_of(force)
  local ring = storage.ring[force.index]
  if not ring then
    ring = {sections = {}, done = {}}
    for _, quarter in ipairs(QUARTERS) do ring.sections[quarter.name] = 0 end
    storage.ring[force.index] = ring
  end
  return ring
end

---- Drawing: the ring takes shape around any platform that has a dock ----------
local function draw(entity)
  local platform = entity.surface.platform
  local hub = platform and platform.hub
  if not (hub and hub.valid) then return end
  local art = storage.ring_art[hub.unit_number]
  if not art then
    art = {hub = hub, arcs = {}}
    storage.ring_art[hub.unit_number] = art
    rendering.draw_circle{surface = hub.surface, target = hub, radius = RADIUS, width = 2, color = {0.25, 0.25, 0.3, 0.4}, draw_on_ground = true}
  end
  local ring = ring_of(entity.force)
  for index, quarter in ipairs(QUARTERS) do
    local share = ring.done[quarter.name] and 1 or math.min(1, ring.sections[quarter.name] / target())
    if share > 0 then
      local arc = art.arcs[quarter.name]
      if arc and arc.valid then
        arc.angle = share * math.pi / 2
      else
        art.arcs[quarter.name] = rendering.draw_arc{surface = hub.surface, target = hub, color = COLORS[quarter.name], draw_on_ground = true,
          min_radius = RADIUS - 1, max_radius = RADIUS + 1, start_angle = (index - 1) * math.pi / 2, angle = share * math.pi / 2}
      end
    end
  end
end

---- Progress -------------------------------------------------------------------
local function stop_dock(dock)
  local entity = dock.entity
  local hub = entity.surface.platform and entity.surface.platform.hub
  local inventory = hub and hub.valid and hub.get_inventory(defines.inventory.hub_main)
  for _, stack in pairs(entity.set_recipe(nil)) do
    local left = stack.count - (inventory and inventory.insert(stack) or 0)
    if left > 0 then entity.surface.spill_item_stack{position = entity.position, stack = {name = stack.name, quality = stack.quality, count = left}, force = entity.force} end
  end
  dock.quarter = nil
end

local function win(force, ring)
  ring.won = true
  force.print({"rw.ring-complete"}, {sound_path = "utility/game_won"})
  game.reset_game_state()
  game.set_win_ending_info{title = {"rw.ring-win-title"}, message = {"rw.ring-win-message"}}
  game.set_game_state{game_finished = true, player_won = true, can_continue = true, victorious_force = force}
end

local function finish_quarter(force, ring, name)
  ring.done[name] = true
  local nauvis = game.surfaces.nauvis
  nauvis.solar_power_multiplier = nauvis.solar_power_multiplier + SUNLIGHT
  force.print({"rw.ring-quarter", {"rw.region-title-" .. name}, string.format("%d", nauvis.solar_power_multiplier * 100)}, {sound_path = "utility/research_completed"})
  for _, quarter in ipairs(QUARTERS) do if not ring.done[quarter.name] then return end end
  win(force, ring)
end

local function add_sections(force, name, count)
  local ring = ring_of(force)
  if ring.done[name] then return end
  ring.sections[name] = math.min(target(), ring.sections[name] + count)
  if ring.sections[name] >= target() then finish_quarter(force, ring, name) end
end

local function current_quarter(entity)
  local recipe = entity.get_recipe()
  return recipe and recipe.name:sub(1, #SECTION) == SECTION and recipe.name:sub(#SECTION + 1) or nil
end

local function update()
  for unit, dock in pairs(storage.docks) do
    local entity = dock.entity
    if not entity.valid then
      storage.docks[unit] = nil
    else
      local now = current_quarter(entity)
      local made = entity.products_finished - dock.finished
      dock.finished = entity.products_finished
      local quarter = dock.quarter or now
      if made > 0 and quarter then add_sections(entity.force, quarter, made) draw(entity) end
      dock.quarter = now
      if now and ring_of(entity.force).done[now] then stop_dock(dock) end
    end
  end
  -- A finished quarter can't be chosen again, even after another mod resets the tech tree
  for index, ring in pairs(storage.ring) do
    local force = game.forces[index]
    for name in pairs(ring.done) do
      if force and force.recipes[SECTION .. name].enabled then force.recipes[SECTION .. name].enabled = false end
    end
  end
  for unit, art in pairs(storage.ring_art) do if not art.hub.valid then storage.ring_art[unit] = nil end end
end

local function built(event)
  local entity = event.entity
  if not (entity and entity.valid and entity.name == DOCK) then return end
  storage.docks[entity.unit_number] = {entity = entity, finished = entity.products_finished}
  draw(entity)
end
events.on({defines.events.on_built_entity, defines.events.on_robot_built_entity, defines.events.on_space_platform_built_entity,
  defines.events.script_raised_built, defines.events.script_raised_revive}, built)

---- Window ---------------------------------------------------------------------
local function fill(parent, force)
  parent.clear()
  local ring = ring_of(force)
  local list = parent.add{type = "table", column_count = 4}
  for _, quarter in ipairs(QUARTERS) do
    local done, count = ring.done[quarter.name], ring.sections[quarter.name]
    list.add{type = "sprite", sprite = "item/" .. quarter.part, tooltip = prototypes.item[quarter.part].localised_name}
    list.add{type = "label", caption = {"rw.region-title-" .. quarter.name}}.style.width = 130
    local bar = list.add{type = "progressbar", value = done and 1 or count / target()}
    bar.style.width = 180
    bar.style.color = COLORS[quarter.name]
    local unlocked = force.recipes[SECTION .. quarter.name].enabled
    list.add{type = "label", caption = done and {"rw.ring-done"} or unlocked and (count .. " / " .. target()) or {"rw.ring-locked"}}
  end
  parent.add{type = "label", caption = {"rw.ring-sunlight", string.format("%d", game.surfaces.nauvis.solar_power_multiplier * 100)}}
  local help = parent.add{type = "label", caption = ring.won and {"rw.ring-complete"} or {"rw.ring-help"}}
  help.style.single_line = false
  help.style.maximal_width = 420
end

local function close(player)
  local frame = player.gui.screen[WINDOW]
  if frame then frame.destroy() end
end
local function toggle(player)
  if player.gui.screen[WINDOW] then return close(player) end
  if not player.force.technologies["rw-orbital-ring"].researched then return end
  local frame = player.gui.screen.add{type = "frame", name = WINDOW, direction = "vertical"}
  local bar = frame.add{type = "flow", direction = "horizontal"}
  bar.drag_target = frame
  bar.add{type = "label", caption = {"rw.ring-title"}, style = "frame_title", ignored_by_interaction = true}
  local handle = bar.add{type = "empty-widget", style = "draggable_space_header", ignored_by_interaction = true}
  handle.style.horizontally_stretchable = true
  handle.style.height = 24
  bar.add{type = "sprite-button", style = "frame_action_button", sprite = "utility/close", tags = {rw_ring = "close"}}
  fill(frame.add{type = "flow", name = "content", direction = "vertical"}, player.force)
  frame.auto_center = true
end
events.on("rw-ring", function(event) toggle(game.get_player(event.player_index)) end)
events.on(defines.events.on_lua_shortcut, function(event)
  if event.prototype_name == "rw-ring" then toggle(game.get_player(event.player_index)) end
end)
events.on(defines.events.on_gui_click, function(event)
  if event.element.valid and event.element.tags.rw_ring == "close" then close(game.get_player(event.player_index)) end
end)

-- The same overview sits beside a dock's own window
events.on(defines.events.on_gui_opened, function(event)
  local entity = event.entity
  if not (entity and entity.valid and entity.name == DOCK) then return end
  local player = game.get_player(event.player_index)
  if player.gui.relative[PANEL] then player.gui.relative[PANEL].destroy() end
  local frame = player.gui.relative.add{type = "frame", name = PANEL, direction = "vertical", caption = {"rw.ring-title"},
    anchor = {gui = defines.relative_gui_type.assembling_machine_gui, position = defines.relative_gui_position.right, name = DOCK}}
  fill(frame.add{type = "flow", name = "content", direction = "vertical"}, player.force)
end)
events.on(defines.events.on_gui_closed, function(event)
  if event.entity and event.entity.valid and event.entity.name == DOCK then
    local panel = game.get_player(event.player_index).gui.relative[PANEL]
    if panel then panel.destroy() end
  end
end)

events.every(60, function()
  update()
  for _, player in pairs(game.connected_players) do
    local window, panel = player.gui.screen[WINDOW], player.gui.relative[PANEL]
    if window then fill(window.content, player.force) end
    if panel then fill(panel.content, player.force) end
  end
end)

return {of = ring_of}
