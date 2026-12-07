-- The panel has a fixed height: its usual height has room for the eight spell types' lines, and
-- the search box stays at its bottom. With more lines than fit, the page list scrolls, smoothly
-- and by pixels: lines can be partly in view, what is out of view hidden behind the panel's top
-- and bottom parts, which are solid black (the list's own background is partly see-through),
-- each with a thin divider at the list's edge.
-- The panel is then wider by a gutter for the scroll bar. The list scrolls
-- by itself to the line of a page just selected (and stays where it is when a line goes away);
-- the scroll bar's thumb scrolls it, and so does the mouse wheel while the panel has focus (from
-- a press on it until a press elsewhere; its border and title bar are then brighter), when the
-- wheel doesn't change the item held. The bottom edge resizes the panel's height, and the corner
-- both its width and height, and the title bar moves it, each with a marker centred on the mouse.
dofile("tests/support/stubs.lua")
dofile("tests/support/game_sizes.lua")
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
print = function() end
local function ok(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local W = SB.widgets
settings["spellbook.hide_unowned"] = false
step(); inventory_open = true; step(3)
local function panel() return find("panel") end
local function image(id) for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] == id then return w end end end
local function thumb() return image(W.ID.SCROLL_THUMB) end
local function search_y() return find("text", "Search spells...")[4] end
local LINES = { "Projectiles", "Static projectiles", "Projectile modifiers", "Multicasts", "Materials", "Other", "Utility", "Passives", "Copies" }
local function shown()   -- which lines' names are drawn, as "1-8"
  local first, last
  for i, l in ipairs(LINES) do if find_label(l) then first = first or i; last = i end end
  return tostring(first) .. "-" .. tostring(last)
end
local function scroll_to(n) SB.ui.list_goal, SB.ui.list_scroll = n, n; step() end
local SETTLE = 16   -- frames for a scroll to arrive
local function press(x, y) mouse_at_ui(x, y); step(); mouse_down = true; step(); mouse_down = false; step() end
local function marker() return image(W.ID.CURSOR_MARK) end

-- its usual height: the eight lines fit exactly, with no scroll bar; the search box at the bottom
local p = panel()
local picture = io.open(MOD_ROOT .. tostring(p.sprite):gsub("^mods/spellbook/", ""), "rb")
ok(p.sprite == "mods/spellbook/files/panel.png" and picture and p.sprite_highlight == p.sprite and p.alpha == 1,
  "its background is the mod's own picture (see-through inside), the same with the mouse on it")
picture:close()
local x0, y0, w0 = p[2], p[3], p[4]
local top = y0 + 41
ok(p[5] == 41 + 8 * 20 + 17 and shown() == "1-8" and not thumb(), "its usual height, 218: the eight lines fit, with no scroll bar")
-- its top part (the title bar and the boxes) and its bottom part (the search box) are solid
-- black, out to the border's line, also while the list doesn't scroll; a divider on each, at
-- the list's edge, is a line of the border's tan from one side of the border to the other
local function part(id, color)   -- x, y, width, height, and whether it is that colour, solid
  local c = image(id)
  if not c then return "none" end
  local right = c[5] == 1 and c.color[1] == color[1] and c.color[2] == color[2] and c.color[3] == color[3]
  return table.concat({ c[3], c[4], c.sx * 20, c.sy * 20, tostring(right) }, " ")
end
local BLACK, TAN = { 0, 0, 0 }, { 148 / 255, 128 / 255, 100 / 255 }
local function is(id, color, x, y, w, h) return part(id, color) == table.concat({ x, y, w, h, "true" }, " ") end
ok(is(W.ID.COVER, BLACK, x0 - 1, y0 - 1, w0 + 2, 42), "the top part is solid black: " .. part(W.ID.COVER, BLACK))
ok(is(W.ID.COVER + 1, BLACK, x0 - 1, top + 160, w0 + 2, 18), "the bottom part is solid black: " .. part(W.ID.COVER + 1, BLACK))
ok(is(W.ID.DIVIDER, TAN, x0 - 1, top - 1, w0 + 2, 1) and image(W.ID.DIVIDER).z < image(W.ID.COVER).z,
  "a divider in the top part's last row, in front of it: " .. part(W.ID.DIVIDER, TAN))
