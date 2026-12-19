-- The panel's sounds (asked for in play, on hearing the Potion Cellar's): the collapse arrow the
-- inventory's opening and closing sounds (expanding, collapsing: asked for in play), the game's
-- click for the button for the options, and for the search box clicked into or cleared with its
-- "x". A press on a page in the page list clicks too: tests/page_sounds.lua.
dofile("tests/support/stubs.lua")
dofile("tests/support/game_sizes.lua")
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
local W = SB.widgets
local played = {}
GamePlaySound = function(bank, event) played[#played + 1] = event end
local function since(n) local out = {} for i = n + 1, #played do out[#out + 1] = played[i] end return table.concat(out, ", ") end
step()
SB.add("S0_1", -1, 1); SB.save()
inventory_open = true; step(3)
check(SB.ui_sounds == true and #played == 0, "the inventory opened: no sound of the panel's")
local n = #played
hover_title_button(W.ID.OPTIONS_HIT); step(); mouse_down = true; step(); mouse_down = false; step(); hover_none(); mouse_at_ui(5, 300); step(2)
check(settings["spellbook.show_options"] == false and since(n) == "ui/button_click", "the options button: the click: " .. since(n))
n = #played
hover_title_button(W.ID.OPTIONS_HIT); step(); mouse_down = true; step(); mouse_down = false; step(); hover_none(); mouse_at_ui(5, 300); step(2)
check(settings["spellbook.show_options"] ~= false and since(n) == "ui/button_click", "and again, shown: the click")
n = #played
hover_title_arrow(); step(); mouse_down = true; step(); mouse_down = false; step(); hover_none(); mouse_at_ui(5, 300); step(2)
check(SB.panel_collapsed() and since(n) == "ui/inventory_close", "the arrow, collapsed: the inventory's closing sound: " .. since(n))
n = #played
hover_title_arrow(); step(); mouse_down = true; step(); mouse_down = false; step(); hover_none(); mouse_at_ui(5, 300); step(2)
check(not SB.panel_collapsed() and since(n) == "ui/inventory_open", "expanded: its opening sound: " .. since(n))
-- (the search box: kit's own, tests/kit.lua; here, that Spellbook hears it)
n = #played
local b = find("input")
hover_label, hover_xy = HB, { b.x, b.y }; step(); mouse_down = true; step(); mouse_down = false; hover_none(); step()
check(SB.ui.search_focus == true and since(n) == "ui/button_click", "the search box clicked into: the click: " .. since(n))
io.write("\nall checks passed\n")
