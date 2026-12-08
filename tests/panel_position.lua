-- The spellbook window: in its usual place at the top, left of the game's list of perks and
-- effects (its border ending at x 513, in line with the spell row's panel), whatever the game
-- lists there. Dragged by its title bar,
-- it follows the mouse and stays where it is let go, partly off the screen too (enough of its
-- title bar stays on to drag it back by); the place is kept in a hidden mod setting, for later
-- runs. It is drawn in front of everything else.
dofile("tests/support/stubs.lua")
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
step()
SB.add("LIGHT_BULLET", -1, 1); SB.add("BOMB", 3, 1); SB.add("DAMAGE", -1, 1)
inventory_open = true; step(3)
local function panel() return find("panel") end
local function at() return panel()[2] .. "," .. panel()[3] end
local W = panel()[4]

-- its usual place
check(W == 124 and panel()[2] + W + 2 == 513 and panel()[3] == 50, "usual place and width: at the top, under the spell row's panel, 124 wide, its border ending at x 513 (" .. at() .. ", " .. W .. " wide)")
local sed = add_comp(PLAYER, "StatusEffectDataComponent", { stain_effects = { { 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6 } }, ingestion_effects = { { 0 } } })
step()
check(at() == "387,50", "the game's list of effects doesn't move it: " .. at())

-- the title bar, with SPELLBOOK in it
local title = find("text", "SPELLBOOK")
-- (its letters, from 2 below a text's top, are 4 under the border's line at y 48, and 4 right of the one at x 385)
check(title and title[3] == 390 and title[4] == 51, "SPELLBOOK in the title bar: " .. (title and title[3] .. "," .. title[4] or "none"))
local bar
for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] == 202 then bar = w end end
check(bar and bar[3] == 386 and bar[4] == 49 and bar[5] == 0.22 and table.concat(bar.color, ",") == "0.85,0.6,0.25", "an amber strip over the title, from the border's line")
local over_bar = hover_title_bar
over_bar(); step()
for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] == 202 then bar = w end end
check(bar[5] == 0.4 and table.concat(bar.color, ",") == "0.85,0.6,0.25", "stronger under the mouse")

-- the window's parts are all drawn in front of the spellbook's drawing over the spell row, and
-- the window's background behind its own text; but everything the spellbook draws is behind the
-- game's own tooltips (seen in play: they cover layers down to -500, not -1000)
local show = find("button", "[ ] Show unowned")
check(panel().z < SB.widgets.Z_HUD and show.z < panel().z and find("input").z < panel().z and title.z < panel().z,
  "the window in front of the spellbook's other drawing (z " .. panel().z .. "), its text in front of its background")
local frontmost = 0
for _, w in ipairs(gui_log) do if w.z and w.z < frontmost then frontmost = w.z end end
check(frontmost > -500, "everything behind the game's tooltips (the frontmost layer used: " .. frontmost .. ")")

-- the mod setting "Panel layer (z-index)": the panel and everything in it move to that layer;
-- what the spellbook draws over the spell row stays where it is
local function layers() return panel().z, find("text", "SPELLBOOK").z, find("button", "[ ] Show unowned").z, find("input").z, find("text", "Page:").z end
local z_panel, z_title, z_box, z_input, z_row = layers()
check(z_title == -400 and z_panel == -370 and z_row == -300, "(to begin with: the panel at -400, its background 30 behind; the page's name over the row at -300)")
settings["spellbook.panel_z"] = "-700"; step()
local p2, t2, b2, i2, r2 = layers()
check(t2 == -700 and p2 == z_panel - 300 and b2 == z_box - 300 and i2 == z_input - 300, "set to -700: the panel's background, title, boxes and search box are all 300 further in front")
check(r2 == z_row, "the page's name over the spell row stays at -300")
settings["spellbook.panel_z"] = "50"; step()
check(find("text", "SPELLBOOK").z == 50 and panel().z == 80, "set to 50: behind the spell row's drawing")
for _, bad in ipairs({ "", "-", "--5", "4-0" }) do
  settings["spellbook.panel_z"] = bad; step()
  check(find("text", "SPELLBOOK").z == -400, "\"" .. bad .. "\" isn't a whole number: the usual layer, -400")
