-- Spellbook: entry point. Loads the mod's files (each one's first lines say what it holds) and
-- hands the game's callbacks to them: files/game.lua has what runs each frame.

-- The spellbook's one table. The panel kit's files (files/kit/: what another mod with such a
-- panel would use as it is) add to the table they are given here, and know the mod by this.
SB = SB or {}
SB.kit = {
	mod = "spellbook", name = "Spellbook", run = "spellbank2_",
	log_settings = { "merge_categories", "group_uses", "show_unowned", "show_locked", "uses_order", "on_store" },
}
-- (the kit's interface sounds: the game's click on the search box and the title bar's two
-- buttons, asked for in play)
SB.ui_sounds = true
KIT_HOST = SB

for _, file in ipairs({
	"version", "text",                       -- the version; every text players read
	"kit/base", "kit/player",                -- the kit: settings, the run's values, the log, messages, mouse buttons; the player
	"core",                                  -- the spellbook's settings, the favourites, the unmanaged spells
	"spells", "groups", "pages",             -- the spell list, what the spellbook holds, the pages
	"cards", "row", "wands",                 -- entities: cards, the spell row's sync, wands
	"view", "keys", "game",                  -- the page selected and shown; keyboard shortcuts; each frame's order
	"kit/widgets", "kit/mouse", "kit/search", "kit/list_view", "kit/panel",   -- the kit: drawing helpers, the mouse, the panel with its search box and its list's view
	"ui/widgets", "ui/spell_row", "ui/page_list", "ui/panel", "ui/flights", "ui/draw",   -- the spellbook's drawing: the spell row, the page list, what the panel holds
}) do
	dofile_once("mods/spellbook/files/" .. file .. ".lua")
end

ModLuaFileAppend("data/scripts/items/spell_refresh.lua", "mods/spellbook/files/appends/spell_refresh.lua")

function OnWorldPostUpdate() SB.run_frame() end
function OnPausedChanged(is_paused, is_inventory_pause) SB.paused_changed(is_paused, is_inventory_pause) end
function OnPausePreUpdate() SB.paused_frame() end
