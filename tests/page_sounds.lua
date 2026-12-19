-- A page coming under the mouse in the page list has the game's sound for a button the cursor
-- moves onto (asked for in play), once as the mouse comes onto it. A press on a page clicks (seen in play: only about two presses in three did,
-- the ones on the text, which is the game's own button; a press in the gap between two numbers or
-- elsewhere on a line selected the page silently). The areas give the click, and the texts in
-- them are quiet buttons, so a press on a text clicks once too.
dofile("tests/support/stubs.lua")
-- (no GUI_OPTION: the mod doesn't load the game's utilities.lua, which has it; the game's number
-- for the option is 47)
assert(GUI_OPTION == nil)
local NO_SOUND = 47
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

-- hovering
local n = #played
at(one[3] + 1); step(3)
check(since(n) == "ui/button_select", "the mouse onto a page's number: the sound, once: " .. since(n))
n = #played
at(one[3] + 2); step(5)
check(since(n) == "", "staying on it: none")
at(two[3] + 1); step(2); at(three[3] + 1); step(2)
check(since(n) == "ui/button_select,ui/button_select" or since(n) == "ui/button_select, ui/button_select", "along to two more numbers: once each: " .. since(n))
n = #played
at(-1000, -1000); step(3)
check(since(n) == "", "off the list: none")
at(three[3] + 1); step(3)
n = #played
at(three[3] - 0.5); step(2)
check(since(n) == "", "from a number's text into its gap: the same page, none")
-- pressing
n = #played
press()
check(SB.selected == "0:3" and since(n) == "ui/button_click", "a press in the gap before a number: its page, and the click: " .. since(n))
at(two[3] + 1); step(2)
n = #played
press()
check(SB.selected == "0:2" and since(n) == "ui/button_click", "a press on a number's text: the click, once: " .. since(n))
local quiet = true
for _, w in ipairs(gui_log) do
  if w[1] == "button" and (w[2] == "0" or w[2] == "1" or w[2] == "2" or w[2] == "Projectiles") then
    local has = false
    for _, o in ipairs(w.options or {}) do has = has or o == NO_SOUND end
    quiet = quiet and has
  end
end
check(quiet, "the numbers and the line's name are quiet buttons: the game doesn't click for them as well")
local card_quiet = false
for _, w in ipairs(gui_log) do
  if w[1] == "imagebutton" and w[5] == SB.widgets.ID.ROW_BUTTON + 0 then
    for _, o in ipairs(w.options or {}) do card_quiet = card_quiet or o == NO_SOUND end
  end
end
check(card_quiet, "and so is the card at a line's start (a press on it clicks once, from the line's area)")
-- elsewhere on a line: its first page
local right = find("panel")[2] + find("panel")[4] - 1
local mods = find_label("Proj. modifiers")[4] - 5
at(right, mods + 2); step(2)
n = #played
press()
check(SB.selected == "2:1" and since(n) == "ui/button_click", "a press on the rest of a line: its first page, and the click: " .. since(n))
at(-1000, -1000); step(2)
io.write("\nall checks passed\n")
