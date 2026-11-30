-- Spellbook: entry point. Loads the mod's files (each one's first lines say what it holds) and runs
-- the spellbook every frame, also while the game is paused by the inventory.

for _, file in ipairs({
	"version", "core",                       -- the version; settings, the log, messages, mouse buttons
	"spells", "groups", "pages",             -- the spell list, what the spellbook holds, the pages
	"cards", "row", "wands",                 -- entities: cards, the spell row's sync, wands
	"view", "keys", "game",                  -- the page selected and shown; keyboard shortcuts; each frame's order
	"ui/widgets", "ui/spell_row", "ui/search", "ui/panel", "ui/flights", "ui/draw",   -- the drawing
}) do
	dofile_once("mods/spellbook/files/" .. file .. ".lua")
end

ModLuaFileAppend("data/scripts/items/spell_refresh.lua", "mods/spellbook/files/spell_refresh_append.lua")

-- Development tools: only while the "Spellbook dev tools" mod is enabled (dev/spellbook_dev, set
-- up by hand: players don't have it), and only if the file is there (the dev folder isn't part of
-- the Workshop upload).
local DEV_TOOLS = "mods/spellbook/dev/dev_tools.lua"
if ModIsEnabled and ModIsEnabled("spellbook_dev") and ModDoesFileExist and ModDoesFileExist(DEV_TOOLS) then
	dofile_once(DEV_TOOLS)
end

local gui = nil
local ready = false
local inventory_was_open = false
local inventory_pause = false

local function run_frame()
	local player = SB.get_player()
	if player == nil then return end
	if not ready then
		SB.prepare(player)
		ready = true
	elseif player ~= SB.player then
		-- a new player entity (polymorph and back)
		SB.player_changed(player)
		inventory_was_open = false
	end

	local open = GameIsInventoryOpen()
	SB.tick(player, open, inventory_was_open)
	SB.run_shortcuts(player, open)
	if open then
		SB.draw_ui(gui, player)
	elseif inventory_was_open then
		SB.inventory_closed(player)
	end
	inventory_was_open = open
end

local function frame()
	if gui == nil then gui = GuiCreate() end
	SB.gui = gui   -- (for asking the game an image's size outside the drawing: wands.lua)
	GuiStartFrame(gui)
	SB.read_buttons()
	run_frame()
	SB.flush_log()
end

function OnWorldPostUpdate()
	frame()
end

-- If the game is set to pause while the inventory is open, world updates stop, so the spellbook
-- runs from the pause callback instead.
function OnPausedChanged(is_paused, is_inventory_pause)
	inventory_pause = is_paused and is_inventory_pause
	-- the pause screen (where the mod settings are opened): they show the log's newest lines
	if is_paused and not is_inventory_pause then SB.publish_log() end
end

function OnPausePreUpdate()
	if inventory_pause then
		frame()
	elseif gui ~= nil then
		GuiStartFrame(gui)
	end
end