ok(is(W.ID.DIVIDER + 1, TAN, x0 - 1, top + 160, w0 + 2, 1) and image(W.ID.DIVIDER + 1).z < image(W.ID.COVER + 1).z,
  "a divider in the bottom part's first row, in front of it: " .. part(W.ID.DIVIDER + 1, TAN))
ok(label_y("Projectiles") == top and label_y("Passives") == top + 7 * 20 + 5 and search_y() == y0 + 218 - 17 + 3,
  "the list starts under the top part, and the search box is at the panel's bottom, 2 under its divider")

-- fewer lines: the panel is as tall, the search box where it was
settings["spellbook.hide_unowned"] = true; SB.add("S0_1", -1, 1); step(4)
ok(panel()[5] == 218 and shown() == "1-1" and search_y() == y0 + 218 - 17 + 3, "with one line: as tall, the search box in the same place")
settings["spellbook.hide_unowned"] = false; step(4)

-- a ninth line (the copies of a spell): the list scrolls to it, smoothly, with a scroll bar in
-- a gutter of its own
SB.show_copies(PLAYER, "S0_1"); step()
ok(label_y("Projectiles") == top - 7, "copies opened: nine lines don't fit: the list starts to move (7 of 20 after a frame)")
step(SETTLE)
p = panel()
ok(p[5] == 218 and shown() == "2-9" and SB.selected == "9:1" and label_y("Static projectiles") == top,
  "then it has scrolled a line down: the Copies line is in view, the first line out of it")
ok(p[4] == w0 + 4 and p[2] == x0 and find("panel")[2] == x0, "the panel is 4 wider, on its right, for the scroll bar")
local t = thumb()
ok(t and image(W.ID.SCROLL_TRACK) and t[3] == x0 + w0 + 1 and t[4] == top + 18,
  "the scroll bar in that gutter, clear of the list, its thumb at the bottom")

-- part of a line in view: what is out of view is behind the top or the bottom part
scroll_to(10)
local name, cover, cover2 = find("button", "Projectiles"), image(W.ID.COVER), image(W.ID.COVER + 1)
ok(name and name[4] == top - 10, "scrolled 10: the first line is half in view, drawn 10 above the list's top")
ok(is(W.ID.COVER, BLACK, x0 - 1, y0 - 1, w0 + 4 + 2, 42) and cover.z < name.z and is(W.ID.DIVIDER, TAN, x0 - 1, top - 1, w0 + 4 + 2, 1),
  "the top part and its divider, as wide as the panel with its gutter, are in front of the list: " .. part(W.ID.COVER, BLACK))
ok(cover2 and cover2[4] == top + 160 and find("text", "SPELLBOOK").z < cover.z and find("text", "Search spells...").z < cover2.z,
  "the bottom part too; the title and the search box are in front of them")
ok(image(W.ID.ROW_CARD + 9) and image(W.ID.ROW_CARD + 9)[4] == top + 150, "the last line half in view too")
scroll_to(1)
ok(not image(W.ID.ROW_CARD + 9) and not find("button", "Copies"), "scrolled 1: the last line's card would show past the cover, so it isn't drawn yet")
scroll_to(3)
ok(image(W.ID.ROW_CARD + 9) and not find("button", "Copies"), "scrolled 3: its card is drawn (what is out of view fits behind the cover), its name not yet in view")

-- a button partly hidden is only clicked with the mouse in the list
scroll_to(15)
local one = find("button", "1")
ok(one[4] == top - 6, "(scrolled 15: the first line's numbers are half hidden)")
hover_none(); mouse_at_ui(one[3] + 2, top - 3); click = { match = "1" }; step()
ok(SB.selected == "9:1", "a click on the hidden part of a number does nothing")
click = nil; mouse_at_ui(one[3] + 2, top + 2); click = { match = "1" }; step(4)
ok(SB.selected == "0:2", "a click on the part in view selects its page")
mouse_at_ui(50, 300); step(SETTLE)
ok(shown() == "1-8" and not thumb() and panel()[4] == w0, "(the copies closed: eight lines again, no scroll bar, the panel its own width)")

