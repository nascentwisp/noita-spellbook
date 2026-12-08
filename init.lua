-- Spellbook: entry point. Loads the mod's files (each one's first lines say what it holds) and
-- hands the game's callbacks to them: files/game.lua has what runs each frame.

for _, file in ipairs({
	"version", "core",                       -- the version; settings, the log, messages, mouse buttons
	"spells", "groups", "pages",             -- the spell list, what the spellbook holds, the pages
	"cards", "row", "wands",                 -- entities: cards, the spell row's sync, wands
	"view", "keys", "game",                  -- the page selected and shown; keyboard shortcuts; each frame's order
	"ui/widgets", "ui/spell_row", "ui/search", "ui/list_view", "ui/page_list", "ui/panel", "ui/flights", "ui/draw",   -- the drawing
}) do
	dofile_once("mods/spellbook/files/" .. file .. ".lua")
end

ModLuaFileAppend("data/scripts/items/spell_refresh.lua", "mods/spellbook/files/appends/spell_refresh.lua")

-- For development only: while the mod "Spellbook dev tools" is enabled (dev/spellbook_dev, which
-- isn't part of the released mod), its test controls are loaded here, where they can reach SB.
if ModIsEnabled and ModIsEnabled("spellbook_dev") then dofile_once("mods/spellbook_dev/in_spellbook.lua") end

function OnWorldPostUpdate() SB.run_frame() end
function OnPausedChanged(is_paused, is_inventory_pause) SB.paused_changed(is_paused, is_inventory_pause) end
function OnPausePreUpdate() SB.paused_frame() end
