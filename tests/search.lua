-- The search box ("Filter by name"): while it has text, only the spells whose name holds the
-- text (any case) are listed, on every line's pages, grouped as usual; with unowned spells shown,
-- the ones you have none of too, faded. A line with no such spell isn't listed. The text
-- only filters the pages: the selected page stays while there is such a page, and a page
-- filtered away isn't gone back to, also once the box is emptied. While the box has the keyboard,
-- the player's controls are off, so typing doesn't work the game's keys; they come back when it
-- loses the keyboard, when the inventory closes, and when a run saved meanwhile is loaded.
dofile("tests/support/stubs.lua")
add_tag(WAND, "wand")
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
step()
SB.add("LIGHT_BULLET", -1, 1); SB.add("BOMB", 3, 2); SB.add("BOMB", 1, 1); SB.add("DAMAGE", -1, 1)
inventory_open = true; step(3)
SB.switch_page(PLAYER, "2:1"); step(3)
local hint = find_text("^Filter by name%.%.%.$")
check(find("input") and hint and hint[3] == find("input").x + 2 and hint[4] == find("input").y,
  "an empty search box, saying Filter by name..., where typed text is drawn")
for _, w in ipairs(gui_log) do check(not (w[1] == "tooltip" and tostring(w[2]):find("Search")), "the box has no tooltip (it would cover the box)") end

