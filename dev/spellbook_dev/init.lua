-- Spellbook dev tools: a second mod, for development only (the dev folder isn't uploaded to the
-- Workshop). It needs unsafe mods (request_no_api_restrictions in its mod.xml), which gives it
-- files. Its files are in the folder spellbook_dev_io, in the game's folder beside mods:
--   * log.txt: Spellbook's log (the saved value spellbank2_debug_log), written whenever it
--     changes, so it can be read while the game runs, in the normal game too;
--   * command.lua: Lua to run in the game. It is run once each time the file's text changes
--     (dev/in_game.ps1 writes it, with a new first line each time), and what it returns, or its
--     error, goes to result.txt. The helpers below are there for it to call. A command can
--     also set the global on_frame to a function, which is then run every frame.
-- And, while TEST_CONTROLS below is true, buttons in the game for testing the uses of spells
-- (test_controls.lua, which says what they do); an error in them goes to
-- test_controls_error.txt.
-- It runs in its own Lua, like every mod: it sees the game, not Spellbook's own values (SB).
-- Set up with dev/setup_dev_tools.ps1, which links this folder into the game's mods folder; then
-- allow unsafe mods and enable "Spellbook dev tools" in the Mods menu.

-- Not under mods/: the game watches that folder and everything in it while it runs, and after
-- any file there is made or written, New Game says "The game will restart due to mod changes."
-- and restarts the game (read in noita.exe: ModsDirectoryWatcher). With the log written there,
-- every new game did.
local DIR = "spellbook_dev_io/"
local POLL = 5   -- frames between looks at the files

local function write(name, text)
	local f = io.open(DIR .. name, "w")
	if not f then return false end
	f:write(text)
	f:close()
	return true
end

local function read(name)
	local f = io.open(DIR .. name, "r")
	if not f then return nil end
	local text = f:read("*a")
	f:close()
	return text
end

-- The game's images ------------------------------------------------------------------------------

