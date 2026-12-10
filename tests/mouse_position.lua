-- Where the mouse is, in interface pixels (SB.mouse): found from the game's own answer to "is
-- the mouse on this square", the same on every game. Nothing is asked of the game about the
-- mouse's position on the screen (whose units differ between games: reported for 1.3.0, "the
-- game counts my cursor in two different places", the favourites' star answering at the second
-- only) or about its place in the world (off while the screen shakes).
dofile("tests/support/stubs.lua")
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
local W = SB.widgets
-- the squares asked about in a frame
local asked = 0
local real_image = GuiImage
function GuiImage(g, id, ...) if id >= W.ID.MOUSE and id < W.ID.MOUSE + 100 then asked = asked + 1 end; return real_image(g, id, ...) end
local function is() return SB.mouse and (SB.mouse[1] .. ", " .. SB.mouse[2]) or "none" end

step(); inventory_open = true; step(3)
check(SB.mouse[1] == -10000 and SB.mouse[2] == -10000, "the mouse never on the screen yet: far off (" .. is() .. ")")

mouse_at_ui(300, 200); asked = 0; step()
check(SB.mouse[1] == 300 and SB.mouse[2] == 200, "the mouse put at 300, 200 of the interface: found there exactly (" .. is() .. ")")
check(asked > 15 and asked <= 100, "with " .. asked .. " squares asked about, each with an ID of its own")
mouse_at_ui(123.5, 45.25); step()
check(SB.mouse[1] == 123.5 and SB.mouse[2] == 45.25, "and at 123.5, 45.25 (" .. is() .. ")")
mouse_at_ui(400.37, 17.99); step()
check(SB.mouse[1] <= 400.37 and 400.37 - SB.mouse[1] < 1 / 32 and SB.mouse[2] <= 17.99 and 17.99 - SB.mouse[2] < 1 / 32,
  "between the last squares' corners: less than 1/32 off (" .. is() .. ")")
for _, p in ipairs({ { 0, 0 }, { 639.5, 359.5 }, { 0, 359 }, { 639, 0 } }) do
  mouse_at_ui(p[1], p[2]); step()
  check(SB.mouse[1] == p[1] and SB.mouse[2] == p[2], "in a corner of the screen: " .. is())
end
check(W.mouse_in(630, 0, 10, 10) and not W.mouse_in(0, 0, 10, 10), "an area there holds the mouse")

-- off the screen (a drag that leaves the window): still found; far further off: where it was last
mouse_at_ui(-50, 2000); step()
check(SB.mouse[1] == -50 and SB.mouse[2] == 2000, "the mouse off the screen: found there (" .. is() .. ")")
mouse_at_ui(300, 200); step()
mouse_at_ui(-5000, 200); step()
check(SB.mouse[1] == 300 and SB.mouse[2] == 200, "more than 4096 off the screen: where it was last (" .. is() .. ")")

-- nothing else is asked: a game whose position on the screen is in other units, or without
-- these functions at all
mouse_at_ui(210, 99)
InputGetMousePosOnScreen = function() return 9999, 9999 end
DEBUG_GetMouseWorld = function() return 9999, 9999 end
step()
check(SB.mouse[1] == 210 and SB.mouse[2] == 99, "the position on the screen and the place in the world saying something else: not asked (" .. is() .. ")")
InputGetMousePosOnScreen, DEBUG_GetMouseWorld, GameGetCameraPos = nil, nil, nil
mouse_at_ui(211, 98); step()
check(SB.mouse[1] == 211 and SB.mouse[2] == 98, "a game without those functions: the same (" .. is() .. ")")
print("\nall checks passed")
