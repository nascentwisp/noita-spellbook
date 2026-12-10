-- Where the mouse is, in interface pixels (SB.mouse): from the game's mouse position on the
-- screen, which is in units of a 1280 x 720 screen; and where the game has no such function
-- (an older build), from the mouse's place in the world against the camera's, scaled by the
-- game's "virtual resolution". (Found missing by dev/test_mutants.py: the second way was never
-- run.)
dofile("tests/support/stubs.lua")
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
step(); inventory_open = true; step(3)
local function near(a, b) return math.abs(a - b) < 0.001 end

mouse_at_ui(300, 200); step()
check(SB.mouse and near(SB.mouse[1], 300) and near(SB.mouse[2], 200), "from the mouse's position on the screen: 600, 400 of 1280 x 720 is 300, 200 of 640 x 360")

-- without that function: from the world position (the camera is at 0, 0, the screen's middle)
InputGetMousePosOnScreen = nil
mouse_at_ui(123, 45); step()
check(near(SB.mouse[1], 123) and near(SB.mouse[2], 45), "from the mouse's place in the world: the same point (" .. SB.mouse[1] .. ", " .. SB.mouse[2] .. ")")
-- the view's size in world pixels is the game's to say
local wx, wy = DEBUG_GetMouseWorld()
function MagicNumbersGetValue(k) return k == "VIRTUAL_RESOLUTION_X" and "854" or "484" end
step()
check(near(SB.mouse[1], wx / 854 * 640 + 320) and near(SB.mouse[2], wy / 854 * 640 + 180), "with a view twice as wide: half as far from the middle, across and down")
-- and 427 wide when it doesn't say
function MagicNumbersGetValue() return nil end
step()
check(near(SB.mouse[1], 123) and near(SB.mouse[2], 45), "the game not saying its view's size: taken as 427 wide")
print("\nall checks passed")
