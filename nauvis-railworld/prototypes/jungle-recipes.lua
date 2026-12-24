-- Jungle production without spoilage or creatures. Crops only grow on jungle soil,
-- which is what ties this industry to its region; everything after harvest works anywhere.
local recipe = data.raw.recipe
local tech = data.raw.technology

for _, name in pairs{"copper-bacteria", "copper-bacteria-cultivation", "iron-bacteria", "iron-bacteria-cultivation",
                     "artificial-yumako-soil", "artificial-jellynut-soil", "overgrowth-yumako-soil", "overgrowth-jellynut-soil",
                     "pentapod-egg", "agricultural-science-pack", "biochamber"} do
  recipe[name].surface_conditions = nil
end

---- Recipes that used spoilage or eggs from enemies
local function replace(name, old, new, amount)
  for _, ingredient in pairs(recipe[name].ingredients) do
    if ingredient.name == old then
      ingredient.name = new
      ingredient.amount = amount
      return
    end
  end
  error(name .. " has no " .. old)
end
replace("agricultural-tower", "spoilage", "wood", 10)
replace("efficiency-module-3", "spoilage", "bioflux", 5)
replace("biosulfur", "spoilage", "jelly", 5)
replace("productivity-module-3", "biter-egg", "pentapod-egg", 1)
replace("biolab", "biter-egg", "pentapod-egg", 10)
for _, name in pairs{"overgrowth-yumako-soil", "overgrowth-jellynut-soil"} do
  replace(name, "biter-egg", "pentapod-egg", 10)
  replace(name, "spoilage", "nutrients", 50)
end
for index, ingredient in pairs(recipe.biolab.ingredients) do
  if ingredient.name == "capture-robot-rocket" then table.remove(recipe.biolab.ingredients, index) break end
end
replace("spidertron", "rocket-turret", "carbon-fiber", 50)
for _, name in pairs{"copper-bacteria", "iron-bacteria"} do
  for index, result in pairs(recipe[name].results) do
    if result.name == "spoilage" then table.remove(recipe[name].results, index) break end
  end
end

-- Jungle pods (internally pentapod eggs) are grown from crops. Assemblers can make them, and the
-- first nutrients, because a biochamber needs both before any biochamber exists.
local pod = recipe["pentapod-egg"]
pod.categories = {"organic", "crafting-with-fluid"}
pod.ingredients = {
  {type = "item", name = "nutrients", amount = 30},
  {type = "item", name = "jelly", amount = 10},
  {type = "fluid", name = "water", amount = 60}
}
pod.results = {{type = "item", name = "pentapod-egg", amount = 1}}
recipe["nutrients-from-yumako-mash"].categories = {"organic", "crafting"}

-- Bacteria used to turn into ore by spoiling
for _, metal in pairs{"iron", "copper"} do
  local ore, bacteria = data.raw.item[metal .. "-ore"], data.raw.item[metal .. "-bacteria"]
  data:extend{{
    type = "recipe", name = "rw-" .. metal .. "-ore-from-bacteria", enabled = false, energy_required = 2,
    categories = {"crafting"}, auto_recycle = false, allow_productivity = false,
    icons = {{icon = ore.icon, icon_size = ore.icon_size or 64}, {icon = bacteria.icon, icon_size = bacteria.icon_size or 64, scale = 0.25, shift = {-8, -8}}},
    subgroup = bacteria.subgroup, order = (bacteria.order or "") .. "-ore",
    ingredients = {{type = "item", name = bacteria.name, amount = 5}},
    results = {{type = "item", name = ore.name, amount = 5}}
  }}
end

---- Techs
local function move(name, dropped, added)
  local effects = tech[name].effects
  for index = #effects, 1, -1 do
    for _, drop in pairs(dropped) do
      if effects[index].recipe == drop then table.remove(effects, index) break end
    end
  end
  for _, add in pairs(added) do effects[#effects + 1] = {type = "unlock-recipe", recipe = add} end
end
move("agriculture", {"nutrients-from-spoilage"}, {})
move("yumako", {}, {"nutrients-from-yumako-mash", "rw-copper-ore-from-bacteria"})
move("jellynut", {}, {"rw-iron-ore-from-bacteria"})
move("biochamber", {"nutrients-from-yumako-mash", "burnt-spoilage"}, {})
move("advanced-asteroid-processing", {"advanced-thruster-fuel", "advanced-thruster-oxidizer"}, {})
for _, name in pairs{"nutrients-from-spoilage", "burnt-spoilage", "advanced-thruster-fuel", "advanced-thruster-oxidizer"} do
  recipe[name].enabled = false
  recipe[name].hidden = true
end
