-- Lets several modules listen to the same event.
local events = {}
local handlers, ticks = {}, {}

function events.on(id, handler)
  if type(id) == "table" then for _, each in pairs(id) do events.on(each, handler) end return end
  handlers[id] = handlers[id] or {}
  table.insert(handlers[id], handler)
end
function events.every(interval, handler)
  ticks[interval] = ticks[interval] or {}
  table.insert(ticks[interval], handler)
end
function events.install()
  for id, list in pairs(handlers) do
    local function run(event) for _, handler in ipairs(list) do handler(event) end end
    if id == "init" then script.on_init(run)
    elseif id == "configuration" then script.on_configuration_changed(run)
    else script.on_event(id, run) end
  end
  for interval, list in pairs(ticks) do
    script.on_nth_tick(interval, function(event) for _, handler in ipairs(list) do handler(event) end end)
  end
end
return events
