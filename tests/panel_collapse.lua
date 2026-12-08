-- The arrow at the right end of the panel's title bar: up while the panel is open; clicked, the
-- panel collapses to its title bar and the arrow points down; clicked again, the whole panel is
-- back. A press on the arrow doesn't drag the panel. Collapsing gives back the search box's
-- keyboard. The panel stays collapsed in later runs: it is a mod setting, the menu's first
-- line, "Panel: Expanded" or "Panel: Collapsed", which a click there switches too.
dofile("tests/support/stubs.lua")
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
step()
SB.add("LIGHT_BULLET", -1, 1); SB.add("DAMAGE", -1, 1)
inventory_open = true; step(3)
local function panel() return find("panel") end
local function image(id) for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] == id then return w end end end
-- the arrow's four rows, top to bottom: their widths (in pixels; the stand-in's white pixel is 20 wide)
local function arrow_rows()
  local rows = {}
  for i = 0, 3 do local w = image(230 + i); if w then rows[#rows + 1] = { y = w[4], width = math.floor(w.sx * 20 + 0.5), x = w[3] } end end
  table.sort(rows, function(a, b) return a.y < b.y end)
  local o = {}
  for i, r in ipairs(rows) do o[i] = r.width end
  return table.concat(o, ","), rows
end
local function press_arrow()
  hover_title_arrow(); step()
  mouse_down = true; step(); mouse_down = false; step(); hover_none(); step(2)
end

local full_h = panel()[5]
local widths, rows = arrow_rows()
check(widths == "1,3,5,7", "open: the arrow points up (" .. widths .. ")")
-- (the border's line is 1 past the panel's area, the title's letters from 2 to 7 below its top)
check(rows[4].x + 7 + 4 == panel()[2] + panel()[4] + 1 and rows[1].y == find("text", "SPELLBOOK")[4] + 2 + 1 and rows[4].y == rows[1].y + 3,
  "at the right end of the title bar, 4 from the border's line, level with the middle of the title's letters")
check(not find_tip("Collapse the panel", "") and not find_tip("Expand the panel", ""), "it has no tooltip")
local x0, y0 = panel()[2], panel()[3]

-- the search box has the keyboard; then the arrow clicked: collapsed
local b = find("input")
hover_label, hover_xy = HB, { b.x, b.y }; step(); mouse_down = true; step(); mouse_down = false; hover_none(); step()
check(SB.ui.search_focus == true and comps[CONTROLS].f.enabled == false, "the search box has the keyboard")
press_arrow()
check(settings["spellbook.panel_collapsed"] == true and next_settings["spellbook.panel_collapsed"] == true, "clicked: collapsed (kept in the setting)")
check(panel()[5] == 12 and panel()[4] > 0 and find("text", "SPELLBOOK") and not find("button", "Projectiles") and not find("input"),
  "only the title bar: no page list, no search box (" .. panel()[5] .. " tall)")
local solid = image(SB.widgets.ID.COVER)
check(solid and solid[3] == x0 - 1 and solid[4] == y0 - 1 and solid.sx * 20 == panel()[4] + 2 and solid.sy * 20 == 14 and solid.color[1] == 0
  and not image(SB.widgets.ID.COVER + 1) and not image(SB.widgets.ID.DIVIDER) and not image(SB.widgets.ID.DIVIDER + 1),
  "the solid black of the panel's top part behind the title bar, out to the border's line; no bottom part, no dividers")
local strip = image(SB.widgets.ID.TITLE_BAR)
check(strip[3] == x0 - 1 and strip[4] == y0 - 1 and strip.sx * 20 == panel()[4] + 2 and strip.sy * 20 == 14 and not image(SB.widgets.ID.TITLE_LINE),
  "the title bar fills it, from border to border, with no line under it")
check(arrow_rows() == "7,5,3,1" and not find_tip("Expand the panel", "") and not find_tip("Collapse the panel", ""), "the arrow points down, still with no tooltip")
check(panel()[2] == x0 and panel()[3] == y0 and not SB.ui.grab, "the press on the arrow didn't drag it")
check(SB.ui.search_focus == false and comps[CONTROLS].f.enabled == true, "the search box gave the keyboard back: controls on")
check(SB.shown == "0:1" and row_str() == "LIGHT_BULLET#-1", "the row still shows the page")

-- kept when the inventory is closed and opened again
inventory_open = false; step(2); inventory_open = true; step(3)
check(panel()[5] == 12 and not find("button", "Projectiles"), "still collapsed when opened again")

-- the title bar still drags it
hover_title_bar(); mouse_at_ui(panel()[2] + 5, panel()[3] + 5); step()
mouse_down = true; step(); mouse_at_ui(x0 - 40 + 5, y0 + 30 + 5); step(); mouse_down = false; step(); hover_none(); step()
check(panel()[2] == x0 - 40 and panel()[3] == y0 + 30, "collapsed, dragged by its title bar: " .. panel()[2] .. "," .. panel()[3])

-- clicked again: the whole panel
press_arrow()
check(settings["spellbook.panel_collapsed"] == false and panel()[5] == full_h and find_label("Projectiles") and find("input"), "clicked again: the whole panel")
check(arrow_rows() == "1,3,5,7", "the arrow points up again")

-- the setting in settings.lua: the menu's first line, a button of its own
load_settings()
local found, C = mod_settings[1], "spellbook.panel_collapsed"
check(found.id == "panel_collapsed" and not found.hidden and found.value_default == false and found.ui_name == "Panel",
  "the menu's first line: the setting, expanded to begin with")
local function draw() gui_log = {}; found.ui_fn("spellbook", 1, false, 1, found) end
draw()
check(find("button", "Panel: Expanded") and #gui_log == 2 and find_tip("Whether the SPELLBOOK panel is expanded, or collapsed to its title bar.", "^$"),
  "one button, Panel: Expanded, and its tooltip")
click = { match = "Panel: Expanded" }; draw(); click = nil
check(settings[C] == true and next_settings[C] == true, "clicked: collapsed, in the menu too")
draw()
check(find("button", "Panel: Collapsed") and not find("button", "Panel: Expanded"), "it reads Panel: Collapsed")
step(2)
check(panel()[5] == 12 and arrow_rows() == "7,5,3,1", "and the panel is collapsed when the game goes on")
click = { match = "Panel: Collapsed" }; draw(); click = nil
check(settings[C] == false and next_settings[C] == false, "clicked again: expanded")
click = { match = "Panel: Expanded", right = true }; draw(); click = nil
check(settings[C] == false, "a right-click while expanded: nothing (expanded is the default)")
settings[C], next_settings[C] = true, true
click = { match = "Panel: Collapsed", right = true }; draw(); click = nil
check(settings[C] == false and next_settings[C] == false, "a right-click while collapsed: expanded")
-- collapsed in the menu while the search box has the keyboard: the box gives it back
step(2)
b = find("input")
hover_label, hover_xy = HB, { b.x, b.y }; step(); mouse_down = true; step(); mouse_down = false; hover_none(); step()
check(SB.ui.search_focus == true and comps[CONTROLS].f.enabled == false, "(the search box has the keyboard)")
settings[C], next_settings[C] = true, true; step(2)
check(SB.ui.search_focus == false and comps[CONTROLS].f.enabled == true and panel()[5] == 12, "collapsed in the menu meanwhile: the keyboard is given back, controls on")
print("\nall checks passed")
