-- Spellbook's mod settings, in the game's mod_settings format. The mod reads them as
-- "spellbook.<id>" (SB.setting, in files/core.lua).
-- This file has to stand on its own: the settings menu can't load the mod's own files for a
-- Workshop subscriber ("mods/spellbook/..." isn't the Workshop copy there, as it is in a run;
-- seen 2026-12-07). Only the game's own files can be loaded here.
dofile("data/scripts/lib/mod_settings.lua")

-- The mod's version, the same as in files/version.lua (tests/version.lua checks they agree).
local VERSION = "1.3.0"

local mod_id = "spellbook"
local PANEL_POS, PANEL_WIDTH, PANEL_HEIGHT = "spellbook.panel_pos", "spellbook.panel_width", "spellbook.panel_height"
local PANEL_Z_DEFAULT = "-400"

-- Groups ----------------------------------------------------------------------------------------
-- A group of settings under a heading that folds: one button, "+ Name" while folded and "- Name"
-- while not, white like a setting's name and with no tooltip; a click unfolds or folds it. Every
-- group is folded to begin with. (The game's own groups draw their heading half-transparent and
-- with a tooltip, so these are drawn here: the heading is a line of its own, and each line of the
-- group draws nothing while its group is folded. No arrow picture beside the name: the menu's own
-- yellow arrow for the line under the mouse is drawn there, over it, seen in play.)

local folded = { unmanaged = true, shortcuts = true, log = true }
local GROUP_INDENT = 6   -- how far a group's lines are in from its heading

local function heading(group, name)
	return { id = "heading_" .. group, ui_name = name, ui_description = "", not_setting = true,
		ui_fn = function(_, gui, _, im_id)
			if GuiButton(gui, im_id, mod_setting_group_x_offset, 0, (folded[group] and "+ " or "- ") .. name) then
				folded[group] = not folded[group]
			end
		end }
end

-- Keyboard shortcuts ---------------------------------------------------------------------------
-- Each is a setting "key_<id>" holding the key's SDL scancode as text ("" for none, as they all are
-- to begin with); files/keys.lua acts on them. A shortcut's line is a button: click it, then press
-- the key (with the mouse still on the line; moving off it, or clicking again, leaves it as it
-- was). Right-click for none. Escape isn't taken (it closes the menu).

local KEY_ESCAPE = 41
local KEY_NAMES = {
	[40] = "Enter", [42] = "Backspace", [43] = "Tab", [44] = "Space", [45] = "-", [46] = "=", [47] = "[", [48] = "]",
	[49] = "\\", [51] = ";", [52] = "'", [53] = "`", [54] = ",", [55] = ".", [56] = "/", [57] = "Caps Lock",
	[70] = "Print Screen", [71] = "Scroll Lock", [72] = "Pause", [73] = "Insert", [74] = "Home", [75] = "Page Up",
	[76] = "Delete", [77] = "End", [78] = "Page Down", [79] = "Right", [80] = "Left", [81] = "Down", [82] = "Up",
	[83] = "Num Lock", [84] = "Keypad /", [85] = "Keypad *", [86] = "Keypad -", [87] = "Keypad +", [88] = "Keypad Enter",
	[98] = "Keypad 0", [99] = "Keypad .",
	[224] = "Left Ctrl", [225] = "Left Shift", [226] = "Left Alt", [228] = "Right Ctrl", [229] = "Right Shift", [230] = "Right Alt",
}
for i = 0, 25 do KEY_NAMES[4 + i] = string.char(65 + i) end
for i = 1, 9 do KEY_NAMES[29 + i] = tostring(i); KEY_NAMES[88 + i] = "Keypad " .. i end
KEY_NAMES[39] = "0"
for i = 1, 12 do KEY_NAMES[57 + i] = "F" .. i end
local function key_name(code) return KEY_NAMES[code] or ("key " .. code) end

local binding = nil   -- the id of the shortcut waiting for a key

local function shortcut_ui(_, gui, _, im_id, setting)
	if folded.shortcuts then
		if binding == setting.id then binding = nil end
		return
	end
	local key = mod_id .. "." .. setting.id
	local code = tonumber(ModSettingGetNextValue(key))
	local waiting = binding == setting.id
	local shown = waiting and "press a key..." or (code and key_name(code) or "none")
	local clicked, right_clicked = GuiButton(gui, im_id, mod_setting_group_x_offset + GROUP_INDENT, 0, setting.ui_name .. ": " .. shown)
	local _, _, hovered = GuiGetPreviousWidgetInfo(gui)
	GuiTooltip(gui, setting.ui_description, "Left-click, then press a key. Right-click to unbind")
	local function set(value)
		ModSettingSetNextValue(key, value, false)
		ModSettingSet(key, value)
		binding = nil
	end
	if right_clicked then
		set("")
	elseif clicked then
		binding = (not waiting) and setting.id or nil
	elseif waiting and not hovered then
		binding = nil
	elseif waiting and InputIsKeyJustDown then
		for k = 4, 231 do
			if k ~= KEY_ESCAPE and InputIsKeyJustDown(k) then
				set(tostring(k))
				break
			end
		end
	end
end