end
settings["spellbook.panel_z"] = nil; step()
check(find("text", "SPELLBOOK").z == -400, "never set: the usual layer")

-- only the title bar starts a drag: not a press lower in the window (the game takes an
-- image's height to be its width, so a stretched transparent image over the title bar would
-- reach down over the window)
hover_none(); mouse_point = { panel()[2] + 30, panel()[3] + 40 }; mouse_at_ui(panel()[2] + 30, panel()[3] + 40); step()
mouse_down = true; step(); mouse_at_ui(panel()[2] - 70, panel()[3] + 80); step()
check(at() == "387,50", "a press 40 below the window's top, then moving: it doesn't move")
mouse_down = false; step()
-- the window as a whole is under the mouse down to its bottom (the page last looked at stays shown)
mouse_point = { panel()[2] + 5, panel()[3] + panel()[5] - 3 }; step(2)
check(SB.hover_ui == true, "the mouse near the window's bottom: over the window")
mouse_point = nil; over_bar(); step()

-- dragged by the title bar (the mouse over it): it follows the mouse
local before_row, before_page = row_str(), SB.selected
mouse_at_ui(440, 63); step()
mouse_down = true; step()
mouse_at_ui(340, 103); step()
check(at() == "287,90", "dragged 100 left and 40 down: it follows (" .. at() .. ")")
check(not settings["spellbook.panel_pos"], "not kept yet while the button is held")
hover_label, hover_xy = HB, { panel()[2], panel()[3] }
mouse_at_ui(290, 113); step()
check(at() == "237,100", "still following: " .. at())
mouse_down = false; step()
check(at() == "237,100" and settings["spellbook.panel_pos"] == "237,100", "let go: it stays there, kept in the setting")
check(row_str() == before_row and SB.selected == before_page, "the spell row and the page selected aren't changed")
mouse_at_ui(100, 200); hover_none(); step(3)
check(at() == "237,100", "the mouse moved away after letting go: it stays")

-- the next run (the setting kept): in the same place
SB.ui.grab = nil; inventory_open = false; step(2); inventory_open = true; step(3)
check(at() == "237,100", "inventory closed and opened again: in the same place")

-- a press elsewhere, then moving over the title bar with the button held: no drag
mouse_at_ui(100, 300); step(); mouse_down = true; step()
over_bar(); mouse_at_ui(290, 113); step(); mouse_at_ui(150, 150); step()
mouse_down = false; hover_none(); step()
check(at() == "237,100", "pressed elsewhere, then over the title bar: it doesn't move")

-- it can be dragged partly off the screen: 30 of its title bar's width stays on, and its top
-- never goes above the screen or its title bar below
over_bar(); mouse_at_ui(290, 113); step(); mouse_down = true; step()
mouse_at_ui(-2000, -2000); step()
check(at() == (30 - W) .. ",2", "dragged off the top-left: its top stays on the screen, and its last 30 across (" .. at() .. ")")
mouse_at_ui(3000, 3000); step()
check(at() == "610,344", "dragged off the bottom-right: its title bar stays on the screen, and its first 30 across (" .. at() .. ")")
mouse_down = false; hover_none(); step()
check(settings["spellbook.panel_pos"] == at(), "kept where it stopped: " .. tostring(settings["spellbook.panel_pos"]))
SB.ui.grab = nil; inventory_open = false; step(2); inventory_open = true; step(3)
check(at() == "610,344", "inventory closed and opened again: still there, partly off the screen")

