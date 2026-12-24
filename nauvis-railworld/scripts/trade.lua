-- The trade window: what every city needs, lacks and sends out.
local data = require("prototypes.city-data")
local events = require("scripts.events")
local hubs = require("scripts.hubs")
local cities = require("scripts.cities")
local trade = {}

local WINDOW = "rw_trade_window"

local function slot(parent, name, number, style, tooltip)
  parent.add{type = "sprite-button", style = style or "slot_button", sprite = "item/" .. name, number = number, tooltip = tooltip}
end

---- Level, growth and needs of one city. Also shown beside the city hub's own window.
function trade.describe(parent, city)
  local grown = city.level >= data.max_level
  local row = parent.add{type = "flow", direction = "horizontal"}
  row.style.vertical_align = "center"
  row.add{type = "label", caption = {"rw.city-level", {"rw.city-level-" .. city.level}, city.level}, style = "caption_label"}
  if not grown then
    local bar = row.add{type = "progressbar", value = city.progress / cities.minutes_to_grow(city),
      tooltip = {"rw.city-growth", city.progress, cities.minutes_to_grow(city)}}
    bar.style.width = 160
  end
  local status = next(city.short) and {"rw.city-status-short"} or city.supplied and {"rw.city-status-fed"} or {"rw.city-status-waiting"}
  parent.add{type = "label", caption = status}.style.font_color = next(city.short) and {1, 0.45, 0.35} or city.supplied and {0.5, 1, 0.5} or {1, 0.9, 0.5}
  parent.add{type = "label", caption = {"rw.city-bonus", string.format("%d", cities.bonus(city) * 100), string.format("%d", city.level * data.bonus * 100)}}

  parent.add{type = "label", caption = {"rw.city-needs"}, style = "caption_label"}
  local grid = parent.add{type = "table", column_count = 8}
  local inventory = city.entity.get_inventory(defines.inventory.chest)
  for _, need in ipairs(cities.needs(city)) do
    local stock = inventory.get_item_count(need.name)
    slot(grid, need.name, stock, stock < need.amount and "red_slot_button" or stock < need.amount * 5 and "yellow_slot_button" or "slot_button",
      {"rw.city-need-tooltip", prototypes.item[need.name].localised_name, need.amount, stock})
  end
end

local function fill(parent, force)
  parent.clear()
  for _, region in ipairs(data.order) do
    local info, city = data.regions[region], cities.get(force, region)
    local frame = parent.add{type = "frame", direction = "vertical", style = "inside_shallow_frame_with_padding"}
    frame.style.horizontally_stretchable = true
    local title = frame.add{type = "flow", direction = "horizontal"}
    title.style.vertical_align = "center"
    title.add{type = "sprite", sprite = "item/" .. info.icon}
    if cities.founded(city) then
      title.add{type = "label", caption = {"rw.city-title", hubs.of(city.entity).name, {"rw.city-region-" .. region}}, style = "frame_title"}
      trade.describe(frame, city)
      frame.add{type = "label", caption = {"rw.city-exports"}, style = "caption_label"}
      local grid = frame.add{type = "table", column_count = 8}
      local shipped = hubs.of(city.entity).shipped
      for _, name in ipairs(info.exports) do
        local count = math.floor(shipped["item/" .. name] or 0)
        slot(grid, name, count, nil, {"rw.city-export-tooltip", prototypes.item[name].localised_name, count})
      end
    else
      title.add{type = "label", caption = {"rw.city-region-" .. region}, style = "frame_title"}
      local ready = force.technologies[info.frontier].researched
      frame.add{type = "label", caption = ready and {"rw.city-unfounded", {"entity-name.rw-city-" .. region}} or {"rw.city-locked", prototypes.technology[info.frontier].localised_name}}
    end
  end
end

local function close(player)
  local frame = player.gui.screen[WINDOW]
  if frame then frame.destroy() end
end
local function toggle(player)
  if player.gui.screen[WINDOW] then return close(player) end
  if not player.force.technologies["automated-rail-transportation"].researched then return end
  local frame = player.gui.screen.add{type = "frame", name = WINDOW, direction = "vertical"}
  local bar = frame.add{type = "flow", direction = "horizontal"}
  bar.drag_target = frame
  bar.add{type = "label", caption = {"rw.trade-title"}, style = "frame_title", ignored_by_interaction = true}
  local handle = bar.add{type = "empty-widget", style = "draggable_space_header", ignored_by_interaction = true}
  handle.style.horizontally_stretchable = true
  handle.style.height = 24
  bar.add{type = "sprite-button", style = "frame_action_button", sprite = "utility/close", tags = {rw_trade = "close"}}
  local scroll = frame.add{type = "scroll-pane", name = "content", direction = "vertical"}
  scroll.style.maximal_height = 700
  scroll.style.minimal_width = 400
  fill(scroll, player.force)
  frame.auto_center = true
end

trade.toggle = toggle
events.on("rw-trade", function(event) toggle(game.get_player(event.player_index)) end)
events.on(defines.events.on_lua_shortcut, function(event)
  if event.prototype_name == "rw-trade" then toggle(game.get_player(event.player_index)) end
end)
events.on(defines.events.on_gui_click, function(event)
  if event.element.valid and event.element.tags.rw_trade == "close" then close(game.get_player(event.player_index)) end
end)
events.every(120, function()
  for _, player in pairs(game.connected_players) do
    local window = player.gui.screen[WINDOW]
    if window then fill(window.content, player.force) end
  end
end)

return trade
