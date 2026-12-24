data:extend{
  {type = "int-setting", name = "rw-region-distance", setting_type = "startup", default_value = 1500, minimum_value = 1000, maximum_value = 5000, order = "a"},
  {type = "int-setting", name = "rw-region-radius", setting_type = "startup", default_value = 500, minimum_value = 350, maximum_value = 1500, order = "b"},
  {type = "int-setting", name = "rw-hub-radius", setting_type = "runtime-global", default_value = 128, minimum_value = 32, maximum_value = 320, order = "a"},
  {type = "int-setting", name = "rw-ring-sections", setting_type = "runtime-global", default_value = 100, minimum_value = 1, maximum_value = 10000, order = "b"},
  {type = "int-setting", name = "rw-city-demand", setting_type = "runtime-global", default_value = 100, minimum_value = 10, maximum_value = 1000, order = "c"},
}
