-- Position and shape of the regions. Four slots sit 90 degrees apart, rotated by
-- the map seed. Never change a region's slot or seeds: existing saves depend on them.
local distance = settings.startup["rw-region-distance"].value
-- Regions must neither reach the starting area nor each other
local radius = math.min(settings.startup["rw-region-radius"].value, distance * 0.6)

local regions =
{
  volcanic = {slot = 0, seed = 77001}, ruins = {slot = 1, seed = 77011},
  jungle = {slot = 2, seed = 77021}, frozen = {slot = 3, seed = 77031}
}

data:extend{{type = "noise-expression", name = "rw_base_angle", expression = "(map_seed_small % 997) / 997 * 2 * pi"}}

for name, region in pairs(regions) do
  local p = "rw_" .. name
  local angle = "(rw_base_angle + " .. region.slot .. " * pi / 2)"
  data:extend{
    {type = "collision-layer", name = p .. "_ground"},
    {type = "noise-expression", name = p .. "_center_x", expression = distance .. " * sin" .. angle},
    {type = "noise-expression", name = p .. "_center_y", expression = "-" .. distance .. " * cos" .. angle},
    -- Coordinates with the region centre as origin
    {type = "noise-expression", name = p .. "_x", expression = "x_from_start - " .. p .. "_center_x"},
    {type = "noise-expression", name = p .. "_y", expression = "y_from_start - " .. p .. "_center_y"},
    {type = "noise-expression", name = p .. "_distance", expression = ("(P_x * P_x + P_y * P_y) ^ 0.5"):gsub("P", p)},
    -- Roughly the number of tiles inside the border; negative outside.
    {
      type = "noise-expression",
      name = p .. "_edge",
      expression = radius .. " - " .. p .. "_distance"
        .. " + multioctave_noise{x = x, y = y, seed0 = map_seed, seed1 = " .. region.seed .. ", octaves = 5, persistence = 0.6, input_scale = 1/220, output_scale = 75}"
        .. " + multioctave_noise{x = x, y = y, seed0 = map_seed, seed1 = " .. (region.seed + 1) .. ", octaves = 3, persistence = 0.6, input_scale = 1/40, output_scale = 12}"
    },
    -- starting_spot_at_angle, but around the region centre
    {
      type = "noise-function",
      name = p .. "_spot",
      parameters = {"angle", "distance", "radius", "x_distortion", "y_distortion"},
      expression = "1 - (delta_x * delta_x + delta_y * delta_y) ^ 0.5 / radius",
      local_expressions =
      {
        angle_rad = "angle / 180 * pi",
        delta_x = "distance * sin(angle_rad) - " .. p .. "_x + x_distortion",
        delta_y = "-distance * cos(angle_rad) - " .. p .. "_y + y_distortion"
      }
    }
  }
end
-- Edge of whichever region is nearest
data:extend{{type = "noise-expression", name = "rw_any_edge", expression = "max(rw_volcanic_edge, rw_ruins_edge, rw_jungle_edge, rw_frozen_edge)"}}
