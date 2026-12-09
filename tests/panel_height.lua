-- The panel has a fixed height: its usual height has room for the eight spell types' lines,
-- under the search box and the boxes, which stay under the title bar. Made shorter than
-- its lines need, the page list scrolls, smoothly and by pixels. At its top a line can be partly
-- in view, the rest hidden behind the panel's top part, which is solid black (the list's own
-- background is partly see-through), with a thin divider at the list's edge. Nothing is under
-- the list to hide anything, so there a part of a line is drawn once all of it is above the
-- border's line.
-- The panel is then wider by a gutter for the scroll bar. The list scrolls
-- by itself to the line of a page just selected (and stays where it is when a line goes away);
-- the scroll bar's thumb scrolls it, and so does the mouse wheel while the panel has focus (from
-- a press on it until a press elsewhere; its border and title bar are then brighter), when the
-- wheel doesn't change the item held. The bottom edge resizes the panel's height, and the corner
-- both its width and height, and the title bar moves it, each with a marker centred on the mouse.
dofile("tests/support/stubs.lua")
dofile("tests/support/game_sizes.lua")
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
print = function() end
local function ok(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local W = SB.widgets
settings["spellbook.show_unowned"] = true
step(); inventory_open = true; step(3)
local function panel() return find("panel") end
local function image(id) for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] == id then return w end end end
local function thumb() return image(W.ID.SCROLL_THUMB) end
local function search_y() return find("text", "Filter by name...")[4] end
local LINES = { "Projectiles", "Static projectiles", "Projectile modifiers", "Multicasts", "Materials", "Other", "Utility", "Passives" }
local function shown()   -- which lines' names are drawn, as "1-8"
  local first, last
  for i, l in ipairs(LINES) do if find_label(l) then first = first or i; last = i end end
  return tostring(first) .. "-" .. tostring(last)
end
local function scroll_to(n) SB.ui.list_goal, SB.ui.list_scroll = n, n; step() end
local SETTLE = 16   -- frames for a scroll to arrive
local function press(x, y) mouse_at_ui(x, y); step(); mouse_down = true; step(); mouse_down = false; step() end
local function marker() return image(W.ID.CURSOR_MARK) end

-- its usual height: the eight lines fit exactly, with no scroll bar
local p = panel()
local picture = io.open(MOD_ROOT .. tostring(p.sprite):gsub("^mods/spellbook/", ""), "rb")
ok(p.sprite == "mods/spellbook/files/gfx/panel.png" and picture and p.sprite_highlight == p.sprite and p.alpha == 1,
  "its background is the mod's own picture (see-through inside), the same with the mouse on it")
