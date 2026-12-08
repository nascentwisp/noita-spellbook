-- Text buttons closer together than the game takes a line of text to be tall. The game reports
-- a line of text as 11 tall and has the mouse on a button a little past that, so where two
-- buttons are closer than that it has the mouse on both where they meet, and a click there went
-- to both. Seen in play with the padding at 2: between a line's two rows of page numbers, and
-- between two lines, the list selected one page and then the other; between the box just above
-- the list and the first line, the box was ticked as well.
-- So each text button has rows of its own (those of its area), and is a button only while the
-- mouse is on them, or off the panel; with the mouse on the panel's other rows it is plain text
-- in the same place.
dofile("tests/support/stubs.lua")
dofile("tests/support/game_sizes.lua")   -- (the game's text widths and spell counts; label_y, page_numbers)
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
settings["spellbook.show_unowned"] = true
settings["spellbook.panel_width"] = "0"     -- (its least width: the numbers of long lines on two rows)
settings["spellbook.panel_height"] = "300"  -- (tall enough for every line: the list doesn't scroll)
settings["spellbook.panel_pad"] = 2
step(); inventory_open = true; step(3)

-- the mouse at a point (both as the game reports images under it, and as its position)
local function at(x, y) mouse_point = { x, y }; mouse_at_ui(x, y) end
local function away() at(-1000, -1000); mouse_down = false; click = nil; step(2) end
-- A press and its release where the mouse is. The areas act on the press; the game reports its
-- click when the button is let go (on the first text button drawn whose area holds the mouse).
local function click_here() mouse_down = true; step(); mouse_down = false; click = { at_mouse = true }; step(3); click = nil end
local function is_button(label) return find("button", label) ~= nil end
local function is_text(label) return find("text", label) ~= nil and not is_button(label) end

-- with the mouse off the panel everything is a button
away()
local hide, uses, name = find("button", "[x] Show unowned"), find("button", "[x] Group uses"), find("button", "Projectiles")
check(hide and uses and name and find("button", "[ ] Merge chapters") and find("button", "Static proj."), "the mouse off the panel: the boxes and the lines' names are buttons")
local proj, pn, pys = page_numbers("Projectiles", "Static proj.")
check(proj:find("|") and pys[2] - pys[1] == 8, "padding 2, Projectiles' numbers on two rows, 8 apart: " .. proj)
local first_of_second
for n = 0, 60 do if pn[n] and pn[n][4] == pys[2] then first_of_second = n; break end end
local above = pn[0]
check(first_of_second and pn[first_of_second][3] == above[3], "the second row starts under the 0")

-- 1. between a line's two rows of numbers: on the second row's top rows, which the game also
-- takes as the first row's
local x, y = pn[first_of_second][3] + 1, pys[2] + 1.5
check(y < pys[1] + 11, "a row of the second row of numbers that the first row's text also holds")
at(x, y); step(2)
check(is_button(tostring(first_of_second)) and is_text("0") and is_text("Projectiles") and is_text("[x] Show unowned") and is_text("Static proj."),
  "the mouse there: the " .. first_of_second .. " is a button; the 0 above it, the line's name, the other lines and the boxes are plain text")
local as_text = find("text", "Projectiles")
check(as_text[3] == name[3] and as_text[4] == name[4], "the plain text is where the button was")
click_here()
check(SB.selected == "0:" .. (first_of_second + 1), "a click there selects the " .. first_of_second .. "'s page and no other (selected: " .. tostring(SB.selected) .. ")")
-- (and on the first row: its numbers are the buttons)
at(x, pys[1] + 1.5); step(2)
check(is_button("0") and is_text(tostring(first_of_second)) and is_text("Projectiles"), "the mouse on the first row: its numbers are buttons, the second row's and the name plain text")
-- (on the name's rows: the name, and the card)
at(name[3] + 2, name[4] + 3); step(2)
check(is_button("Projectiles") and is_text("0"), "the mouse on the name: the name is a button, the numbers plain text")
away()

-- 2. between two lines: the top row of Proj. modifiers, under a number of Static proj.
local _, sn = page_numbers("Static proj.", "Proj. modifiers")
local mods_y = label_y("Proj. modifiers")
x, y = sn[1][3] + 1, mods_y + 0.5
check(y < sn[1][4] + 11 and mods_y - label_y("Static proj.") == 18, "padding 2, the lines 18 apart: the next line's top row is one Static proj.'s numbers' text also holds")
at(x, y); step(2)
check(is_button("Proj. modifiers") and is_text("Static proj.") and not is_button("1"), "the mouse there: Proj. modifiers' name is a button; Static proj.'s name and numbers plain text")
click_here()
check(SB.selected == "2:1", "a click there selects Proj. modifiers' first page and no other (selected: " .. tostring(SB.selected) .. ")")
away()

-- 3. between Group uses and the first line: the list's top row, just under the box's 11 rows
local top = label_y("Projectiles")
x, y = uses[3] + 10, top + 0.5
check(y >= uses[4] + 11 and y < uses[4] + 12, "padding 2: the list's top row is the row just under Group uses' text")
at(x, y); step(2)
check(is_text("[x] Group uses") and is_text("[ ] Merge chapters") and is_button("Projectiles"), "the mouse there: the boxes are plain text, the first line's name a button")
click_here()
check(settings["spellbook.group_uses"] ~= false and SB.selected == "0:1",
  "a click there selects Projectiles' first page and doesn't untick Group uses (selected: " .. tostring(SB.selected) .. ")")
-- (and on the box's own rows it is the button, and is unticked)
at(uses[3] + 10, uses[4] + 4); step(2)
check(is_button("[x] Group uses") and is_text("[ ] Merge chapters") and is_text("Projectiles"), "the mouse on Group uses' letters: it is the button, the other box and the list plain text")
click_here()
check(settings["spellbook.group_uses"] == false, "a click there unticks Group uses")
away()
-- (Show unowned, under the search box: on its letters it is the button)
hide = find("button", "[x] Show unowned")
at(hide[3] + 10, hide[4] + 4); step(2)
check(is_button("[x] Show unowned") and is_text("[ ] Group uses") and is_text("Projectiles"), "the mouse on Show unowned's letters: it is the button, the other boxes and the list plain text")
click_here()
check(settings["spellbook.show_unowned"] == false, "a click there unticks Show unowned")
away()

-- 4. between a line with the arrows and the line under it. With Group uses unticked, 400 copies
-- of a projectile, each with its own uses, give Projectiles "« < 00/.. > »"; Static proj. is
-- the line under it
SB.set_show_unowned(PLAYER, true)
local projectile
for _, id in ipairs(SB.action_list) do if not projectile and SB.actions[id].type == 0 then projectile = id end end
for u = 1, 400 do SB.add(projectile, u, 1) end; step(3)
click = { match = "Projectiles" }; step(3); click = nil
local next_arrow, name_y = find("button", ">"), label_y("Static proj.")
-- (the arrows are 9 under their line's top, and at this padding a line is 18 tall)
local under = next_arrow and next_arrow[4] - 9 + 18
check(next_arrow and name_y == under and SB.selected == "0:1", "Projectiles selected, with its arrows, and Static proj.'s line under it")
x, y = next_arrow[3] + 1, under + 0.5
check(y < next_arrow[4] + 11, "the next line's top row is one the arrows' text also holds")
at(x, y); step(2)
check(not is_button(">") and find("text", ">") and find("text", ">")[3] == next_arrow[3], "the mouse there: the arrows are plain text, in the same place")
click_here()
check(SB.selected == "1:1",
  "a click there selects Static proj.'s first page, and Projectiles isn't turned to its next page (selected: " .. tostring(SB.selected) .. ")")
-- (on the arrows' own rows they are buttons)
at(next_arrow[3] + 1, next_arrow[4] + 3); step(2)
check(is_button(">"), "the mouse on the arrows' rows: they are buttons")
-- (a line's name lights up while the mouse is on one of its arrows)
hover_label, hover_xy = ">", { next_arrow[3], next_arrow[4] }; step(2)
local line_name = find_label("Projectiles")
check(line_name and line_name.color and line_name.color[3] == 0.7, "and with the mouse on >, its line's name lights up")
hover_label, hover_xy = nil, nil
-- (the rest of a line with arrows stands for its first page, as on any line: right of its name)
local pnl = find("panel")
at(pnl[2] + pnl[4] - 3, label_y("Projectiles") + 3); step(2)
check(SB.hover_target == "0:1", "the mouse right of Projectiles' name: its first page is looked at")
away()
print("\nall checks passed")