-- the mouse over the box (the transparent image over it)
local function over_box() local b = find("input"); hover_label, hover_xy = HB, { b.x, b.y } end
local function click_box() over_box(); step(); mouse_down = true; step(); mouse_down = false; hover_none(); step() end
-- keys, by SDL scancode: a key goes down for a frame (with Shift for a capital)
local CODES = { [" "] = 44, ["-"] = 45 }
for i = 0, 25 do CODES[string.char(97 + i)] = 4 + i end
local function tap(code, shift) keys_down[code] = true; keys_down[225] = shift or nil; step(); keys_down[code] = nil; keys_down[225] = nil; step() end
-- clicks into the box if needed, deletes what is there (holding Backspace), types s
local function type_text(s)
  if not SB.ui.search_focus then click_box() end
  if SB.search_text ~= "" then keys_down[42] = true; step(18 + 3 * #SB.search_text + 3); keys_down[42] = nil; step() end
  for ch in s:gmatch(".") do tap(CODES[ch:lower()], ch ~= ch:lower()) end
  step(3)
end

-- the mouse over the box without a click (running with the inventory open): it takes no typing
-- (seen in play: holding A typed "aaaa")
over_box(); step(); tap(4); tap(4)
check(SB.search_text == "" and find("input").options[1] == 2 and not SB.ui.search_focus,
  "the mouse over the box, no click: nothing typed (the game's box is drawn non-interactive)")
hover_none(); step()
type_text("BoM")
check(SB.selected == "0:1" and SB.shown == "0:1" and row_str() == "BOMB#3",
  "\"BoM\" typed on Modifiers 0, which has no such spell: the first page there is, Projectiles 0, with Bomb alone: " .. row_str())
check(find("text", "Projectiles 0") and find("button", "Projectiles") and find_count("^3$"), "\"Page: Projectiles 0\", named as its line is; the count shown (3)")
check(not find("button", "Proj. modifiers") and not find("button", "Projectile modifiers") and not SB.layout().by_type[2][1],
  "the line with no such spell isn't listed")
check(not find_text("^Filter by name%.%.%.$"), "no Filter by name... while there is text")
check(globals["spellbank2_selected"] == "0:1", "the page selected now is the one saved")

-- copies taken from the pages left are counted as from any page
local card = row()[1].e
press_on(1); set_parent(card, WAND); set_slot(card, 1); mouse_down = false; step(4)
check(group("BOMB", 3).count == 1 and where("BOMB").total == 3 and row_str() == "BOMB#3", "one copy into a wand while the box has text")

-- unowned spells shown: the spells you have none of too, faded
type_text("t")
check(page_str("0:1") == "LIGHT_BULLET#-1", "\"t\", unowned spells not shown: only yours: " .. page_str("0:1"))
SB.set_show_unowned(PLAYER, true); step(3)
check(page_str("0:1") == "LIGHT_BULLET#-1 -SPLITTER -ACID_TRAIL" and page_str("6:1") == "-TELEPORT_PROJECTILE",
  "unowned shown: faded ones too, each on its own line's page: " .. page_str("0:1") .. " / " .. page_str("6:1"))
SB.set_show_unowned(PLAYER, false); step(3)

-- emptied: the selected page stays
type_text("")
check(SB.selected == "0:1" and SB.shown == "0:1" and find("button", "Proj. modifiers") ~= nil,
  "emptied: Projectiles 0 stays selected, and Modifiers is listed again")

-- a page there still is stays selected. Once its line's pages are gone the first page there
-- is is selected, and nothing is switched back to after that: not when the line has pages
-- again, and not when the box is emptied (seen in play: the page selected before the text
-- came back only when the box was emptied)
SB.switch_page(PLAYER, "2:1"); step(3)
type_text("e")
check(SB.selected == "2:1" and row_str() == "DAMAGE#-1", "\"e\", which Damage has: Modifiers stays selected: " .. row_str())
check(find("button", "Projectiles"), "and Projectiles, with Spark bolt, is listed too")
tap(CODES.t); step(3)
check(SB.search_text == "et" and SB.selected == "0:1" and row_str() == "LIGHT_BULLET#-1",
  "\"et\", which no modifier has: the first page there is, Projectiles 0: " .. row_str())
keys_down[42] = true; step(); keys_down[42] = nil; step(3)
check(SB.search_text == "e" and find("button", "Proj. modifiers") ~= nil and SB.selected == "0:1",
  "\"e\" again: Modifiers is listed again, and Projectiles 0 stays selected: " .. SB.selected)
keys_down[42] = true; step(); keys_down[42] = nil; step(3)
check(SB.search_text == "" and SB.selected == "0:1" and SB.shown == "0:1" and globals["spellbank2_selected"] == "0:1",
  "emptied: Projectiles 0 still: " .. SB.selected)
SB.switch_page(PLAYER, "2:1"); step(3)
type_text("e")

-- with "Merge chapters": every spell found is on All's pages
SB.set_merge_categories(PLAYER, true); step(3)
check(SB.selected == "10:1" and page_str("10:1") == "LIGHT_BULLET#-1 DAMAGE#-1", "Merge chapters ticked: both on All 0: " .. page_str("10:1"))
SB.set_merge_categories(PLAYER, false); step(3)

-- nothing found: no pages
type_text("zzz")
check(row_str() == "" and find("text", "All pages hidden") and not find("text", "No matching spells") and not find("button", "Projectiles"), "nothing found: no line, and \"Page: All pages hidden\"")

-- the order in the panel: the search box and the box for which spells are listed, the two
-- boxes for how they are laid out, then the page list
type_text("bomb")
do
  local merge, uses, proj, hide, input = find("button", "[ ] Merge chapters"), find("button", "[x] Group uses"), find("button", "Projectiles"),
    find("button", "[ ] Show unowned"), find("input")
  check(merge and uses and proj and hide and input.y < hide[4] and hide[4] < merge[4] and merge[4] < uses[4] and uses[4] < proj[4],
    "the search box, Show unowned, Merge chapters, Group uses, then the list")
end

-- a page selected while the box has text, then the box emptied: that page stays
click = { match = "Projectiles" }; step(4)
check(SB.selected == "0:1", "Projectiles clicked")
type_text("")
check(SB.selected == "0:1" and SB.shown == "0:1" and (find("button", "Proj. modifiers") or find("button", "Projectile modifiers")) ~= nil,
  "emptied: Projectiles 0 stays, and the Modifiers line is back")

-- right-click on the box clears it
type_text("bomb"); mouse_down = true; step(); mouse_down = false; step(2)
over_box(); step(); right_down = true; step(); right_down = false; hover_none(); step(3)
check(SB.search_text == "" and SB.selected == "0:1", "right-click on the box: cleared, and the page stays")
-- while it has the keyboard too (seen in play: typed, then right-clicked, and nothing happened).
-- The game's GUI may not follow the mouse then, so where the mouse is comes from its position
-- in the world (which does follow it, seen in the debug log)
type_text("bomb")
check(SB.ui.search_focus and SB.search_text == "bomb", "typed \"bomb\": the box has the keyboard")
local b = find("input")
hover_none(); mouse_at_ui(b.x + 300, b.y + 5); step(); right_down = true; step(); right_down = false; step(2)
check(SB.search_text == "bomb", "a right-click elsewhere while it has the keyboard: not cleared")
mouse_at_ui(b.x + 10, b.y + 5); step(); right_down = true; step(); right_down = false; step(2)
check(SB.search_text == "" and SB.ui.search_focus, "a right-click on the box while it has the keyboard: cleared, and it keeps the keyboard")
hint = find_text("^Filter by name%.%.%.$")
check(hint and hint[3] == b.x + 2 and hint[4] == b.y, "empty with the keyboard: it still says Filter by name..., in the same place, until something is typed")
tap(CODES.d)
check(SB.search_text == "d", "so typing can start again straight away: " .. SB.search_text)

-- the "x" at the box's right end while it has text: a left click on it empties the box, and
-- the keyboard stays where it was. It is grey, white under the mouse, and has no tooltip
do
  local W = SB.widgets
  local function hit() for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] == W.ID.SEARCH_CLEAR_HIT then return w end end end
  local function mark() for _, w in ipairs(gui_log) do if w[1] == "text" and w[2] == "x" then return w end end end
  local function is(color, c) return color and color[1] == c[1] and color[2] == c[2] and color[3] == c[3] end
  local function over_x() local h = hit(); hover_label, hover_xy = HB, { h[3], h[4] } end
  -- (with the keyboard: where the mouse is comes from its position, as for the right-click)
  local m, h = mark(), hit()
  check(m and m[3] == b.x + b.w - 2 - (GuiGetTextDimensions(nil, "x")) and m[4] == b.y and is(m.color, W.DIM),
    "text in the box: an x at its right end, as far in as the text is on the left, on the text's line, grey")
  check(h and h[3] == b.x + b.w - 11 and h[4] == b.y and math.floor(h.sx * W.HITBOX_SIZE + 0.5) == 11,
    "its area for the mouse: a square as tall as the box, at the box's right end")
  for i, w in ipairs(gui_log) do
    if w == h then check(not (gui_log[i + 1] and gui_log[i + 1][1] == "tooltip"), "it has no tooltip") end
  end
  mouse_at_ui(b.x + b.w - 5, b.y + 5); step(2)
  check(is(mark().color, W.WHITE), "the mouse on it while the box has the keyboard: white")
  mouse_down = true; step(); mouse_down = false; step(2)
  check(SB.search_text == "" and SB.ui.search_focus == true and comps[CONTROLS].f.enabled == false,
    "clicked while the box has the keyboard: emptied, and the box keeps the keyboard")
  check(not mark() and not hit() and find_text("^Filter by name%.%.%.$"), "the box empty: no x, and it says Filter by name...")
  tap(CODES.b)
  check(SB.search_text == "b" and mark(), "typed again: the x is back")
  -- (a click on the rest of the box gives the keyboard back, as before)
  mouse_at_ui(b.x + 10, b.y + 5); step(); mouse_down = true; step(); mouse_down = false; step(2)
  check(SB.search_text == "b" and not SB.ui.search_focus, "a click on the rest of the box: the keyboard given back, the text kept")
  -- without the keyboard: the game says the mouse is on it
  mouse_at_ui(5, 300); step(2)
  check(is(mark().color, W.DIM), "(the mouse elsewhere: grey)")
  local page = SB.selected
  over_x(); step(2)
  check(is(mark().color, W.WHITE), "the mouse on it: white")
  mouse_down = true; step(); mouse_down = false; hover_none(); step(3)
  check(SB.search_text == "" and not SB.ui.search_focus and comps[CONTROLS].f.enabled == true and SB.selected == page,
    "clicked without the keyboard: emptied, the box doesn't take the keyboard, and the page stays")
  check(not mark() and not hit(), "and the x is gone")
  type_text("d")
  mouse_at_ui(b.x + 10, b.y + 5); step()
