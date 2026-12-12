-- Spellbook: what every part of the mod shares: the SB table, the mod settings, the log,
-- messages and the mouse buttons.

SB = SB or {}
SB.frame = SB.frame or 0   -- frames run so far (counted by SB.tick); the log's clock
SB.VERSION = SPELLBOOK_VERSION or "?"   -- files/version.lua

-- Text -------------------------------------------------------------------------------------
-- Every piece of text a player reads is in files/text.lua (SPELLBOOK_TEXT), which says where
-- each is shown: the code asks for a piece by its name there, SB.text.box.group_uses, and
-- writes none itself. Two things are done to the pieces here, once: a piece with several lines,
-- written there as a list of them, is made one text; and a name in braces from the file's list
-- of names (T.name: "{merge_chapters}") is replaced by that name. Other {words} are left for
-- SB.fill.
SB.text = SPELLBOOK_TEXT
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
function SB.prepare_text(text) prepare(text, text.name) end
SB.prepare_text(SB.text)

-- A piece of text with its {words} filled in: SB.fill("{n} spells", { n = 3 }).
function SB.fill(text, values)
	return (string.gsub(text, "{(%w+)}", function(word)
		if values[word] ~= nil then return tostring(values[word]) end
	end))
end

-- Mod settings ---------------------------------------------------------------------------
-- (the ids are those in settings.lua)

function SB.setting(id) return ModSettingGet("spellbook." .. id) end

-- Changes a setting, in the mod settings menu too (otherwise the menu puts the old value back
-- when it is next closed).
function SB.set_setting(id, value)
	ModSettingSet("spellbook." .. id, value)
	if ModSettingSetNextValue then ModSettingSetNextValue("spellbook." .. id, value, false) end
end

-- Settings kept from an older version. Up to 1.2.2 the setting was "Hide unowned spells"
-- (hide_unowned), off to begin with, with a shortcut of that name; they are now "Show unowned
-- spells" (show_unowned), on to begin with. One who had the old one ticked keeps the spells
-- hidden, and the shortcut keeps its key. (settings.lua does the same when the game reads the
-- settings; this is for a run that begins without that.)
function SB.carry_over_settings()
	if SB.setting("hide_unowned") == true then
		SB.set_setting("show_unowned", false)
		SB.set_setting("hide_unowned", false)
	end
	local key = SB.setting("key_hide_unowned")
	if key ~= nil and key ~= "" then
		SB.set_setting("key_show_unowned", key)
		SB.set_setting("key_hide_unowned", "")
	end
end

