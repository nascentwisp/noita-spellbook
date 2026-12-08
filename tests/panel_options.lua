-- The button on the panel's title bar that hides and shows the panel's options: the search box
-- ("Filter by name") and the four boxes. It is three short lines, PAD left of the collapse
-- arrow. Clicked, the options go and the panel is shorter by their part: the page list starts
-- right under the title bar's line and is as tall as it was; clicked again, they are back and
-- the panel as tall as before. Hidden, they still apply: the search box's text keeps filtering,
-- and the button is gold while there is such text, so a filter that can't be seen is still told
-- of. It is the mod setting "Show panel options", so the settings menu does the same as
-- the button, and it has a keyboard shortcut. The shortcut for the search box shows them again.
-- Hiding them gives back the search box's keyboard. While the panel is collapsed the button is
-- still drawn, faded (its grey, see-through, so it is a paler shade of whatever the title bar
-- is behind it), and does nothing. A press on it doesn't drag the panel. Its area for the mouse
-- and the arrow's meet in the middle of the space between the two, and the mouse is on one of
-- them only, also where the game reports it on both.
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
    if w then rows[#rows + 1] = { x = w[3], y = w[4], width = math.floor(w.sx * 20 + 0.5), color = w.color, alpha = w[5] } end
  end
  table.sort(rows, function(a, b) return a.y < b.y end)
  return rows
end
local function options() return rows_of(W.ID.OPTIONS, 3) end
local function arrow() return rows_of(W.ID.ARROW, 4) end
local function is(color, c) return color and color[1] == c[1] and color[2] == c[2] and color[3] == c[3] end
-- faded: the button's own grey, see-through
local function faded(row) return is(row.color, W.LABEL) and row.alpha == 0.35 end
local function press_options()
  hover_title_button(W.ID.OPTIONS_HIT); step()
  mouse_down = true; step(); mouse_down = false; step(); hover_none(); mouse_at_ui(5, 300); step(2)
end
local function press_arrow()
  hover_title_arrow(); step(); mouse_down = true; step(); mouse_down = false; step(); hover_none(); mouse_at_ui(5, 300); step(2)
end
local function list_top() return find_label("Projectiles")[4] end
local function focus_search_box()
  local b = find("input")
  hover_label, hover_xy = HB, { b.x, b.y }; step(); mouse_down = true; step(); mouse_down = false; hover_none(); step()
end
local SHOWN = "spellbook.show_options"
-- the options' part: PAD, the search box 11, PAD, four boxes' letters 6 and PAD each, the divider
local PART = 4 + 11 + 4 + 4 * 10 + 1

-- Shown ------------------------------------------------------------------------------------------
local x0, y0, w0, h0 = panel()[2], panel()[3], panel()[4], panel()[5]
local o, a = options(), arrow()
check(#o == 3 and o[1].width == 7 and o[2].width == 7 and o[3].width == 7 and o[2].y == o[1].y + 2 and o[3].y == o[1].y + 4,
  "the button: three lines 7 wide, every other row")
check(o[1].x + 7 + 4 == a[4].x and o[1].y == find("text", "SPELLBOOK")[4] + 2,
  "PAD (4) left of the collapse arrow, from the top of the title's letters")
check(is(o[1].color, W.LABEL) and o[1].alpha == 1 and not faded(o[1]), "grey, as the arrow is, and solid")
check(find("input") and find_label("[ ] Show unowned") and find_label("[ ] Merge chapters") and find_label("[x] Group uses"), "the options are shown to begin with")
local shown_top = list_top()
local no_tip = true
for i, w in ipairs(gui_log) do
  if w[1] == "image" and (w[6] == W.ID.OPTIONS_HIT or w[6] == W.ID.OPTIONS_HIT + 1) and gui_log[i + 1] and gui_log[i + 1][1] == "tooltip" then no_tip = false end
end
check(image(W.ID.OPTIONS_HIT) ~= nil, "it has an area for the mouse")
check(no_tip, "it has no tooltip")
-- under the mouse it is white, and the marker for moving the panel isn't drawn
hover_title_button(W.ID.OPTIONS_HIT); mouse_at_ui(o[1].x + 3, o[1].y + 2); step(2)
check(is(options()[1].color, W.WHITE) and not image(W.ID.CURSOR_MARK), "under the mouse: white, with no marker for moving the panel")
hover_none(); mouse_at_ui(5, 300); step(2)

-- The two buttons' areas for the mouse ------------------------------------------------------------
-- They meet in the middle of the PAD (4) between the button and the arrow. The game counts both
-- of two areas that touch as under the mouse at their shared edge (the buttons overlapped there:
-- seen in play), so the mouse's place says which one it is on.
local function size(w) return math.floor(w.sx * 18 + 0.5) end
local oh, ah = image(W.ID.OPTIONS_HIT), image(W.ID.ARROW_HIT)
local edge = o[1].x + 7 + 2
check(oh[3] == o[1].x - 4 and oh[3] + size(oh) == edge, "the button's area: from PAD left of it to the middle of the space between it and the arrow")
check(ah[3] == edge and ah[3] + size(ah) == x0 + w0, "the arrow's area: from there to the end of the panel's area")
local function white(rows) return is(rows[1].color, W.WHITE) end
local function press() mouse_down = true; step(); mouse_down = false; step(2) end
local COLLAPSED = "spellbook.panel_collapsed"
-- (the game reports the mouse on the title bar and on both buttons)
hover_ids = { [W.ID.TITLE_HIT] = true, [W.ID.OPTIONS_HIT] = true, [W.ID.ARROW_HIT] = true }
mouse_at_ui(edge - 0.5, o[1].y + 2); step(2)
check(white(options()) and not white(arrow()) and not image(W.ID.CURSOR_MARK), "the mouse just left of where they meet, reported on both: only the button is white")
press()
check(settings[SHOWN] == false and settings[COLLAPSED] ~= true and not SB.ui.grab, "a press there is the button's: the options hidden, the panel not collapsed")
press()
check(settings[SHOWN] == true, "(shown again)")
mouse_at_ui(edge + 0.5, o[1].y + 2); step(2)
check(white(arrow()) and not white(options()) and not image(W.ID.CURSOR_MARK), "just right of it: only the arrow is white")
press()
check(settings[COLLAPSED] == true and settings[SHOWN] == true and not SB.ui.grab, "a press there is the arrow's: the panel collapsed, the options as they were")
press()
check(settings[COLLAPSED] == false, "(expanded again)")
mouse_at_ui(oh[3] - 0.5, o[1].y + 2); step(2)
check(not white(options()) and not white(arrow()) and image(W.ID.CURSOR_MARK), "just left of the button's area: neither is white, and the marker for moving the panel is drawn")
hover_ids = nil; mouse_at_ui(5, 300); step(2)

-- Hidden -----------------------------------------------------------------------------------------
-- (the search box has the keyboard when the button is pressed)
focus_search_box()
check(SB.ui.search_focus == true and comps[CONTROLS].f.enabled == false, "(the search box has the keyboard)")
press_options()
check(settings[SHOWN] == false and next_settings[SHOWN] == false, "clicked: the options are hidden (the setting unticked, in the menu too)")
check(not find("input") and not find_label("[ ] Show unowned") and not find_label("[ ] Favorites only")
  and not find_label("[ ] Merge chapters") and not find_label("[x] Group uses"),
  "no search box and no boxes")
check(SB.ui.search_focus == false and comps[CONTROLS].f.enabled == true, "the search box gave the keyboard back: controls on")
check(panel()[2] == x0 and panel()[3] == y0 and panel()[4] == w0 and not SB.ui.grab, "the panel is where it was, as wide: the press didn't drag it")
check(panel()[5] == h0 - PART, "and shorter by the options' part (" .. PART .. "): " .. panel()[5])
check(shown_top - list_top() == PART, "the page list starts that much higher, so it is as tall as it was: " .. (shown_top - list_top()))
check(settings["spellbook.panel_height"] == nil, "(no height is kept for that: it is the usual height still)")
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
check(not find("input") and settings[SHOWN] == false and panel()[5] == h0 - PART, "still hidden when the inventory is opened again")

-- the bottom edge dragged while they are hidden: the height kept is the one with the options,
-- so showing them makes the panel taller by their part again
local hh = h0 - PART
mouse_at_ui(x0 + 40, y0 + hh + 1); step(2)
mouse_down = true; step()
mouse_at_ui(x0 + 40, y0 + hh + 1 + 20); step()
mouse_down = false; step()
mouse_at_ui(5, 300); step(2)
check(panel()[5] == hh + 20 and settings["spellbook.panel_height"] == tostring(h0 + 20),
  "the bottom edge dragged 20 down while hidden: 20 taller; the height kept is the one with the options (" .. tostring(settings["spellbook.panel_height"]) .. ")")
press_options()
check(settings[SHOWN] == true and find("input") and find_label("[ ] Show unowned"), "clicked again: the options are back")
check(panel()[5] == h0 + 20 and list_top() == shown_top, "the panel taller by their part, the list where it was with them: " .. panel()[5])
press_options()
check(panel()[5] == hh + 20 and settings["spellbook.panel_height"] == tostring(h0 + 20), "hidden again: shorter by their part, the height kept unchanged")

-- the least height: the title bar and the list's first line; with the options, their part more
SB.set_setting("panel_height", "1"); step(3)
local least_hidden = panel()[5]
check(find_label("Projectiles") and least_hidden < hh, "at its least height: the title bar and the list's first line (" .. least_hidden .. " tall)")
press_options()
check(panel()[5] == least_hidden + PART, "shown: the least height has room for them too: " .. panel()[5])
SB.set_setting("panel_height", ""); step(3)
check(panel()[5] == h0 and list_top() == shown_top, "at its usual height the panel and the list are as they were")

-- The setting in the settings menu ---------------------------------------------------------------
-- (unticked there, as the menu does it: the same as the button, the search box's keyboard too)
focus_search_box()
check(SB.ui.search_focus == true, "(the search box has the keyboard)")
settings[SHOWN], next_settings[SHOWN] = false, false; step(2)
check(not find("input") and panel()[5] == h0 - PART and SB.ui.search_focus == false and comps[CONTROLS].f.enabled == true,
  "unticked in the settings menu: hidden, the panel shorter, the search box's keyboard given back")
settings[SHOWN], next_settings[SHOWN] = true, true; step(2)
check(find("input") and panel()[5] == h0, "ticked there: shown")

-- The keyboard shortcut ---------------------------------------------------------------------------
local KEY = 18
settings["spellbook.key_show_options"] = tostring(KEY)
local function press_key() keys_down[KEY] = true; step(); keys_down[KEY] = nil; step(2) end
press_key()
check(settings[SHOWN] == false and not find("input"), "its shortcut: hidden")
press_key()
check(settings[SHOWN] == true and find("input"), "again: shown")

-- the shortcut for the search box shows them
press_options()
check(not find("input"), "(hidden)")
SB.focus_search(PLAYER, 9); step(3)
check(settings[SHOWN] == true and find("input") and SB.ui.search_focus == true, "the shortcut for the search box: the options are shown, the box has the keyboard")
SB.ui.search_focus = false; SB.set_controls(PLAYER, true); step(2)

-- Collapsed: the button faded, doing nothing ----------------------------------------------------
press_arrow()
check(settings["spellbook.panel_collapsed"] == true and #arrow() == 4, "(the panel collapsed)")
local c = options()
check(#c == 3 and c[1].x == o[1].x and c[1].y == o[1].y and faded(c[1]) and faded(c[2]) and faded(c[3]),
  "the button is still there, in the same place, faded: its grey, see-through")
check(W.OFF == nil, "(no grey of its own: a fixed grey looked bad on the title bar lit under the mouse)")
hover_title_button(W.ID.OPTIONS_HIT); mouse_at_ui(c[1].x + 3, c[1].y + 2); step(2)
check(faded(options()[1]) and not image(W.ID.CURSOR_MARK), "under the mouse: faded still, with no marker for moving the panel")
mouse_down = true; step()
check(not SB.ui.grab, "pressed: the panel isn't dragged")
mouse_down = false; step(); hover_none(); mouse_at_ui(5, 300); step(2)
check(settings[SHOWN] == true and settings["spellbook.panel_collapsed"] == true and settings["spellbook.panel_pos"] == x0 .. "," .. y0,
  "and nothing changed: the options as they were, the panel collapsed, where it was")
press_key()
check(settings[SHOWN] == true, "its shortcut does nothing either while the panel is collapsed")
-- (hidden with text in the search box: not gold while collapsed)
settings[SHOWN] = false; SB.set_search(PLAYER, "s2"); step(3)
check(faded(options()[1]), "hidden with text in the search box: faded while collapsed, not gold")
SB.set_search(PLAYER, ""); settings[SHOWN] = true; step(3)
press_arrow()
check(#options() == 3 and is(options()[1].color, W.LABEL) and options()[1].alpha == 1 and find("input"), "expanded: the button solid grey again, the options as they were")
press_options()
check(settings[SHOWN] == false, "and it is a button again")
press_options()

-- At every padding the title, the button and the arrow fit, PAD apart, at the panel's least width
SB.set_setting("panel_width", "1")
for p = 2, 8 do
  SB.set_setting("panel_pad", p); step(3)
  local title = find("text", "SPELLBOOK")
  local o, a = options(), arrow()
  check(title[3] + 51 + p <= o[1].x and o[1].x + 7 + p == a[4].x and a[4].x + 7 + p == panel()[2] + panel()[4] + 1,
    "padding " .. p .. ", least width (" .. panel()[4] .. "): the title, PAD or more, the button, PAD, the arrow, PAD, the border's line")
  local hit, arrow_hit = image(W.ID.OPTIONS_HIT), image(W.ID.ARROW_HIT)
  local edge = o[1].x + 7 + math.floor(p / 2)
  check(hit and hit[3] == o[1].x - p and hit[4] == panel()[3] - 1 and hit[3] + size(hit) == edge,
    "its area for the mouse: from PAD left of it to the middle of the space before the arrow, from the title bar's top")
  check(arrow_hit and arrow_hit[3] == edge and arrow_hit[4] == panel()[3] - 1 and arrow_hit[3] + size(arrow_hit) == panel()[2] + panel()[4],
    "the arrow's area starts where that one ends, and ends with the panel's area")
  -- hidden and shown at this padding: the panel's height differs by the options' part
  local shown_h = panel()[5]
  settings[SHOWN] = false; step(2)
  check(shown_h - panel()[5] == p + 11 + p + 4 * (6 + p) + 1, "padding " .. p .. ": hidden, the panel is shorter by the options' part: " .. (shown_h - panel()[5]))
  settings[SHOWN] = true; step(2)
end
SB.set_setting("panel_pad", 4); SB.set_setting("panel_width", "")

-- The settings menu: the setting, ticked to begin with, and its shortcut ------------------------
load_settings()
local by_id = {}
local function walk(list) for _, st in ipairs(list) do if st.id then by_id[st.id] = st end; if st.settings then walk(st.settings) end end end
walk(mod_settings)
local st = by_id.show_options
check(st and not st.hidden and st.value_default == true and st.ui_name == "Show panel options" and st.scope == MOD_SETTING_SCOPE_RUNTIME,
  "settings.lua has it as a tick box, \"Show panel options\", ticked to begin with")
check(st.ui_description == "Show the options section of the SPELLBOOK panel", "its tooltip, in the author's own wording: " .. st.ui_description)
local key = by_id.key_show_options
check(key and key.ui_name == "Show panel options" and key.value_default == "", "and a shortcut of the same name, with no key to begin with")
check(by_id.panel_options_hidden == nil, "(no hidden setting for it)")
print("\nall checks passed")
