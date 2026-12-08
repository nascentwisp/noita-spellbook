-- The panel's right edge can be dragged to make the panel wider or narrower (never narrower than
-- its least width, or wider than the screen), and the width is kept. Its usual width
-- has room for eleven page numbers on one row. Each line of the page list takes the
-- fullest layout that fits: its name in full or short; its numbers on one row 3 apart, then 2
-- apart, then on two rows 3 apart, then 2 apart; with more pages than that, the arrows.
dofile("tests/support/stubs.lua")
dofile("tests/support/game_sizes.lua")
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
print = function() end
local function ok(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local W = SB.widgets
settings["spellbook.show_unowned"] = true
settings["spellbook.panel_height"] = "300"   -- (tall enough for every line: the list doesn't scroll)
step(); inventory_open = true; step(3)
local function panel() return find("panel") end
local function edge() for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] == W.ID.RESIZE_EDGE then return w end end end

-- to begin with: its usual width, the names in full and every type's numbers on one row; with
-- the Sampo in the row (14 spells to a page), Projectile modifiers' eleven too, 3 apart
local p = panel()
ok(p[4] == 124 and p[2] + 124 + 2 == 513 and find("button", "Static projectiles") and find("button", "Projectile modifiers"),
  "to begin with the panel is 124 wide, its border ending at x 513, the names in full")
ok(page_numbers("Projectile modifiers", "Multicasts") == "0 1 2 3 4 5 6 7 8 9", "Projectile modifiers' ten numbers on one row")
local sampo = new_entity("sampo", INV_FULL)
add_comp(sampo, "ItemComponent", { uses_remaining = -1, inventory_slot = { 15, 0 } })
step(4)
local with_sampo, sn = page_numbers("Projectile modifiers", "Multicasts")
ok(#SB.layout().by_type[2] == 11 and with_sampo == "0 1 2 3 4 5 6 7 8 9 10" and sn[3][3] - sn[2][3] == 6 + 3
  and sn[10][3] + 10 <= p[2] + 124, "with the Sampo: its eleven on one row, 3 apart, the 10 inside the panel")
EntityKill(sampo); step(4)
ok(#SB.layout().by_type[2] == 10, "(the Sampo gone again: ten pages)")

-- made as narrow as it goes: its least width
SB.set_setting("panel_width", "0"); step(2)
p = panel()
local x0, y0 = p[2], p[3]
ok(p[4] == 85 and find("button", "Projectiles") and find("button", "Static proj.") and find("button", "Proj. modifiers"),
  "at its least width, 85 (as wide as its widest box needs, 1 more than Proj. modifiers beside a card): the two longest names short")
ok(page_numbers("Projectiles", "Static proj.") == "0 1 2 3 4 5 6 | 7 8" and page_numbers("Proj. modifiers", "Multicasts") == "0 1 2 3 4 5 6 | 7 8 9",
  "Projectiles' and Proj. modifiers' numbers on two rows")
-- at its least height the list shows its first line, whatever that line's height: two rows of
-- numbers here, one row once the panel is wide enough for them
SB.set_setting("panel_height", "1"); step(2)
-- (the top part 74; a line 20, or 29 with a second row of numbers, and 4 more above the first;
-- the border's line under the list is 1 past the panel's area)
ok(panel()[5] == 74 + 29 + 4 - 1, "its least height at this width: room for the first line with its two rows of numbers")
SB.set_setting("panel_width", "200"); step(2)
ok(panel()[5] == 74 + 20 + 4 - 1, "wider, the first line's numbers on one row: its least height is that line's, 9 less")
SB.set_setting("panel_width", "0"); SB.set_setting("panel_height", "300"); step(2)

-- the mouse on its right edge: the edge lights up, and a press there isn't one in the inventory
ok(not edge(), "the edge isn't lit")
hover_none(); mouse_at_ui(x0 + 85 + 1, y0 + 60); step(2)
ok(edge() and edge()[3] == x0 + 85 and SB.hover_ui == true, "the mouse on the right edge: it lights up")

-- dragged 17 to the right: 102 wide, the left edge where it was
mouse_down = true; step()
mouse_at_ui(x0 + 85 + 1 + 17, y0 + 60); step()
p = panel()
ok(p[4] == 102 and p[2] == x0 and p[3] == y0, "dragged 17 right: 102 wide, its left edge where it was")
ok(find_label("Static projectiles") and find_label("Projectile modifiers") and not find_label("Proj. modifiers"), "the names in full")
local mod, mn = page_numbers("Projectile modifiers", "Multicasts")
local proj, pn = page_numbers("Projectiles", "Static projectiles")
ok(mod == "0 1 2 3 4 5 6 7 8 9" and mn[3][3] - mn[2][3] == 6 + 2, "Projectile modifiers' ten numbers on one row, 2 apart")
ok(proj == "0 1 2 3 4 5 6 7 8" and pn[3][3] - pn[2][3] == 6 + 3, "Projectiles' nine on one row, 3 apart")
ok(settings["spellbook.panel_width"] == "0" and edge(), "not kept while the button is held; the edge stays lit")

-- 9 more: 111, where the ten numbers fit 3 apart
mouse_at_ui(x0 + 85 + 1 + 26, y0 + 60); step()
mod, mn = page_numbers("Projectile modifiers", "Multicasts")
ok(panel()[4] == 111 and mod == "0 1 2 3 4 5 6 7 8 9" and mn[3][3] - mn[2][3] == 6 + 3, "at 111 wide: 3 apart")
mouse_down = false; step()
ok(settings["spellbook.panel_width"] == "111" and settings["spellbook.panel_pos"] == x0 .. "," .. y0,
  "let go: the width is kept, and the panel's place with it")
mouse_at_ui(100, 300); step(2)
ok(panel()[4] == 111 and panel()[2] == x0 and not edge(), "the mouse away: it stays 111 wide, the edge dark again")
inventory_open = false; step(2); inventory_open = true; step(3)
ok(panel()[4] == 111, "inventory closed and opened: still 111 wide")

-- dragged far left: it stops at its least width; far right: at the screen's width
mouse_at_ui(x0 + 111 + 2, y0 + 30); step(2); mouse_down = true; step()
mouse_at_ui(x0 + 20, y0 + 30); step()
ok(panel()[4] == 85 and find_label("Proj. modifiers") and page_numbers("Proj. modifiers", "Multicasts") == "0 1 2 3 4 5 6 | 7 8 9",
  "dragged left past its least width: 85, as to begin with")
local mark
for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] == W.ID.CURSOR_MARK then mark = w end end
ok(edge() and mark and mark[2]:find("resize_across") and mark[3] == x0 + 20 - 6.5,
  "the mouse left of the edge it is dragging: the edge stays lit and the marker stays at the mouse")
mouse_at_ui(x0 + 2000, y0 + 30); step()
ok(panel()[4] == 640 - 4, "dragged far right: as wide as the screen at most")
mouse_at_ui(x0 + 85 + 2, y0 + 30); step()
mouse_down = false; step()
ok(settings["spellbook.panel_width"] == "85" and panel()[4] == 85, "let go at 85: kept")
mouse_at_ui(100, 300); step(2)

-- a line with more pages: two rows 2 apart, then the arrows; a wider panel has room for numbers.
-- (Passives alone, with a slot for each of 195 copies of one spell that differ in uses: 13 pages)
settings["spellbook.show_unowned"], settings["spellbook.group_uses"] = false, false
for u = 1, 195 do SB.add("S7_1", u, 1) end; step(4)
local cop, cn = page_numbers("Passives")
ok(#SB.layout().by_type[7] == 13 and cop == "0 1 2 3 4 5 6 | 7 8 9 10 11 12" and cn[3][3] - cn[2][3] == 6 + 2,
  "13 pages at 85 wide: two rows, 2 apart: " .. cop)
SB.add("S7_1", 196, 1); step(4)
ok(#SB.layout().by_type[7] == 14 and page_numbers("Passives") == "" and find("button", ">") and find("text", "/13"),
  "14 pages: too many for two rows: the arrows")
local last = find("button", "\194\187")
ok(last and last[3] + 6 <= x0 + 85 - 3, "they end inside the panel")
SB.set_setting("panel_width", "225"); step(2)
cop = page_numbers("Passives")
ok(panel()[4] == 225 and cop == "0 1 2 3 4 5 6 7 8 9 10 11 12 13" and not find("button", ">"), "at 225 wide: its numbers on one row")

-- collapsed: the edge can't be dragged
SB.set_panel_collapsed(PLAYER, true); step(2)
p = panel()
mouse_at_ui(p[2] + p[4] + 1, p[3] + 5); step(2)
ok(not edge() and p[4] == 225, "collapsed: as wide, and its edge doesn't light up")
io.write("\nall checks passed\n")
