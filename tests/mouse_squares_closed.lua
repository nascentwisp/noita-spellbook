-- The squares the mouse is looked for with are in a GUI of their own. Its frame is started
-- every frame, also with the inventory closed, when no square is drawn: seen in play, a GUI
-- whose frame isn't started keeps what it drew last, and with a square as big as the screen
-- left under the mouse a left click did nothing while the inventory was closed (no wand
-- fired), in every run.
dofile("tests/support/stubs.lua")
local guis, started, squares = 0, {}, 0
local real_start, real_image = GuiStartFrame, GuiImage
function GuiCreate() guis = guis + 1; return guis end
function GuiStartFrame(g) started[g] = (started[g] or 0) + 1; if g == 1 then real_start(g) end end
function GuiImage(g, id, ...) if id >= 8000 and id < 8100 then squares = squares + 1 end; return real_image(g, id, ...) end
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")

step(); inventory_open = true; mouse_at_ui(300, 200); step(3)
check(guis == 2 and squares > 0 and SB.mouse[1] == 300, "the inventory open: the squares are drawn in a second GUI (" .. squares .. " so far)")
started, squares = {}, 0
step(5)
check(started[2] == 5 and started[1] == 5, "each GUI's frame is started once a frame while it is open (" .. tostring(started[2]) .. " of 5)")

inventory_open = false; step()
started, squares = {}, 0
step(5)
check(squares == 0, "the inventory closed: no square is drawn")
check(started[2] == 5, "and the squares' GUI still has its frame started every frame, so none stays from before (" .. tostring(started[2]) .. " of 5)")

-- the game paused (the pause screen): the same
started = {}
OnPausedChanged(true, false); step_paused(3)
check(started[2] == 3, "on the pause screen too (" .. tostring(started[2]) .. " of 3)")
OnPausedChanged(false, false)
print("\nall checks passed")
