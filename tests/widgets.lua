-- The drawing's shared helpers on their own (the panel kit's, files/kit/widgets.lua): an area's
-- edges, the squares a transparent area is made of, and nothing under the mouse while a control
-- holds it; and the widget IDs, the kit's and the spellbook's (files/ui/widgets.lua). (Checks
-- that dev/test_mutants.py found missing: the code could be changed at these places with no
-- test noticing.)
dofile("tests/support/stubs.lua")
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
print = function() end
local function ok(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local W = SB.widgets
step(); inventory_open = true; step(3)
local gui = GuiCreate()

-- Every widget ID is in the one table: the panel's own from the kit, the spellbook's added to
-- it. No two are the same number (a widget's highlight goes by its ID).
local by_number, ids, twice = {}, 0, {}
for name, id in pairs(W.ID) do
  ids = ids + 1
  if by_number[id] then twice[#twice + 1] = name .. " and " .. by_number[id] .. " (" .. id .. ")" end
  by_number[id] = name
end
table.sort(twice)
ok(#twice == 0, "no two widget IDs are the same number" .. (#twice > 0 and (": " .. table.concat(twice, ", ")) or ""))
-- A transparent area has a number for each of its squares (W.hit_area, below), and an area as
-- wide as the screen has many (a search box 640 wide and 11 tall: 59; they had room for 20
-- each, and ran into the next area's numbers and the search box's "x"). So the three areas of
-- no fixed size have a thousand numbers each, and no other widget's number is among them.
local among = {}
for _, area in ipairs({ "LIST_HIT", "TITLE_HIT", "SEARCH_HIT" }) do
  for name, id in pairs(W.ID) do
    if name ~= area and id >= W.ID[area] and id < W.ID[area] + 1000 then among[#among + 1] = name .. " in " .. area .. "'s" end
  end
end
table.sort(among)
ok(#among == 0, "no widget's ID is among the thousand of an area of no fixed size" .. (#among > 0 and (": " .. table.concat(among, ", ")) or ""))
ok(ids == 49 and W.ID.PANEL and W.ID.SEARCH and W.ID.SHOW_UNOWNED and W.ID.STAR and W.ID.PAGE,
  "the one table has the panel's IDs and the spellbook's: " .. ids)

-- An area holds its first column and row, and not the column and row just past it: of two
-- areas that touch, exactly one holds the mouse.
local function at(x, y) SB.mouse = { x, y } end
at(10, 20)
ok(W.mouse_in(10, 20, 5, 5), "the mouse on an area's first column and first row is in it")
ok(not W.mouse_in(5, 20, 5, 5), "and not in the area that ends at that column")
ok(not W.mouse_in(10, 15, 5, 5), "nor in the one that ends at that row")
at(14, 24)
ok(W.mouse_in(10, 20, 5, 5), "the mouse on an area's last column and last row is in it")
at(15, 22)
ok(not W.mouse_in(10, 20, 5, 5) and W.mouse_in(15, 20, 5, 5), "one column further: in the next area, not this one")
at(12, 25)
ok(not W.mouse_in(10, 20, 5, 5) and W.mouse_in(10, 25, 5, 5), "one row further: in the area below, not this one")
at(9, 22)
ok(not W.mouse_in(10, 20, 5, 5), "a column before it: not in it")
at(12, 19)
ok(not W.mouse_in(10, 20, 5, 5), "a row above it: not in it")
SB.mouse = nil
ok(not W.mouse_in(10, 20, 5, 5), "no mouse position: in no area")

-- A transparent area is made of squares as big as its shorter side (the game takes an image as
-- under the mouse within a square), the last one ending where the area ends.
local function squares(w, h)
  gui_log = {}
  local over = W.hit_area(gui, 9000, 100, 50, w, h, 0)
  local list = {}
  for _, wd in ipairs(gui_log) do if wd[1] == "image" and wd[2] == HB then list[#list + 1] = wd end end
  return list, over
end
local s = squares(30, 10)
ok(#s == 3 and s[1][3] == 100 and s[2][3] == 110 and s[3][3] == 120 and s[1][6] == 9000 and s[3][6] == 9002,
  "an area 30 x 10: three squares of 10 side by side, with the IDs that follow the first")
s = squares(25, 10)
ok(#s == 3 and s[3][3] == 115, "an area 25 x 10: three squares, the last ending where the area ends")
s = squares(10, 10)
ok(#s == 1 and s[1][3] == 100 and s[1][4] == 50, "a square area: one square")
s = squares(10, 30)
ok(#s == 3 and s[1][4] == 50 and s[2][4] == 60 and s[3][4] == 70 and s[3][3] == 100, "an area 10 x 30: three squares, one under the other")
local none, over = squares(0, 10)
ok(#none == 0 and over == false, "an area with no width: nothing drawn, and the mouse isn't on it")
none, over = squares(10, 0)
ok(#none == 0 and over == false, "nor one with no height")

-- While one of the panel's controls holds the mouse, the mouse is on nothing else: also for a
-- widget the game itself reports as under it.
hover_label = "a button"
GuiButton(gui, 9100, 0, 0, "a button")
ok(W.hovered(gui) == true, "the game has the mouse on a widget: it is under the mouse")
W.grab("scroll", {})
GuiButton(gui, 9100, 0, 0, "a button")
ok(W.hovered(gui) == false, "while a control holds the mouse: it isn't")
at(12, 22)
ok(not W.mouse_in(10, 20, 5, 5), "and the mouse is in no area")
gui_log = {}
ok(W.hit_area(gui, 9000, 100, 50, 30, 10, 0) == false and #gui_log == 0, "and a transparent area isn't drawn")
W.let_go()
GuiButton(gui, 9100, 0, 0, "a button")
ok(W.hovered(gui) == true and W.mouse_in(10, 20, 5, 5), "let go: as before")

-- The page list's view (the kit's, files/kit/list_view.lua): a part of a line is drawn while it ends
-- below the list's top (what is above it is behind the panel's top part) and all of it is
-- above the list's bottom (nothing is there to hide the rest).
local View = SB.list_view
View.area.top, View.area.bottom = 100, 200
ok(View.shown(150, 11), "a part inside the list: drawn")
ok(View.shown(195, 5) and not View.shown(196, 5), "one that ends on the list's last row: drawn; a row further: not")
ok(View.shown(95, 6) and not View.shown(95, 5), "one that ends on the list's first row: drawn; on the row before it: not")
ok(not View.shown(200, 5), "one under the list: not")
io.write("\nall checks passed\n")
