-- Moves each region's signature products into machines that only stand on its ground,
-- and gives them an ingredient that has to come from elsewhere.
local cities = require("prototypes.city-data")
local recipe = data.raw.recipe

local function import(name, item, amount)
  table.insert(recipe[name].ingredients, {type = "item", name = item, amount = amount})
end

for _, region in ipairs(cities.order) do
  local city = cities.regions[region]
  for _, name in ipairs(city.industry) do
    recipe[name].categories = {city.machine}
    recipe[name].surface_conditions = nil
  end
  table.insert(data.raw.technology[city.frontier].effects, 1, {type = "unlock-recipe", recipe = "rw-city-" .. region})
end

-- No oil in the volcanic region. The foundry and the big drill already need goods made from it.
import("metallurgic-science-pack", "plastic-bar", 1)
-- Scrap holds neither plastic nor copper plate. Superconductors already need both.
import("electromagnetic-science-pack", "copper-plate", 2)
import("electromagnetic-plant", "plastic-bar", 20)
-- There is no coal in the jungle, so the carbon in carbon fiber already comes from elsewhere
import("agricultural-science-pack", "electronic-circuit", 1)
-- No metal at all in the frozen region. Quantum processors and fusion cells already use other regions' goods.
import("cryogenic-science-pack", "copper-plate", 2)
