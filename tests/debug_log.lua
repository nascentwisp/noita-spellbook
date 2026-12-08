-- The log. The normal game doesn't write Lua's print to logger.txt (seen in play), so the log is
-- kept in a global value, saved with the run (save00/world_state.xml). It is kept unless the mod
-- setting "Keep a log" is turned off, holds the last 400 lines, carries on from an earlier
-- session, and starts each session with the mod's version, the mods enabled and the settings.
-- Its last lines are handed to the mod settings when the game is paused, and listed there.
dofile("tests/support/stubs.lua")
add_tag(WAND, "wand")
add_comp(WAND, "ItemComponent", { inventory_slot = { 0, 0 } })
function ModGetActiveModIDs() return { "spellbook", "some_other_mod" } end
settings["spellbook.keep_log"] = false
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
local KEY = "spellbank2_debug_log"
local function lines() local n = 0 for _ in string.gmatch(globals[KEY] or "", "[^\n]+") do n = n + 1 end return n end
print = function() end
local VER = (SPELLBOOK_VERSION:gsub("%.", "%%."))
step()
SB.add("BOMB", 3, 2)
inventory_open = true; step(3)
check((globals[KEY] or "") == "", "'Keep a log' off: nothing kept")
OnPausedChanged(true, false)
check((settings["spellbook.log_view"] or ""):find("\n'Keep a log' is off: nothing new is added"), "and what the mod settings are handed says so, under the first line")

-- (the setting has no value until the mod settings menu gives it its default, on: kept then too)
settings["spellbook.keep_log"] = nil
globals[KEY] = "1: from last time"
local card = row()[1].e
press_on(1); set_parent(card, WAND); mouse_down = false; step(4)
local log = globals[KEY]
check(log:find("^1: from last time\n%-%-%-%- game started: Spellbook " .. VER), "carries on from an earlier session's lines, then the version")
check(log:find("\nmods enabled: spellbook, some_other_mod\n"), "the mods enabled")
check(log:find("\nsettings: merge_categories=nil, group_uses=nil, show_unowned=false, show_locked=nil, uses_order=nil, on_store=nil\n"), "the settings")
check(log:find("mouse pressed on bomb"), "the press")
check(log:find("card " .. card .. " is in the spell row, slot 1\n") and log:find("card " .. card .. " is now in wand 1, slot 1"),
  "where the pressed card was, and where the game put it")
check(log:find("bomb: one copy went into a wand, 1 left"), "and what the spellbook did")

