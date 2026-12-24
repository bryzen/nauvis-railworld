local function recipe(name, time, ingredients, categories)
  local list = {}
  for _, entry in ipairs(ingredients) do
    list[#list + 1] = {type = entry[3] or "item", name = entry[1], amount = entry[2]}
  end
  data:extend{{
    type = "recipe", name = name, enabled = false, energy_required = time, categories = categories,
    ingredients = list, results = {{type = "item", name = name, amount = 1}}
  }}
end
recipe("rw-volcanic-refinery", 10, {{"steel-plate", 40}, {"refined-concrete", 40}, {"stone-brick", 50}, {"advanced-circuit", 10}, {"pipe", 20}})
recipe("rw-hub", 2, {{"radar", 1}, {"steel-plate", 10}, {"stone-brick", 20}})
recipe("rw-tungsten-locomotive", 8, {{"locomotive", 1}, {"tungsten-plate", 20}, {"electric-engine-unit", 20}, {"processing-unit", 5}})
recipe("rw-heavy-cargo-wagon", 4, {{"cargo-wagon", 1}, {"tungsten-plate", 10}, {"steel-plate", 20}})
recipe("rw-heavy-fluid-wagon", 4, {{"fluid-wagon", 1}, {"tungsten-plate", 10}, {"storage-tank", 1}})
recipe("rw-express", 4, {{"engine-unit", 15}, {"electronic-circuit", 20}, {"steel-plate", 20}})
recipe("rw-track-drone", 2, {{"engine-unit", 1}, {"electronic-circuit", 5}, {"steel-plate", 2}})
recipe("rw-crew-harness", 5, {{"steel-plate", 20}, {"electronic-circuit", 10}, {"iron-gear-wheel", 20}})
recipe("rw-crew-roboport", 5, {{"steel-plate", 10}, {"electronic-circuit", 20}, {"iron-gear-wheel", 20}})
