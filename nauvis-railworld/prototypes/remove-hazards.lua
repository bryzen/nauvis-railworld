---- Spoilage and freezing are off everywhere, including in content added by other mods.
for _, prototypes in pairs(data.raw) do
  for _, prototype in pairs(prototypes) do
    prototype.spoil_ticks = nil
    prototype.spoil_result = nil
    prototype.spoil_to_trigger_result = nil
    prototype.heating_energy = nil
    if prototype.entities_require_heating then prototype.entities_require_heating = false end
  end
end

---- Enemies
for _, kind in pairs{"unit-spawner", "turret"} do
  for _, prototype in pairs(data.raw[kind] or {}) do prototype.autoplace = nil end
end
data.raw.planet.nauvis.map_gen_settings.autoplace_controls["enemy-base"] = nil
data.raw.planet.nauvis.map_gen_settings.territory_settings = nil
local map = data.raw["map-settings"]["map-settings"]
map.enemy_evolution.enabled = false
map.enemy_expansion.enabled = false
map.pollution.enabled = false
