-- Nauvis and its orbit are the only places left.
local gone = {}
for name in pairs(data.raw.planet) do if name ~= "nauvis" then gone[name] = true data.raw.planet[name] = nil end end
for name in pairs(data.raw["space-location"] or {}) do
  if name ~= "space-location-unknown" then gone[name] = true data.raw["space-location"][name] = nil end
end
data.raw["space-connection"] = nil

for _, technology in pairs(data.raw.technology) do
  for index = #(technology.effects or {}), 1, -1 do
    if gone[technology.effects[index].space_location] then table.remove(technology.effects, index) end
  end
end
for type_name, prototypes in pairs(data.raw) do
  for name, prototype in pairs(prototypes) do
    if gone[prototype.default_import_location] then prototype.default_import_location = "nauvis" end
    if gone[prototype.sprite_usage_surface] then prototype.sprite_usage_surface = "nauvis" end
    local simulation = prototype.factoriopedia_simulation
    if type(simulation) == "table" and gone[simulation.planet] then prototype.factoriopedia_simulation = nil end
    if type_name == "ambient-sound" and prototype.planets then
      -- Music of regions that exist joins the Nauvis playlist; other planets' tracks go
      local keep, planets = false, {}
      for _, planet in pairs(prototype.planets) do
        if planet == "nauvis" or ((planet == "vulcanus" or planet == "fulgora" or planet == "gleba" or planet == "aquilo") and prototype.track_type ~= "hero-track") then keep = true end
        if not gone[planet] and planet ~= "nauvis" then planets[#planets + 1] = planet end
      end
      if keep then planets[#planets + 1] = "nauvis" end
      if #planets > 0 then prototype.planets = planets else prototypes[name] = nil end
    elseif type_name:find("achievement") and gone[prototype.surface] then
      prototypes[name] = nil
    end
  end
end

---- Tips about things that are gone
local tips = data.raw["tips-and-tricks-item"]
local dead = {}
for name, tip in pairs(tips) do
  if (tip.simulation and gone[tip.simulation.planet]) or name:find("spoil") or name:find("vulcanus") or name:find("gleba")
    or name:find("fulgora") or name:find("aquilo") or name:find("lightning") or name:find("heating")
    or name == "shoot-targeting" or name == "gate-over-rail" or name == "asteroid-defense" or name:find("spidertron") or name == "agriculture" or name == "lava-processing" then
    dead[name] = true
  end
end
for name in pairs(dead) do tips[name] = nil end
for _, tip in pairs(tips) do
  for index = #(tip.dependencies or {}), 1, -1 do
    if dead[tip.dependencies[index]] then table.remove(tip.dependencies, index) end
  end
end

---- Main menu scenes: only peaceful ones
local scenes = data.raw["utility-constants"].default.main_menu_simulations
local peaceful = {"nauvis_solar_power_construction", "nauvis_lab", "nauvis_oil_pumpjacks", "nauvis_oil_refinery", "nauvis_early_smelting",
  "nauvis_train_station", "nauvis_logistic_robots", "nauvis_nuclear_power", "nauvis_train_junction", "nauvis_uranium_processing",
  "nauvis_river_bridge", "nauvis_t_section", "nauvis_bus", "nauvis_rocket_factory", "platform_science"}
local kept = {}
for _, name in pairs(peaceful) do kept[name] = scenes[name] end
if next(kept) then data.raw["utility-constants"].default.main_menu_simulations = kept end
data.raw["space-connection-distance-traveled-achievement"] = nil