-- focus: a press on the panel gives it, a press anywhere else takes it away. With it the
-- panel's border and title bar are brighter, and the mouse wheel scrolls the list, a line a notch
local function title() return image(W.ID.TITLE_BAR) end
local function edges() local n = 0; for i = 0, 3 do if image(W.ID.FOCUS_EDGE + i) then n = n + 1 end end return n end
SB.show_copies(PLAYER, "S0_1"); step(SETTLE)
ok(shown() == "2-9", "(copies opened again: scrolled to the Copies line)")
mouse_at_ui(x0 + 100, y0 + 20); step(2)
ok(not SB.ui.panel_focus and edges() == 0 and title()[5] == 0.22 and find("text", "SPELLBOOK").color[1] == 0.8,
  "the mouse over the panel, no press: no focus; its border and title bar as usual")
wheel = -1; step(); wheel = 0; step(SETTLE)
ok(shown() == "2-9", "a notch up without focus, the mouse over the panel: nothing")
press(x0 + 100, y0 + 20)   -- (beside the boxes: on no button)
local e = image(W.ID.FOCUS_EDGE)
ok(SB.ui.panel_focus == true and edges() == 4 and e[3] == x0 - 2 and e[4] == y0 - 2 and e.color[1] == 0.95,
  "a press on the panel: it has focus, and a brighter line is drawn over its border")
ok(title()[5] == 0.45 and find("text", "SPELLBOOK").color[1] == 1 and image(W.ID.TITLE_LINE)[5] == 1, "its title bar is stronger, the title white")
mouse_at_ui(50, 300); step()
ok(SB.ui.panel_focus == true and edges() == 4, "the mouse moved off the panel: it keeps focus")
wheel = -1; step(); wheel = 0; step(SETTLE)
ok(shown() == "1-8" and thumb()[4] == top, "a notch up with focus, wherever the mouse is: back to the first line, the thumb at the top")
wheel = -1; step(); wheel = 0; step(SETTLE)
ok(shown() == "1-8" and label_y("Projectiles") == top, "another notch up: it stays there")
press(50, 300)
ok(not SB.ui.panel_focus and edges() == 0 and title()[5] == 0.22, "a press elsewhere: no focus, the border and title bar as usual again")
wheel = 1; step(); wheel = 0; step(SETTLE)
ok(shown() == "1-8", "a notch down without focus: nothing")
right_down = true; mouse_at_ui(x0 + 100, y0 + 20); step(); right_down = false; step()
ok(SB.ui.panel_focus == true, "a press of the right button on the panel gives focus too")
inventory_open = false; step(2); inventory_open = true; step(3)
ok(not SB.ui.panel_focus and edges() == 0, "the inventory closed and opened: no focus")

-- with focus, the wheel doesn't change the item held: what the game did with it is undone
local inv2 = comps[INV2].f
local flask = new_entity("flask", nil)
inv2.mActiveItem = WAND
press(x0 + 100, y0 + 20); step()
wheel = 1; step(); wheel = 0
inv2.mActiveItem = flask   -- (the game holds the next item)
step()
ok(inv2.mActiveItem == WAND and inv2.mActualActiveItem == 0, "a notch with focus, and the game held another item: the one held before is held again")
step(SETTLE)
inv2.mActiveItem = flask; step(3)
ok(inv2.mActiveItem == flask, "the held item changed with no turn of the wheel (a number key): left alone")
press(50, 300); step()
inv2.mActiveItem = WAND
wheel = 1; step(); wheel = 0; inv2.mActiveItem = flask; step(3)
ok(inv2.mActiveItem == flask, "the wheel without focus: the game's change stays")