-- a kept place that isn't two numbers (a damaged setting): its usual place
do
  local kept = settings["spellbook.panel_pos"]
  SB.set_setting("panel_pos", ""); step(2)
  local usual = at()
  for _, bad in ipairs({ "1.2.3,5", "12", "a,b", "10,2.2.2" }) do
    SB.set_setting("panel_pos", bad); step(2)
    check(at() == usual, "the kept place \"" .. bad .. "\": the panel is in its usual place")
  end
  SB.set_setting("panel_pos", kept); step(2)
end

-- the mod settings button "Reset panel position and size": puts it back, at its least width;
-- greyed out while it is there
SB.set_setting("panel_width", "120"); SB.set_setting("panel_height", "150")
load_settings()
local reset
for _, st in ipairs(mod_settings) do
  if st.id == "reset_panel_pos" then reset = st end
  if st.id == "panel_z" then
    check(st.value_default == "-400" and st.allowed_characters == "-0123456789" and st.scope == MOD_SETTING_SCOPE_RUNTIME and not st.hidden,
      "the setting \"Panel layer (z-index)\": a number typed in, -400 to begin with, applied at once")
  end
end
gui_log = {}
click = { match = "Reset panel position and size" }
reset.ui_fn("spellbook", 1, false, 1, reset)
check(settings["spellbook.panel_pos"] == "" and next_settings["spellbook.panel_pos"] == ""
  and settings["spellbook.panel_width"] == "" and next_settings["spellbook.panel_width"] == ""
  and settings["spellbook.panel_height"] == "" and next_settings["spellbook.panel_height"] == "", "the button: the place, the width and the height cleared")
gui_log = {}
reset.ui_fn("spellbook", 1, false, 1, reset)
check(not find("button", "Reset panel position and size") and find("text", "Reset panel position and size")
  and find_tip("The SPELLBOOK panel can be dragged around by its title bar,\nand resized by dragging the bottom right edges and corner.\nThis button resets the size and position to the default.", "^%(The panel is already at its default size and position%.%)$"),
  "in its usual place: the button greyed out (plain grey text), its tooltip saying so")
step()
check(at() == "387,50", "back in its usual place")

-- the mod settings button "Reset panel layer (z-index)": puts the layer back to -400; greyed out
-- while it is there
local reset_z
for _, st in ipairs(mod_settings) do if st.id == "reset_panel_z" then reset_z = st end end
local Z_TIP = "This button resets the panel layer (z-index) to the default, -400."
settings["spellbook.panel_z"], next_settings["spellbook.panel_z"] = "-400", "-400"
gui_log = {}; reset_z.ui_fn("spellbook", 1, false, 1, reset_z)
check(not find("button", "Reset panel layer (z-index)") and find("text", "Reset panel layer (z-index)")
  and find_tip(Z_TIP, "^%(The panel layer is already at its default%.%)$"), "at -400: greyed out (plain grey text), its tooltip saying so")
settings["spellbook.panel_z"], next_settings["spellbook.panel_z"] = "-650", "-650"
gui_log = {}; reset_z.ui_fn("spellbook", 1, false, 1, reset_z)
check(find("button", "Reset panel layer (z-index)") and find_tip(Z_TIP, "^$"), "at -650: a button")
step()
check(find("text", "SPELLBOOK").z == -650, "(the panel is drawn at -650)")
gui_log = {}; click = { match = "Reset panel layer (z-index)" }; reset_z.ui_fn("spellbook", 1, false, 1, reset_z)
check(settings["spellbook.panel_z"] == "-400" and next_settings["spellbook.panel_z"] == "-400", "clicked: the setting is -400 again, in the menu too")
step()
check(find("text", "SPELLBOOK").z == -400, "and the panel is drawn at -400")
next_settings["spellbook.panel_z"] = ""
gui_log = {}; reset_z.ui_fn("spellbook", 1, false, 1, reset_z)
check(find("button", "Reset panel layer (z-index)"), "the box emptied: a button again (it puts -400 back in the box)")
print("\nall checks passed")
