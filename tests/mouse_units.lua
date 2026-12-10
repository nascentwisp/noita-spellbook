-- The mouse's position on the screen is in units of a 1280 x 720 screen only on a game set as
-- most are. On one that isn't (reported for 1.3.0: "the game counts my cursor in two different
-- places", the favourites' star answering at the second only), that position scaled as usual
-- is somewhere else than the game's cursor, and what went by it (the star, the panel's edges
-- and title bar, the scroll bar, the markers) was there too. So it isn't used: the mouse is
-- where its place in the world puts it, whatever the screen's units.
dofile("tests/support/stubs.lua")
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
local W = SB.widgets
step(); inventory_open = true; step(3)
local function at(x, y) return SB.mouse ~= nil and math.abs(SB.mouse[1] - x) <= 0.001 and math.abs(SB.mouse[2] - y) <= 0.001 end
local function is() return SB.mouse and (SB.mouse[1] .. ", " .. SB.mouse[2]) or "none" end

-- a screen in units of 1920 x 1080: the game's cursor is at 300, 200 of the interface, and the
-- position on the screen says 900, 600 (450, 300 taken as of 1280 x 720: the second place)
mouse_at_ui(300, 200); mouse_screen = { 900, 600 }; step()
check(at(300, 200), "a screen in other units: the mouse is where the game's cursor is, at once (" .. is() .. ")")
check(W.mouse_in(295, 195, 10, 10) and not W.mouse_in(445, 295, 10, 10), "an area there holds the mouse, and one at the second place doesn't")
-- and with no such function at all (an older build of the game)
InputGetMousePosOnScreen = nil
mouse_at_ui(500, 100); step()
check(at(500, 100), "a game without the function for the position on the screen: the same (" .. is() .. ")")
print("\nall checks passed")
