-- The panel appears as the game's own wand panels do when the inventory opens (asked for in
-- play): its drawing is inside the game's two animations for widgets, with the game's own
-- numbers, started anew each time the panel appears. A fade-in for all of it, and a scale-in
-- with a small overshoot, which the game applies to the panel's boxed background only.
dofile("tests/support/stubs.lua")
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
step()
SB.add("LIGHT_BULLET", -1, 1); SB.add("DAMAGE", -1, 1)
local W = SB.widgets
local function names() local o = {}; for i, a in ipairs(anim_log) do o[i] = a[1] end; return table.concat(o, " ") end
local function index(kind, key) for i, w in ipairs(gui_log) do if w[1] == kind and (key == nil or w[2] == key) then return i end end end

check(#anim_log == 0, "the inventory closed: no animation is asked for")
inventory_open = true; step()
check(names() == "begin fade scale end", "the panel's first frame: the game's animations, begun and ended once (" .. names() .. ")")
local b, f, s, e = anim_log[1], anim_log[2], anim_log[3], anim_log[4]
check(f[2] == W.ID.APPEAR_FADE and f[3] == 0.1 and f[4] == 0 and f[5] == true, "the fade-in: the game's own speed for its wand panels, 0.1 a frame, started anew")
check(s[2] == W.ID.APPEAR_SCALE and s[3] == 0.07 and s[4] == true, "the scale-in: the game's own 0.07 a frame, started anew")
check(W.ID.APPEAR_FADE ~= W.ID.APPEAR_SCALE, "each has an ID of its own")
local box, title = index("panel"), index("text", "SPELLBOOK")
check(box and b.at < box and box <= e.at, "the panel's boxed background is drawn inside them")
check(title and b.at < title and title <= e.at, "and its title")
check(index("input") > b.at and index("input") <= e.at, "and the filter box")

step()
check(names() == "begin fade scale end" and anim_log[2][5] == false and anim_log[3][4] == false, "the next frame: the same animations go on, not started anew (" .. names() .. ", " .. tostring(anim_log[2] and anim_log[2][5]) .. ")")
step(30)
check(anim_log[2][5] == false and anim_log[3][4] == false, "nor later")

-- closed and opened again: they start anew
inventory_open = false; step(2)
check(#anim_log == 0, "closed: none")
inventory_open = true; step()
check(anim_log[2][5] == true and anim_log[3][4] == true, "opened again: started anew")
step()
check(anim_log[2][5] == false, "and go on")

-- collapsed to its title bar: the same, and the animations are ended
SB.set_setting("panel_collapsed", true)
inventory_open = false; step(2); inventory_open = true; step()
check(names() == "begin fade scale end" and anim_log[2][5] == true, "the collapsed panel appears the same way (" .. names() .. ")")
-- collapsing and expanding while it is shown starts nothing anew
SB.set_setting("panel_collapsed", false); step()
check(names() == "begin fade scale end" and anim_log[2][5] == false, "expanded while shown: nothing starts anew")
print("all checks passed")