-- The panel's layer ----------------------------------------------------------------------------
-- A whole number, typed. Its line is a button, as a shortcut's is: "Panel layer (z-index): -400".
-- Click it, then type: digits, "-" to put the number under zero or back over it, Backspace. What
-- is typed is the setting at once, so the panel can be watched as it changes. A digit or
-- Backspace held down repeats, as in the panel's search box (files/ui/search.lua: the same
-- timing, written again here as this file loads none of the mod's): the key that went down
-- last, until it is let go. "-" doesn't: it would flip the sign back and forth. Enter, a second
-- click, or the mouse leaving the line ends the typing; ended with no number there, the default
-- is put back. Right-click for the default. (Not the game's own text box for a setting: that
-- one has no right-click, and the menu's arrow for the line under the mouse is drawn between
-- its name and its box, seen in play.)
-- While it is typed into, the line has spaces after it up to the width it has with every
-- character typed: a button is as wide as its text, spaces and all (measured in the game), and
-- so the line doesn't get shorter than where the mouse is as digits are deleted.

local LAYER_LENGTH = 7   -- the most characters of it
local KEY_ENTER, KEY_KEYPAD_ENTER, KEY_BACKSPACE, KEY_MINUS, KEY_KEYPAD_MINUS = 40, 88, 42, 45, 86
local DIGIT_KEYS = { { 39, "0" }, { 98, "0" } }   -- { a key, its digit }: the top row's and the keypad's
for i = 1, 9 do
	DIGIT_KEYS[#DIGIT_KEYS + 1] = { 29 + i, tostring(i) }
	DIGIT_KEYS[#DIGIT_KEYS + 1] = { 88 + i, tostring(i) }
end

-- (the keys that repeat: Backspace, which has no digit, and the digits)
local LAYER_KEYS = { { KEY_BACKSPACE } }
for _, k in ipairs(DIGIT_KEYS) do LAYER_KEYS[#LAYER_KEYS + 1] = k end
local REPEAT_DELAY, REPEAT_EVERY = 18, 3   -- a key held: drawings of the line before it repeats, and between repeats

-- The keys of a line that is typed into (this one, and "Add a spell..." below). Each line has
-- { drawn = how many times it was drawn (once a frame): the clock for a held key; held = the
-- key that repeats, { key = one of its keys, since =, last = } }. read_keys calls press(key)
-- for each of the line's keys ({ a key, its character }) that went down, and for the one held.
local function new_typing() return { drawn = 0, held = nil } end
local function read_keys(t, keys, press)
	if t.held and not (InputIsKeyDown and InputIsKeyDown(t.held.key[1])) then t.held = nil end
	for _, k in ipairs(keys) do
		if InputIsKeyJustDown(k[1]) then
			press(k)
			t.held = { key = k, since = t.drawn, last = t.drawn }
		end
	end
	if t.held and t.drawn - t.held.since >= REPEAT_DELAY and t.drawn - t.held.last >= REPEAT_EVERY then
		press(t.held.key)
		t.held.last = t.drawn
	end
end

local typing_layer = false   -- the line was clicked: keys go to it
local layer_typing = new_typing()

local function layer_ui(_, gui, _, im_id, setting)
	local key = mod_id .. "." .. setting.id
	local value = tostring(ModSettingGetNextValue(key) or setting.value_default)
	local label = setting.ui_name .. ": " .. value
	layer_typing.drawn = layer_typing.drawn + 1
	if not typing_layer then layer_typing.held = nil end
	if typing_layer then
		label = label .. "_"
		local least = GuiGetTextDimensions(gui, setting.ui_name .. ": " .. string.rep("0", LAYER_LENGTH) .. "_")
		while GuiGetTextDimensions(gui, label) < least do label = label .. " " end
	end
	local clicked, right_clicked = GuiButton(gui, im_id, mod_setting_group_x_offset, 0, label)
	local _, _, hovered = GuiGetPreviousWidgetInfo(gui)
	GuiTooltip(gui, setting.ui_description, "Left-click, then type a number. Right-click to reset")
	local function set(v)
		ModSettingSetNextValue(key, v, false)
		ModSettingSet(key, v)
	end
	local function done()
		typing_layer = false
		if not string.match(value, "^%-?%d+$") then set(setting.value_default) end
	end
	if right_clicked then
		typing_layer = false
		set(setting.value_default)
	elseif clicked then
		if typing_layer then done() else typing_layer = true end
	elseif typing_layer and not hovered then
		done()
	elseif typing_layer and InputIsKeyJustDown then
		local typed = value
		read_keys(layer_typing, LAYER_KEYS, function(k)
			if not k[2] then
				typed = string.sub(typed, 1, -2)
			elseif #typed < LAYER_LENGTH then
				typed = typed .. k[2]
			end
		end)
		if InputIsKeyJustDown(KEY_MINUS) or InputIsKeyJustDown(KEY_KEYPAD_MINUS) then
			if string.sub(typed, 1, 1) == "-" then
				typed = string.sub(typed, 2)
			elseif #typed < LAYER_LENGTH then
				typed = "-" .. typed
			end
		end
		if typed ~= value then set(typed) end
		if InputIsKeyJustDown(KEY_ENTER) or InputIsKeyJustDown(KEY_KEYPAD_ENTER) then
			value = typed
			done()
		end
	end
end

-- Unmanaged spells ---------------------------------------------------------------------------
-- A list of the spells the spellbook leaves alone (SB.unmanaged, files/core.lua), under a
-- heading that folds. An entry is part of a spell's name, or a spell's whole name. Its lines:
--   * "Sampo", grey text: the Sampo is unmanaged too, and it can't be taken off the list;
--   * one button for each entry: a left-click switches it between part of a name ("bomb":
--     Glitter bomb too) and the whole name ("bomb (whole name)": Bomb alone), unless the list
--     has it the other way already; a right-click removes it. While a game is running, a grey
--     line under it says which spells it names (see below): "Names 2 spells: a, b", with
--     "..." in place of the names that don't fit, which are then in the entry's tooltip. The
--     names aren't on the entry's own line: the menu draws a tooltip at the right end of its
--     line, and from a long line it ran off the screen (seen in play);
--   * "Add a spell...": click it, then type (letters, capitals with Shift, digits, space,
--     - ' , . and Backspace; a key held down repeats) and press Enter, or click the line
--     again: what was typed is put at the list's end, as part of a name, unless it is nothing
--     or already there (in any capitals). The mouse leaving the line, a right-click on it, or
--     folding the group gives the typing up. It has no tooltip while it is typed into. While
--     a game is running, a grey line under it says which spells what was typed so far names;
--     it keeps what it says until the next answer comes.
-- The entries are kept in the hidden setting "unmanaged", one on each line, a whole name with =
-- before it. While it is typed into, the Add line has spaces after it, as the layer's line has,
-- so that it stays under the mouse.
-- (The spells can't be picked from a list here: the menu doesn't have the spells of the mods
-- a run has.)
-- The tooltips say "unmanaged" (the author's own wording: the spells are still stored, in the
-- SPELLS inventory), and what the list is for in the author's own words.

local ENTRY_LENGTH = 24   -- the most characters of an entry
local ENTRY_KEYS = { { KEY_BACKSPACE }, { 44, " " }, { 45, "-" }, { 52, "'" }, { 54, "," }, { 55, "." } }
for i = 0, 25 do ENTRY_KEYS[#ENTRY_KEYS + 1] = { 4 + i, string.char(97 + i) } end
for _, k in ipairs(DIGIT_KEYS) do ENTRY_KEYS[#ENTRY_KEYS + 1] = k end
local ENTRY_IDS = 9000   -- widget IDs: the Add line's, and an entry's is this plus its number
local KEY_LSHIFT, KEY_RSHIFT = 225, 229
local SAMPO_TIP = "The Sampo is always unmanaged, and can't be taken off this list."
local ENTRY_TIP = "Spells with this in their name are unmanaged: one you pick up stays\nin the SPELLS inventory, in the same slot on every page."
local WHOLE_TIP = "The spell with exactly this name is unmanaged: one you pick up stays\nin the SPELLS inventory, in the same slot on every page."
local PART_HOW = "Left-click to name only the spell with exactly this name\nRight-click to remove"
local WHOLE_HOW = "Left-click to name every spell with this in its name\nRight-click to remove"

local adding = nil                 -- what was typed into the Add line so far; nil while it isn't typed into
local add_typing = new_typing()

-- Which spells an entry names. The menu can't see the spells of a run (it has its own Lua, and
-- at the main menu no mod's spells are loaded), so it asks the mod, which answers on a frame
-- of the pause screen (SB.answer_names_asked, files/core.lua): the hidden setting
-- "unmanaged_ask" has a number and the texts asked about (the entries, and what is being
-- typed), "unmanaged_names" the same number and each text's spells. The number goes up with
-- each thing asked. Only an answer to something asked since this file was loaded is shown: an
-- older one is from before the game was started, when the mods may have been others. So with
-- no run (the main menu) the entries are shown alone.
local NAMES_WIDTH = 300      -- the widest a line with names is drawn
local NAMES_TIP_LINES = 6    -- the most lines of names in a tooltip
local TIP_LENGTH = 74        -- the most characters of a tooltip's line
local asked, asked_number, first_number = nil, nil, nil
local names_text, names_number, names_by_text = nil, nil, {}

local function ask_names(texts)
	local body = table.concat(texts, "\n")
	if body == asked then return end
	local key = mod_id .. ".unmanaged_ask"
	if not asked_number then
		asked_number = tonumber(string.match(tostring(ModSettingGet(key) or ""), "^%d+")) or 0
	end
	asked_number = asked_number + 1
	first_number = first_number or asked_number
	asked = body
	ModSettingSetNextValue(key, asked_number .. "\n" .. body, false)
	ModSettingSet(key, asked_number .. "\n" .. body)
end

-- { count = how many spells, names = their names (not all, if there are many) }, or nil while
-- there is no answer for the text.
local function names_of(text)
	local answer = tostring(ModSettingGet(mod_id .. ".unmanaged_names") or "")
	if answer ~= names_text then
		names_text, names_number, names_by_text = answer, nil, {}
		local first = true
		for line in string.gmatch(answer, "[^\n]+") do
			if first then
				names_number = tonumber(line)
				first = false
			else
				local parts = {}
				for part in string.gmatch(line, "[^\t]+") do parts[#parts + 1] = part end
				if parts[1] and tonumber(parts[2]) then
					local names = {}
					for i = 3, #parts do names[#names + 1] = parts[i] end
					names_by_text[parts[1]] = { count = tonumber(parts[2]), names = names }
				end
			end
		end
	end
	if not (first_number and names_number and names_number >= first_number) then return nil end
	return names_by_text[text]
end

local function how_many(info) return info.count .. (info.count == 1 and " spell" or " spells") end

-- The names for a tooltip: "Names 8 spells: a, b," and so on, on lines of at most TIP_LENGTH
-- characters, broken between names; after NAMES_TIP_LINES lines, "and 52 more".
local function names_tip(info)
	local lines, line, shown = {}, "Names " .. how_many(info) .. ":", 0
	for i, name in ipairs(info.names) do
		local piece = name .. (i < info.count and "," or "")
		if #line + 1 + #piece > TIP_LENGTH then
			if #lines + 1 == NAMES_TIP_LINES then break end
			lines[#lines + 1] = line
			line = piece
		else
			line = line .. " " .. piece
		end
		shown = i
	end
	lines[#lines + 1] = line
	if shown < info.count then lines[#lines + 1] = "and " .. (info.count - shown) .. " more" end
	return table.concat(lines, "\n")
end

-- The line under an entry, and under what is being typed: "Names 3 spells: a, b, c", with
-- "..." in place of the names that don't fit in NAMES_WIDTH. Also true if it has "...".
local function names_line(gui, info)
	if info.count == 0 then return "Names no spell", false end
	local s = "Names " .. how_many(info) .. ": " .. table.concat(info.names, ", ")
	if GuiGetTextDimensions(gui, s) <= NAMES_WIDTH then return s, false end
	local n = math.min(#s, math.floor(#s * NAMES_WIDTH / GuiGetTextDimensions(gui, s)))
	while n > 1 and GuiGetTextDimensions(gui, string.sub(s, 1, n) .. "...") > NAMES_WIDTH do n = n - 1 end
	-- (never cut inside a character)
	while n > 1 and string.byte(s, n + 1) and string.byte(s, n + 1) >= 128 and string.byte(s, n + 1) < 192 do n = n - 1 end
	return string.sub(s, 1, n) .. "...", true
end

local typed_names = nil   -- the line under what is being typed, as last worked out

local function unmanaged_ui(_, gui, _, _, setting)
	add_typing.drawn = add_typing.drawn + 1
	if folded.unmanaged then adding = nil end
	if not adding then add_typing.held = nil end
	if folded.unmanaged then return end
	local x = mod_setting_group_x_offset + GROUP_INDENT
	local key = mod_id .. ".unmanaged"
	local entries = {}
	for entry in string.gmatch(tostring(ModSettingGetNextValue(key) or ""), "[^\r\n]+") do entries[#entries + 1] = entry end
	local function save()
		local text = table.concat(entries, "\n")
		ModSettingSetNextValue(key, text, false)
		ModSettingSet(key, text)
	end

	-- (what the mod is asked about: the entries, and what is being typed)
	local typed = adding and string.match(adding, "^%s*(.-)%s*$") or ""
	local texts, there = {}, typed == ""
	for i, entry in ipairs(entries) do
		texts[i] = entry
		if entry == typed then there = true end
	end
	if not there then texts[#texts + 1] = typed end
	ask_names(texts)

	GuiColorSetForNextWidget(gui, 0.6, 0.6, 0.6, 1)
	GuiText(gui, x, 0, "Sampo")
	GuiTooltip(gui, SAMPO_TIP, "")
	local removed, switched = nil, nil
	for i, entry in ipairs(entries) do
		local whole = string.sub(entry, 1, 1) == "="
		local how = whole and WHOLE_HOW or PART_HOW
		local info = names_of(entry)
		local names, cut
		if info then names, cut = names_line(gui, info) end
		if cut then how = names_tip(info) .. "\n" .. how end
		local clicked, right_clicked = GuiButton(gui, ENTRY_IDS + i, x, 0, whole and (string.sub(entry, 2) .. " (whole name)") or entry)
		GuiTooltip(gui, whole and WHOLE_TIP or ENTRY_TIP, how)
		if names then
			GuiColorSetForNextWidget(gui, 0.6, 0.6, 0.6, 1)
			GuiText(gui, x + GROUP_INDENT, 0, names)
		end
		if right_clicked then removed = i elseif clicked then switched = i end
	end
	if removed then
		table.remove(entries, removed)
		save()
	elseif switched then
		local entry = entries[switched]
		local other = string.sub(entry, 1, 1) == "=" and string.sub(entry, 2) or ("=" .. entry)
		local there_already = false
		for _, e in ipairs(entries) do
			if string.lower(e) == string.lower(other) then there_already = true end
		end
		if not there_already then
			entries[switched] = other
			save()
		end
	end

	local label = "Add a spell..."
	if adding then
		label = "Add: " .. adding .. "_"
		local least = GuiGetTextDimensions(gui, "Add: " .. string.rep("0", ENTRY_LENGTH) .. "_")
		while GuiGetTextDimensions(gui, label) < least do label = label .. " " end
	end
	local clicked, right_clicked = GuiButton(gui, ENTRY_IDS, x, 0, label)
	local _, _, hovered = GuiGetPreviousWidgetInfo(gui)
	-- (no tooltip while it is typed into: drawn beside the mouse, it covered the line under this
	-- one that says which spells are named, seen in play)
	if not adding then
		GuiTooltip(gui, setting.ui_description, "Left-click, type part of a spell's name, then press Enter")
	end
	if typed == "" then
		typed_names = nil
	else
		local info = names_of(typed)
		if info then typed_names = (names_line(gui, info)) end
	end
	if typed_names then
		GuiColorSetForNextWidget(gui, 0.6, 0.6, 0.6, 1)
		GuiText(gui, x + GROUP_INDENT, 0, typed_names)
	end
	-- (what was typed, without the spaces at its ends, goes on the list)
	local function add()
		local entry = string.match(adding, "^%s*(.-)%s*$")
		adding = nil
		if entry == "" then return end
		for _, e in ipairs(entries) do
			if string.lower(e) == string.lower(entry) then return end
		end
		entries[#entries + 1] = entry
		save()
	end
	if right_clicked then
		adding = nil
	elseif clicked then
		if adding then add() else adding = "" end
	elseif adding and not hovered then
		adding = nil
	elseif adding and InputIsKeyJustDown then
		local shift = InputIsKeyDown and (InputIsKeyDown(KEY_LSHIFT) or InputIsKeyDown(KEY_RSHIFT))
		read_keys(add_typing, ENTRY_KEYS, function(k)
			if not k[2] then
				adding = string.sub(adding, 1, -2)
			elseif #adding < ENTRY_LENGTH then
				adding = adding .. (shift and string.upper(k[2]) or k[2])
			end
		end)
		if InputIsKeyJustDown(KEY_ENTER) or InputIsKeyJustDown(KEY_KEYPAD_ENTER) then add() end
	end
end

-- Filter by name -----------------------------------------------------------------------------------
-- The text of the panel's filter box, as a line of the menu: "Filter by name: bomb", or
-- "Filter by name: (nothing)". Click it, then type, as into "Add a spell..." above (the same
-- keys, capitals with Shift, a held key repeating): what is typed is the setting at once, and
-- filters the pages when the game goes on (SB.follow_filter_setting, files/view.lua). Enter, a
-- second click, or the mouse leaving the line ends the typing; a right-click clears the text.
-- While it is typed into, the line has spaces after it, as the layer's line has.
-- Its tooltip's lines are short: the menu draws a tooltip at the right end of its line, and
-- this line gets long.

local typing_filter = false   -- the line was clicked: keys go to it
local filter_typing = new_typing()

local function filter_ui(_, gui, _, im_id, setting)
	local key = mod_id .. "." .. setting.id
	local value = tostring(ModSettingGetNextValue(key) or "")
	filter_typing.drawn = filter_typing.drawn + 1
	if not typing_filter then filter_typing.held = nil end
	local label = setting.ui_name .. ": " .. (value ~= "" and value or "(nothing)")
	if typing_filter then
		label = setting.ui_name .. ": " .. value .. "_"
		local least = GuiGetTextDimensions(gui, setting.ui_name .. ": " .. string.rep("0", ENTRY_LENGTH) .. "_")
		while GuiGetTextDimensions(gui, label) < least do label = label .. " " end
	end
	local clicked, right_clicked = GuiButton(gui, im_id, mod_setting_group_x_offset, 0, label)
	local _, _, hovered = GuiGetPreviousWidgetInfo(gui)
	GuiTooltip(gui, setting.ui_description, "Left-click, then type. Right-click to clear")
	local function set(v)
		ModSettingSetNextValue(key, v, false)
		ModSettingSet(key, v)
	end
	if right_clicked then
		typing_filter = false
		if value ~= "" then set("") end
	elseif clicked then
		typing_filter = not typing_filter
	elseif typing_filter and not hovered then
		typing_filter = false
	elseif typing_filter and InputIsKeyJustDown then
		local typed = value
		local shift = InputIsKeyDown and (InputIsKeyDown(KEY_LSHIFT) or InputIsKeyDown(KEY_RSHIFT))
		read_keys(filter_typing, ENTRY_KEYS, function(k)
			if not k[2] then
				typed = string.sub(typed, 1, -2)
			elseif #typed < ENTRY_LENGTH then
				typed = typed .. (shift and string.upper(k[2]) or k[2])
			end
		end)
		if typed ~= value then set(typed) end
		if InputIsKeyJustDown(KEY_ENTER) or InputIsKeyJustDown(KEY_KEYPAD_ENTER) then typing_filter = false end
	end
end

-- The log --------------------------------------------------------------------------------------
-- The mod hands over the log's newest lines in the hidden setting "log_view" each time the game is
-- paused (SB.publish_log, files/core.lua); they are listed under the heading "Log" (folded to begin
-- with), so a problem can be reported with a screenshot of them. The first line has the mod's version. Lines too long for the menu
-- carry on on the next line, cut at a space where there is one and never inside a character.
-- (They can only be read, not copied: a mod has no way to put text on the clipboard, and the game
-- doesn't copy text out of a text box, tried in play.)

local LOG_WIDTH = 300   -- the widest a line is drawn

local function wrapped(gui, s, max_w)
	local parts = {}
	while #s > 1 and GuiGetTextDimensions(gui, s) > max_w do
		local n = math.max(1, math.floor(#s * max_w / GuiGetTextDimensions(gui, s)))
		while n > 1 and GuiGetTextDimensions(gui, string.sub(s, 1, n)) > max_w do n = n - 1 end
		local space = string.match(string.sub(s, 1, n), ".*() ")
		if space and space > n / 2 then n = space end
		while n > 1 and string.byte(s, n + 1) and string.byte(s, n + 1) >= 128 and string.byte(s, n + 1) < 192 do n = n - 1 end
		parts[#parts + 1] = string.sub(s, 1, n)
		s = "      " .. string.sub(s, n + 1)
	end
	parts[#parts + 1] = s
	return parts
end

local function log_ui(_, gui)
	if folded.log then return end
	local x = mod_setting_group_x_offset + GROUP_INDENT
	local text = tostring(ModSettingGet(mod_id .. ".log_view") or "")
	local first = true
	for line in string.gmatch(text, "[^\r\n]+") do
		for _, part in ipairs(wrapped(gui, line, LOG_WIDTH)) do
			-- (the first line, with the version, in the menu's yellow)
			if first then GuiColorSetForNextWidget(gui, 1, 1, 0.7, 1) end
			GuiText(gui, x, 0, part)
		end
		first = false
	end
	if first then
		GuiColorSetForNextWidget(gui, 0.6, 0.6, 0.6, 1)
		GuiText(gui, x, 0, "Nothing yet: the lines are filled in when a game is paused")
	end
end

local function shortcut(id, name, description)
	return { id = "key_" .. id, ui_name = name, ui_description = description, value_default = "",
		scope = MOD_SETTING_SCOPE_RUNTIME, ui_fn = shortcut_ui }
end

-- Reset all settings --------------------------------------------------------------------------
-- A button that puts every setting back to its default: the ones the menu lists and the
-- keyboard shortcuts (no key). Not the panel's place and size or the favourite spells, which
-- have buttons of their own (chosen in play), or the list of unmanaged spells, which is
-- emptied line by line: none of the hidden settings. It asks for a second click with the mouse
-- still on it, so that one click by mistake changes nothing; while every setting is at its
-- default it is dark grey text. (The game's own menu also resets a single setting on a
-- right-click; nothing in the menu says so, which is why the tooltip here does.)


-- A button that asks for a second click: clicked once it reads `again` until it is clicked
-- again or the mouse leaves it. True on the second click. The second click counts only once
-- the button has asked for CONFIRM_AFTER frames (half a second): the second half of a
-- double-click is not an answer. (armed: which button was clicked once, by its setting's id;
-- armed_frames: for how many frames it has asked.)
local CONFIRM_AFTER = 30
local armed, armed_frames = nil, 0
local function two_clicks(gui, im_id, id, label, again)
	local clicked = GuiButton(gui, im_id, mod_setting_group_x_offset, 0, armed == id and again or label)
	local _, _, hovered = GuiGetPreviousWidgetInfo(gui)
	if armed == id then
		armed_frames = armed_frames + 1
		if clicked and armed_frames > CONFIRM_AFTER then armed = nil; return true end
		if not hovered then armed = nil end
	elseif clicked then
		armed, armed_frames = id, 0
	end
	return false
end

-- Each setting it resets: { its key, its default }.
local function resettable()
	local list = {}
	for _, s in ipairs(mod_settings) do
		if s.id and not s.not_setting and s.value_default ~= nil and not s.hidden then
			list[#list + 1] = { mod_id .. "." .. s.id, s.value_default }
		end
	end
	return list
end

local function reset_all_ui(_, gui, _, im_id, setting)
	local changed = false
	for _, r in ipairs(resettable()) do
		local v = ModSettingGetNextValue(r[1])
		if v ~= nil and v ~= r[2] then changed = true end
	end
	if not changed then
		if armed == setting.id then armed = nil end
		GuiColorSetForNextWidget(gui, 0.6, 0.6, 0.6, 1)
		GuiText(gui, mod_setting_group_x_offset, 0, setting.ui_name)
		GuiTooltip(gui, setting.ui_description, "(Every setting is already at its default.)")
		return
	end
	local reset = two_clicks(gui, im_id, setting.id, setting.ui_name, "Click again to reset all settings")
	GuiTooltip(gui, setting.ui_description, "Right-click a single setting to reset only that one.")
	if reset then
		for _, r in ipairs(resettable()) do
			ModSettingSetNextValue(r[1], r[2], false)
			ModSettingSet(r[1], r[2])
		end
	end
end

-- Remove all favorites ------------------------------------------------------------------------
-- A button that makes no spell a favourite (the hidden setting `faves`, below). It asks for a
-- second click, as "Reset all settings" does; with no favourite it is dark grey text. Its
-- tooltip's second line says how many there are.

local function remove_faves_ui(_, gui, _, im_id, setting)
	local key = mod_id .. ".faves"
	local n = 0
	for _ in string.gmatch(tostring(ModSettingGetNextValue(key) or ""), "[^,]+") do n = n + 1 end
	if n == 0 then
		if armed == setting.id then armed = nil end
		GuiColorSetForNextWidget(gui, 0.6, 0.6, 0.6, 1)
		GuiText(gui, mod_setting_group_x_offset, 0, setting.ui_name)
		GuiTooltip(gui, setting.ui_description, "(You have no favorites.)")
		return
	end
	local remove = two_clicks(gui, im_id, setting.id, setting.ui_name, "Click again to remove all favorites")
	GuiTooltip(gui, setting.ui_description, "You have " .. n .. (n == 1 and " favorite." or " favorites."))
	if remove then
		ModSettingSetNextValue(key, "", false)
		ModSettingSet(key, "")
	end
end
-- The panel expanded or collapsed ----------------------------------------------------------------
-- The setting "panel_collapsed" as a line of its own, the menu's first: "Panel: Expanded" or
-- "Panel: Collapsed" (the game's line for a tick box would read "On" and "Off"). A left-click
-- switches it; a right-click expands the panel, as the menu's right-click puts a setting back
-- to its default. The arrow on the panel's title bar changes the same setting.

local function collapsed_ui(_, gui, _, im_id, setting)
	local key = mod_id .. "." .. setting.id
	local collapsed = ModSettingGetNextValue(key) == true
	local clicked, right_clicked = GuiButton(gui, im_id, mod_setting_group_x_offset, 0, setting.ui_name .. ": " .. (collapsed and "Collapsed" or "Expanded"))
	GuiTooltip(gui, setting.ui_description, "")
	local value = collapsed
	if right_clicked then value = false elseif clicked then value = not collapsed end
	if value ~= collapsed then
		ModSettingSetNextValue(key, value, false)
		ModSettingSet(key, value)
	end
end

-- The settings' tooltips (ui_description, and a shortcut's first line) are the author's own
-- wording and line breaks: full sentences. Don't reword them.
mod_settings_version = 5
mod_settings =
{
	-- (the first seven, in the author's own order: the panel expanded or collapsed, its options
	-- shown, then the panel's five controls in the panel's order, the filter's text and the
	-- four boxes; then everything else)
	{
		-- whether the spellbook panel is collapsed to its title bar: the arrow on it changes it too
		id = "panel_collapsed",
		ui_name = "Panel",
		ui_description = "Whether the SPELLBOOK panel is expanded, or collapsed to its title bar.",
		value_default = false,
		scope = MOD_SETTING_SCOPE_RUNTIME,
		ui_fn = collapsed_ui,
	},
	{
		-- whether the spellbook panel shows its options, the search box and the four boxes: the
		-- button on its title bar changes it too
		id = "show_options",
		ui_name = "Show panel options",
		ui_description = "Show the options section of the SPELLBOOK panel",
		value_default = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		-- the text of the panel's filter box (SB.search_text): emptied when a game starts
		id = "filter_text",
		ui_name = "Filter by name",
		ui_description = "Lists only the spells with this in their name.\nThe same as the filter box in the panel.",
		value_default = "",
		scope = MOD_SETTING_SCOPE_RUNTIME,
		ui_fn = filter_ui,
	},
	{
		id = "show_unowned",
		ui_name = "Show unowned spells",
		ui_description = "Show placeholders in the SPELLS inventory for spells you don't own",
		value_default = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		id = "only_faves",
		ui_name = "Favorites only",
		ui_description = "Only show the spells you have marked as favorites, with the star\nin the top right corner of a spell in the SPELLS inventory",
		value_default = false,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		id = "merge_categories",
		ui_name = "Merge chapters",
		ui_description = "Merge chapters for each spell type in the SPELLBOOK panel,\ninto a single chapter for all spells",
		value_default = false,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		id = "group_uses",
		ui_name = "Group uses",
		ui_description = "Group copies of a limited-uses spell with different numbers of uses left,\ninto a single slot of the SPELLS inventory",
		value_default = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		id = "uses_order",
		ui_name = "Show limited-uses spells with",
		ui_description = "When limited-uses spells are grouped in a single slot of the SPELLS\ninventory, the mod has to decide what order to show them in.\nEither copies with most uses left should be shown on top,\nor copies with least uses left.\n(You can also untick 'Group uses' to give each number of uses left\na slot of its own.)",
		value_default = "most",
		values = { { "most", "Most uses on top" }, { "fewest", "Least uses on top" } },
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		id = "show_locked",
		ui_name = "Show locked spells",
		ui_description = "Show spells you haven't unlocked yet in the SPELLBOOK panel",
		value_default = false,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		-- (hidden: the favourite spells, their ids with commas between them. Kept here and not with
		-- a run, so they are the same in every run)
		id = "faves",
		value_default = "",
		hidden = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		id = "on_store",
		ui_name = "Upon storing a spell",
		ui_description = "When a spell is stored, the mod can automatically switch to the\npage it was stored at so it remains visible in the SPELLS inventory.\nOr it can stay on the page you currently have selected.",
		value_default = "switch",
		values = { { "switch", "Switch to that spell's page" }, { "keep", "Keep the currently selected page" } },
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		-- (hidden: where the spellbook panel was dragged to, "x,y"; empty for its usual place)
		id = "panel_pos",
		value_default = "",
		hidden = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		-- (hidden: how wide the spellbook panel was made by dragging its right edge; empty for its usual width)
		id = "panel_width",
		value_default = "",
		hidden = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		-- (hidden: how tall the spellbook panel was made by dragging its bottom edge; empty for its usual height)
		id = "panel_height",
		value_default = "",
		hidden = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		-- the spellbook panel's layer (files/ui/widgets.lua: W.read_panel_z); not a whole number: the usual
		id = "panel_z",
		ui_name = "Panel layer (z-index)",
		ui_description = "Making this number lower causes the SPELLBOOK panel\nto be drawn in front of more things in the UI.\nMaking it higher causes it to be drawn behind more things in the UI.",
		value_default = PANEL_Z_DEFAULT,
		scope = MOD_SETTING_SCOPE_RUNTIME,
		ui_fn = layer_ui,
	},
	{
		-- the space around and between what the spellbook panel holds (files/ui/panel.lua: PAD). The
		-- slider gives fractions; the panel takes the nearest whole number
		id = "panel_pad",
		ui_name = "Panel padding",
		ui_description = "The space around and between the things in the SPELLBOOK panel.",
		value_default = 4,
		value_min = 2,
		value_max = 8,
		value_display_formatting = " $0",
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	heading("unmanaged", "Unmanaged spells"),
	{
		id = "unmanaged_list",
		ui_name = "Unmanaged spells",
		ui_description = "Add spells that the spellbook should not manage, by part of their name.\nAn unmanaged spell stays in the SPELLS inventory when you pick it up,\nand Store all leaves it in its wand. It is for spells from other mods\nthat store extra data to enable special functionality, which they would\nlose in the spellbook.",
		not_setting = true,
		ui_fn = unmanaged_ui,
	},
	{
		-- (hidden: the entries of the list above, one on each line)
		id = "unmanaged",
		value_default = "",
		hidden = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		-- (hidden: what the list asks the mod, which spells its entries name; and the mod's answer)
		id = "unmanaged_ask",
		value_default = "",
		hidden = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		id = "unmanaged_names",
		value_default = "",
		hidden = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	heading("shortcuts", "Keyboard shortcuts"),
	shortcut("store_held", "Store all: Held wand", "Stores every spell in your held wand"),
	shortcut("store_all", "Store all: All wands", "Stores every spell in all your wands"),
	shortcut("page_prev", "Previous page", "Switches to the previous page in the current chapter"),
	shortcut("page_next", "Next page", "Switches to the next page in the current chapter"),
	shortcut("line_prev", "Previous chapter", "Switches to the first page of the previous chapter"),
	shortcut("line_next", "Next chapter", "Switches to the first page of the next chapter"),
	shortcut("merge_categories", "Merge chapters", "Triggers 'Merge chapters' setting above"),
	shortcut("group_uses", "Group uses", "Triggers 'Group uses' setting above"),
	shortcut("show_unowned", "Show unowned", "Triggers 'Show unowned' setting above"),
	shortcut("only_faves", "Favorites only", "Triggers 'Favorites only' setting above"),
	shortcut("show_options", "Show panel options", "Triggers 'Show panel options' setting above"),
	shortcut("collapse", "Collapse or expand the panel", "Collapses/expands the panel"),
	shortcut("search", "Filter by name", "Focuses the 'Filter by name' bar"),
	{
		id = "reset_all",
		ui_name = "Reset all settings",
		ui_description = "Resets every setting to its default, including the keyboard shortcuts.\nLeft alone: the unmanaged spells, and the panel's position and size\nand your favorites, which have buttons of their own below.",
		not_setting = true,
		ui_fn = reset_all_ui,
	},
	-- (the two buttons for what "Reset all settings" leaves alone, right under it: the author's
	-- own order)
	{
		id = "reset_panel_pos",
		ui_name = "Reset panel position and size",
		ui_description = "The SPELLBOOK panel can be dragged around by its title bar,\nand resized by dragging the bottom right edges and corner.\nThis button resets the size and position to the default.",
		not_setting = true,
		-- a button while the panel has been moved or resized; dark grey text otherwise
		ui_fn = function(_, gui, _, im_id, setting)
			local function set(key) local v = ModSettingGetNextValue(key) return v ~= nil and v ~= "" end
			if set(PANEL_POS) or set(PANEL_WIDTH) or set(PANEL_HEIGHT) then
				if GuiButton(gui, im_id, mod_setting_group_x_offset, 0, setting.ui_name) then
					for _, key in ipairs({ PANEL_POS, PANEL_WIDTH, PANEL_HEIGHT }) do
						ModSettingSetNextValue(key, "", false)
						ModSettingSet(key, "")
					end
				end
				GuiTooltip(gui, setting.ui_description, "")
			else
				GuiColorSetForNextWidget(gui, 0.6, 0.6, 0.6, 1)
				GuiText(gui, mod_setting_group_x_offset, 0, setting.ui_name)
				GuiTooltip(gui, setting.ui_description, "(The panel is already at its default size and position.)")
			end
		end,
	},
	{
		id = "remove_faves",
		ui_name = "Remove all favorites",
		ui_description = "Remove the star from every spell you have marked as a favorite.",
		not_setting = true,
		ui_fn = remove_faves_ui,
	},
	-- ("Keep a log" is the last line above the log: the author's own order)
	{
		id = "keep_log",
		ui_name = "Keep a log",
		ui_description = "Keep a log of the mod's behaviour, for debugging and reporting issues.",
		value_default = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		-- (hidden: the log's newest lines, handed over by the mod each time the game is paused)
		id = "log_view",
		value_default = "",
		hidden = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	heading("log", "Log"),
	{ id = "log_lines", ui_name = "The log's last lines", ui_description = "", not_setting = true, ui_fn = log_ui },
	{
		id = "version",
		ui_name = "Version " .. VERSION,
		ui_description = "The version of Spellbook Inventory you have\nPlease give it when reporting a problem",
		not_setting = true,
		ui_fn = function(_, gui, _, _, setting)
			GuiColorSetForNextWidget(gui, 0.6, 0.6, 0.6, 1)
			GuiText(gui, mod_setting_group_x_offset, 0, setting.ui_name)
			GuiTooltip(gui, setting.ui_description, "")
		end,
	},
}

-- Settings kept from an older version. Up to 1.2.2 the setting was "Hide unowned spells"
-- (hide_unowned), off to begin with, with a shortcut of that name; they are now "Show unowned
-- spells" (show_unowned), on to begin with. One who had the old one ticked keeps the spells
-- hidden, and the shortcut keeps its key. (SB.carry_over_settings, in files/core.lua, does the
-- same when a run begins.)
local function carry_over_settings()
	local function set(id, value)
		ModSettingSet(mod_id .. "." .. id, value)
		ModSettingSetNextValue(mod_id .. "." .. id, value, false)
	end
	if ModSettingGet(mod_id .. ".hide_unowned") == true then
		set("show_unowned", false)
		set("hide_unowned", false)
	end
	local key = ModSettingGet(mod_id .. ".key_hide_unowned")
	if key ~= nil and key ~= "" then
		set("key_show_unowned", key)
		set("key_hide_unowned", "")
	end
end

function ModSettingsUpdate( init_scope )
	carry_over_settings()
	mod_settings_update( mod_id, mod_settings, init_scope )
end

function ModSettingsGuiCount()
	return mod_settings_gui_count( mod_id, mod_settings )
end

function ModSettingsGui( gui, in_main_menu )
	mod_settings_gui( mod_id, mod_settings, gui, in_main_menu )
end
