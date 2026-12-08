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
    check(st.value_default == "-400" and st.scope == MOD_SETTING_SCOPE_RUNTIME and not st.hidden and st.ui_fn ~= nil,
      "the setting \"Panel layer (z-index)\": -400 to begin with, applied at once, drawn by the mod")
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

-- The mod setting "Panel layer (z-index)" is one line, a button, like a shortcut's: "Panel
-- layer (z-index): -400". (It was the game's text box for a setting: the menu drew its arrow
-- between the name and the box, and a right-click on the box did nothing, seen in play.) A
-- click, then a number typed: digits, "-" for below zero, Backspace. What is typed is the
-- setting at once. Enter, another click, or the mouse leaving the line ends the typing; a
-- right-click puts -400 back. There is no button "Reset panel layer (z-index)" any more.
-- While it is typed into, the line ends in _ and then spaces, up to the width it has with seven
-- digits: a button is as wide as its text with the spaces (measured in the game), so the line
-- stays under the mouse while digits are deleted
local layer
for _, st in ipairs(mod_settings) do
  if st.id == "panel_z" then layer = st end
  check(st.id ~= "reset_panel_z", "(no Reset panel layer button: " .. tostring(st.id) .. ")")
end
local Z_TIP = "Making this number lower causes the SPELLBOOK panel\nto be drawn in front of more things in the UI.\nMaking it higher causes it to be drawn behind more things in the UI."
local just_down = {}
function InputIsKeyJustDown(k) return just_down[k] == true end
local function z() return settings["spellbook.panel_z"] end
local function draw() gui_log = {}; layer.ui_fn("spellbook", 1, false, 1, layer) end
local function line(text)
  local s = "Panel layer (z-index): " .. text
  if text:sub(-1) == "_" then
    while GuiGetTextDimensions(nil, s) < GuiGetTextDimensions(nil, "Panel layer (z-index): 0000000_") do s = s .. " " end
  end
  return s