-- a press elsewhere in the inventory (the game's to act on): where, and whether Left Shift was held
hover_none(); mouse_at_ui(75, 90); step()
keys_down[225] = true
mouse_down = true; step(); mouse_down = false; step(4)
keys_down[225] = nil
check(globals[KEY]:find("mouse pressed at 75,90, Left Shift held\n") and globals[KEY]:find("mouse released at 75,90"),
  "a press in the inventory with Left Shift held: where, and that Shift was held; and its release")
mouse_at_ui(135, -110); step()
mouse_down = true; step(); mouse_down = false; step(4)
check(globals[KEY]:find("mouse pressed at 135,%-110\n"), "one without Shift: just where")

for i = 1, 500 do SB.log("line " .. i) end
step()
check(lines() == 400 and globals[KEY]:find("line 500$") and not globals[KEY]:find("line 100\n"), "only the last 400 lines are kept")

-- in the mod settings: the newest lines are handed over each time the game is paused (not by the
-- inventory's own pause), under a first line with the version
settings["spellbook.log_view"] = nil
OnPausedChanged(true, true)
check(settings["spellbook.log_view"] == nil, "the inventory's pause: nothing handed over")
OnPausedChanged(true, false)
local view = settings["spellbook.log_view"]
local shown = {}
for l in view:gmatch("[^\n]+") do shown[#shown + 1] = l end
check(shown[1]:find("^Spellbook " .. VER .. ": the log's last lines, newest at the bottom"), "the game paused: a first line with the version")
check(#shown == 31 and shown[31] == SB.log_lines[#SB.log_lines] and shown[2] == SB.log_lines[#SB.log_lines - 29], "then the log's last 30 lines, the newest last")
check(next_settings["spellbook.log_view"] == view, "(kept when the menu closes)")

-- the menu: a heading, Log, folded to begin with; unfolded, the lines, long ones carried on
load_settings()
local head, lines_row
for _, st in ipairs(mod_settings) do
  if st.id == "heading_log" then head = st elseif st.id == "log_lines" then lines_row = st end
end
local function draw(st) gui_log = {}; st.ui_fn("spellbook", 1, false, 5, st) end
draw(lines_row)
check(head and #gui_log == 0, "the mod settings: a heading, Log, folded to begin with")
draw(head)
check(find("button", "+ Log") and find("button", "+ Log").color == nil and #gui_log == 1, "the heading, + Log, in white, with no tooltip")
click = { match = "+ Log" }; draw(head)
SB.log("a very long line " .. string.rep("word ", 80) .. "end")
OnPausedChanged(true, false)
draw(lines_row)
local texts, wide = {}, false
for _, w in ipairs(gui_log) do if w[1] == "text" then texts[#texts + 1] = w; if #w[2] * 5 > 300 then wide = true end end end
check(#texts > 31 and texts[1][2]:find("^Spellbook " .. VER) and texts[1].color and texts[1].color[3] == 0.7, "unfolded: the lines, the first (with the version) in yellow")
check(not wide and texts[#texts][2]:find("word end$"), "a line too long for the menu carries on on the next line")
-- a line is cut where it stops fitting (300 wide: 60 letters here), not a letter earlier, and
-- never inside a letter of more than one byte
local function parts_of(line)
  settings["spellbook.log_view"] = "first\n" .. line
  draw(lines_row)
  local parts = {}
  for _, w in ipairs(gui_log) do if w[1] == "text" and w[2] ~= "first" then parts[#parts + 1] = w[2] end end
  return parts
end
-- (whether a part neither starts nor ends inside a letter of several bytes: a byte from 128 to
-- 191 carries a letter on, one from 192 up starts a letter of several bytes)
local function whole_letters(s)
  local first, n = string.byte((s:gsub("^ +", "")), 1), #s
  if first >= 128 and first < 192 then return false end
  local i = n
  while i > 1 and string.byte(s, i) >= 128 and string.byte(s, i) < 192 do i = i - 1 end
  local lead = string.byte(s, i)
  if lead < 128 then return i == n end
  local need = (lead >= 240 and 4) or (lead >= 224 and 3) or 2
  return n - i + 1 == need
end
local parts = parts_of(string.rep("x", 130))
check(#parts[1] == 60 and #parts == 3, "a line with no spaces: its first part is as long as fits, 60 letters (" .. #parts[1] .. ")")
local E_ACUTE, EURO = string.char(195, 169), string.char(226, 130, 172)
for _, line in ipairs({ string.rep("x", 59) .. E_ACUTE, string.rep("x", 58) .. EURO .. string.rep("y", 20),
    string.rep("x", 59) .. E_ACUTE .. string.rep("y", 20) }) do
  parts = parts_of(line)
  local whole, joined = true, ""
  for i, part in ipairs(parts) do
    whole = whole and whole_letters(part)
    joined = joined .. (i == 1 and part or (part:gsub("^      ", "")))
  end
  check(#parts == 2 and whole and joined == line, "a letter of several bytes where the line is cut: cut before it, nothing lost (" .. #parts[1] .. " + " .. #parts[2] .. " bytes)")
end
-- the values the mod keeps for itself aren't listed in the menu
for _, id in ipairs({ "panel_pos", "panel_width", "panel_height", "panel_collapsed", "log_view" }) do
  local st
  for _, s in ipairs(mod_settings) do if s.id == id then st = s end end
  check(st and st.hidden == true, "the setting " .. id .. " is hidden")
end
settings["spellbook.log_view"] = ""
draw(lines_row)
check(find_text("^Nothing yet"), "before any game was paused: it says so")
print("\nall checks passed")
