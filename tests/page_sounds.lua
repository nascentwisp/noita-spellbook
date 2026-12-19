-- A press on a page in the page list clicks (seen in play: only about two presses in three did,
-- the ones on the text, which is the game's own button; a press in the gap between two numbers or
-- elsewhere on a line selected the page silently). The areas give the click, and the texts in
-- them are quiet buttons, so a press on a text clicks once too.
dofile("tests/support/stubs.lua")
GUI_OPTION = { NonInteractive = 2, NoSound = 7 }
EXTRA_ACTIONS = {}
for i = 1, 40 do EXTRA_ACTIONS[i] = { id = "P" .. i, name = "p" .. i, sprite = "p.png", type = 0 } end
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
local played = {}
GamePlaySound = function(bank, event) played[#played + 1] = event end
local function since(n) local out = {} for i = n + 1, #played do out[#out + 1] = played[i] end return table.concat(out, ", ") end
step()
SB.add("LIGHT_BULLET", -1, 1)
for i = 1, 40 do SB.add("P" .. i, -1, 1) end
SB.add("DAMAGE", -1, 1)
inventory_open = true; step(3)
local one, two, three = find("button", "0"), find("button", "1"), find("button", "2")
local y = one[4] + 3
local function at(x, yy) mouse_point = { x, yy or y }; mouse_at_ui(x, yy or y) end
local function press() mouse_down = true; step(); mouse_down = false; step(3) end

local n = #played
at(three[3] - 0.5); step(2); press()
check(SB.selected == "0:3" and since(n) == "ui/button_click", "a press in the gap before a number: its page, and the click: " .. since(n))
n = #played
at(two[3] + 1); step(2); press()
check(SB.selected == "0:2" and since(n) == "ui/button_click", "a press on a number's text: the click, once: " .. since(n))
local quiet = true
for _, w in ipairs(gui_log) do
  if w[1] == "button" and (w[2] == "0" or w[2] == "1" or w[2] == "2" or w[2] == "Projectiles") then
    local has = false
    for _, o in ipairs(w.options or {}) do has = has or o == GUI_OPTION.NoSound end
    quiet = quiet and has
  end
end
check(quiet, "the numbers and the line's name are quiet buttons: the game doesn't click for them as well")
-- elsewhere on a line: its first page
local right = find("panel")[2] + find("panel")[4] - 1
local mods = find_label("Proj. modifiers")[4] - 5
n = #played
at(right, mods + 2); step(2); press()
check(SB.selected == "2:1" and since(n) == "ui/button_click", "a press on the rest of a line: its first page, and the click: " .. since(n))
at(-1000, -1000); step(2)
io.write("\nall checks passed\n")
