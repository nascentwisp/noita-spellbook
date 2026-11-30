-- The log. The normal game doesn't write Lua's print to logger.txt (seen in play), so the log is
-- kept in a global value, saved with the run (save00/world_state.xml). It is kept unless the mod
-- setting "Keep a log" is turned off, holds the last 400 lines, carries on from an earlier
-- session, and starts each session with the mod's version, the mods enabled and the settings.
-- Its last lines are handed to the mod settings when the game is paused, and listed there.
dofile("tests/stubs.lua")
add_tag(WAND, "wand")
add_comp(WAND, "AbilityComponent", { ["gun_config.deck_capacity"] = 10 })
add_comp(WAND, "ItemComponent", { inventory_slot = { 0, 0 } })
function ModGetActiveModIDs() return { "spellbook", "some_other_mod" } end
settings["spellbook.keep_log"] = false
dofile(MOD_ROOT .. "init.lua")
dofile("tests/helpers.lua")
local KEY = "spellbank2_debug_log"
local function lines() local n = 0 for _ in string.gmatch(globals[KEY] or "", "[^\n]+") do n = n + 1 end return n end
print = function() end
local VER = (SPELLBOOK_VERSION:gsub("%.", "%%."))
step()
SB.add("BOMB", 3, 2)
inventory_open = true; step(3)
check((globals[KEY] or "") == "", "'Keep a log' off: nothing kept")

-- (the setting has no value until the mod settings menu gives it its default, on: kept then too)
settings["spellbook.keep_log"] = nil
globals[KEY] = "1: from last time"
local card = row()[1].e
press_on(1); set_parent(card, WAND); mouse_down = false; step(4)
local log = globals[KEY]
check(log:find("^1: from last time\n%-%-%-%- game started: Spellbook " .. VER), "carries on from an earlier session's lines, then the version")
check(log:find("\nmods enabled: spellbook, some_other_mod\n"), "the mods enabled")
check(log:find("\nsettings: merge_categories=nil, hide_unowned=true, show_locked=nil, uses_order=nil, on_store=nil\n"), "the settings")
check(log:find("mouse pressed on bomb"), "the press")
check(log:find("card " .. card .. " is in the spell row, slot 1\n") and log:find("card " .. card .. " is now in wand 1, slot 1"),
  "where the pressed card was, and where the game put it")
check(log:find("bomb: one copy went into a wand, 1 left"), "and what the spellbook did")

-- a press that finds no wand spell says where it was and why
effects.EDIT_WANDS_EVERYWHERE = 1
comps[EntityGetFirstComponentIncludingDisabled(WAND, "AbilityComponent")].f["gun_config.deck_capacity"] = 27
hover_none(); mouse_at_ui(26 + 2 * 20 + 9, 81 + 9); step()
keys_down[225] = true
mouse_down = true; step(); mouse_down = false; step(4)
keys_down[225] = nil
check(globals[KEY]:find("mouse pressed at 75,90, Left Shift held: no wand spell found %(wand 1 has more than 26 slots"),
  "a press on a wand whose panel isn't known: where, with Shift, and why nothing was found")
mouse_at_ui(26 + 5 * 20 + 9, 81 + 9 - 200); step()
mouse_down = true; step(); mouse_down = false; step(4)
check(globals[KEY]:find("mouse pressed at 135,%-110\n"), "a press away from the wands: just where")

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
mod_setting_group_x_offset = 0
local real_dofile = dofile
dofile = function(p) if p:match("mod_settings") then return end return real_dofile(p) end
real_dofile("settings.lua")
dofile = real_dofile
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
settings["spellbook.log_view"] = ""
draw(lines_row)
check(find_text("^Nothing yet"), "before any game was paused: it says so")
print("\nall checks passed")
