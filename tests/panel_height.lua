-- The panel has a fixed height: its usual height has room for the eight spell types' lines, and
-- the search box stays at its bottom. With more lines than fit, the page list shows the whole
-- lines that fit and a scroll bar, and scrolls by itself to the line whose page was just
-- selected; the mouse wheel and the scroll bar's thumb scroll it too. The bottom edge resizes
-- the panel's height, and the corner both its width and height, with a marker beside the mouse.
dofile("tests/stubs.lua")
dofile("tests/game_sizes.lua")
dofile(MOD_ROOT .. "init.lua")
dofile("tests/helpers.lua")
print = function() end
local function ok(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local W = SB.widgets
settings["spellbook.hide_unowned"] = false
step(); inventory_open = true; step(3)
local function panel() return find("panel") end
local function image(id) for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] == id then return w end end end
local function thumb() return image(W.ID.SCROLL_THUMB) end
local function search_y() return find("text", "Search...")[4] end
local LINES = { "Projectiles", "Static projectiles", "Projectile modifiers", "Multicasts", "Materials", "Other", "Utility", "Passives", "Copies" }
local function shown()   -- which lines' names are drawn, as "1-8"
  local first, last
  for i, l in ipairs(LINES) do if find("button", l) then first = first or i; last = i end end
  return tostring(first) .. "-" .. tostring(last)
end

-- its usual height: the eight lines fit exactly, with no scroll bar; the search box at the bottom
local p = panel()
local x0, y0, w0 = p[2], p[3], p[4]
ok(p[5] == 41 + 8 * 20 + 17 and shown() == "1-8" and not thumb(), "its usual height, 218: the eight lines fit, with no scroll bar")
ok(label_y("Projectiles") == y0 + 41 and label_y("Passives") == y0 + 41 + 7 * 20 + 5 and search_y() == y0 + 218 - 17 + 3,
  "the list starts under the two boxes, and the search box is at the panel's bottom")

-- fewer lines: the panel is as tall, the search box where it was
settings["spellbook.hide_unowned"] = true; SB.add("S0_1", -1, 1); step(4)
ok(panel()[5] == 218 and shown() == "1-1" and search_y() == y0 + 218 - 17 + 3, "with one line: as tall, the search box in the same place")
settings["spellbook.hide_unowned"] = false; step(4)

-- a ninth line (the copies of a spell): the list scrolls to it, with a scroll bar
SB.show_copies(PLAYER, "S0_1"); step(4)
local t = thumb()
ok(panel()[5] == 218 and shown() == "2-9" and SB.selected == "9:1", "copies opened: nine lines don't fit: the list has scrolled down to the Copies line")
ok(t and image(W.ID.SCROLL_TRACK) and t[3] == x0 + w0 - 2 and t[4] + 160 * 160 / 180 >= y0 + 41 + 160 - 2,
  "a scroll bar in the panel's right padding, its thumb at the bottom")
ok(label_y("Static projectiles") == y0 + 41, "the first line shown starts where the list starts")

-- the mouse wheel over the panel scrolls a line a notch; off the panel it doesn't
hover_none(); mouse_at_ui(x0 + 30, y0 + 100); step()
wheel = -1; step(); wheel = 0; step()
ok(shown() == "1-8" and thumb()[4] == y0 + 41, "a notch up over the panel: back to the first line, the thumb at the top")
wheel = -1; step(); wheel = 0; step()
ok(shown() == "1-8", "another notch up: it stays at the first line")
mouse_at_ui(50, 300); step()
wheel = 1; step(); wheel = 0; step()
ok(shown() == "1-8", "a notch down with the mouse off the panel: nothing")

-- selecting a page whose line isn't shown brings it into view
mouse_at_ui(x0 + 30, y0 + 100); step(); wheel = 1; step(); wheel = 0; step()
ok(shown() == "2-9", "(a notch down: scrolled to the end)")
mouse_at_ui(50, 300); step()
SB.switch_page(PLAYER, "0:1"); step(4)
ok(shown() == "1-8" and SB.copies_of == nil or shown() == "1-8", "Projectiles 0 selected: its line is in view again")
SB.show_copies(PLAYER, "S0_1"); step(4)
ok(shown() == "2-9", "(copies opened again: scrolled to the Copies line)")

-- the thumb dragged up: the list follows; the bar lights up under the mouse
t = thumb()
mouse_at_ui(x0 + w0 - 1, t[4] + 3); step(2)
ok(thumb().color and thumb().color[3] == W.VIEW[3] and SB.hover_ui == true, "the mouse on the scroll bar: the thumb lights up")
mouse_down = true; step()
mouse_at_ui(x0 + w0 - 1, y0 + 41 - 30); step()
ok(shown() == "1-8" and thumb()[4] == y0 + 41, "the thumb dragged to the top: the first line shown")
mouse_at_ui(x0 + w0 - 1, y0 + 41 + 300); step()
ok(shown() == "2-9", "dragged to the bottom: the last line shown")
mouse_down = false; step(2)
mouse_at_ui(50, 300); step(2)
ok(shown() == "2-9" and SB.selected == "9:1", "let go: it stays there, and no page was selected by the drag")

-- the bottom edge: lit under the mouse, with a marker beside the mouse; dragged down, the panel
-- is taller and the nine lines fit
local function bottom_edge() return image(W.ID.RESIZE_EDGE + 1) end
local function right_edge() return image(W.ID.RESIZE_EDGE) end
local function marker() return image(W.ID.RESIZE_MARK) end
ok(not bottom_edge() and not marker(), "the bottom edge isn't lit")
mouse_at_ui(x0 + 40, y0 + 218 + 1); step(2)
ok(bottom_edge() and not right_edge() and marker() and marker()[2]:find("resize_down") and marker()[3] == x0 + 40 + 7 and marker()[4] == y0 + 219 + 9,
  "the mouse on the bottom edge: it lights up, with the up-and-down marker beside the mouse")
mouse_down = true; step()
mouse_at_ui(x0 + 40, y0 + 218 + 1 + 20); step()
ok(panel()[5] == 238 and panel()[4] == w0 and shown() == "1-9" and not thumb(), "dragged 20 down: 238 tall, as wide: the nine lines fit, no scroll bar")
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
ok(panel()[4] == w0 + 10 and panel()[5] == 208, "dragged 10 right and 30 up: 10 wider, 30 shorter")
mouse_at_ui(x0 + w0 - 3 + 10, y0 - 500); step()
ok(panel()[5] == 41 + 29 + 17, "dragged far up: it stops at its least height (one line with two rows of numbers)")
mouse_at_ui(x0 + w0 - 3 + 10, y0 + 3000); step()
ok(panel()[5] == 360 - 4, "dragged far down: at most the screen's height")
mouse_at_ui(x0 + w0 - 3 + 10, y0 + 238 + 1 - 30); step()
mouse_down = false; step()
ok(settings["spellbook.panel_width"] == tostring(w0 + 10) and settings["spellbook.panel_height"] == "208", "let go: both are kept")
mouse_at_ui(50, 300); step(2)

-- collapsed: only the title bar, whatever the height; expanded again, as tall as before
SB.set_panel_collapsed(PLAYER, true); step(2)
ok(panel()[5] == 14, "collapsed: just the title bar")
mouse_at_ui(x0 + 40, y0 + 14 + 1); step(2)
ok(not bottom_edge() and not marker(), "and its bottom edge doesn't light up")
SB.set_panel_collapsed(PLAYER, false); step(2)
ok(panel()[5] == 208, "expanded: 208 tall again")
io.write("\nall checks passed\n")