-- selecting a page whose line isn't in view brings it into view (a shorter panel: six lines fit)
SB.switch_page(PLAYER, "0:1"); step(4)   -- (the copies close)
SB.set_setting("panel_height", tostring(41 + 120 + 17)); step(SETTLE)
ok(panel()[5] == 178 and shown() == "1-6" and thumb(), "(178 tall: six of the eight lines fit)")
SB.switch_page(PLAYER, "7:1"); step()
ok(label_y("Static projectiles") == top + 20 - 14, "Passives selected: the list is on its way down (14 of 40 after a frame)")
step(SETTLE)
ok(shown() == "3-8" and label_y("Passives") == top + 120 - 20 + 5, "then the Passives line is in view, at the bottom")
SB.switch_page(PLAYER, "1:1"); step(SETTLE)
ok(shown() == "2-7" and label_y("Static projectiles") == top, "Static projectiles selected: scrolled up just far enough")

-- a line that goes away leaves the list where it is: at its end, if it was scrolled there to
-- show that line (not back up to the selected page's line)
SB.show_copies(PLAYER, "S0_1"); step(SETTLE)
ok(shown() == "4-9", "(copies opened: scrolled to the end, to the Copies line)")
SB.switch_page(PLAYER, "1:1"); step(SETTLE)
ok(shown() == "3-8" and label_y("Passives") == top + 105 and SB.selected == "1:1",
  "the copies closed, Static projectiles selected again: the list stays at its end, that line out of view")

-- the thumb dragged: the list follows at once; the bar lights up under the mouse
t = thumb()
mouse_at_ui(x0 + w0 + 2, t[4] + 3); step(2)
ok(thumb().color and thumb().color[3] == W.VIEW[3] and SB.hover_ui == true, "the mouse on the scroll bar: the thumb lights up")
mouse_down = true; step()
mouse_at_ui(x0 + w0 + 2, top - 30); step()
ok(shown() == "1-6" and thumb()[4] == top and label_y("Projectiles") == top, "the thumb dragged to the top: the first line at the top, at once")
mouse_at_ui(x0 + w0 + 2, top + 300); step()
ok(shown() == "3-8" and label_y("Passives") == top + 105, "dragged to the bottom: the last line at the bottom")
mouse_at_ui(x0 + w0 + 2, top + 16); step()   -- (the thumb, held 3 below its top, 13 down its 30 of travel)
local half = label_y("Projectile modifiers")
ok(half and half ~= top and (half - top) % 20 ~= 0, "dragged part of the way: the lines stop wherever the thumb is, not on a whole line")
mouse_down = false; step(2)
mouse_at_ui(50, 300); step(2)
ok(label_y("Projectile modifiers") == half and SB.selected == "1:1", "let go: it stays there, and no page was selected by the drag")
settings["spellbook.panel_height"] = nil; settings["spellbook.panel_pos"] = nil
SB.show_copies(PLAYER, "S0_1"); step(SETTLE)

-- the title bar: the marker for moving the panel, centred on the mouse (15 x 15); not on its arrow
ok(not marker(), "(the mouse off the panel: no marker)")
hover_label, hover_xy = HB, { x0, y0 }; mouse_at_ui(x0 + 5, y0 + 6); step(2)
ok(marker() and marker()[2]:find("move.png") and marker()[3] == x0 + 5 - 7.5 and marker()[4] == y0 + 6 - 7.5,
  "the mouse on the title bar: the four-way marker, centred on the mouse")
hover_xy = { x0 + w0 + 4 - 13, y0 }; mouse_at_ui(x0 + w0 - 5, y0 + 6); step(2)
ok(not marker(), "on the arrow that collapses the panel: no marker")
hover_none(); mouse_at_ui(50, 300); step(2)

-- the bottom edge: lit under the mouse, with a marker centred on the mouse; dragged down, the
-- panel is taller and the nine lines fit
local function bottom_edge() return image(W.ID.RESIZE_EDGE + 1) end
local function right_edge() return image(W.ID.RESIZE_EDGE) end
ok(panel()[5] == 218 and panel()[4] == w0 + 4 and not bottom_edge() and not marker(), "(its usual height again, scrolling; the bottom edge isn't lit)")
mouse_at_ui(x0 + 40, y0 + 218 + 1); step(2)
ok(bottom_edge() and not right_edge() and marker() and marker()[2]:find("resize_down") and marker()[3] == x0 + 40 - 3.5 and marker()[4] == y0 + 219 - 6.5,
  "the mouse on the bottom edge: it lights up, with the up-and-down marker centred on the mouse (7 x 13)")
mouse_down = true; step()
mouse_at_ui(x0 + 40, y0 + 218 + 1 + 20); step()
ok(panel()[5] == 238 and panel()[4] == w0 and shown() == "1-9" and not thumb(), "dragged 20 down: 238 tall: the nine lines fit, no scroll bar, the panel its own width")
ok(search_y() == y0 + 238 - 17 + 3 and settings["spellbook.panel_height"] == nil, "the search box at the new bottom; not kept while the button is held")
mouse_down = false; step()
ok(settings["spellbook.panel_height"] == "238" and settings["spellbook.panel_pos"] == x0 .. "," .. y0 and settings["spellbook.panel_width"] == nil,
  "let go: the height is kept, and the panel's place; the width isn't touched")
mouse_at_ui(50, 300); step(2)
inventory_open = false; step(2); inventory_open = true; step(3)
ok(panel()[5] == 238, "inventory closed and opened: still 238 tall")

-- the right edge by itself still changes only the width
mouse_at_ui(x0 + w0 + 1, y0 + 60); step(2)
ok(right_edge() and not bottom_edge() and marker()[2]:find("resize_across"), "the mouse on the right edge: only it lights up, with the across marker")

-- the corner: both edges light up, the slanted marker; dragged, both sizes change
mouse_at_ui(x0 + w0 + 1, y0 + 238 - 3); step(2)
ok(right_edge() and bottom_edge() and marker()[2]:find("resize_both"), "the right edge near the bottom corner: both light up, with the slanted marker")
mouse_at_ui(x0 + w0 - 3, y0 + 238 + 1); step(2)
ok(right_edge() and bottom_edge() and marker()[2]:find("resize_both"), "the bottom edge near the corner: the same")
mouse_down = true; step()
mouse_at_ui(x0 + w0 - 3 + 10, y0 + 238 + 1 - 30); step()
ok(panel()[4] == w0 + 10 + 4 and panel()[5] == 208 and thumb(), "dragged 10 right and 30 up: 10 wider (and the gutter, as the list scrolls again), 30 shorter")
mouse_at_ui(x0 + w0 - 3 + 10, y0 - 500); step()
ok(panel()[5] == 41 + 20 + 17, "dragged far up: it stops at its least height: room in the list for its first line (20 tall) and no more")
mouse_at_ui(x0 + w0 - 3 + 10, y0 + 3000); step()
ok(panel()[5] == 360 - 4, "dragged far down: at most the screen's height")
mouse_at_ui(x0 + w0 - 3 + 10, y0 + 238 + 1 - 30); step()
mouse_down = false; step()
ok(settings["spellbook.panel_width"] == tostring(w0 + 10) and settings["spellbook.panel_height"] == "208", "let go: both are kept, the width without the gutter")
mouse_at_ui(50, 300); step(2)

-- collapsed: only the title bar, whatever the height; expanded again, as tall as before
SB.set_panel_collapsed(PLAYER, true); step(2)
ok(panel()[5] == 14 and panel()[4] == w0 + 10 + 4 and not thumb(), "collapsed: just the title bar, as wide as the panel was: the scroll bar's gutter is kept")
mouse_at_ui(x0 + 40, y0 + 14 + 1); step(2)
ok(not bottom_edge() and not marker(), "and its bottom edge doesn't light up")
SB.set_panel_collapsed(PLAYER, false); step(2)
ok(panel()[5] == 208 and panel()[4] == w0 + 10 + 4 and thumb(), "expanded: 208 tall again, as wide, the scroll bar back")
SB.switch_page(PLAYER, "0:1"); SB.set_setting("panel_height", "300"); step(4)
ok(panel()[4] == w0 + 10 and not thumb(), "(the copies closed and the panel made taller: no scroll bar, no gutter)")
SB.set_panel_collapsed(PLAYER, true); step(2)
ok(panel()[4] == w0 + 10, "collapsed with no scroll bar: no gutter")
io.write("\nall checks passed\n")
