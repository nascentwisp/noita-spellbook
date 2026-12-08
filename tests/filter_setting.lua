-- The filter's text is a mod setting too, "Filter by name", the menu's third line: what is
-- typed into the panel's box is in the setting, and what is typed into the menu's line filters
-- the pages when the game goes on. It isn't kept from game to game: a game that starts
-- empties it. The row is never filled while the inventory is closed.
-- The menu's line is a button, "Filter by name: text" ("(nothing)" while there is none): a
-- click, then typing (letters, capitals with Shift, digits, space, - ' , . and Backspace),
-- which is the setting at once; Enter, a second click or the mouse leaving the line ends it; a
-- right-click clears it.
dofile("tests/support/stubs.lua")
local F = "spellbook.filter_text"
settings[F], next_settings[F] = "old", "old"   -- (left in the setting by an earlier game)
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
step()
check(SB.search_text == "" and settings[F] == "" and next_settings[F] == "", "a game starts with text left in the setting: it is emptied, and nothing is filtered")
SB.add("LIGHT_BULLET", -1, 1); SB.add("BOMB", 3, 1); SB.add("DAMAGE", -1, 1)
inventory_open = true; step(3)

-- the panel's box: the setting follows
SB.set_search(PLAYER, "bom"); step(2)
check(settings[F] == "bom" and next_settings[F] == "bom" and row_str() == "BOMB#3", "bom in the panel's box: the setting has it, in the menu too")

-- the setting changed (the menu, on the pause screen): the filter follows on the next frame
local said = #printed
inventory_open = false; step(2)
settings[F], next_settings[F] = "light", "light"; step(2)
check(SB.search_text == "light" and row_str() == "", "light in the setting, the inventory closed: the filter's text follows, and the row stays empty")
inventory_open = true; step(4)
check(row_str() == "LIGHT_BULLET#-1", "the inventory opened: only Spark bolt: " .. row_str())
settings[F], next_settings[F] = "bom", "bom"; step(4)
check(SB.search_text == "bom" and row_str() == "BOMB#3", "changed with the inventory open: the row follows: " .. row_str())
settings[F], next_settings[F] = "", ""; step(4)
check(SB.search_text == "" and row_str() == "LIGHT_BULLET#-1 BOMB#3", "emptied: every spell again: " .. row_str())
check(#printed == said, "no message for any of it")
-- (never set: nothing)
settings[F], next_settings[F] = nil, nil; step(2)
check(SB.search_text == "", "the setting with no value: no text")

-- the player entity replaced (polymorph and back): the text stays, as it did
SB.set_search(PLAYER, "bom"); step(2)
SB.prepare(PLAYER); step(3)
check(SB.search_text == "bom" and settings[F] == "bom", "the player entity replaced: the text stays")
SB.set_search(PLAYER, ""); step(2)

-- The menu's line -------------------------------------------------------------------------------
load_settings()
local line
for i, st in ipairs(mod_settings) do if st.id == "filter_text" then line = st; check(i == 3, "the menu's third line") end end
check(line and not line.hidden and line.value_default == "" and line.ui_name == "Filter by name", "a setting, Filter by name, with no text to begin with")
local just_down = {}
function InputIsKeyJustDown(k) return just_down[k] == true end
local function draw() gui_log = {}; line.ui_fn("spellbook", 1, false, 1, line) end
local function shown(text)
  local s = "Filter by name: " .. text
  if text:sub(-1) == "_" then
    while GuiGetTextDimensions(nil, s) < GuiGetTextDimensions(nil, "Filter by name: " .. string.rep("0", 24) .. "_") do s = s .. " " end
  end
  return s
end
local KEY = { back = 42, enter = 40, [" "] = 44, ["-"] = 45, ["1"] = 30 }
for i = 0, 25 do KEY[string.char(97 + i)] = 4 + i end
local function tap(key, text, shift)
  hover_label = shown(text .. "_"); just_down[KEY[key]] = true; keys_down[225] = shift or nil; draw(); just_down = {}; keys_down[225] = nil
end
local function text() return settings[F] end

draw()
check(find("button", shown("(nothing)")) and #gui_log == 2, "one button, Filter by name: (nothing), and its tooltip")
-- (the menu draws a tooltip at the right end of its line, and this line gets long: its
-- tooltip's lines are short, so that they stay on the screen)
local tip
for _, w in ipairs(gui_log) do if w[1] == "tooltip" then tip = w end end
local fits = true
for l in (tip[2] .. "\n" .. tip[3] .. "\n"):gmatch("(.-)\n") do if #l > 46 then fits = false end end
check(tip[3] == "Left-click, then type. Right-click to clear" and fits, "its tooltip: what it does, then how to set it, on lines of at most 46 characters")
tap("b", "(nothing)")
check((text() or "") == "", "a key with no click first: nothing")
hover_label = shown("(nothing)"); click = { match = shown("(nothing)") }; draw(); click = nil
hover_label = shown("_"); draw()
check(find("button", shown("_")), "clicked: it shows where typing goes on")
tap("b", ""); tap("o", "b"); tap("m", "bo")
check(text() == "bom" and next_settings[F] == "bom", "b, o, m: the setting at once, in the menu too")
step(2)
check(SB.search_text == "bom", "and the run's filter, when the game goes on")
tap("back", "bom"); tap("m", "bo", true); tap(" ", "boM"); tap("1", "boM ")
check(text() == "boM 1", "Backspace, M with Shift, a space, 1: boM 1")
tap("enter", "boM 1")
hover_label = shown("boM 1"); draw()
check(find("button", shown("boM 1")) and text() == "boM 1", "Enter: the typing is over, the text stays")
tap("x", "boM 1")
check(text() == "boM 1", "keys after that do nothing")
-- a right-click clears it, while typing too
hover_label = shown("boM 1"); click = { match = shown("boM 1"), right = true }; draw(); click = nil
check(text() == "" and next_settings[F] == "", "a right-click: no text, in the menu too")
hover_label = shown("(nothing)"); click = { match = shown("(nothing)") }; draw(); click = nil
tap("a", "")
hover_label = shown("a_"); click = { match = shown("a_"), right = true }; draw(); click = nil
hover_label = shown("(nothing)"); draw()
check(text() == "" and find("button", shown("(nothing)")), "a right-click while typing: no text, and the typing is over")
-- a second click, or the mouse leaving the line, ends the typing; the text stays
hover_label = shown("(nothing)"); click = { match = shown("(nothing)") }; draw(); click = nil
tap("a", "")
hover_label = shown("a_"); click = { match = shown("a_") }; draw(); click = nil
tap("b", "a")
check(text() == "a", "a, then a second click: the typing is over (a b after it isn't typed)")
hover_label = shown("a"); click = { match = shown("a") }; draw(); click = nil
tap("c", "a")
hover_label = nil; draw(); draw()
tap("d", "ac")
check(text() == "ac" and find("button", shown("ac")), "c, then the mouse off the line: the typing is over, ac kept")
-- at most 24 characters, as the panel's box takes
settings[F], next_settings[F] = string.rep("z", 23), string.rep("z", 23)
hover_label = shown(string.rep("z", 23)); click = { match = hover_label }; draw(); click = nil
tap("z", string.rep("z", 23)); tap("z", string.rep("z", 24))
check(text() == string.rep("z", 24), "at most 24 characters: a 25th isn't typed")
tap("enter", string.rep("z", 24))
settings[F], next_settings[F] = "", ""
print("\nall checks passed")