-- (the panel's boxes are worded as what ticking them does: "Show unowned" and "Group uses" are
-- ticked to begin with, "Merge chapters" isn't)
function SB.group_uses() return SB.setting("group_uses") ~= false end        -- one slot per spell, unless unticked
function SB.categorize() return SB.setting("merge_categories") ~= true end   -- a line per spell type, unless "Merge chapters"
function SB.show_unowned() return SB.setting("show_unowned") ~= false end       -- placeholders, unless "Show unowned spells" is unticked
function SB.show_locked() return SB.setting("show_locked") == true end      -- "Show locked spells"
function SB.only_faves() return SB.setting("only_faves") == true end        -- "Favorites only"
function SB.show_options() return SB.setting("show_options") ~= false end   -- the panel's search box and boxes, unless "Show panel options" is unticked
function SB.follow_stored() return SB.setting("on_store") ~= "keep" end     -- "Upon storing a spell: Switch to that spell's page"
function SB.fewest_first() return SB.setting("uses_order") == "fewest" end  -- "Least uses on top"

-- The favourite spells: the ones whose star was clicked in the spell row (files/ui/spell_row.lua).
-- Their ids are kept in a hidden mod setting, with commas between them, so they are the same in
-- every run. SB.faves() gives them as a set (read again only when the setting's text changes);
-- SB.set_fave (view.lua) changes them.
local faves_text, faves_set = nil, {}
function SB.faves()
	local text = tostring(SB.setting("faves") or "")
	if text ~= faves_text then
		faves_text, faves_set = text, {}
		for id in string.gmatch(text, "[^,]+") do faves_set[id] = true end
	end
	return faves_set
end
function SB.is_fave(id) return SB.faves()[id] == true end

-- The unmanaged spells: the list "Unmanaged spells" in the mod settings (settings.lua), a
-- hidden setting with one entry on each line. An entry is part of a spell's name: it names every
-- spell whose name holds it, in any case, as the search box's text does. One that begins with
-- = is an exact match: it names the spell with exactly that name, in any case ("bomb" names
-- Glitter bomb too, "=bomb" doesn't). A card of such a spell
-- is left where it is, in the row (row.lua: an item there, as the Sampo is) and in a wand
-- (wands.lua: Store all). It is for spells of other mods that store extra data on the card,
-- which a copy in the spellbook would lose: the spellbook keeps a spell's id and its uses only.
-- (The entries are read again only when the setting's text changes.)
local unmanaged_text, unmanaged_entries = nil, {}
-- (whether an entry, in lower case, matches a spell with this name)
local function names_spell(entry, name)
	name = string.lower(name)
	if string.sub(entry, 1, 1) == "=" then return name == string.sub(entry, 2) end
	return string.find(name, entry, 1, true) ~= nil
end
function SB.unmanaged(id)
	local text = tostring(SB.setting("unmanaged") or "")
	if text ~= unmanaged_text then
		unmanaged_text, unmanaged_entries = text, {}
		for entry in string.gmatch(text, "[^\r\n]+") do unmanaged_entries[#unmanaged_entries + 1] = string.lower(entry) end
	end
	if #unmanaged_entries == 0 then return false end
	local name = SB.info(id).name
	for _, entry in ipairs(unmanaged_entries) do
		if names_spell(entry, name) then return true end
	end
	return false
end

-- The settings menu's list says, in its tooltips, which spells each of its entries matches,
-- and what is being typed into it. The menu has its own Lua, which can't see the run's spells, so it asks in the
-- hidden setting `unmanaged_ask`: a number, then the texts it asks about, one on each line.
-- The answer goes into `unmanaged_names`: the same number, then a line for each text, with
-- tabs between its parts: the text, how many spells it names, and their names in the
-- game's order (the first NAMES_MAX of them). Called on each frame of the pause screen, where
-- the menu is; it does something only when what is asked has changed.
local NAMES_MAX = 60
local answered = nil
function SB.answer_names_asked()
	local ask = tostring(SB.setting("unmanaged_ask") or "")
	if ask == answered then return end
	answered = ask
	local number, texts = string.match(ask, "^(%d+)\n?(.*)$")
	if not number then return end
	local out = { number }
	for text in string.gmatch(texts, "[^\r\n]+") do
		local entry, parts, count = string.lower(text), { text, 0 }, 0
		for _, id in ipairs(SB.action_list or {}) do
			local name = SB.info(id).name
			if names_spell(entry, name) then
				count = count + 1
				if count <= NAMES_MAX then parts[#parts + 1] = (string.gsub(name, "[\t\r\n]", " ")) end
			end
		end
		parts[2] = count
		out[#out + 1] = table.concat(parts, "\t")
	end
	SB.set_setting("unmanaged_names", table.concat(out, "\n"))
end

-- The run's values -----------------------------------------------------------------------
-- The game writes the run's values into the save's world_state.xml as they are, and reads the
-- file back only up to a value with a double quote in it: that value and all that comes after
-- it in the file (the values after it, the run's flags, the perks picked among them) are gone
-- from the run when it is loaded. Seen in play, with a log line that quoted a name: the
-- spellbook came back empty. So every value the mod saves is written here, without a double
-- quote, and without <, > and &, which nothing shows the game to read back either.
local UNSAFE = { ['"'] = "'", ["<"] = "(", [">"] = ")", ["&"] = "+" }
function SB.set_run_value(key, value)
	GlobalsSetValue(key, (string.gsub(tostring(value), '["<>&]', UNSAFE)))
end

-- The log ---------------------------------------------------------------------------------
-- What the spellbook does, kept while the mod setting "Keep a log" is on (as it is to begin with),
-- so a problem can be reported with what led to it. The normal game (noita.exe) doesn't write
-- Lua's print to logger.txt (seen in play: nothing arrived), so the last LOG_LINES lines are kept
-- in a global value, which is saved with the run in save00/world_state.xml on save and quit. Its
-- newest lines are also shown in the mod settings, under "Log", for a screenshot: the settings menu
-- has its own Lua, which can't read this one's values, so they are handed over in a hidden mod
-- setting each time the game is paused (SB.publish_log). print still reaches logger.txt in
-- noita_dev.exe.

local LOG_KEY, LOG_LINES = "spellbank2_debug_log", 400

function SB.logging() return SB.setting("keep_log") ~= false end

-- A session's first lines: the mod's version, the mods enabled and the settings.
local function session_header()
	local mods = "?"
	if ModGetActiveModIDs then
		local ok, ids = pcall(ModGetActiveModIDs)
		if ok and type(ids) == "table" then mods = table.concat(ids, ", ") end
	end
	local set = {}
	for _, id in ipairs({ "merge_categories", "group_uses", "show_unowned", "show_locked", "uses_order", "on_store" }) do
		set[#set + 1] = id .. "=" .. tostring(SB.setting(id))
	end
	return "---- game started: Spellbook " .. SB.VERSION .. " (frame numbers start again) ----",
		"mods enabled: " .. mods, "settings: " .. table.concat(set, ", ")
end

function SB.log(msg)
	if not SB.logging() then return end
	local line = SB.frame .. ": " .. msg
	print("[spellbook] " .. line)
	local lines = SB.log_lines
	if not lines then
		-- carry on from what an earlier session saved
		lines = {}
		SB.log_lines = lines
		-- (a saved line can come back ending in a carriage return, seen in a save)
		for l in string.gmatch(GlobalsGetValue(LOG_KEY, ""), "[^\r\n]+") do lines[#lines + 1] = l end
		for _, l in ipairs({ session_header() }) do lines[#lines + 1] = l end
	end
	lines[#lines + 1] = line
	while #lines > LOG_LINES do table.remove(lines, 1) end
	SB.log_dirty = true
end

-- Puts the log's new lines in the saved value: once a frame, at its end (SB.run_frame).
function SB.flush_log()
	if not SB.log_dirty then return end
	SB.log_dirty = false
	SB.set_run_value(LOG_KEY, table.concat(SB.log_lines, "\n"))
end

-- Hands the log's newest lines to the mod settings menu (the hidden setting "log_view"), under a
-- first line with the version. Called when the game is paused (SB.paused_changed): the menu is opened from
-- the pause screen.
local VIEW_LINES = 30
function SB.publish_log()
	local lines = SB.log_lines or {}
	local out = { "Spellbook " .. SB.VERSION .. ": the log's last lines, newest at the bottom (frame " .. SB.frame .. " now)" }
	if not SB.logging() then out[#out + 1] = "'Keep a log' is off: nothing new is added" end
	for i = math.max(1, #lines - VIEW_LINES + 1), #lines do out[#out + 1] = lines[i] end
	SB.set_setting("log_view", table.concat(out, "\n"))
end

-- A message at the bottom left of the screen, like the game's own.
-- A message at the bottom left of the screen. One is printed for each thing the player does
-- with the spellbook (chosen in play): a spell stored, a page selected, a favourite made or
-- unmade, a box ticked, the panel collapsed or its options hidden. None for what follows by
-- itself (a page that goes away, a page only looked at). Short, with no full stop.
function SB.message(text) GamePrint(SB.fill(SB.text.message.all, { message = text })) end

-- Mouse buttons --------------------------------------------------------------------------

SB.MOUSE_LEFT, SB.MOUSE_RIGHT, SB.MOUSE_WHEEL_UP, SB.MOUSE_WHEEL_DOWN = 1, 2, 4, 5
-- Keys are SDL scancodes, as the game's Input functions take them. Left Shift is the game's key for
-- its Shift-click (Right Shift doesn't do it): the log says whether it was held at a press.
SB.KEY_LSHIFT, SB.KEY_RSHIFT = 225, 229

-- Whether a mouse button is held right now. While one is, the spell row is never changed: the
-- game may be in the middle of a drag.
function SB.button_held()
	return InputIsMouseButtonDown(SB.MOUSE_LEFT) or InputIsMouseButtonDown(SB.MOUSE_RIGHT)
end

-- The buttons this frame, and which went down or up since the frame before, as
-- SB.buttons = { left, right, pressed, right_pressed, wheel }. Read once a frame, before
-- anything else (SB.run_frame), so every part of the mod sees the same press. A button already held
-- when the inventory is opened is not a press.
function SB.read_buttons()
	local last = SB.buttons or {}
	local left, right = InputIsMouseButtonDown(SB.MOUSE_LEFT), InputIsMouseButtonDown(SB.MOUSE_RIGHT)
	SB.buttons = {
		left = left, right = right,
		pressed = left and not last.left,
		right_pressed = right and not last.right,
		-- (the mouse wheel this frame: 1 a notch down, -1 a notch up)
		wheel = (InputIsMouseButtonJustDown(SB.MOUSE_WHEEL_DOWN) and 1 or 0) - (InputIsMouseButtonJustDown(SB.MOUSE_WHEEL_UP) and 1 or 0),
	}
end
