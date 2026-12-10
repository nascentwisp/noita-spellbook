-- The mouse's position on the screen is in units of a 1280 x 720 screen only on a game set as
-- most are. On one that isn't (reported for 1.3.0: "the game counts my cursor in two different
-- places", the favourites' star answering at the second only), that position scaled as usual
-- is somewhere else than the game's cursor, and what goes by it (the star, the panel's edges
-- and title bar, the scroll bar, the markers) is there too. The mouse's place in the world
-- against the camera's doesn't depend on those units: where the two are far apart with the
-- camera at rest, frame after frame, the world's is used from then on.
dofile("tests/support/stubs.lua")
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
local W = SB.widgets
step(); inventory_open = true; step(3)
local function at(x, y, d)
  return SB.mouse ~= nil and math.abs(SB.mouse[1] - x) <= (d or 0.001) and math.abs(SB.mouse[2] - y) <= (d or 0.001)
end
local function is() return SB.mouse and (SB.mouse[1] .. ", " .. SB.mouse[2]) or "none" end

-- the usual screen: the position on the screen is used, also where the world's is a little off
-- (measured in play: 1.5 interface pixels apart)
mouse_at_ui(300, 200); mouse_world[1] = mouse_world[1] + 1; step(30)
check(at(300, 200), "the usual screen, the world's place 1.5 off: the position on the screen is used (" .. is() .. ")")

-- the camera moving: the mouse's place in the world can't be compared, so nothing changes
local cam = 0
function GameGetCameraPos() cam = cam + 5; return cam, 0 end
step(30)
check(at(300, 200), "the camera moving, the world's place far off: still the position on the screen (" .. is() .. ")")
function GameGetCameraPos() return 0, 0 end

-- the mouse off the screen by its place in the world (off the window): not compared either
mouse_at_ui(300, 200); mouse_world = { -10000, -10000 }; step(30)
check(at(300, 200), "the mouse's place in the world off the screen: still the position on the screen (" .. is() .. ")")

-- a screen in units of 1920 x 1080: the game's cursor is at 300, 200 of the interface, and the
-- position on the screen says 900, 600
mouse_at_ui(300, 200); mouse_screen = { 900, 600 }; step(15)
check(at(300, 200, 0.5), "a screen in other units: the mouse is where the game's cursor is, by its place in the world (" .. is() .. ")")
check(W.mouse_in(295, 195, 10, 10) and not W.mouse_in(445, 295, 10, 10), "an area there holds the mouse, and one at the second place doesn't")
-- from then on, also after the two were close for a while (they are at the screen's top left)
mouse_at_ui(2, 2); mouse_screen = { 6, 6 }; step(30)
mouse_at_ui(500, 100); mouse_screen = { 1500, 300 }; step()
check(at(500, 100, 0.5), "and it stays so, after a while at the top left where the two are close (" .. is() .. ")")
print("\nall checks passed")
