-- The button on the panel's title bar that hides and shows the panel's options: the search box
-- ("Filter by name") and the three boxes. It is three short lines, PAD left of the collapse
-- arrow. Clicked, the options go and the page list starts right under the title bar's line, in
-- a panel of the same size; clicked again, they are back. Hidden, they still apply: the search
-- box's text keeps filtering, and the button is gold while there is such text, so a filter that
-- can't be seen is still told of. The keyboard shortcut for the search box shows them again.
-- Hiding them gives back the search box's keyboard. It is kept in a hidden mod setting. The
-- button isn't there while the panel is collapsed. A press on it doesn't drag the panel.
dofile("tests/support/stubs.lua")
dofile("tests/support/game_sizes.lua")
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
local W = SB.widgets
step()
SB.add("S0_1", -1, 1); SB.add("S2_1", -1, 1); SB.add("S2_2", -1, 1); SB.save()
inventory_open = true; step(3)
local function panel() return find("panel") end
local function image(id) for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] == id then return w end end end
-- the button's rows, top to bottom: { x, y, width, color } (the stand-in's white pixel is 20 wide)
local function rows_of(id, n)
  local rows = {}
  for i = 0, n - 1 do
    local w = image(id + i)
    if w then rows[#rows + 1] = { x = w[3], y = w[4], width = math.floor(w.sx * 20 + 0.5), color = w.color } end
  end
  table.sort(rows, function(a, b) return a.y < b.y end)
  return rows
end
local function options() return rows_of(W.ID.OPTIONS, 3) end
local function arrow() return rows_of(W.ID.ARROW, 4) end
local function is(color, c) return color and color[1] == c[1] and color[2] == c[2] and color[3] == c[3] end
local function press_options()
  hover_label, hover_xy = HB, title_bar_xy(W.ID.OPTIONS_HIT); step()
  mouse_down = true; step(); mouse_down = false; step(); hover_none(); step(2)
end
local function list_top() return find_label("Projectiles")[4] end
local HIDDEN = "spellbook.panel_options_hidden"

-- Shown ------------------------------------------------------------------------------------------
local x0, y0, w0, h0 = panel()[2], panel()[3], panel()[4], panel()[5]
local o, a = options(), arrow()
check(#o == 3 and o[1].width == 7 and o[2].width == 7 and o[3].width == 7 and o[2].y == o[1].y + 2 and o[3].y == o[1].y + 4,
  "the button: three lines 7 wide, every other row")
check(o[1].x + 7 + 4 == a[4].x and o[1].y == find("text", "SPELLBOOK")[4] + 2,
  "PAD (4) left of the collapse arrow, from the top of the title's letters")
check(is(o[1].color, W.LABEL), "grey, as the arrow is")
check(find("input") and find_label("[ ] Show unowned") and find_label("[ ] Merge chapters") and find_label("[x] Group uses"), "the options are shown to begin with")
local shown_top = list_top()
local no_tip = true
for i, w in ipairs(gui_log) do
  if w[1] == "image" and (w[6] == W.ID.OPTIONS_HIT or w[6] == W.ID.OPTIONS_HIT + 1) and gui_log[i + 1] and gui_log[i + 1][1] == "tooltip" then no_tip = false end
end
check(image(W.ID.OPTIONS_HIT) ~= nil, "it has an area for the mouse")
check(no_tip, "it has no tooltip")
-- under the mouse it is white, and the marker for moving the panel isn't drawn
hover_label, hover_xy = HB, title_bar_xy(W.ID.OPTIONS_HIT); mouse_at_ui(o[1].x + 3, o[1].y + 2); step(2)
check(is(options()[1].color, W.WHITE) and not image(W.ID.CURSOR_MARK), "under the mouse: white, with no marker for moving the panel")
hover_none(); mouse_at_ui(5, 300); step(2)

-- Hidden -----------------------------------------------------------------------------------------
-- (the search box has the keyboard when the button is pressed)
local b = find("input")
hover_label, hover_xy = HB, { b.x, b.y }; step(); mouse_down = true; step(); mouse_down = false; hover_none(); step()
check(SB.ui.search_focus == true and comps[CONTROLS].f.enabled == false, "(the search box has the keyboard)")
press_options()
check(settings[HIDDEN] == true and next_settings[HIDDEN] == true, "clicked: the options are hidden (kept in the setting)")
check(not find("input") and not find_label("[ ] Show unowned") and not find_label("[ ] Merge chapters") and not find_label("[x] Group uses"),
  "no search box and no boxes")
check(SB.ui.search_focus == false and comps[CONTROLS].f.enabled == true, "the search box gave the keyboard back: controls on")
check(panel()[2] == x0 and panel()[3] == y0 and panel()[4] == w0 and panel()[5] == h0 and not SB.ui.grab,
  "the panel is where it was, the same size: the press didn't drag it")
-- (the options' part: PAD, the search box 11, PAD, three boxes' letters 6 and PAD each, the divider)
check(shown_top - list_top() == 4 + 11 + 4 + 3 * 10 + 1, "the page list starts that much higher: " .. (shown_top - list_top()))
local cover, line = image(W.ID.COVER), image(W.ID.TITLE_LINE)
check(cover and cover[4] == y0 - 1 and cover.sy * 20 == 15 and line and line[4] == y0 + 13 and not image(W.ID.DIVIDER),
  "the solid top part is the title bar and its line, which is the list's divider now")
local first = nil
for _, w in ipairs(gui_log) do if w[1] == "imagebutton" and w[5] == W.ID.ROW_BUTTON + 0 then first = w end end
check(first and first[4] - 1 + 2 == y0 + 13 + 1 + 4, "the first line's card frame PAD under that line")
check(#options() == 3 and is(options()[1].color, W.LABEL) and #arrow() == 4, "the button and the arrow are still there, the button grey")

-- still applied while hidden: the search box's text filters, and the button is gold
SB.set_search(PLAYER, "s2"); step(3)
check(not find_label("Projectiles") and find_label("Projectile modifiers"), "the search box's text still filters the list")
check(is(options()[1].color, W.GOLD) and is(options()[3].color, W.GOLD), "and the button is gold: a filter that can't be seen")
SB.set_search(PLAYER, ""); step(3)
check(find_label("Projectiles") and is(options()[1].color, W.LABEL), "the text emptied: every chapter again, the button grey")

-- kept when the inventory is closed and opened again
inventory_open = false; step(2); inventory_open = true; step(3)
check(not find("input") and settings[HIDDEN] == true, "still hidden when the inventory is opened again")

-- the least height: the title bar and the list's first line
SB.set_setting("panel_height", "1"); step(3)
local least_hidden = panel()[5]
check(find_label("Projectiles") and least_hidden < h0, "at its least height: the title bar and the list's first line (" .. least_hidden .. " tall)")

-- Shown again -----------------------------------------------------------------------------------
press_options()
check(settings[HIDDEN] == false and find("input") and find_label("[ ] Show unowned"), "clicked again: the options are back")
check(panel()[5] == least_hidden + 50, "the least height has room for them again: " .. panel()[5])
SB.set_setting("panel_height", ""); step(3)
check(panel()[5] == h0 and list_top() == shown_top, "at its usual height the list is where it was")

-- the shortcut for the search box shows them
press_options()
check(not find("input"), "(hidden)")
SB.focus_search(PLAYER, 9); step(3)
check(settings[HIDDEN] == false and find("input") and SB.ui.search_focus == true, "the shortcut for the search box: the options are shown, the box has the keyboard")
SB.ui.search_focus = false; SB.set_controls(PLAYER, true); step(2)

-- Collapsed: no button --------------------------------------------------------------------------
hover_title_arrow(); step(); mouse_down = true; step(); mouse_down = false; step(); hover_none(); step(2)
check(settings["spellbook.panel_collapsed"] == true and #options() == 0 and not image(W.ID.OPTIONS_HIT) and #arrow() == 4,
  "the panel collapsed: the arrow alone")
hover_title_arrow(); step(); mouse_down = true; step(); mouse_down = false; step(); hover_none(); step(2)
check(#options() == 3 and find("input"), "expanded: the button again, the options as they were")

-- At every padding the title, the button and the arrow fit, PAD apart, at the panel's least width
SB.set_setting("panel_width", "1")
for p = 2, 8 do
  SB.set_setting("panel_pad", p); step(3)
  local title = find("text", "SPELLBOOK")
  local o, a = options(), arrow()
  check(title[3] + 51 + p <= o[1].x and o[1].x + 7 + p == a[4].x and a[4].x + 7 + p == panel()[2] + panel()[4] + 1,
    "padding " .. p .. ", least width (" .. panel()[4] .. "): the title, PAD or more, the button, PAD, the arrow, PAD, the border's line")
  local hit = image(W.ID.OPTIONS_HIT)
  check(hit and hit[3] == o[1].x - p and hit[4] == panel()[3] - 1, "its area for the mouse: from PAD left of it to the arrow's, as tall as the title bar")
end
SB.set_setting("panel_pad", 4); SB.set_setting("panel_width", "")

-- the hidden setting in settings.lua
load_settings()
local found
for _, st in ipairs(mod_settings) do if st.id == "panel_options_hidden" then found = st end end
check(found and found.hidden == true and found.value_default == false and found.scope == MOD_SETTING_SCOPE_RUNTIME, "settings.lua has it as a hidden setting, off to begin with")
print("\nall checks passed")
