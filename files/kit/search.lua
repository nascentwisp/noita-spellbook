-- The panel kit: the search box under the panel's title bar, a filter for what the panel lists.
-- The mod says what the box's text is and what a change of it does: the panel's parts have
-- filter.text() and filter.set(player, text) (see panel.lua). While it has the keyboard the
-- player's controls are switched off (H.set_controls, in player.lua).
--
-- Clicking the box gives it the keyboard; clicking again (anywhere), Enter or Escape gives the
-- keyboard back, and so does closing the inventory. A right-click on it clears it, and so does
-- a left click on the "x" at its right end, which is there while it has text (a click on the
-- box and a clearing have the game's click, for a mod that has sounds: W.sound). While it is
-- empty it says what it is for (the mod's text, H.text.panel.filter_empty), until something is
-- typed, with the keyboard too (chosen in play), exactly where typed text is drawn (measured in
-- screenshots: the same left edge, the text's top at the box's top). It has no tooltip: one
-- would cover the box (it had one, removed on purpose).
-- The game's text box only takes typing while the mouse is over it, and then even without a click
-- (seen in play: running left with the mouse over it typed "aaaa"; with the mouse off it,
-- nothing). So the game's box only shows the text (drawn non-interactive), and while it has the
-- keyboard the kit reads the keys itself, wherever the mouse is, and draws the cursor. A
-- transparent area over the box tells when the mouse is on it.
-- The game's box doesn't cut its text off either (seen in play: 24 letters ran over the "x",
-- out of the box, and with a narrow panel out of the panel), so it is given only as much of
-- the text as fits left of the "x" (shown_part): the end of it while it has the keyboard, so
-- what is typed is seen, and its start otherwise.

local H = KIT_HOST
local W = H.widgets

-- (the box's text, and what takes a change of it: the mod's)
local function filter() return H.panel_parts.filter end

local SEARCH_MAX = 24          -- the most characters it takes
local REPEAT_DELAY, REPEAT_EVERY = 18, 3   -- holding a key: frames before it repeats, and between repeats

-- Keys, by SDL scancode (as the game's Input functions use). They are read by key position, so
-- other keyboard layouts type what a QWERTY keyboard would. Typed: letters (capitals with Shift),
-- digits (also on the keypad), space and some punctuation.
local KEY_RETURN, KEY_ESCAPE, KEY_KP_ENTER, KEY_BACKSPACE = 40, 41, 88, 42
local TYPED_KEYS = { [44] = " ", [45] = "-", [52] = "'", [54] = ",", [55] = "." }
for i = 0, 25 do TYPED_KEYS[4 + i] = string.char(97 + i) end
for i = 1, 9 do TYPED_KEYS[29 + i] = tostring(i); TYPED_KEYS[88 + i] = tostring(i) end
TYPED_KEYS[39], TYPED_KEYS[98] = "0", "0"
-- Every key the box reads, in a fixed order (two that go down in one frame are typed in it)
local KEYS = { KEY_BACKSPACE }
for code in pairs(TYPED_KEYS) do KEYS[#KEYS + 1] = code end
table.sort(KEYS)
-- Whether the box reads a key while it has the keyboard (types it, deletes with it, or gives the
-- keyboard back with it): a mod's own key for something else waits while the box has the keyboard.
function H.search_reads(code)
	return TYPED_KEYS[code] ~= nil or code == KEY_BACKSPACE or code == KEY_RETURN or code == KEY_KP_ENTER or code == KEY_ESCAPE
end

-- Typing ---------------------------------------------------------------------------------------

-- The text without its last character (a whole UTF-8 character).
local function drop_last_char(s)
	return (string.gsub(s or "", "[%z\1-\127\194-\244][\128-\191]*$", ""))
end

-- The text after this frame's keys. A key acts as it goes down: a typed key adds its character
-- (a capital with Shift), Backspace deletes one. Held, it acts again every REPEAT_EVERY frames
-- after REPEAT_DELAY, as a keyboard does (chosen in play: Backspace did, and every key should):
-- only the key that went down last (H.ui.key_repeat: its code, when it went down, when it last
-- acted), until it is let go. Keys only act while the box has the keyboard (has_focus), and one
-- already held when the box gets it does nothing.
local function type_keys(text, has_focus)
	local was = H.ui.keys_was or {}
	local now = {}
	for _, code in ipairs(KEYS) do now[code] = InputIsKeyDown(code) or nil end
	H.ui.keys_was = now
	if not has_focus then
		H.ui.key_repeat = nil
		return text
	end
	local shift = InputIsKeyDown(H.KEY_LSHIFT) or InputIsKeyDown(H.KEY_RSHIFT)
	local function act(code)
		if code == KEY_BACKSPACE then
			text = drop_last_char(text)
		elseif #text < SEARCH_MAX then
			text = text .. (shift and string.upper(TYPED_KEYS[code]) or TYPED_KEYS[code])
		end
	end
	local held = H.ui.key_repeat
	if held and not now[held.code] then held = nil end
	for _, code in ipairs(KEYS) do
		if now[code] and not was[code] then
			act(code)
			held = { code = code, since = H.frame, last = H.frame }
		end
	end
	if held and H.frame - held.since >= REPEAT_DELAY and H.frame - held.last >= REPEAT_EVERY then
		act(held.code)
		held.last = H.frame
	end
	H.ui.key_repeat = held
	return text
end

-- Gives the search box the keyboard without a click on it (a keyboard shortcut; code: its key,
-- which isn't typed into the box). The panel is expanded if it was collapsed, and its options
-- shown if they were hidden, so the box is there.
function H.focus_search(player, code)
	if H.ui.search_focus then return end
	if H.panel_collapsed() then H.set_panel_collapsed(player, false) end
	if not H.show_options() then H.set_show_options(player, true) end
	H.ui.search_focus = true
	H.ui.panel_focus = true   -- (as a click on the box would give the panel)
	H.ui.key_repeat = nil
	H.ui.keys_was = H.ui.keys_was or {}
	if code then H.ui.keys_was[code] = true end
	H.set_controls(player, false)
end

-- The box ----------------------------------------------------------------------------------------

local INSET = 2   -- from the box's edge to its text (measured in screenshots), and from the "x" to the text
local CLEAR = "x"

-- The part of the text the box shows: all of it if it is no wider than room, otherwise its end
-- (tail) or its start, a whole character at a time.
local function shown_part(gui, text, room, tail)
	local cut = tail and "^[%z\1-\127\194-\244][\128-\191]*" or "[%z\1-\127\194-\244][\128-\191]*$"
	while text ~= "" and W.text_width(gui, text) > room do text = (string.gsub(text, cut, "")) end
	return text
end

-- The box's top and height as the game reports them, if they look right; otherwise where it was
-- asked for and the usual height (seen in play: the box counted as under the mouse far below it;
-- a height of 0 would do that, as an image's height scale of 0 means "the same as its width
-- scale"). What is reported is logged when it changes, to check against play.
local function box_top_and_height(gui, y)
	local _, _, _, _, ry, _, rh = GuiGetPreviousWidgetInfo(gui)
	local by = (type(ry) == "number" and math.abs(ry - y) <= W.LINE_H) and ry or y
	local bh = (type(rh) == "number" and rh >= 6 and rh <= W.LINE_H * 2) and rh or W.LINE_H
	-- (its height, and its top against the one asked for, so not logged again as the panel moves)
	local reported = tostring(type(ry) == "number" and ry - y or ry) .. "," .. tostring(rh)
	if reported ~= H.ui.search_reported then
		H.ui.search_reported = reported
		H.log("search box: the game reports its top and height as " .. reported .. " (asked for top " .. y .. "); using " .. by .. "," .. bh)
	end
	return by, bh
end

-- With the keyboard: a blinking cursor after the text, and the border lit up white: a 1-pixel
-- white frame over the game's own border (which can't be recoloured), at the box's edges. The
-- game draws the box as wide as asked, but reports it about 3.5 wider (seen in a screenshot), so
-- the width given is used; its top and height are as reported.
local function draw_focus(gui, x, by, w, bh, shown)
	local z = W.z - 2
	if math.floor(H.frame / 30) % 2 == 0 then
		W.rect(gui, W.ID.SEARCH_CURSOR, x + INSET + W.text_width(gui, shown), by + 2, 1, bh - 4, 1, z)
	end
	local lines = { { x, by, w, 1 }, { x, by + bh - 1, w, 1 }, { x, by, 1, bh }, { x + w - 1, by, 1, bh } }
	for i, l in ipairs(lines) do W.rect(gui, W.ID.SEARCH_FRAME + i, l[1], l[2], l[3], l[4], 1, z) end
end

function H.draw_search_box(gui, player, x, y, w)
	local had_focus = H.ui.search_focus == true

	-- (what fits between the text's left edge and the "x", INSET from each; the cursor, 1 wide,
	-- is in that space before the "x")
	local clear_x = x + w - INSET - W.text_width(gui, CLEAR)
	local shown = shown_part(gui, filter().text(), clear_x - INSET - (x + INSET), had_focus)
	GuiZSetForNextWidget(gui, W.z)
	GuiOptionsAddForNextWidget(gui, W.NON_INTERACTIVE)
	GuiTextInput(gui, W.ID.SEARCH, x, y, shown, w, SEARCH_MAX)
	local by, bh = box_top_and_height(gui, y)
	local hovered = W.hit_area(gui, W.ID.SEARCH_HIT, x, by, w, bh, W.z - 3)
	if hovered then H.hover_ui = true end

	local typed = type_keys(filter().text(), had_focus)

	-- The "x" at the box's right end while it has text: a left click on it empties the box, and
	-- the keyboard stays where it was (as with the right-click). It is drawn where a letter
	-- typed there would be, as far in from the box's right edge as the text is from its left,
	-- grey, white under the mouse. The mouse is on it in a square as tall as the box. While the
	-- box has the keyboard, whether the mouse is on it comes from the mouse's position (see
	-- below). It has no tooltip.
	local on_clear = false
	if filter().text() ~= "" then
		on_clear = W.hit_area(gui, W.ID.SEARCH_CLEAR_HIT, x + w - bh, by, bh, bh, W.z - 4)
		if had_focus then on_clear = W.mouse_in(x + w - bh, by, bh, bh) end
		W.text(gui, clear_x, by, CLEAR, on_clear and W.WHITE or W.DIM, W.z - 1)
	end
	local clear = on_clear and H.buttons.pressed

	local focus = had_focus
	-- A left click elsewhere gives the keyboard back. While the box has it, any left click does:
	-- with the player's controls off, the game's GUI may not follow the mouse (seen in play: a
	-- click elsewhere wasn't seen as elsewhere), so where the click was can't be trusted.
	if H.buttons.pressed and not clear then
		if had_focus then focus = false else focus = hovered == true end
	end
	if InputIsKeyDown(KEY_RETURN) or InputIsKeyDown(KEY_KP_ENTER) or InputIsKeyDown(KEY_ESCAPE) then focus = false end
	if focus ~= had_focus then
		-- (a click on the box: the game's click, for a mod that has sounds, W.sound)
		if focus and H.buttons.pressed then W.sound("button_click") end
		H.ui.search_focus = focus
		H.ui.key_repeat = nil
		H.set_controls(player, not focus)
	end
	-- A right-click on the box clears it (it keeps the keyboard, if it has it). While it has the
	-- keyboard, whether the mouse is on the box comes from the mouse's position (H.mouse), for
	-- the same reason.
	local on_box = hovered
	if had_focus then on_box = W.mouse_in(x, by, w, bh) end
	if H.buttons.right_pressed and on_box and typed ~= "" then
		typed = ""
		W.sound("button_click")
		H.log("search box: cleared (right-click)")
	end
	if clear then
		typed = ""
		W.sound("button_click")
		H.log("search box: cleared (its x)")
	end
	if typed ~= filter().text() then filter().set(player, typed) end
	if filter().text() == "" then W.text(gui, x + INSET, by, H.text.panel.filter_empty, W.DIM, W.z - 1) end
	-- (the cursor after what the box showed this frame; a key typed this frame shows from the next)
	if focus then draw_focus(gui, x, by, w, bh, shown) end
end
