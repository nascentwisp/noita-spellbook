-- The panel kit (files/kit/): what a mod with a panel like this one needs that isn't about what
-- the mod keeps: its settings, the run's values, a log, messages, the mouse, the player, the
-- drawing's helpers, and the panel itself with its filter box and its scrolling list. The
-- kit's files name nothing of the mod they are in, so another mod can use them as they are
-- (tests/kit.lua draws a panel from them alone, in a mod of another name).
--
-- They add to one table, the host: the mod's own table, which the mod puts in KIT_HOST before
-- it loads them, in this order: base, player, widgets, mouse, search, list_view, panel (the
-- mod's own files can come between them). What the host gives:
--   H.kit = {                  before this file is loaded:
--     mod = "its_folder",      the mod's folder in mods/; its settings' ids begin with it
--     name = "Its name",       the mod's name, for the log
--     run = "its_",            what the names of the run's values kept here begin with
--     log_settings = { ... },  the ids of the settings that the log's first lines give
--   }
--   H.VERSION                  the mod's version, for the log
--   H.text                     the mod's text, each piece one text, with the pieces shown from
--                              here: message.all (with {message} in it), message.collapsed,
--                              message.expanded, message.options_shown,
--                              message.options_hidden, panel.title, panel.filter_empty
--   H.set_panel(parts)         called once the kit is loaded: what the mod's panel holds
--                              (panel.lua says what the parts are)
--   in the mod's settings.lua: keep_log, log_view, panel_pad, panel_z, panel_pos,
--   panel_width, panel_height, panel_collapsed, show_options
--   in the mod's files/gfx/: hit_area.png, panel.png, resize_across.png, resize_down.png,
--   resize_both.png, move.png
--
-- This file: the frame count, text with {words}, the mod settings, the run's values, the log,
-- messages and the mouse buttons.

local H = KIT_HOST
local KIT = H.kit
KIT.gfx = "mods/" .. KIT.mod .. "/files/gfx/"   -- the mod's pictures

H.frame = H.frame or 0   -- frames run so far (the mod counts them); the log's clock

-- Text -------------------------------------------------------------------------------------
-- Two things are done once to a mod's text (a table of pieces, with tables of pieces in it): a
-- piece with several lines, written as a list of them, is made one text; and a name in braces
-- from the text's list of names (text.name: "{merge_chapters}") is replaced by that name.
-- Other {words} are left for H.fill.
local function prepare(t, names)
	for k, v in pairs(t) do
		if type(v) == "table" then
			if type(v[1]) == "string" then v = table.concat(v, "\n") else prepare(v, names) end
		end
		if type(v) == "string" then
			t[k] = (string.gsub(v, "{([%w_]+)}", function(word) return names[word] end))
		end
	end
end
function H.prepare_text(text) prepare(text, text.name) end

-- A piece of text with its {words} filled in: H.fill("{n} spells", { n = 3 }).
function H.fill(text, values)
	return (string.gsub(text, "{(%w+)}", function(word)
		if values[word] ~= nil then return tostring(values[word]) end
	end))
end

-- Mod settings ---------------------------------------------------------------------------
-- (the ids are those in the mod's settings.lua)

local SETTINGS = KIT.mod .. "."
function H.setting(id) return ModSettingGet(SETTINGS .. id) end

-- Changes a setting, in the mod settings menu too (otherwise the menu puts the old value back
-- when it is next closed).
function H.set_setting(id, value)
	ModSettingSet(SETTINGS .. id, value)
	if ModSettingSetNextValue then ModSettingSetNextValue(SETTINGS .. id, value, false) end
end

-- The run's values -----------------------------------------------------------------------
-- The game writes the run's values into the save's world_state.xml as they are, and reads the
-- file back only up to a value with a double quote in it: that value and all that comes after
-- it in the file (the values after it, the run's flags, the perks picked among them) are gone
-- from the run when it is loaded. Seen in play, with a log line that quoted a name: what the
-- mod had saved came back empty. So every value a mod saves is written here, without a double
-- quote, and without <, > and &, which nothing shows the game to read back either.
local UNSAFE = { ['"'] = "'", ["<"] = "(", [">"] = ")", ["&"] = "+" }
function H.set_run_value(key, value)
	GlobalsSetValue(key, (string.gsub(tostring(value), '["<>&]', UNSAFE)))
end

-- The log ---------------------------------------------------------------------------------
-- What the mod does, kept while the mod setting "Keep a log" is on (as it is to begin with),
-- so a problem can be reported with what led to it. The normal game (noita.exe) doesn't write
-- Lua's print to logger.txt (seen in play: nothing arrived), so the last LOG_LINES lines are kept
-- in a global value, which is saved with the run in save00/world_state.xml on save and quit. Its
-- newest lines are also shown in the mod settings, under "Log", for a screenshot: the settings menu
-- has its own Lua, which can't read this one's values, so they are handed over in a hidden mod
-- setting each time the game is paused (H.publish_log). print still reaches logger.txt in
-- noita_dev.exe.

local LOG_KEY, LOG_LINES = KIT.run .. "debug_log", 400

function H.logging() return H.setting("keep_log") ~= false end

-- A session's first lines: the mod's version, the mods enabled and the settings.
local function session_header()
	local mods = "?"
	if ModGetActiveModIDs then
		local ok, ids = pcall(ModGetActiveModIDs)
		if ok and type(ids) == "table" then mods = table.concat(ids, ", ") end
	end
	local set = {}
	for _, id in ipairs(KIT.log_settings) do
		set[#set + 1] = id .. "=" .. tostring(H.setting(id))
	end
	return "---- game started: " .. KIT.name .. " " .. H.VERSION .. " (frame numbers start again) ----",
		"mods enabled: " .. mods, "settings: " .. table.concat(set, ", ")
end

function H.log(msg)
	if not H.logging() then return end
	local line = H.frame .. ": " .. msg
	print("[" .. KIT.mod .. "] " .. line)
	local lines = H.log_lines
	if not lines then
		-- carry on from what an earlier session saved
		lines = {}
		H.log_lines = lines
		-- (a saved line can come back ending in a carriage return, seen in a save)
		for l in string.gmatch(GlobalsGetValue(LOG_KEY, ""), "[^\r\n]+") do lines[#lines + 1] = l end
		for _, l in ipairs({ session_header() }) do lines[#lines + 1] = l end
	end
	lines[#lines + 1] = line
	while #lines > LOG_LINES do table.remove(lines, 1) end
	H.log_dirty = true
end

-- Puts the log's new lines in the saved value: once a frame, at its end.
function H.flush_log()
	if not H.log_dirty then return end
	H.log_dirty = false
	H.set_run_value(LOG_KEY, table.concat(H.log_lines, "\n"))
end

-- Hands the log's newest lines to the mod settings menu (the hidden setting "log_view"), under a
-- first line with the version. Called when the game is paused: the menu is opened from the
-- pause screen.
local VIEW_LINES = 30
function H.publish_log()
	local lines = H.log_lines or {}
	local out = { KIT.name .. " " .. H.VERSION .. ": the log's last lines, newest at the bottom (frame " .. H.frame .. " now)" }
	if not H.logging() then out[#out + 1] = "'Keep a log' is off: nothing new is added" end
	for i = math.max(1, #lines - VIEW_LINES + 1), #lines do out[#out + 1] = lines[i] end
	H.set_setting("log_view", table.concat(out, "\n"))
end

-- A message at the bottom left of the screen, like the game's own. One is printed for each
-- thing the player does with the mod (chosen in play), none for what follows by itself.
-- Short, with no full stop.
function H.message(text) GamePrint(H.fill(H.text.message.all, { message = text })) end

-- Mouse buttons --------------------------------------------------------------------------

H.MOUSE_LEFT, H.MOUSE_RIGHT, H.MOUSE_WHEEL_UP, H.MOUSE_WHEEL_DOWN = 1, 2, 4, 5
-- Keys are SDL scancodes, as the game's Input functions take them. Left Shift is the game's key for
-- its Shift-click (Right Shift doesn't do it).
H.KEY_LSHIFT, H.KEY_RSHIFT = 225, 229

-- Whether a mouse button is held right now. While one is, the game may be in the middle of a
-- drag.
function H.button_held()
	return InputIsMouseButtonDown(H.MOUSE_LEFT) or InputIsMouseButtonDown(H.MOUSE_RIGHT)
end

-- The buttons this frame, and which went down or up since the frame before, as
-- H.buttons = { left, right, pressed, right_pressed, wheel }. Read once a frame, before
-- anything else, so every part of the mod sees the same press. A button already held
-- when the inventory is opened is not a press.
function H.read_buttons()
	local last = H.buttons or {}
	local left, right = InputIsMouseButtonDown(H.MOUSE_LEFT), InputIsMouseButtonDown(H.MOUSE_RIGHT)
	H.buttons = {
		left = left, right = right,
		pressed = left and not last.left,
		right_pressed = right and not last.right,
		-- (the mouse wheel this frame: 1 a notch down, -1 a notch up)
		wheel = (InputIsMouseButtonJustDown(H.MOUSE_WHEEL_DOWN) and 1 or 0) - (InputIsMouseButtonJustDown(H.MOUSE_WHEEL_UP) and 1 or 0),
	}
end