-- The game's own images are packed away and can be read only while the mods are being loaded.
-- So: images.txt lists images, one name on a line, and at each start of the game their pixels
-- are written to pixels.txt: a line with the name and size, then a line for each row of
-- pixels, each pixel as rrggbbaa.
local function write_pixels()
	local wanted = read("images.txt")
	if not wanted or not ModImageMakeEditable then return end
	local out = {}
	for name in string.gmatch(wanted, "[^\r\n]+") do
		if not ModDoesFileExist(name) then
			out[#out + 1] = name .. " (no such file)"
		else
			local id, w, h = ModImageMakeEditable(name, 0, 0)
			out[#out + 1] = name .. " " .. w .. "x" .. h
			for y = 0, h - 1 do
				local row = {}
				for x = 0, w - 1 do
					local v = ModImageGetPixel(id, x, y)   -- alpha, blue, green, red: a byte each
					row[#row + 1] = string.format("%02x%02x%02x%02x", bit.band(v, 255),
						bit.band(bit.rshift(v, 8), 255), bit.band(bit.rshift(v, 16), 255), bit.band(bit.rshift(v, 24), 255))
				end
				out[#out + 1] = table.concat(row, " ")
			end
		end
	end
	write("pixels.txt", table.concat(out, "\n") .. "\n")
end
local ok, err = pcall(write_pixels)
if not ok then write("pixels.txt", "error: " .. tostring(err) .. "\n") end

-- Helpers for commands ---------------------------------------------------------------------------

function player() return (EntityGetWithTag("player_unit") or {})[1] end

local function child_named(e, name)
	for _, c in ipairs(EntityGetAllChildren(e) or {}) do
		if EntityGetName(c) == name then return c end
	end
end

-- The wands in the quickbar, in its order.
function wands()
	local list = {}
	local quick = child_named(player(), "inventory_quick")
	for _, item in ipairs(quick and EntityGetAllChildren(quick) or {}) do
		if EntityHasTag(item, "wand") then
			local ic = EntityGetFirstComponentIncludingDisabled(item, "ItemComponent")
			list[#list + 1] = { e = item, q = ic and ComponentGetValue2(ic, "inventory_slot") or 0 }
		end
	end
	table.sort(list, function(a, b) return a.q < b.q end)
	for i, w in ipairs(list) do list[i] = w.e end
	return list
end

-- Tells the game to show changes to the inventory and reload the wands.
function refresh()
	local inv2 = EntityGetFirstComponentIncludingDisabled(player(), "Inventory2Component")
	if inv2 then
		ComponentSetValue2(inv2, "mForceRefresh", true)
		ComponentSetValue2(inv2, "mActualActiveItem", 0)
	end
end

local function capacity_add(wand, n)
	local ability = EntityGetFirstComponentIncludingDisabled(wand, "AbilityComponent")
	if not ability then return end
	local cap = ComponentObjectGetValue2(ability, "gun_config", "deck_capacity") or 0
	ComponentObjectSetValue2(ability, "gun_config", "deck_capacity", math.max(0, cap + n))
end

local function new_card(wand, action_id)
	local x, y = EntityGetTransform(wand)
	local card = CreateItemActionEntity(action_id, x, y)
	EntityAddChild(wand, card)
	EntitySetComponentsWithTagEnabled(card, "enabled_in_world", false)
	return card, EntityGetFirstComponentIncludingDisabled(card, "ItemComponent")
end

-- Gives wand number n (1 to 4) an always-cast spell, as the Always Cast perk does (one more slot
-- of capacity, then the spell, permanently attached).
function always_cast(n, action_id)
	local w = wands()[n]
	if not w then return "no wand " .. tostring(n) end
	capacity_add(w, 1)
	local _, ic = new_card(w, action_id)
	if ic then ComponentSetValue2(ic, "permanently_attached", true) end
	refresh()
	return "wand " .. n .. " always casts " .. action_id
end

-- Puts a spell in a slot (from 1) of wand number n.
function add_to_wand(n, action_id, slot)
	local w = wands()[n]
	if not w then return "no wand " .. tostring(n) end
	local _, ic = new_card(w, action_id)
	if ic then ComponentSetValue2(ic, "inventory_slot", (slot or 1) - 1, 0) end
	refresh()
	return action_id .. " put in slot " .. (slot or 1) .. " of wand " .. n
end

-- Gives the player spells as if picked up (Spellbook stores them): give("LIGHT_BULLET", 3).
function give(action_id, count)
	local p = player()
	local x, y = EntityGetTransform(p)
	for _ = 1, count or 1 do
		GamePickUpInventoryItem(p, CreateItemActionEntity(action_id, x, y), false)
	end
	return (count or 1) .. " x " .. action_id .. " given"
end

-- The wands and what is in them, as text.
function describe_wands()
	local out = {}
	for n, w in ipairs(wands()) do
		local ab = EntityGetFirstComponentIncludingDisabled(w, "AbilityComponent")
		local cap = ab and ComponentObjectGetValue2(ab, "gun_config", "deck_capacity") or "?"
		out[#out + 1] = "wand " .. n .. " (entity " .. w .. ", capacity " .. tostring(cap) .. "):"
		for _, c in ipairs(EntityGetAllChildren(w) or {}) do
			local iac = EntityGetFirstComponentIncludingDisabled(c, "ItemActionComponent")
			local ic = EntityGetFirstComponentIncludingDisabled(c, "ItemComponent")
			if iac and ic then
				local x = ComponentGetValue2(ic, "inventory_slot")
				out[#out + 1] = "  slot " .. tostring(x + 1) .. ": " .. ComponentGetValue2(iac, "action_id")
					.. (ComponentGetValue2(ic, "permanently_attached") and " (always cast)" or "")
					.. ", uses " .. tostring(ComponentGetValue2(ic, "uses_remaining"))
			end
		end
	end
	return table.concat(out, "\n")
end

-- What Spellbook has saved: its groups ("ID#uses=count;...") and the selected page.
function spellbook()
	return "groups: " .. GlobalsGetValue("spellbank2_stacks", "") .. "\nselected: " .. GlobalsGetValue("spellbank2_selected", "")
end

-- Each frame ------------------------------------------------------------------------------------

local last_log, last_command = nil, read("command.lua")   -- (a command left from last time isn't run again)
local frames = 0

local function tick()
	frames = frames + 1
	-- on_frame: a function a command can set (a global), run every frame until it fails or is
	-- set to nil; for watching or drawing something over time
	if on_frame then
		local ok, err = pcall(on_frame, frames)
		if not ok then
			on_frame = nil
			write("result.txt", "on_frame\nerror\n" .. tostring(err) .. "\n")
		end
	end
	if frames % POLL ~= 0 then return end
	local log = GlobalsGetValue("spellbank2_debug_log", "")
	if log ~= last_log then
		last_log = log
		write("log.txt", log)
	end
	local command = read("command.lua")
	if command and command ~= "" and command ~= last_command then
		last_command = command
		local id = string.match(command, "^%-%- (%S+)") or "?"
		local fn, err = loadstring(command, "command")
		local result
		if fn then
			local ok, res = pcall(fn)
			result = (ok and "ok\n" or "error\n") .. tostring(res)
		else
			result = "syntax error\n" .. tostring(err)
		end
		write("result.txt", id .. "\n" .. result .. "\n")
	end
end

-- The test controls (test_controls.lua): its frame, each frame. They are off: their buttons
-- are at the bottom left of the screen, over the game's messages. Set TEST_CONTROLS to true and
-- restart the game to have them.
local TEST_CONTROLS = false
if TEST_CONTROLS then dofile_once("mods/spellbook_dev/test_controls.lua") end
local controls_error = nil
local function controls()
	if not TEST_CONTROLS then return end
	local ok, err = pcall(test_controls_frame)
	if not ok and tostring(err) ~= controls_error then
		controls_error = tostring(err)
		write("test_controls_error.txt", controls_error .. "\n")
	end
end

function OnWorldPostUpdate() tick(); controls() end
function OnPausePreUpdate() tick(); controls() end
function OnPlayerSpawned() write("result.txt", "started\nok\nSpellbook dev tools are running\n") end
