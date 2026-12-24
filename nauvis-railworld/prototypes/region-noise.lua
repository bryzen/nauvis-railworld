-- Position and shape of the regions. Four slots sit 90 degrees apart, rotated by
-- the map seed. Only slot 0 (volcanic) is used so far; the rest are reserved.
local distance = settings.startup["rw-region-distance"].value
local radius = settings.startup["rw-region-radius"].value

data:extend{
  {type = "collision-layer", name = "rw_volcanic_ground"},
  {type = "noise-expression", name = "rw_base_angle", expression = "(map_seed_small % 997) / 997 * 2 * pi"},
  {type = "noise-expression", name = "rw_volcanic_center_x", expression = distance .. " * sin(rw_base_angle)"},
  {type = "noise-expression", name = "rw_volcanic_center_y", expression = "-" .. distance .. " * cos(rw_base_angle)"},
  -- Coordinates with the region centre as origin
  {type = "noise-expression", name = "rw_volcanic_x", expression = "x_from_start - rw_volcanic_center_x"},
  {type = "noise-expression", name = "rw_volcanic_y", expression = "y_from_start - rw_volcanic_center_y"},
  {type = "noise-expression", name = "rw_volcanic_distance", expression = "(rw_volcanic_x * rw_volcanic_x + rw_volcanic_y * rw_volcanic_y) ^ 0.5"},
  -- Roughly the number of tiles inside the border; negative outside.
  {
    type = "noise-expression",
    name = "rw_volcanic_edge",
    expression = radius .. " - rw_volcanic_distance + multioctave_noise{x = x, y = y, seed0 = map_seed, seed1 = 77001, octaves = 5, persistence = 0.6, input_scale = 1/220, output_scale = 75} + multioctave_noise{x = x, y = y, seed0 = map_seed, seed1 = 77002, octaves = 3, persistence = 0.6, input_scale = 1/40, output_scale = 12}"
  },
  -- starting_spot_at_angle, but around the region centre
  {
    type = "noise-function",
    name = "rw_volcanic_spot",
    parameters = {"angle", "distance", "radius", "x_distortion", "y_distortion"},
    expression = "1 - (delta_x * delta_x + delta_y * delta_y) ^ 0.5 / radius",
    local_expressions =
    {
      angle_rad = "angle / 180 * pi",
      delta_x = "distance * sin(angle_rad) - rw_volcanic_x + x_distortion",
      delta_y = "-distance * cos(angle_rad) - rw_volcanic_y + y_distortion"
    }
  }
}
