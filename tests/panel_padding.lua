-- The panel's padding: one measure for the space around what each part of the panel holds (the
-- title bar, the boxes, the page list, the search box) and between the things in it. It is the
-- mod setting "Panel padding": 4 unless set, a whole number from 2 to 8. The space is measured
-- to what is seen: a text's letters (from 2 to 7 below its top), a card's frame (16 x 16, 2
-- inside its picture), the search box's frame (11 tall); from the border's line (1 outside the
-- panel's area) or a divider.
dofile("tests/support/stubs.lua")
dofile("tests/support/game_sizes.lua")
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
print = function() end
local function ok(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local W = SB.widgets
settings["spellbook.show_unowned"] = true
step(); inventory_open = true; step(3)
local function image(id) for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] == id then return w end end end
-- (a line's card, { x, y }, from the button over it, which is 1 inside the card's picture)
local function card(type)
  for _, w in ipairs(gui_log) do if w[1] == "imagebutton" and w[5] == W.ID.ROW_BUTTON + type then return { w[3] - 1, w[4] - 1 } end end
end

-- the panel laid out with the padding p
local function laid_out(p, said)
  local pnl = find("panel")
  local x0, y0, w0, h0 = pnl[2], pnl[3], pnl[4], pnl[5]
  local left, top_line, right_line, bottom_line = x0 - 2, y0 - 2, x0 + w0 + 1, y0 + h0 + 1   -- the border's line
  ok(w0 == 112 + 3 * p and right_line + 1 == 513 and y0 == 50,
    said .. ": the usual width leaves the text 96 beside a card (" .. w0 .. " wide), the border still ending at x 513")
  ok(h0 == 17 * p + 169, said .. ": the usual height has room for eight lines (" .. h0 .. " tall)")
  -- the title bar
  local strip, line, title = image(W.ID.TITLE_BAR), image(W.ID.TITLE_LINE), find("text", "SPELLBOOK")
  ok(strip[3] == left + 1 and strip[4] == top_line + 1 and strip.sx * 20 == w0 + 2 and strip.sy * 20 == p + 6 + p and line[4] == strip[4] + p + 6 + p,
    said .. ": the title bar from border to border, its letters' height and the padding above and below them")
  ok(title[3] == left + 1 + p and title[4] + 2 == top_line + 1 + p, said .. ": the title's letters that far from the border's line, above and on the left")
  local arrow = image(W.ID.ARROW + 3)   -- (the arrow's widest row, 7 wide)
  ok(arrow[3] + 7 + p == right_line, said .. ": the arrow that far from the border's line on the right")
  -- the search box, under the title bar
  local input = find("input")
  ok(input.y == line[4] + 1 + p and input.x == left + 1 + p and input.x + input.w + p == right_line,
    said .. ": the search box that far under the title bar's line, and from the border's line at its sides")
  -- the four boxes under it
  local hide, faves, merge, uses = find("button", "[x] Show unowned"), find("button", "[ ] Only show faves"),
    find("button", "[ ] Merge chapters"), find("button", "[x] Group uses")
  local div = image(W.ID.DIVIDER)
  ok(hide[3] == title[3] and faves[3] == title[3] and merge[3] == title[3] and uses[3] == title[3] and hide[4] + 2 == input.y + 11 + p
    and faves[4] + 2 == hide[4] + 2 + 6 + p and merge[4] + 2 == faves[4] + 2 + 6 + p and uses[4] + 2 == merge[4] + 2 + 6 + p
    and div[4] == uses[4] + 2 + 6 + p,
    said .. ": the boxes' letters that far under the search box, from each other and above the divider")
  -- the page list, down to the border's line
  local c0, c1, c7 = card(0), card(1), card(7)
  ok(c0[1] + 2 == left + 1 + p and c0[2] + 2 == div[4] + 1 + p and c1[2] == c0[2] + 16 + p and c7[2] + 2 + 16 + p == bottom_line,
    said .. ": the cards' frames that far from the border's line at the side, the divider above, each other and the border's line below")
  ok(find("button", "Projectiles")[3] == c0[1] + 2 + 16 + p, said .. ": a line's name that far from its card's frame")
  ok(not image(W.ID.DIVIDER + 1) and not image(W.ID.COVER + 1), said .. ": nothing under the list")
end

laid_out(4, "not set (4)")
for _, try in ipairs({ { 3, 3 }, { 2, 2 }, { 8, 8 }, { 3.4, 3 }, { 3.6, 4 }, { 0, 2 }, { 100, 8 }, { "5", 5 }, { "wide", 4 } }) do
  settings["spellbook.panel_pad"] = try[1]; step(2)
  laid_out(try[2], "set to " .. tostring(try[1]) .. " (" .. try[2] .. ")")
end

-- its least width and height, and the collapsed panel, follow it too
-- (with one line in the list, so that it doesn't scroll: a list that scrolls has a gutter beside it)
SB.add("LIGHT_BULLET", 3, 1); settings["spellbook.show_unowned"] = false; step(3)
for _, p in ipairs({ 2, 4, 8 }) do
  settings["spellbook.panel_pad"] = p
  settings["spellbook.panel_width"], settings["spellbook.panel_height"] = "0", "0"; step(2)
  local pnl = find("panel")
  -- (a card's frame, a text 56 wide and the padding around and between them, or the widest box,
  -- "[x] Only show faves", 79 wide, with the padding at its sides: whichever needs more)
  ok(pnl[4] == math.max(72 + 3 * p, 77 + 2 * p), "at " .. p .. ", the least width: what a line of the list needs, or the widest box (" .. pnl[4] .. ")")
  ok(pnl[5] == (8 * p + 42) + (16 + p + p) - 1, "at " .. p .. ", the least height: one line in the list, with the padding above and below its card (" .. pnl[5] .. ")")
  settings["spellbook.panel_width"], settings["spellbook.panel_height"] = nil, nil
  SB.set_panel_collapsed(PLAYER, true); step(2)
  local strip = image(W.ID.TITLE_BAR)
  ok(find("panel")[5] + 2 == strip.sy * 20 and strip.sy * 20 == p + 6 + p, "at " .. p .. ", collapsed: the title bar and nothing else")
  SB.set_panel_collapsed(PLAYER, false); step(2)
end

-- while the list scrolls: the scroll bar that far from the list, the border's line and the divider
settings["spellbook.panel_pad"], settings["spellbook.show_unowned"] = 5, true
settings["spellbook.panel_height"] = tostring(17 * 5 + 169 - 20); step(20)   -- (20 less than its usual height)
local pnl, track = find("panel"), image(W.ID.SCROLL_TRACK)
local div = image(W.ID.DIVIDER)
ok(track and pnl[4] == 112 + 3 * 5 + 2 + 5, "at 5, the panel too short for its eight lines: the list scrolls, and the panel is wider by the scroll bar and the padding")
ok(track[3] + 2 + 5 == pnl[2] + pnl[4] + 1 and track[4] == div[4] + 1 + 5 and track[4] + track.sy * 20 + 5 == pnl[3] + pnl[5] + 1,
  "the scroll bar 5 from the border's line beside and below it, and from the divider above the list")
ok(find("input").x + find("input").w + 5 == pnl[2] + pnl[4] + 1, "the search box as wide as the panel is then")

-- the mod settings: a slider from 2 to 8, at 4 to begin with
load_settings()
local found
for _, st in ipairs(mod_settings) do if st.id == "panel_pad" then found = st end end
ok(found and found.ui_name == "Panel padding" and found.value_default == 4 and found.value_min == 2 and found.value_max == 8,
  "the mod setting \"Panel padding\": 4 to begin with, from 2 to 8")
io.write("\nall checks passed\n")
