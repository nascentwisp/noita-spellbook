-- Where the mouse is, in interface pixels (SB.mouse): from the mouse's place in the world
-- against the camera's, scaled by the game's "virtual resolution" and moved by its offsets.
-- The same on every game: the mouse's position on the screen isn't used (see mouse_units.lua).
dofile("tests/support/stubs.lua")
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
step(); inventory_open = true; step(3)
local function near(a, b, d) return math.abs(a - b) < (d or 0.001) end
local function is() return SB.mouse and (SB.mouse[1] .. ", " .. SB.mouse[2]) or "none" end

-- the tests' view (320 x 180 world pixels, the camera at 0, 0)
mouse_at_ui(300, 200); step()
check(SB.mouse and SB.mouse[1] == 300 and SB.mouse[2] == 200, "the mouse put at 300, 200 of the interface: " .. is())

-- the game's view, 427 x 242 moved by -1 and -1, as measured in play with the camera at
-- -196.92, 1394.94: the game's cursor at 475.33, 157.17 with the mouse at -94.28, 1379.79 of
-- the world, and at 639.83, 272 with it 212.389, 61.475 from the camera
local game = { VIRTUAL_RESOLUTION_X = "427", VIRTUAL_RESOLUTION_Y = "242", VIRTUAL_RESOLUTION_OFFSET_X = "-1", VIRTUAL_RESOLUTION_OFFSET_Y = "-1" }
function MagicNumbersGetValue(k) return game[k] end
function GameGetCameraPos() return -196.92, 1394.94 end
mouse_world = { -94.28, 1379.79 }; step()
check(near(SB.mouse[1], 475.33, 0.2) and near(SB.mouse[2], 157.17, 0.2), "the game's view, as measured in play near the middle: " .. is())
mouse_world = { -196.92 + 212.389, 1394.94 + 61.475 }; step()
check(near(SB.mouse[1], 639.83, 0.2) and near(SB.mouse[2], 272, 0.2), "and at the right edge: " .. is())
function GameGetCameraPos() return 0, 0 end

-- the view's size in world pixels is the game's to say
mouse_world = { 40, -30 }
game.VIRTUAL_RESOLUTION_X, game.VIRTUAL_RESOLUTION_Y = "854", "484"
step()
check(near(SB.mouse[1], (40 + 427 + 1) * 640 / 854) and near(SB.mouse[2], (-30 + 242 - 1) * 640 / 854), "a view twice as wide and tall: half the scale: " .. is())
-- and 427 x 242, moved by -1 and -1, when it doesn't say
function MagicNumbersGetValue() return nil end
step()
check(near(SB.mouse[1], (40 + 213.5 + 1) * 640 / 427) and near(SB.mouse[2], (-30 + 121 - 1) * 640 / 427), "the game not saying its view: taken as 427 x 242, moved by -1 and -1: " .. is())
print("\nall checks passed")