end

-- Text too long for the box (seen in play: the game's box doesn't cut its text off, so it ran
-- over the x, out of the box, and at a small width out of the panel). The box shows only as
-- much as fits left of the x: the end of the text while it has the keyboard, so what is typed
-- is seen, with the cursor after it; its start otherwise. The whole text still filters.
do
  local W = SB.widgets
  local function width(s) return (GuiGetTextDimensions(nil, s)) end
  local function mark() for _, w in ipairs(gui_log) do if w[1] == "text" and w[2] == "x" then return w end end end
  local function cursor_image()
    for _ = 1, 61 do
      for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] == W.ID.SEARCH_CURSOR then return w end end
      step()
    end
  end
  SB.set_setting("panel_width", "1"); step(3)
  type_text("abcdefghijklmnopqrstuvwx")
  local full = SB.search_text
  local box = find("input")
  -- (from the text's left edge, 2 in, to 2 left of the x, which is 2 in from the box's right edge)
  local room = mark()[3] - 2 - (box.x + 2)
  check(#full == 24 and width(full) > box.w, "(24 letters are wider than the box at the panel's least width: " .. width(full) .. " in " .. box.w .. ")")
  local shown = box[3]
  check(shown ~= "" and shown ~= full and full:sub(-#shown) == shown, "with the keyboard: the box shows the end of the text: " .. shown)
  check(width(shown) <= room and width(full:sub(-#shown - 1)) > room, "as much of it as fits left of the x (" .. width(shown) .. " in " .. room .. ")")
  local cur = cursor_image()
  check(cur and cur[3] == box.x + 2 + width(shown) and cur[3] + 1 <= mark()[3] - 1, "the cursor right after it, left of the x")
  check(page_str("0:1") == "" or not page_str("0:1"):find("BOMB"), "the whole text is what filters: nothing has that name")
  -- the keyboard given back: the start of the text
  mouse_at_ui(box.x + 10, box.y + 5); step(); mouse_down = true; step(); mouse_down = false; step(2)
  check(not SB.ui.search_focus and SB.search_text == full, "(the keyboard given back, the text kept)")
  shown = find("input")[3]
  check(shown ~= full and full:sub(1, #shown) == shown and width(shown) <= room and width(full:sub(1, #shown + 1)) > room,
    "without the keyboard: the box shows the start of the text, as much as fits left of the x: " .. shown)
  -- a short text is shown whole, as it was
  type_text("bo")
  check(find("input")[3] == "bo", "a text that fits is shown whole")
  SB.set_setting("panel_width", ""); step(3)
  type_text("d")
  mouse_at_ui(b.x + 10, b.y + 5); step()
end
mouse_down = true; step(); mouse_down = false; step(); type_text(""); mouse_down = true; step(); mouse_down = false; step(2)

-- the keyboard: controls off while the box has it
local controls = function() return comps[CONTROLS].f.enabled end
click_box()
check(controls() == false and globals["spellbank2_controls_off"] == "1", "clicked into the box: controls off")
-- (the white frame: the images with IDs 341 to 344)
local function frame()
  local n = 0
  for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] and w[6] > 340 and w[6] < 345 then n = n + 1 end end
  return n
end
local box = find("input")
local top; for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] and w[6] > 340 and w[6] < 345 then top = top or w end end
local right; for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] and w[6] > 340 and w[6] < 345 and w[3] > box.x then right = w end end
check(frame() == 4 and top[3] == box.x and top[4] == box.y and right[3] == box.x + box.w - 1,
  "and its border lights up: a white frame of 4 lines at the box's edges, as wide as the box is drawn")
-- a cursor after the text, blinking: half a second there, half a second gone
local function cursor() for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] == SB.widgets.ID.SEARCH_CURSOR then return w end end end
while math.floor(frame_num / 30) % 2 ~= 0 do step() end
check(cursor() and cursor()[3] == box.x + 2 and frame() == 4, "the cursor is drawn at the start of the empty box for the first half of each second")
while math.floor(frame_num / 30) % 2 == 0 do step() end
check(not cursor() and frame() == 4, "and not for the second half; the frame stays")
hover_input = false; step(); mouse_down = true; step(); mouse_down = false; step()
check(controls() == true and globals["spellbank2_controls_off"] == "", "clicked elsewhere: controls on")
check(frame() == 0, "and the white frame is gone")
-- with the controls off, the game's GUI may still see the mouse over the box (seen in play: a
-- click elsewhere didn't give the keyboard back): any click while it has the keyboard does
click_box(); over_box(); step(); mouse_down = true; step(); mouse_down = false; hover_none(); step()
check(not SB.ui.search_focus and controls() == true, "a click while it has the keyboard, the GUI seeing the mouse over the box: keyboard back")
click_box()
keys_down[40] = true; step(); keys_down[40] = nil; step()
check(controls() == true, "Enter: controls on")
click_box()
inventory_open = false; step(2)
check(controls() == true, "inventory closed while typing: controls on")

-- the transparent image that tells when the mouse is on the box is as tall as the box (seen in
-- play: the box counted as under the mouse all the way down to the bottom of the screen). If the
-- game reports no height for the box (or a strange one), its usual height is used: an image's
-- height scale of 0 means "the same as its width scale", a square as tall as the box is wide
local function hit_h()   -- the height the squares over the box cover (the IDs from SEARCH_HIT up)
  local top, bottom
  for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] and w[6] >= SB.widgets.ID.SEARCH_HIT and w[6] < SB.widgets.ID.SEARCH_HIT + 1000 then
    top = math.min(top or w[4], w[4]); bottom = math.max(bottom or 0, w[4] + w.sy * 18)
  end end
  return bottom - top
end
inventory_open = true; step(3)
check(math.abs(hit_h() - 11) < 0.01, "the box's hit area as tall as the box (" .. hit_h() .. ")")
input_reported_h = 0; step()
check(math.abs(hit_h() - 11) < 0.01, "the game reporting no height: the usual 11 (" .. hit_h() .. ")")
input_reported_h = 400; step()
check(math.abs(hit_h() - 11) < 0.01, "or a strange one: the usual 11 (" .. hit_h() .. ")")
input_reported_h = 11; step()
-- its top too: where the game reports it when that is near where it was asked for, otherwise
-- where it was asked for
local function hit_top()
  local top
  for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] and w[6] >= SB.widgets.ID.SEARCH_HIT and w[6] < SB.widgets.ID.SEARCH_HIT + 1000 then top = math.min(top or w[4], w[4]) end end
  return top
end
check(hit_top() == find("input").y, "the box's hit area starts at the box's top")
input_reported_dy = 1; step()
check(hit_top() == find("input").y + 1, "the game reporting its top 1 lower: the hit area starts there")
input_reported_dy = 85; step()
check(hit_top() == find("input").y, "the game reporting its top far off: where it was asked for")
input_reported_dy = 0; step()
-- the mouse below the box (seen in play: the tooltip showed, and clicks counted, 85 below it: the
-- game takes an image's height to be its width)
local b = find("input")
mouse_point = { b.x + 20, b.y + 40 }; step()
mouse_down = true; step(); mouse_down = false; step()
check(not SB.ui.search_focus, "a click 40 below the box: it doesn't take the keyboard")
mouse_point = { b.x + 70, b.y + 5 }; step(); mouse_down = true; step(); mouse_down = false; step()
check(SB.ui.search_focus, "a click on the box, near its right end: it takes the keyboard")
mouse_down = true; step(); mouse_down = false; mouse_point = nil; step()
inventory_open = false; step(2)

-- the keys are read by the spellbook, so typing works wherever the mouse is
inventory_open = true; step(3)
type_text(""); hover_none()
tap(CODES.s); tap(CODES.p); step(2)
check(SB.search_text == "sp", "typed with the mouse off the box: \"sp\"")
keys_down[CODES.l] = true; step(5); keys_down[CODES.l] = nil; step()
check(SB.search_text == "spl", "a key held down for a moment types once")

-- A key held longer repeats, as Backspace does: after 18 frames, then every 3. Only the key
-- pressed last repeats, and it stops when that key is let go
do
  local before = SB.search_text
  local function typed() return SB.search_text:sub(#before + 1) end
  local function back(n) for _ = 1, n do keys_down[42] = true; step(); keys_down[42] = nil; step() end end
  keys_down[CODES.a] = true; step(18)
  check(typed() == "a", "a letter held for 18 frames: typed once so far")
  step()
  check(typed() == "aa", "one frame more: it repeats")
  step(6)
  check(typed() == "aaaa", "then once every 3 frames: " .. typed())
  -- Shift pressed meanwhile: the repeats are capitals
  keys_down[225] = true; step(3); keys_down[225] = nil
  check(typed() == "aaaaA", "Shift held meanwhile: a capital: " .. typed())
  -- another key pressed while the first is held: it is typed, and is the one that repeats
  keys_down[CODES.b] = true; step()
  check(typed() == "aaaaAb", "another key pressed while the first is held: typed: " .. typed())
  step(17)
  check(typed() == "aaaaAb", "the first key no longer repeats, the second not yet: " .. typed())
  step(4)
  check(typed() == "aaaaAbbb", "the second key repeats: " .. typed())
  -- the second let go, the first still held: nothing repeats
  keys_down[CODES.b] = nil; step(30)
  check(typed() == "aaaaAbbb", "the second let go with the first still held: nothing repeats")
  keys_down[CODES.a] = nil; step(2)
  -- it stops at the most the box takes
  keys_down[CODES.c] = true; step(120); keys_down[CODES.c] = nil; step()
  check(#SB.search_text == 24 and SB.search_text:sub(-1) == "c", "a key held on: the box fills up to its 24 characters and no more")
  back(24 - #before)
  check(SB.search_text == before, "(deleted again, a press of Backspace for each)")
  -- a key already held when the box gets the keyboard isn't typed, and doesn't repeat
  mouse_down = true; step(); mouse_down = false; step()
  check(not SB.ui.search_focus, "(the keyboard given back)")
  keys_down[CODES.e] = true; step(2)
  click_box(); step(40)
  check(SB.ui.search_focus and SB.search_text == before, "a key held since before the box had the keyboard: not typed, however long it is held")
  keys_down[CODES.e] = nil; step()
end
tap(CODES.i); tap(CODES.t)
check(SB.search_text == "split", "more typing adds to it: " .. SB.search_text)
local cursor; for _, w in ipairs(gui_log) do if w[1] == "image" and w[2] == "data/debug/whitebox.png" and w[3] > find("input").x + 1 and w[3] < find("input").x + 70 then cursor = w end end
check(cursor ~= nil or math.floor(SB.frame / 30) % 2 == 1, "a cursor is drawn after the text (it blinks)")

-- Backspace: one character per press; held, it repeats
keys_down[42] = true; step()
check(SB.search_text == "spli", "Backspace pressed: one character gone: " .. SB.search_text)
step(10)
check(SB.search_text == "spli", "held a moment: nothing more yet")
step(10)
check(#SB.search_text < 4, "held longer: it repeats: \"" .. SB.search_text .. "\"")
step(20)
check(SB.search_text == "", "held on: everything gone")
keys_down[42] = nil; step()
mouse_down = true; step(); mouse_down = false; step()
check(not SB.ui.search_focus, "clicked elsewhere: the keyboard back")
tap(CODES.a)
check(SB.search_text == "", "keys typed after that don't go in the box")
inventory_open = false; step(2)

-- a run saved while typing: controls back on when loaded
globals["spellbank2_controls_off"] = "1"; comps[CONTROLS].f.enabled = false
SB.prepare(PLAYER)
check(controls() == true and globals["spellbank2_controls_off"] == "", "loaded with the controls off: back on")

-- what is saved with text in the box is what is selected now
inventory_open = true; step(3)
SB.switch_page(PLAYER, "0:1"); SB.switch_page(PLAYER, "2:1"); step(3)
type_text("bom")
check(globals["spellbank2_line_pages"] == "0:1" and globals["spellbank2_selected"] == "0:1",
  "saved: the page selected now: " .. globals["spellbank2_selected"] .. " / " .. globals["spellbank2_line_pages"])
-- loaded with the text still there (the player entity replaced)
SB.prepare(PLAYER); step(3)
check(SB.search_text == "bom" and row_str() == "BOMB#3" and SB.selected == "0:1", "loaded with text in the box: still only Bomb")
type_text("")
check(SB.selected == "0:1", "emptied: the page stays")

-- a spell stored while the text leaves it out has no page: none is selected for it, and the
-- message names none; one the text keeps is on its page as usual
type_text("bom")
mouse_down = true; step(); mouse_down = false; step(2)
inventory_open = false; step(2)
world_pickup("DAMAGE", -1); step(4)
check(group("DAMAGE", -1).count == 2 and printed[#printed]:find("stored$") and not printed[#printed]:find("%("),
  "Damage picked up with \"bom\" in the box: stored, and the message names no page: " .. printed[#printed])
world_pickup("BOMB", 3); step(4)
check(printed[#printed]:find("%(Projectiles 0%)") and SB.selected == "0:1", "a Bomb picked up: stored on Projectiles 0: " .. printed[#printed])
inventory_open = true; step(3)
check(row_str() == "BOMB#3" and SB.search_text == "bom", "the inventory opened again: the text is still there, and only Bomb")
type_text("")
check(SB.selected == "0:1" and row_str() == "LIGHT_BULLET#-1 BOMB#3", "emptied: Projectiles 0 stays, with every projectile again: " .. row_str())
SB.switch_page(PLAYER, "2:1"); step(3)
check(row_str() == "DAMAGE#-1" and find_count("^2$"), "and both Damage are on Modifiers 0")

-- The text only filters the pages (chosen in play: typing put the lines on their first pages,
-- which wasn't wanted). Here Projectiles has three pages (a slot for each of 39 Bomb groups,
-- and Spark bolt)
SB.set_group_uses(PLAYER, false)
for u = 4, 40 do SB.add("BOMB", u, 1) end; step(3)
check(#SB.layout().by_type[0] == 3, "three pages of projectiles: " .. #SB.layout().by_type[0])
local function third_then_modifiers() SB.switch_page(PLAYER, "0:3"); SB.switch_page(PLAYER, "2:1"); step(3) end
-- the selected page: there is still a third page, so it stays; then there isn't
SB.switch_page(PLAYER, "0:3"); step(3)
type_text("m")
check(#SB.layout().by_type[0] == 3 and SB.selected == "0:3" and SB.shown == "0:3" and row()[1].id == "BOMB",
  "Projectiles' third page selected, \"m\", which Bomb has: still three pages, and the third stays selected: " .. SB.selected)
tap(CODES.b); step(3)
check(SB.search_text == "mb" and SB.selected == "0:3", "\"mb\": the same")
type_text("e")
check(#SB.layout().by_type[0] == 1 and SB.selected == "0:1", "\"e\", which no Bomb has: one page of projectiles, and it is selected: " .. SB.selected)
type_text("")
check(#SB.layout().by_type[0] == 3 and SB.selected == "0:1", "emptied: three pages again, and the first stays selected: " .. SB.selected)
-- a line's page selected last (SB.line_page), another line's page being selected: the same
third_then_modifiers()
check(SB.line_page[0] == 3 and SB.selected == "2:1", "Projectiles' third page, then Modifiers 0: Projectiles keeps its third")
type_text("m")
check(SB.selected == "2:1" and SB.line_page[0] == 3, "\"m\": Projectiles keeps its third page, which there still is: " .. tostring(SB.line_page[0]))
type_text("")
check(SB.selected == "2:1" and SB.line_page[0] == 3, "emptied: the same")
type_text("e")
check(SB.selected == "2:1" and SB.line_page[0] == 1, "\"e\": one page of projectiles, the one kept: " .. tostring(SB.line_page[0]))
type_text("")
check(#SB.layout().by_type[0] == 3 and SB.selected == "2:1" and SB.line_page[0] == 1,
  "emptied: three pages again, and Projectiles stays on its first: " .. tostring(SB.line_page[0]))

-- and a line's page that there no longer is isn't kept, however it went, also when there is
-- such a page again later: the line's last page is kept in its place, or none if the line has
-- no pages
third_then_modifiers()
SB.set_group_uses(PLAYER, true); step(3)
check(#SB.layout().by_type[0] == 1 and SB.line_page[0] == 1, "Group uses ticked: one page of projectiles, which is the one kept: " .. tostring(SB.line_page[0]))
SB.set_group_uses(PLAYER, false); step(3)
check(#SB.layout().by_type[0] == 3 and SB.line_page[0] == 1 and SB.selected == "2:1",
  "unticked again: three pages, and Projectiles stays on its first: " .. tostring(SB.line_page[0]))
third_then_modifiers()
SB.set_merge_categories(PLAYER, true); step(3)
check(SB.line_page[0] == nil and SB.line_page[2] == nil and SB.line_page[SB.ALL] == 1, "Merge chapters ticked: only All has pages, and only its page is kept")
SB.set_merge_categories(PLAYER, false); step(3)
check(SB.selected == "0:1" and SB.line_page[0] == 1 and SB.line_page[SB.ALL] == nil, "unticked again: Projectiles 0, and All's page isn't kept")
check(globals["spellbank2_line_pages"] == "0:1", "what is saved is the same: " .. globals["spellbank2_line_pages"])
print("\nall checks passed")