picture:close()
local x0, y0, w0 = p[2], p[3], p[4]
-- One measure, 4 unless set, is the space around what each part of the panel holds and between the things
-- in it, to what is seen: letters (from 2 to 7 below a text's top), a card's frame (16 x 16, 2
-- inside its picture), the search box's frame; from the border's line (1 outside the panel's
-- area) or a divider.
--   the top part, 74: the title bar (4, letters, 4: one of its rows above the area), the line
--     under it, 4, the search box (11), 4, a box, 4, a box, 4, a box, 4, a box, 4, the divider;
--   a line of the list, 20: a card's frame and 4; the list has 4 more, above its first card,
--     and ends at the border's line, 1 past the panel's area.
local HEAD, ROW, PAD, GUTTER = 74, 20, 4, 6
local H = HEAD + 8 * ROW + PAD - 1
local top = y0 + HEAD     -- the list's top
local first = top + PAD - 2   -- its first line's top: its card's frame is 2 lower, 4 under the divider
ok(H == 237 and p[5] == H and shown() == "1-8" and not thumb(), "its usual height, 237: the eight lines fit, with no scroll bar")
-- where the search box's text is: 4 under the title bar's line, whatever the panel's height
local SEARCH_Y = y0 - 1 + 2 * PAD + 6 + 1 + PAD
-- its top part (the title bar, the search box and the boxes) is solid black, out to the
-- border's line, also while the list doesn't scroll; a divider on it, at the list's edge, is
-- a line of the border's tan from one side of the border to the other. Nothing is under the list
local function part(id, color)   -- x, y, width, height, and whether it is that colour, solid
  local c = image(id)
  if not c then return "none" end
  local right = c[5] == 1 and c.color[1] == color[1] and c.color[2] == color[2] and c.color[3] == color[3]
  return table.concat({ c[3], c[4], c.sx * 20, c.sy * 20, tostring(right) }, " ")
end
local BLACK, TAN = { 0, 0, 0 }, { 148 / 255, 128 / 255, 100 / 255 }
local function is(id, color, x, y, w, h) return part(id, color) == table.concat({ x, y, w, h, "true" }, " ") end
ok(is(W.ID.COVER, BLACK, x0 - 1, y0 - 1, w0 + 2, HEAD + 1), "the top part is solid black: " .. part(W.ID.COVER, BLACK))
ok(not image(W.ID.COVER + 1) and not image(W.ID.DIVIDER + 1), "there is no bottom part")
ok(is(W.ID.DIVIDER, TAN, x0 - 1, top - 1, w0 + 2, 1) and image(W.ID.DIVIDER).z < image(W.ID.COVER).z,
  "a divider in the top part's last row, in front of it: " .. part(W.ID.DIVIDER, TAN))
-- the title bar: from the border's line at the top and the sides; its letters 4 inside it
local strip, line, title_text = image(W.ID.TITLE_BAR), image(W.ID.TITLE_LINE), find("text", "SPELLBOOK")
ok(strip[3] == x0 - 1 and strip[4] == y0 - 1 and strip.sx * 20 == w0 + 2 and strip.sy * 20 == 2 * PAD + 6 and line[4] == y0 - 1 + 2 * PAD + 6 and line.sx * 20 == w0 + 2,
  "the title bar is 14 tall, from border to border, with a line under it")
ok(title_text[3] == x0 - 1 + PAD and title_text[4] + 2 == y0 - 1 + PAD, "its letters are 4 from the border's line, above and on the left, and 4 from its foot")
-- the search box: 4 under that line, 4 from the border's line at its sides
local input = find("input")
ok(input.y == line[4] + 1 + PAD and input.y == SEARCH_Y and input.x == x0 - 1 + PAD and input.x + input.w + PAD == x0 + w0 + 1,
  "the search box: 4 under the title bar's line, 4 from the border's line on either side")
-- the four boxes: 4 under the search box, 4 apart, 4 above the divider
local hide, faves, merge, uses = find("button", "[x] Show unowned"), find("button", "[ ] Favorites only"),
  find("button", "[ ] Merge chapters"), find("button", "[x] Group uses")
ok(hide[3] == x0 - 1 + PAD and faves[3] == hide[3] and merge[3] == hide[3] and uses[3] == hide[3] and hide[4] + 2 == input.y + 11 + PAD
  and faves[4] + 2 == hide[4] + 2 + 6 + PAD and merge[4] + 2 == faves[4] + 2 + 6 + PAD and uses[4] + 2 == merge[4] + 2 + 6 + PAD
  and top - 1 == uses[4] + 2 + 6 + PAD,
  "the boxes' letters: 4 under the search box, 4 apart, 4 above the divider: " .. hide[4] .. ", " .. faves[4] .. ", " .. merge[4] .. ", " .. uses[4])
-- the list: its first card's frame 4 under the divider, the cards' frames 4 apart, the last 4 above the border's line
-- (a line's card, { x, y }, from the button over it, which is 1 inside the card's picture)
local function card(type)
  for _, w in ipairs(gui_log) do if w[1] == "imagebutton" and w[5] == W.ID.ROW_BUTTON + type then return { w[3] - 1, w[4] - 1 } end end
end
local card1, card8 = card(0), card(7)
ok(card1[2] + 2 == top + PAD and card1[1] + 2 == x0 - 1 + PAD and card(1)[2] == card1[2] + 16 + PAD and card8[2] + 2 + 16 + PAD == y0 + H + 1,
  "the cards' frames: 4 under the divider and right of the border's line, 4 apart, 4 above the border's line under the list")
ok(label_y("Projectiles") == first and label_y("Passives") == first + 7 * ROW + 5 and search_y() == SEARCH_Y,
  "a line's name is level with its card's frame (a lone name level with its middle)")

-- fewer lines: the panel is as tall
settings["spellbook.show_unowned"] = false; SB.add("S0_1", -1, 1); step(4)
ok(panel()[5] == H and shown() == "1-1" and search_y() == SEARCH_Y, "with one line: as tall")
settings["spellbook.show_unowned"] = true; step(4)

-- a panel one line shorter: seven of the eight lines fit, and the list scrolls, with a scroll
-- bar in a gutter of its own. A page of the last line selected: the list scrolls to it, smoothly
local SHORT = H - ROW
SB.set_setting("panel_height", tostring(SHORT)); step(2)
ok(panel()[5] == SHORT and shown() == "1-7" and thumb(), "one line shorter, 217: seven lines in view, and a scroll bar")
SB.switch_page(PLAYER, "7:1"); step()
ok(label_y("Projectiles") == first - 7, "Passives selected: its line isn't in view: the list starts to move (7 of 20 after a frame)")
step(SETTLE)
p = panel()
ok(p[5] == SHORT and shown() == "2-8" and SB.selected == "7:1" and label_y("Static projectiles") == first,
  "then it has scrolled a line down: the Passives line is in view, the first line out of it")
ok(p[4] == w0 + GUTTER and p[2] == x0 and find("panel")[2] == x0, "the panel is 6 wider, on its right, for the scroll bar")
local t, track = thumb(), image(W.ID.SCROLL_TRACK)
-- (the list's lines end 4 before the panel's area does, at x0 + w0 - 4; the border's line is 1 after the area)
ok(track and track[3] == x0 + w0 - PAD + PAD + 1 and track[3] + 2 + PAD == x0 + w0 + GUTTER + 1,
  "the scroll bar in that gutter: 4 clear of the list, 4 from the border's line")
ok(track[4] == top + PAD and track.sy * 20 == 7 * ROW + PAD - 2 * PAD and t[3] == track[3] and t[4] + t.sy * 20 == track[4] + track.sy * 20,
  "its track 4 from the divider above the list and the border's line below it, its thumb at the bottom")

-- part of a line in view at the list's top: what is out of view is behind the top part
scroll_to(10)
local name, cover = find("button", "Projectiles"), image(W.ID.COVER)
ok(name and name[4] == first - 10, "scrolled 10: the first line is half in view, drawn 10 above the list's top")
ok(is(W.ID.COVER, BLACK, x0 - 1, y0 - 1, w0 + GUTTER + 2, HEAD + 1) and cover.z < name.z and is(W.ID.DIVIDER, TAN, x0 - 1, top - 1, w0 + GUTTER + 2, 1),
  "the top part and its divider, as wide as the panel with its gutter, are in front of the list: " .. part(W.ID.COVER, BLACK))
ok(find("text", "SPELLBOOK").z < cover.z and find("text", "Filter by name...").z < cover.z and find("button", "[x] Show unowned").z < cover.z
  and find("button", "[x] Group uses").z < cover.z,
  "the title, the search box and the boxes are in front of it")
-- at the list's bottom nothing hides what is out of view: a part of a line is drawn once all
-- that is seen of it is above the border's line (a text's letters and their tails, 10 from its
-- top; a card's frame, 18 from its picture's top). The last line is 20 further down unscrolled
ok(not card(7) and not find("button", "Passives"), "scrolled 10: the last line reaches past the border's line: neither its card nor its name is drawn")
scroll_to(12)
ok(not card(7) and not find("button", "Passives"), "scrolled 12: the same")
scroll_to(13)
ok(find("button", "Passives") and not card(7), "scrolled 13: its name is all above the border's line: drawn; its card not yet")
scroll_to(15)
ok(find("button", "Passives") and not card(7), "scrolled 15: the same")
scroll_to(16)
ok(card(7) and card(7)[2] == first + 7 * ROW - 16 and card(7)[2] + 2 + 16 == y0 + SHORT + 1, "scrolled 16: its card's frame ends at the border's line: drawn")

-- a button partly hidden is only clicked with the mouse in the list
scroll_to(15)
local one = find("button", "1")
ok(one[4] == first + 9 - 15, "(scrolled 15: the first line's numbers are half hidden)")
hover_none(); mouse_at_ui(one[3] + 2, top - 3); click = { match = "1" }; step()
ok(SB.selected == "7:1", "a click on the hidden part of a number does nothing")
click = nil; mouse_at_ui(one[3] + 2, top + 2); click = { match = "1" }; step(4)
ok(SB.selected == "0:2", "a click on the part in view selects its page")
mouse_at_ui(50, 300); step(SETTLE)
ok(shown() == "1-7" and label_y("Projectiles") == first, "(its line is brought into view: back at the first line)")

-- focus: a press on the panel gives it, a press anywhere else takes it away. With it the
-- panel's border and title bar are brighter, and the mouse wheel scrolls the list, a line a notch
local function title() return image(W.ID.TITLE_BAR) end
local function edges() local n = 0; for i = 0, 3 do if image(W.ID.FOCUS_EDGE + i) then n = n + 1 end end return n end
SB.switch_page(PLAYER, "7:1"); step(SETTLE)
ok(shown() == "2-8", "(Passives selected again: scrolled to its line)")
mouse_at_ui(x0 + 118, y0 + 40); step(2)
ok(not SB.ui.panel_focus and edges() == 0 and title()[5] == 0.22 and find("text", "SPELLBOOK").color[1] == 0.8,
  "the mouse over the panel, no press: no focus; its border and title bar as usual")
wheel = -1; step(); wheel = 0; step(SETTLE)
ok(shown() == "2-8", "a notch up without focus, the mouse over the panel: nothing")
press(x0 + 118, y0 + 40)   -- (beside the boxes: on no button)
local e = image(W.ID.FOCUS_EDGE)
ok(SB.ui.panel_focus == true and edges() == 4 and e[3] == x0 - 2 and e[4] == y0 - 2 and e.color[1] == 0.95,
  "a press on the panel: it has focus, and a brighter line is drawn over its border")
ok(title()[5] == 0.45 and find("text", "SPELLBOOK").color[1] == 1 and image(W.ID.TITLE_LINE)[5] == 1, "its title bar is stronger, the title white")
mouse_at_ui(50, 300); step()
ok(SB.ui.panel_focus == true and edges() == 4, "the mouse moved off the panel: it keeps focus")
wheel = -1; step(); wheel = 0; step(SETTLE)
ok(shown() == "1-7" and thumb()[4] == top + PAD, "a notch up with focus, wherever the mouse is: back to the first line, the thumb at the top")
wheel = -1; step(); wheel = 0; step(SETTLE)
ok(shown() == "1-7" and label_y("Projectiles") == first, "another notch up: it stays there")
press(50, 300)
ok(not SB.ui.panel_focus and edges() == 0 and title()[5] == 0.22, "a press elsewhere: no focus, the border and title bar as usual again")
wheel = 1; step(); wheel = 0; step(SETTLE)
ok(shown() == "1-7", "a notch down without focus: nothing")
right_down = true; mouse_at_ui(x0 + 118, y0 + 40); step(); right_down = false; step()
ok(SB.ui.panel_focus == true, "a press of the right button on the panel gives focus too")
inventory_open = false; step(2); inventory_open = true; step(3)
ok(not SB.ui.panel_focus and edges() == 0, "the inventory closed and opened: no focus")

-- with focus, the wheel doesn't change the item held: what the game did with it is undone.
-- The game as it is taken to work, from a state seen in play (after turns of the wheel over
-- the panel, the two items next to the held wand in the wheel's order were still switched on
-- as held, one of them a flask, which poured when the wand was fired): each frame, when
-- mActiveItem isn't mActualActiveItem, it puts away the item mActualActiveItem names, takes
-- mActiveItem in hand and writes it in mActualActiveItem. So mActualActiveItem has to keep
-- naming the item the game took in hand: with 0 written there, that item is never put away.
local inv2 = comps[INV2].f
local flask = new_entity("flask", nil)
local in_hand = { [WAND] = true }
local function game_holds()
  if inv2.mActiveItem ~= inv2.mActualActiveItem then
    in_hand[inv2.mActualActiveItem] = nil
    in_hand[inv2.mActiveItem] = true
    inv2.mActualActiveItem = inv2.mActiveItem
  end
end
inv2.mActiveItem, inv2.mActualActiveItem = WAND, WAND
press(x0 + 118, y0 + 40); step()
wheel = 1; step(); wheel = 0
inv2.mActiveItem = flask; game_holds()   -- (the game holds the next item)
step(); game_holds()
ok(inv2.mActiveItem == WAND and inv2.mForceRefresh == true,
  "a notch with focus, and the game held another item: the one held before is held again, and the game is asked to show it")
ok(in_hand[WAND] and not in_hand[flask], "and the item the game held meanwhile is put away: one item is in hand, not two")
step(SETTLE)
wheel = 1; step(); wheel = 0
inv2.mActiveItem = flask   -- (the game names the next item and hasn't taken it in hand yet)
step(); game_holds()
ok(inv2.mActiveItem == WAND and in_hand[WAND] and not in_hand[flask], "the same when the game had only named the next item: the wand is in hand, alone")
step(SETTLE)
inv2.mActiveItem = flask; step(3)
ok(inv2.mActiveItem == flask, "the held item changed with no turn of the wheel (a number key): left alone")
inv2.mActualActiveItem, inv2.mForceRefresh = 7, false
wheel = 1; step(); wheel = 0; step(2)
ok(inv2.mActiveItem == flask and inv2.mActualActiveItem == 7 and inv2.mForceRefresh == false,
  "a notch with focus that the game did nothing with: the inventory isn't touched")
step(SETTLE)
press(50, 300); step()
inv2.mActiveItem = WAND; step(SETTLE)
wheel = 1; step(); wheel = 0; inv2.mActiveItem = flask; step(3)
ok(inv2.mActiveItem == flask, "the wheel without focus: the game's change stays")

-- selecting a page whose line isn't in view brings it into view (a shorter panel: six lines fit)
SB.switch_page(PLAYER, "0:1"); step(4)
local SIX = 6 * ROW   -- (the list's height then: the eight lines and the 4 around them are 44 more)
SB.set_setting("panel_height", tostring(HEAD + SIX - 1)); step(SETTLE)
ok(panel()[5] == 193 and shown() == "1-6" and thumb(), "(193 tall: six of the eight lines are in view)")
SB.switch_page(PLAYER, "7:1"); step()
ok(label_y("Static projectiles") == first + ROW - 15, "Passives selected: the list is on its way down (15 of 44 after a frame)")
step(SETTLE)
ok(shown() == "3-8" and label_y("Passives") == first + 7 * ROW - 44 + 5 and card(7)[2] + 2 + 16 + PAD == top + SIX,
  "then the Passives line is in view, at the bottom, its card's frame 4 above the border's line")
SB.switch_page(PLAYER, "1:1"); step(SETTLE)
ok(shown() == "2-7" and label_y("Static projectiles") == first, "Static projectiles selected: scrolled up just far enough, its card's frame 4 under the divider")

-- a line that goes away leaves the list where it is: at its end, if it was scrolled there (not
-- back up to the selected page's line). With "Show unowned" unticked and one spell of each type, each
-- line has one page; the last line's spell goes, and its line with it
settings["spellbook.show_unowned"] = false
for t = 1, 7 do SB.add("S" .. t .. "_1", -1, 1) end
SB.switch_page(PLAYER, "7:1"); step(SETTLE)
ok(shown() == "3-8" and SB.selected == "7:1", "(a spell of each type, Passives selected: scrolled to the end)")
SB.change_count(SB.groups["S7_1#-1"], -1); SB.save(); step(SETTLE)
ok(shown() == "2-7" and label_y("Utility") == first + 6 * ROW - 24 + 5 and SB.selected == "0:1",
  "the Passives line gone, the first page selected in its place: the list stays at its end, that page's line out of view")
SB.add("S7_1", -1, 1); settings["spellbook.show_unowned"] = true
SB.switch_page(PLAYER, "1:1"); step(SETTLE)

-- the thumb dragged: the list follows at once; the bar lights up under the mouse
t = thumb()
mouse_at_ui(x0 + w0 + 2, t[4] + 3); step(2)
ok(thumb().color and thumb().color[3] == W.VIEW[3] and SB.hover_ui == true, "the mouse on the scroll bar: the thumb lights up")
mouse_down = true; step()
mouse_at_ui(x0 + w0 + 2, top - 30); step()
ok(shown() == "1-6" and thumb()[4] == top + PAD and label_y("Projectiles") == first, "the thumb dragged to the top: the first line at the top, at once")
mouse_at_ui(x0 + w0 + 2, top + 300); step()
ok(shown() == "3-8" and label_y("Passives") == first + 7 * ROW - 44 + 5, "dragged to the bottom: the last line at the bottom")
mouse_at_ui(x0 + w0 + 2, top + 16); step()   -- (the thumb, held 3 below its top, 9 down its 31 of travel)
local half = label_y("Projectile modifiers")
ok(half and half ~= first and (half - first) % ROW ~= 0, "dragged part of the way: the lines stop wherever the thumb is, not on a whole line")
mouse_down = false; step(2)
mouse_at_ui(50, 300); step(2)
ok(label_y("Projectile modifiers") == half and SB.selected == "1:1", "let go: it stays there, and no page was selected by the drag")
local S = H - 20   -- (20 shorter than its usual height: the eight lines don't fit)
settings["spellbook.panel_height"] = tostring(S); settings["spellbook.panel_pos"] = nil; step(SETTLE)

-- the title bar: the marker for moving the panel, centred on the mouse (15 x 15); not on its arrow
ok(not marker(), "(the mouse off the panel: no marker)")
hover_title_bar(); mouse_at_ui(x0 + 5, y0 + 6); step(2)
ok(marker() and marker()[2]:find("move.png") and marker()[3] == x0 + 5 - 7.5 and marker()[4] == y0 + 6 - 7.5,
  "the mouse on the title bar: the four-way marker, centred on the mouse")
hover_title_arrow(); mouse_at_ui(x0 + w0 - 5, y0 + 6); step(2)
ok(not marker(), "on the arrow that collapses the panel: no marker")
hover_none(); mouse_at_ui(50, 300); step(2)

-- the bottom edge: lit under the mouse, with a marker centred on the mouse; dragged down, the
-- panel is taller and the eight lines fit
local function bottom_edge() return image(W.ID.RESIZE_EDGE + 1) end
local function right_edge() return image(W.ID.RESIZE_EDGE) end
ok(panel()[5] == S and panel()[4] == w0 + GUTTER and not bottom_edge() and not marker(), "(20 shorter than usual, scrolling; the bottom edge isn't lit)")
mouse_at_ui(x0 + 40, y0 + S + 1); step(2)
ok(bottom_edge() and not right_edge() and marker() and marker()[2]:find("resize_down") and marker()[3] == x0 + 40 - 3.5 and marker()[4] == y0 + S + 1 - 6.5,
  "the mouse on the bottom edge: it lights up, with the up-and-down marker centred on the mouse (7 x 13)")
mouse_down = true; step()
mouse_at_ui(x0 + 40, y0 + S + 1 + 20); step()
ok(panel()[5] == H and panel()[4] == w0 and shown() == "1-8" and not thumb(), "dragged 20 down: 237 tall: the eight lines fit, no scroll bar, the panel its own width")
ok(search_y() == SEARCH_Y and settings["spellbook.panel_height"] == tostring(S), "the search box where it was; not kept while the button is held")
mouse_down = false; step()
ok(settings["spellbook.panel_height"] == tostring(H) and settings["spellbook.panel_pos"] == x0 .. "," .. y0 and settings["spellbook.panel_width"] == nil,
  "let go: the height is kept, and the panel's place; the width isn't touched")
mouse_at_ui(50, 300); step(2)
inventory_open = false; step(2); inventory_open = true; step(3)
ok(panel()[5] == H and card(7)[2] + 2 + 16 + PAD == y0 + H + 1, "inventory closed and opened: still 237 tall, the last card's frame 4 above its bottom")

-- the right edge by itself still changes only the width
mouse_at_ui(x0 + w0 + 1, y0 + 60); step(2)
ok(right_edge() and not bottom_edge() and marker()[2]:find("resize_across"), "the mouse on the right edge: only it lights up, with the across marker")

-- the corner: both edges light up, the slanted marker; dragged, both sizes change
mouse_at_ui(x0 + w0 + 1, y0 + H - 3); step(2)
ok(right_edge() and bottom_edge() and marker()[2]:find("resize_both"), "the right edge near the bottom corner: both light up, with the slanted marker")
mouse_at_ui(x0 + w0 - 3, y0 + H + 1); step(2)
ok(right_edge() and bottom_edge() and marker()[2]:find("resize_both"), "the bottom edge near the corner: the same")
mouse_down = true; step()
mouse_at_ui(x0 + w0 - 3 + 10, y0 + H + 1 - 30); step()
ok(panel()[4] == w0 + 10 + GUTTER and panel()[5] == H - 30 and thumb(), "dragged 10 right and 30 up: 10 wider (and the gutter, as the list scrolls again), 30 shorter")
mouse_at_ui(x0 + w0 - 3 + 10, y0 - 500); step()
ok(panel()[5] == HEAD + ROW + PAD - 1, "dragged far up: it stops at its least height: room in the list for its first line (its card, and 4 above and below it) and no more")
mouse_at_ui(x0 + w0 - 3 + 10, y0 + 3000); step()
ok(panel()[5] == 360 - 4, "dragged far down: at most the screen's height")
mouse_at_ui(x0 + w0 - 3 + 10, y0 + H + 1 - 30); step()
mouse_down = false; step()
ok(settings["spellbook.panel_width"] == tostring(w0 + 10) and settings["spellbook.panel_height"] == tostring(H - 30), "let go: both are kept, the width without the gutter")
mouse_at_ui(50, 300); step(2)

-- collapsed: only the title bar, whatever the height; expanded again, as tall as before
SB.set_panel_collapsed(PLAYER, true); step(2)
ok(panel()[5] == 12 and panel()[4] == w0 + 10 + GUTTER and not thumb(), "collapsed: just the title bar, as wide as the panel was: the scroll bar's gutter is kept")
mouse_at_ui(x0 + 40, y0 + 12 + 1); step(2)
ok(not bottom_edge() and not marker(), "and its bottom edge doesn't light up")
SB.set_panel_collapsed(PLAYER, false); step(2)
ok(panel()[5] == H - 30 and panel()[4] == w0 + 10 + GUTTER and thumb(), "expanded: 197 tall again, as wide, the scroll bar back")
SB.set_setting("panel_height", "300"); step(4)
ok(panel()[4] == w0 + 10 and not thumb(), "(the panel made taller: no scroll bar, no gutter)")
SB.set_panel_collapsed(PLAYER, true); step(2)
ok(panel()[4] == w0 + 10, "collapsed with no scroll bar: no gutter")
io.write("\nall checks passed\n")
