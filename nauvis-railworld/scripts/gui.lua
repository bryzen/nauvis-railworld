local events = require("scripts.events")
local hubs = require("scripts.hubs")
local express = require("scripts.express")
local cities = require("scripts.cities")
local trade = require("scripts.trade")

local PANEL, DIRECTORY = "rw_hub_panel", "rw_directory"

local function sorted(totals)
  local list = {}
  for key, amount in pairs(totals) do
    local kind, name = key:match("^(%a+)/(.+)$")
    if prototypes[kind][name] then list[#list + 1] = {kind = kind, name = name, amount = amount} end
  end
  table.sort(list, function(a, b) return a.amount > b.amount end)
  return list
end

local function add_totals(parent, caption, totals)
  parent.add{type = "label", caption = caption, style = "caption_label"}
  local list = sorted(totals)
  if #list == 0 then
    parent.add{type = "label", caption = {"rw.nothing-yet"}}
    return
  end
  local grid = parent.add{type = "table", column_count = 8}
  for index = 1, math.min(#list, 24) do
    local entry = list[index]
    local prototype = prototypes[entry.kind][entry.name]
    grid.add{type = "sprite-button", style = "slot_button", sprite = entry.kind .. "/" .. entry.name, number = entry.amount,
      tooltip = {"", prototype.localised_name, ": ", string.format("%d", entry.amount)}}
  end
end

---- Hub window (attached to the entity's own window) --------------------------
local function fill_stats(frame, hub)
  local stats = frame.stats
  stats.clear()
  local city = hub.entity.valid and cities.of_entity(hub.entity)
  if city then trade.describe(stats, city) end
  stats.add{type = "label", caption = {"rw.arrivals", hub.arrivals}}
  add_totals(stats, {"rw.produced"}, hub.produced)
  add_totals(stats, {"rw.delivered"}, hub.delivered)
  add_totals(stats, {"rw.shipped"}, hub.shipped)
end

local function close_panel(player)
  local panel = player.gui.relative[PANEL]
  if panel then panel.destroy() end
end

events.on(defines.events.on_gui_opened, function(event)
  local entity = event.entity
  local player = game.get_player(event.player_index)
  if not (entity and entity.valid and entity.unit_number) then return end
  local hub = storage.hubs[entity.unit_number]
  close_panel(player)
  if not hub then return end
  local frame = player.gui.relative.add{type = "frame", name = PANEL, direction = "vertical", caption = {"rw.hub-title"}, tags = {hub = hub.unit},
    anchor = {gui = defines.relative_gui_type[entity.type == "container" and "container_gui" or "radar_gui"], position = defines.relative_gui_position.right, name = entity.name}}
  local row = frame.add{type = "flow", name = "name_row", direction = "horizontal"}
  row.style.vertical_align = "center"
  row.add{type = "label", caption = {"rw.name"}}
  local field = row.add{type = "textfield", name = "rw_hub_name", text = hub.name, tags = {rw = "rename", hub = hub.unit}}
  field.style.width = 240
  frame.add{type = "flow", name = "stats", direction = "vertical"}
  fill_stats(frame, hub)
end)
events.on(defines.events.on_gui_closed, function(event)
  if event.entity and event.entity.valid and event.entity.unit_number and storage.hubs[event.entity.unit_number] then close_panel(game.get_player(event.player_index)) end
end)

local function rename_from(element)
  local hub = element.tags.rw == "rename" and storage.hubs[element.tags.hub]
  if hub then hubs.rename(hub, element.text) end
end
events.on(defines.events.on_gui_text_changed, function(event) if event.element.valid then rename_from(event.element) end end)

---- Hub directory --------------------------------------------------------------
local function riding(player)
  local vehicle = player.physical_vehicle
  return vehicle and vehicle.valid and vehicle.name == "rw-express" and vehicle or nil
end

local function close_directory(player)
  local frame = player.gui.screen[DIRECTORY]
  if frame then frame.destroy() end
end

local function open_directory(player)
  close_directory(player)
  local frame = player.gui.screen.add{type = "frame", name = DIRECTORY, direction = "vertical"}
  local bar = frame.add{type = "flow", direction = "horizontal"}
  bar.drag_target = frame
  bar.add{type = "label", caption = {"rw.directory-title"}, style = "frame_title", ignored_by_interaction = true}
  local handle = bar.add{type = "empty-widget", style = "draggable_space_header", ignored_by_interaction = true}
  handle.style.horizontally_stretchable = true
  handle.style.height = 24
  bar.add{type = "sprite-button", style = "frame_action_button", sprite = "utility/close", tags = {rw = "close"}}

  local vehicle = riding(player)
  frame.add{type = "label", caption = vehicle and {"rw.pick-destination"} or {"rw.call-first"}}
  if player.force.technologies["rw-express-travel"].researched and not vehicle then
    frame.add{type = "button", caption = {"rw.call-express"}, tags = {rw = "call"}}
  end
  local scroll = frame.add{type = "scroll-pane", direction = "vertical"}
  scroll.style.maximal_height = 500
  local list = scroll.add{type = "table", column_count = 3}
  local count = 0
  for unit, hub in pairs(hubs.all()) do
    if hub.entity.valid and hub.entity.force == player.force then
      count = count + 1
      local name = list.add{type = "label", caption = hub.name}
      name.style.width = 240
      list.add{type = "button", caption = {"rw.show-on-map"}, tags = {rw = "show", hub = unit}}
      list.add{type = "button", caption = {"rw.go"}, tags = {rw = "go", hub = unit}, enabled = vehicle ~= nil,
        tooltip = not vehicle and {"rw.call-first"} or nil}
    end
  end
  if count == 0 then scroll.add{type = "label", caption = {"rw.no-hubs"}} end
  frame.auto_center = true
end

local function report(player, result, success)
  if result == true then player.print(success) else player.create_local_flying_text{text = result, create_at_cursor = true} player.print(result) end
end
local function call_express(player)
  if not player.force.technologies["rw-express-travel"].researched then return end
  report(player, express.call(player.physical_surface, player.force, player.physical_position), {"rw.express-coming"})
end

events.on(defines.events.on_gui_click, function(event)
  local element = event.element
  if not element.valid then return end
  local action = element.tags.rw
  if not action or action == "rename" then return end
  local player = game.get_player(event.player_index)
  local hub = element.tags.hub and storage.hubs[element.tags.hub]
  if element.tags.hub and not (hub and hub.entity.valid) then return open_directory(player) end
  if action == "close" then
    close_directory(player)
  elseif action == "call" then
    call_express(player)
    close_directory(player)
  elseif action == "show" then
    player.set_controller{type = defines.controllers.remote, position = hub.entity.position, surface = hub.entity.surface}
  elseif action == "go" then
    local vehicle = riding(player)
    if not vehicle then return open_directory(player) end
    report(player, express.travel(vehicle, hub), {"rw.departing", hub.name})
    close_directory(player)
  end
end)

local function toggle_directory(player)
  if player.gui.screen[DIRECTORY] then close_directory(player) else open_directory(player) end
end
events.on("rw-call-express", function(event) call_express(game.get_player(event.player_index)) end)
events.on("rw-hub-directory", function(event) toggle_directory(game.get_player(event.player_index)) end)
events.on(defines.events.on_lua_shortcut, function(event)
  local player = game.get_player(event.player_index)
  if event.prototype_name == "rw-call-express" then call_express(player)
  elseif event.prototype_name == "rw-hub-directory" then toggle_directory(player) end
end)

-- Boarding a railcar offers the destinations straight away.
events.on(defines.events.on_player_driving_changed_state, function(event)
  local player = game.get_player(event.player_index)
  if riding(player) then open_directory(player) elseif event.entity and event.entity.valid and event.entity.name == "rw-express" then close_directory(player) end
end)

-- Keep open hub panels current.
events.every(120, function()
  for _, player in pairs(game.connected_players) do
    local panel = player.gui.relative[PANEL]
    local hub = panel and storage.hubs[panel.tags.hub]
    if hub then fill_stats(panel, hub) end
  end
end)
