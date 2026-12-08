-- Spellbook dev tools: test controls for the uses of spells. Unlike the rest of the dev tools
-- (init.lua here, which runs in its own Lua), this file runs inside Spellbook: Spellbook's
-- init.lua loads it while the mod "Spellbook dev tools" is enabled, so it can reach SB.
--
-- With the inventory open it draws a few buttons at the bottom left of the screen:
--   * Take / Remove the Unlimited spells perk. What the perk's own script does
--     (data/scripts/perks/perk_list.lua, UNLIMITED_SPELLS): the world state's
--     perk_infinite_spells, then GameRegenItemActionsInPlayer, which sets the uses of every card
--     the player carries; and the run's flag and the perk's icon, as the game's perk_pickup
--     adds them. (Not perk_pickup itself: it also records the perk as picked in the progress,
--     which outlasts the run.)
--   * Spawn a spell refresher: the game's own, where the player stands, picked up as any other
--     (so Spellbook hears of it from its line in the refresher's script).
--   * Give 6 <spell>: copies of a limited-uses spell with various numbers of uses left, as
--     pickups, one at a time as each is stored. One of the spells is never made unlimited by
--     the perk.
--   * Undo: the perk, and the uses of every copy in the spellbook and in the wands, as they were
--     before the last Take, Remove or Spawn. It changes uses only, never how many copies there
--     are: a spell with as many copies as then gets exactly the uses it had; with more, the
--     further ones keep theirs. (A refresher spawned and not yet picked up stays where it is.)
-- Nothing is done while a mouse button is held, or while the row hasn't settled.
-- tests/dev_test_controls.lua runs this against the stand-in for the game.

local PERK_FLAG = "PERK_PICKED_UNLIMITED_SPELLS"                       -- the game's get_perk_picked_flag_name
local PERK_ICON = "data/ui_gfx/perk_icons/unlimited_spells.png"
local REFRESHER = "data/entities/items/pickup/spell_refresh.xml"
local TEST_SPELLS = { "BOMB", "GRENADE", "BLACK_HOLE" }                -- Bomb (3 uses), Firebolt (25), Black hole (3, never unlimited)
local X, LINE, EDGE = 6, 13, 4   -- the lines' left end; from one line to the next (text buttons closer take each other's clicks); around them

SB.dev = { error = nil }   -- the last error in here, for the test

local gui = nil
local drawn = false   -- the buttons have been drawn once
local queue = {}   -- what the buttons asked for, done in order once it can be: functions (player, open), "again" to be called again
local undo = {}    -- { label, perk, book = { spell -> the uses of each copy }, wands = { card -> uses } }, the last one last

-- The perk -------------------------------------------------------------------------------------

local function set_perk(player, on)
	local world = GameGetWorldStateEntity()
	local ws = world and world ~= 0 and EntityGetFirstComponentIncludingDisabled(world, "WorldStateComponent")
	if not ws then return end
	ComponentSetValue2(ws, "perk_infinite_spells", on)
	GameRegenItemActionsInPlayer(player)
	local inv2 = SB.inventory2(player)
	if inv2 then ComponentSetValue2(inv2, "mActualActiveItem", 0) end
	if on then
		GameAddFlagRun(PERK_FLAG)
		GlobalsSetValue(PERK_FLAG .. "_PICKUP_COUNT", "1")
		local icon = EntityCreateNew("")
		EntityAddComponent2(icon, "UIIconComponent", { name = "$perk_unlimited_spells", description = "$perkdesc_unlimited_spells", icon_sprite_file = PERK_ICON })
		EntityAddTag(icon, "perk_entity")
		EntityAddChild(player, icon)
	else
		GameRemoveFlagRun(PERK_FLAG)
		GlobalsSetValue(PERK_FLAG .. "_PICKUP_COUNT", "0")
		for _, child in ipairs(EntityGetAllChildren(player) or {}) do
			local ui = EntityGetFirstComponentIncludingDisabled(child, "UIIconComponent")
			if ui and ComponentGetValue2(ui, "icon_sprite_file") == PERK_ICON then EntityKill(child) end
		end
	end
	SB.log("dev tools: the Unlimited spells perk " .. (on and "taken" or "removed"))
end

-- What Undo keeps --------------------------------------------------------------------------------