end
-- (a key goes down for a frame, with the mouse on the line as it is drawn then)
local function tap(code, shown) hover_label = line(shown); just_down[code] = true; draw(); just_down = {}; end
local KEY = { ["0"] = 39, ["-"] = 45, back = 42, enter = 40, keypad_5 = 93, keypad_minus = 86 }
for i = 1, 9 do KEY[tostring(i)] = 29 + i end
settings["spellbook.panel_z"], next_settings["spellbook.panel_z"] = "-400", "-400"
draw()
check(find("button", line("-400")) and #gui_log == 2 and not find("input"), "one button, Panel layer (z-index): -400, and its tooltip: no text box")
check(find_tip(Z_TIP, "^Left%-click, then type a number%. Right%-click to reset$"), "its tooltip: what the number does, then how to set it")
-- keys typed without a click do nothing
tap(KEY["5"], "-400")
check(z() == "-400", "a key with no click first: nothing")
-- a click: it takes typing, the text ending in _
hover_label = line("-400"); click = { match = line("-400") }; draw()
hover_label = line("-400_"); draw()
check(find("button", line("-400_")), "clicked: it shows where typing goes on")
check(line("-400_"):match("_   +$") and line("-_"):match("_      +$") and line("-465012_") == "Panel layer (z-index): -465012_",
  "(with spaces after it while it is shorter than it can get)")
tap(KEY.back, "-400_"); tap(KEY.back, "-40_")
check(z() == "-4" and next_settings["spellbook.panel_z"] == "-4", "Backspace twice: -4, the setting at once, in the menu too")
tap(KEY["6"], "-4_"); tap(KEY.keypad_5, "-46_"); tap(KEY["0"], "-465_")
check(z() == "-4650", "6, keypad 5, 0: -4650")
step()
check(find("text", "SPELLBOOK").z == -4650, "and the panel is drawn there")
tap(KEY["-"], "-4650_")
check(z() == "4650", "-: above zero")
tap(KEY.keypad_minus, "4650_")
check(z() == "-4650", "- again (the keypad's): below zero")
tap(KEY["1"], "-4650_"); tap(KEY["2"], "-46501_"); tap(KEY["3"], "-465012_")
check(z() == "-465012", "at most seven characters: no more are typed")
-- Enter ends the typing
tap(KEY.enter, "-465012_")
hover_label = line("-465012"); draw()
check(find("button", line("-465012")), "Enter: the typing is over")
tap(KEY["7"], "-465012")
check(z() == "-465012", "keys after that do nothing")
-- a right-click puts the default back, while typing too
hover_label = line("-465012"); click = { match = line("-465012"), right = true }; draw()
check(z() == "-400" and next_settings["spellbook.panel_z"] == "-400", "right-click: -400 again, in the menu too")
step()
check(find("text", "SPELLBOOK").z == -400, "and the panel is drawn at -400")
hover_label = line("-400"); click = { match = line("-400") }; draw()
tap(KEY["9"], "-400_")
hover_label = line("-4009_"); click = { match = line("-4009_"), right = true }; draw()
hover_label = line("-400"); draw()
check(z() == "-400" and find("button", line("-400")), "right-click while typing: -400, and the typing is over")
-- typing ended with no number: the default again
hover_label = line("-400"); click = { match = line("-400") }; draw()
tap(KEY.back, "-400_"); tap(KEY.back, "-40_"); tap(KEY.back, "-4_"); tap(KEY.back, "-_")
check(z() == "", "everything deleted: nothing, for now")
step()
check(find("text", "SPELLBOOK").z == -400, "(the panel is drawn at -400 meanwhile)")
hover_label = line("_"); click = { match = line("_") }; draw()
check(z() == "-400", "a second click ends the typing: with no number typed, -400 again")
-- the mouse leaving the line ends the typing, keeping what was typed
hover_label = line("-400"); click = { match = line("-400") }; draw()
tap(KEY["1"], "-400_")
hover_label = nil; draw(); draw()
check(z() == "-4001" and find("button", line("-4001")), "the mouse off the line: the typing is over, -4001 kept")
-- A digit or Backspace held down repeats, as in the panel's search box: after 18 drawings of
-- the line, then every 3. "-" doesn't (it would flip the sign back and forth)
-- (a key held for n drawings, the mouse staying on the line as it changes)
local function hold(code, n)
  for i = 1, n do
    hover_label = line(z() .. "_"); just_down[code] = (i == 1) or nil; keys_down[code] = true; draw()
  end
  just_down = {}; keys_down[code] = nil
  hover_label = line(z() .. "_"); draw()
end
settings["spellbook.panel_z"], next_settings["spellbook.panel_z"] = "-4", "-4"
hover_label = line("-4"); click = { match = line("-4") }; draw()
hold(KEY["7"], 18)
check(z() == "-47", "a digit held for 18 drawings: typed once so far: " .. z())
hold(KEY["7"], 25)
check(z() == "-477777", "held longer: typed, then again after 18 and every 3 after that, up to seven characters: " .. z())
hold(KEY.back, 25)
check(z() == "-47", "Backspace held as long: four characters gone: " .. z())
hold(KEY["-"], 40)
check(z() == "47", "- held: the sign changes once, it doesn't repeat: " .. z())
-- a key that was let go doesn't go on repeating, and one still down when the typing starts does nothing
tap(KEY["1"], "47_")
for _ = 1, 30 do hover_label = line(z() .. "_"); draw() end
check(z() == "471", "a key pressed and let go: typed once: " .. z())
tap(KEY.enter, "471_")
keys_down[KEY["2"]] = true
hover_label = line("471"); click = { match = line("471") }; draw()
for _ = 1, 30 do hover_label = line(z() .. "_"); draw() end
keys_down[KEY["2"]] = nil
check(z() == "471", "a key held since before the click: nothing typed: " .. z())
tap(KEY.enter, "471_")
settings["spellbook.panel_z"], next_settings["spellbook.panel_z"] = nil, nil
print("\nall checks passed")
