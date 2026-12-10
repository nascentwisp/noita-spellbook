-- Where the mouse is, in interface pixels (SB.mouse): the game's report of its position on the
-- screen, which is in units of the game's internal size, scaled to the interface. The internal
-- size is 1280 x 720 unless a player changed it; it is what a new GUI gives as the screen's
-- size before its first frame, read each time the inventory opens. Up to 1.3.0 it was taken to
-- be 1280 x 720 on every game (reported: "the game counts my cursor in two different places",
-- the favourites' star answering at the second only).
dofile("tests/support/stubs.lua")
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
local W = SB.widgets
local function is() return SB.mouse and (SB.mouse[1] .. ", " .. SB.mouse[2]) or "none" end
local function near(a, b) return math.abs(a - b) < 0.001 end

step(); inventory_open = true; step(3)
mouse_at_ui(300, 200); step()
check(SB.mouse[1] == 300 and SB.mouse[2] == 200, "the usual game: 600, 400 of 1280 x 720 is 300, 200 of 640 x 360 (" .. is() .. ")")

-- a game with another internal size (read when the inventory opens): the game's cursor at
-- 300, 200 of the interface is 900, 600 on the screen, which taken as of 1280 x 720 was
-- 450, 300, the second place
inventory_open = false; step(2)
screen_units = { 1920, 1080 }
inventory_open = true; step(3)
mouse_at_ui(300, 200); step()
check(mouse_screen[1] == 900 and mouse_screen[2] == 600, "(a screen of 1920 x 1080 units: the mouse at 900, 600)")
check(SB.mouse[1] == 300 and SB.mouse[2] == 200, "another internal size: the mouse is where the game's cursor is (" .. is() .. ")")
check(W.mouse_in(295, 195, 10, 10) and not W.mouse_in(445, 295, 10, 10), "an area there holds the mouse, and one at the second place doesn't")
-- wider only, as guides for wide screens set it
inventory_open = false; step(2)
screen_units = { 1707, 720 }
inventory_open = true; step(3)
mouse_at_ui(500, 100); step()
check(near(SB.mouse[1], 500) and near(SB.mouse[2], 100), "an internal size of 1707 x 720: the same (" .. is() .. ")")
-- the size not given (0): taken as 1280 x 720
inventory_open = false; step(2)
screen_units = { 0, 0 }
inventory_open = true; step(3)
mouse_screen = { 600, 400 }; step()
check(SB.mouse[1] == 300 and SB.mouse[2] == 200, "a new GUI giving no size: taken as 1280 x 720 (" .. is() .. ")")
inventory_open = false; step(2)
screen_units = { 1280, 720 }
inventory_open = true; step(3)

-- a build of the game without the function for the position on the screen: from the mouse's
-- place in the world against the camera's. The game's view, 427 x 242 moved by -1 and -1, as
-- measured in play with the camera at -196.92, 1394.94: the game's cursor at 475.33, 157.17
-- with the mouse at -94.28, 1379.79 of the world, and at 639.83, 272 with it 212.389, 61.475
-- from the camera
InputGetMousePosOnScreen = nil
mouse_at_ui(123, 45); step()
check(SB.mouse[1] == 123 and SB.mouse[2] == 45, "without that function: from the mouse's place in the world (" .. is() .. ")")
local game = { VIRTUAL_RESOLUTION_X = "427", VIRTUAL_RESOLUTION_Y = "242", VIRTUAL_RESOLUTION_OFFSET_X = "-1", VIRTUAL_RESOLUTION_OFFSET_Y = "-1" }
function MagicNumbersGetValue(k) return game[k] end
function GameGetCameraPos() return -196.92, 1394.94 end
mouse_world = { -94.28, 1379.79 }; step()
check(math.abs(SB.mouse[1] - 475.33) < 0.2 and math.abs(SB.mouse[2] - 157.17) < 0.2, "the game's view, as measured in play near the middle: " .. is())
mouse_world = { -196.92 + 212.389, 1394.94 + 61.475 }; step()
check(math.abs(SB.mouse[1] - 639.83) < 0.2 and math.abs(SB.mouse[2] - 272) < 0.2, "and at the right edge: " .. is())
function GameGetCameraPos() return 0, 0 end
mouse_world = { 40, -30 }
game.VIRTUAL_RESOLUTION_X, game.VIRTUAL_RESOLUTION_Y = "854", "484"
step()
check(near(SB.mouse[1], (40 + 427 + 1) * 640 / 854) and near(SB.mouse[2], (-30 + 242 - 1) * 640 / 854), "a view twice as wide and tall: half the scale: " .. is())
function MagicNumbersGetValue() return nil end
step()
check(near(SB.mouse[1], (40 + 213.5 + 1) * 640 / 427) and near(SB.mouse[2], (-30 + 121 - 1) * 640 / 427), "the game not saying its view: taken as 427 x 242, moved by -1 and -1: " .. is())
print("\nall checks passed")