-- A spell's groups, the same order every time.
local function groups_of(id)
	local list = {}
	for _, g in pairs(SB.groups) do
		if g.id == id then list[#list + 1] = g end
	end
	table.sort(list, function(a, b) return a.kind < b.kind end)
	return list
end

-- The spellbook's copies: spell -> the uses of each copy.
local function book()
	local ids, by = {}, {}
	for _, g in pairs(SB.groups) do
		if not by[g.id] then
			by[g.id] = {}
			ids[#ids + 1] = g.id
		end
	end
	for _, id in ipairs(ids) do
		for _, g in ipairs(groups_of(id)) do
			for _ = 1, g.count do by[id][#by[id] + 1] = g.uses end
		end
	end
	return by
end

-- The spell cards in the player's wands (always-casts too): card -> uses.
local function wand_cards(player)
	local cards = {}
	for _, wand in ipairs(SB.all_wands(player)) do
		for _, card in ipairs(EntityGetAllChildren(wand) or {}) do
			local id, uses = SB.card_spell(card)
			if id then cards[card] = uses end
		end
	end
	return cards
end

local function remember(label, player)
	undo[#undo + 1] = { label = label, perk = SB.unlimited_spells(), book = book(), wands = wand_cards(player) }
end

local function restore(s, player, open)
	if s.perk ~= SB.unlimited_spells() then set_perk(player, s.perk) end
	local now = wand_cards(player)
	for card, uses in pairs(s.wands) do
		if now[card] and now[card] ~= uses then SB.set_card_uses(card, uses) end
	end
	SB.wands_changed = true
	local function put_back()
		local have = book()
		local ids = {}
		for id in pairs(have) do
			if s.book[id] then ids[#ids + 1] = id end
		end
		table.sort(ids)
		for _, id in ipairs(ids) do
			for _, g in ipairs(groups_of(id)) do SB.change_count(g, -g.count) end
			for i, uses in ipairs(have[id]) do SB.add(id, s.book[id][i] or uses, 1) end
		end
	end
	if open then
		-- (the game has just changed the row's cards too, if the perk was put back: they get their
		-- group's uses again, so they aren't taken for new cards, and the row is emptied)
		local snap = SB.row_snapshot(player)
		if snap then SB.reset_row_uses(snap) end
		SB.relayout(player, put_back)
	else
		put_back()
		SB.selected = SB.resolve(SB.selected)
		SB.save()
	end
	SB.log("dev tools: undone (" .. s.label .. ")")
end

-- What the buttons do ----------------------------------------------------------------------------

local function toggle_perk(player)
	local on = not SB.unlimited_spells()
	remember(on and "perk taken" or "perk removed", player)
	set_perk(player, on)
end

local function spawn_refresher(player)
	remember("spell refresher", player)
	local x, y = EntityGetTransform(player)
	EntityLoad(REFRESHER, x, y)
	SB.log("dev tools: a spell refresher spawned")
end

local function undo_last(player, open)
	local s = table.remove(undo)
	if s then restore(s, player, open) end
end

-- The numbers of uses the copies given have, for a spell with max at most.
local function uses_given(max)
	return { max, max, math.ceil(max / 2), math.max(1, math.floor(max / 5)), 1, 0 }
end

-- Gives the copies one at a time, each once the row holds nothing but the spellbook's own cards
-- (the one before has been stored) and has an empty slot.
local function give(id, list)
	local next_one = 1
	return function(player)
		local snap = SB.row_snapshot(player)
		if not snap then return end
		local free = #snap.cards + #snap.items < snap.cap
		for _, c in ipairs(snap.cards) do
			if not SB.reps[c.entity] then free = false end
		end
		if free then
			local x, y = EntityGetTransform(player)
			local card = CreateItemActionEntity(id, x, y)
			if not card or card == 0 then return end
			SB.set_card_uses(card, list[next_one])
			GamePickUpInventoryItem(player, card, false)
			next_one = next_one + 1
		end
		if next_one <= #list then return "again" end
	end
end

-- The buttons --------------------------------------------------------------------------------

local function draw()
	local lines = {}   -- { text, id, what a click asks for }
	lines[#lines + 1] = { "Dev tools: uses of spells" }
	lines[#lines + 1] = { (SB.unlimited_spells() and "Remove" or "Take") .. " the Unlimited spells perk", 2, toggle_perk }
	lines[#lines + 1] = { "Spawn a spell refresher", 3, spawn_refresher }
	for i, id in ipairs(TEST_SPELLS) do
		local info = SB.limited_info(id)
		if info then
			local list = uses_given(info.max_uses)
			lines[#lines + 1] = { "Give " .. #list .. " " .. info.name .. ": " .. table.concat(list, ", ") .. " uses", 10 + i, give(id, list) }
		end
	end
	local last = undo[#undo]
	lines[#lines + 1] = last and { "Undo: " .. last.label, 4, undo_last } or { "Nothing to undo" }

	local _, screen_h = GuiGetScreenDimensions(gui)
	local y = screen_h - EDGE - #lines * LINE
	local w = 0
	for _, l in ipairs(lines) do w = math.max(w, (GuiGetTextDimensions(gui, l[1]))) end
	GuiZSetForNextWidget(gui, 1)
	GuiImageNinePiece(gui, 1, X - EDGE, y - EDGE, w + EDGE * 2, #lines * LINE + EDGE, 0.9, "data/ui_gfx/decorations/9piece0_gray.png", "data/ui_gfx/decorations/9piece0_gray.png")
	for i, l in ipairs(lines) do
		local ly = y + (i - 1) * LINE
		if l[2] then
			if GuiButton(gui, l[2], X, ly, l[1]) then queue[#queue + 1] = l[3] end
		else
			GuiColorSetForNextWidget(gui, 0.6, 0.6, 0.6, 1)
			GuiText(gui, X, ly, l[1])
		end
	end
end

-- Each frame, after Spellbook's own --------------------------------------------------------------

local function frame()
	if gui == nil then gui = GuiCreate() end
	GuiStartFrame(gui)
	local player = SB.get_player()
	if not player or player ~= SB.player then return end
	local open = GameIsInventoryOpen()
	if #queue > 0 and not SB.button_held() and (not open or SB.row_quiet()) then
		if queue[1](player, open) ~= "again" then table.remove(queue, 1) end
	end
	-- (also once on the first frame, whether the inventory is open or not: an error in the
	-- drawing is then in the log from the start, not only once the inventory is opened)
	if open or not drawn then
		drawn = true
		draw()
	end
end

local run_frame = SB.run_frame
function SB.run_frame()
	run_frame()
	local ok, err = pcall(frame)
	if not ok then
		queue = {}
		SB.dev.error = tostring(err)
		SB.log("dev tools: error: " .. tostring(err))
	end
end
