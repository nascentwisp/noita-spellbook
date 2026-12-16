-- Spellbook: what every part of the mod shares that is the spellbook's own: its text, its
-- settings, the favourite spells and the unmanaged ones. The mod settings themselves, the run's
-- values, the log, messages and the mouse buttons are the panel kit's (files/kit/base.lua),
-- which adds them to SB.

SB.VERSION = SPELLBOOK_VERSION or "?"   -- files/version.lua

-- Text -------------------------------------------------------------------------------------
-- Every piece of text a player reads is in files/text.lua (SPELLBOOK_TEXT), which says where
-- each is shown: the code asks for a piece by its name there, SB.text.box.group_uses, and
-- writes none itself. SB.prepare_text (the kit's) does two things to the pieces, once: a piece
-- with several lines, written there as a list of them, is made one text; and a name in braces
-- from the file's list of names (T.name: "{merge_chapters}") is replaced by that name. Other
-- {words} are left for SB.fill.
SB.text = SPELLBOOK_TEXT
SB.prepare_text(SB.text)

-- Mod settings ---------------------------------------------------------------------------
-- (SB.setting and SB.set_setting are the kit's; the ids are those in settings.lua)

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
