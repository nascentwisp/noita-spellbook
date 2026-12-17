-- The panel appears as the game's own wand panels do when the inventory opens (asked for in
-- play). All of it fades in: it is drawn inside the game's fade-in for widgets, with the
-- game's own number, started anew each time the panel appears. Its box grows from its
-- middle at the game's pace, is a little larger than its size for a few frames and then
-- has its size: a twentieth larger at the most, as the game's, but never more than 8 across
-- or down (in play the game's twentieth was too much on a large panel).
dofile("tests/support/stubs.lua")
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
local W = SB.widgets
check(APPEAR_STEP_GAME == 0.07 and W.APPEAR_MOST == 8, "the mod's own pace is the game's, 0.07 a frame, and the most the box is larger by is 8")
W.APPEAR_STEP = APPEAR_STEP_GAME   -- (the tests' helpers give the box its size at once)
step()
SB.add("LIGHT_BULLET", -1, 1); SB.add("DAMAGE", -1, 1)
local function names() local o = {}; for i, a in ipairs(anim_log) do o[i] = a[1] end; return table.concat(o, " ") end
local function index(kind, key) for i, w in ipairs(gui_log) do if w[1] == kind and (key == nil or w[2] == key) then return i end end end
local function box() local w = find("panel"); return { x = w[2], y = w[3], w = w[4], h = w[5] } end
local function near(a, b) return math.abs(a - b) < 1e-9 end
-- the inventory opened, and the box of each of the next frames
local function open(frames)
  inventory_open = false; step(2); inventory_open = true
  local o = {}
  for i = 1, frames do step(); o[i] = box() end
  return o
end
-- the value the size is made of, after so many frames
local function value(frames) local t = 0; for _ = 1, frames do t = math.min(1, t + 0.07) end; return t end

-- The fade-in -------------------------------------------------------------------------------------
check(#anim_log == 0, "the inventory closed: no animation is asked for")
inventory_open = true; step()
check(names() == "begin fade end", "the panel's first frame: the game's fade-in, begun and ended once (" .. names() .. ")")
local b, f, e = anim_log[1], anim_log[2], anim_log[3]
check(f[2] == W.ID.APPEAR_FADE and f[3] == 0.1 and f[4] == 0 and f[5] == true, "the game's own speed for its wand panels, 0.1 a frame, started anew")
local i_box, i_title, i_input = index("panel"), index("text", "SPELLBOOK"), index("input")
check(i_box and b.at < i_box and i_box <= e.at, "the panel's box is drawn inside it")
check(i_title and b.at < i_title and i_title <= e.at and i_input > b.at and i_input <= e.at, "and its title and the filter box")
step()
check(names() == "begin fade end" and anim_log[2][5] == false, "the next frame: the fade goes on, not started anew")
step(30)
check(anim_log[2][5] == false, "nor later")
inventory_open = false; step(2)
check(#anim_log == 0, "closed: none")
inventory_open = true; step()
check(anim_log[2][5] == true, "opened again: started anew")

-- The box -----------------------------------------------------------------------------------------
local seen = open(20)
local full = seen[20]
check(near(seen[15].w, full.w) and near(seen[15].h, full.h) and seen[15].x == full.x and seen[15].y == full.y and seen[16].w == full.w,
  "after 15 frames the box has its size and place, exactly: " .. full.w .. " x " .. full.h)
local s1 = math.sqrt(2 * 0.07)
check(near(seen[1].w, full.w * s1) and near(seen[1].h, full.h * s1), "its first frame: the square root of twice 0.07 of its size, as the game's (" .. seen[1].w .. " wide)")
check(near(seen[7].w, full.w * math.sqrt(2 * value(7))) and seen[7].w < full.w, "it grows for 7 frames, the game's way")
for i = 1, 20 do
  if not (near(seen[i].x + seen[i].w / 2, full.x + full.w / 2) and near(seen[i].y + seen[i].h / 2, full.y + full.h / 2)) then
    error("FAIL: frame " .. i .. ": the box is not about its middle")
  end
end
print("ok  in every frame it is about the middle of where it ends up")
-- (the usual panel: a twentieth of its width is less than 8, of its height more)
check(full.w / 20 < 8 and full.h / 20 > 8, "(the usual panel is less than 160 wide and more than 160 tall)")
local wave = math.sin((value(11) - 0.5) * 2 * math.pi)
check(near(seen[11].w, full.w + full.w / 20 * wave) and seen[11].w > full.w, "then it is larger than its size: across by the game's own twentieth, at the most (" .. (seen[11].w - full.w) .. " at frame 11)")
check(near(seen[11].h, full.h + 8 * wave) and seen[11].h - full.h < 8, "down by 8 at the most, not by a twentieth (" .. (seen[11].h - full.h) .. ")")
local most = 0
for i = 8, 14 do most = math.max(most, seen[i].w - full.w); if seen[i].w <= full.w then error("FAIL: frame " .. i .. ": not larger") end end
check(most > 0 and seen[8].w < seen[10].w and seen[14].w < seen[12].w, "larger from frame 8 to 14, most in the middle of them")

-- A large panel: no more than 8 larger, across and down
settings["spellbook.panel_width"] = "500"
seen = open(20)
full = seen[20]
check(full.w >= 500, "(a panel 500 wide)")
local over_w, over_h = 0, 0
for i = 1, 20 do over_w, over_h = math.max(over_w, seen[i].w - full.w), math.max(over_h, seen[i].h - full.h) end
check(over_w > 7 and over_w <= 8 and over_h > 7 and over_h <= 8, "it is never more than 8 larger, across or down (" .. over_w .. ", " .. over_h .. "; a twentieth would be " .. full.w / 20 .. ")")
settings["spellbook.panel_width"] = nil

-- Collapsed, and collapsing while shown -----------------------------------------------------------
SB.set_setting("panel_collapsed", true)
seen = open(20)
check(names() == "begin fade end" and seen[1].w < seen[20].w and near(seen[1].h, seen[20].h * s1), "the collapsed panel appears the same way")
SB.set_setting("panel_collapsed", false); step()
check(anim_log[2][5] == false and box().h > seen[20].h and box().w == seen[20].w, "expanded while shown: nothing starts anew, the box has its size at once")
print("all checks passed")
