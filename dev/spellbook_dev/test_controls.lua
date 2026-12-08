-- Spellbook dev tools: test controls for the uses of spells. Loaded by this mod's init.lua, which
-- calls test_controls_frame() each frame; like the rest of the dev tools it runs in its own Lua
-- and sees the game, not Spellbook's own values.
--
-- With the inventory open it draws a few buttons at the bottom left of the screen:
--   * Take the Unlimited spells perk: the perk's own function (func of UNLIMITED_SPELLS in
--     data/scripts/perks/perk_list.lua), with the run's flag and the perk's icon, as the game's
--     perk_pickup adds them. (Not perk_pickup itself: it also records the perk as picked in the
--     progress, which outlasts the run.)
--   * Remove the Unlimited spells perk: what the game's perk remover does (IMPL_remove_all_perks
--     in data/scripts/perks/perk.lua, which remove_all_perks calls), for this one perk: the
--     run's flag and the pickup count cleared, the perk's own func_remove, the perk's icon
--     killed. Other perks are left alone.
--   * Spawn a spell refresher: the game's own, where the player stands, picked up as any other
--     (so Spellbook hears of it from its line in the refresher's script).
--   * Give 6 <spell>: copies of a limited-uses spell with various numbers of uses left, as
--     pickups, one at a time as each is stored. One of the spells is never made unlimited by
--     the perk.
-- Nothing is done while a mouse button is held.
-- tests/dev_test_controls.lua runs this against the stand-in for the game.

local PERK = "UNLIMITED_SPELLS"
local REFRESHER = "data/entities/items/pickup/spell_refresh.xml"
local TEST_SPELLS = { "BOMB", "GRENADE", "BLACK_HOLE" }   -- Bomb (3 uses), Firebolt (25), Black hole (3, never unlimited)
local MARKER = "spellbank_rep"   -- on the cards Spellbook itself put in the row (its files/cards.lua)
local X, LINE, EDGE = 6, 13, 4   -- the lines' left end; from one line to the next (text buttons closer take each other's clicks); around them

local gui = nil
local drawn = false   -- the buttons have been drawn once
local queue = {}      -- what the buttons asked for, done in order once no mouse button is held: functions (player), "again" to be called again

-- The perk -------------------------------------------------------------------------------------

-- The game's own entry for the perk.
local function perk_data()
	dofile_once("data/scripts/perks/perk_list.lua")
	for _, p in ipairs(perk_list or {}) do
		if p.id == PERK then return p end
	end
end

local function perk_flag()
	return get_perk_picked_flag_name and get_perk_picked_flag_name(PERK) or ("PERK_PICKED_" .. PERK)
end

local function perk_on()
	local world = GameGetWorldStateEntity()
	local ws = world and world ~= 0 and EntityGetFirstComponentIncludingDisabled(world, "WorldStateComponent")
	return ws ~= nil and ws ~= false and ComponentGetValue2(ws, "perk_infinite_spells") == true
end

local function take_perk(player)
	local perk = perk_data()
	if not perk or perk_on() then return end
	local flag = perk_flag()
	GlobalsSetValue(flag .. "_PICKUP_COUNT", "1")
	GameAddFlagRun(flag)
	perk.func(nil, player, PERK, 1)
	local icon = EntityCreateNew("")
	EntityAddComponent2(icon, "UIIconComponent", { name = perk.ui_name, description = perk.ui_description, icon_sprite_file = perk.ui_icon })
	EntityAddTag(icon, "perk_entity")
	EntityAddChild(player, icon)
end

local function remove_perk(player)
	local perk = perk_data()
	if not perk then return end
	local flag = perk_flag()
	GameRemoveFlagRun(flag)
	GlobalsSetValue(flag .. "_PICKUP_COUNT", "0")
	perk.func_remove(player)
	for _, child in ipairs(EntityGetAllChildren(player) or {}) do
		local ui = EntityGetFirstComponentIncludingDisabled(child, "UIIconComponent")
		if ui and EntityHasTag(child, "perk_entity") and ComponentGetValue2(ui, "icon_sprite_file") == perk.ui_icon then EntityKill(child) end
	end
end

-- The refresher ----------------------------------------------------------------------------------

local function spawn_refresher(player)
	local x, y = EntityGetTransform(player)
	EntityLoad(REFRESHER, x, y)
end

-- Copies of a spell ----------------------------------------------------------------------------

-- The game's entry for a spell, if it has limited uses.
local function limited_spell(id)
	dofile_once("data/scripts/gun/gun_enums.lua")
	dofile_once("data/scripts/gun/gun_actions.lua")
	for _, a in ipairs(actions or {}) do
		if a.id == id then return (a.max_uses and a.max_uses > 0) and a or nil end
	end
end

-- The numbers of uses the copies given have, for a spell with max at most.
local function uses_given(max)
	return { max, max, math.ceil(max / 2), math.max(1, math.floor(max / 5)), 1, 0 }
end

local function is_spellbooks(card)
	for _, c in ipairs(EntityGetComponentIncludingDisabled(card, "VariableStorageComponent") or {}) do
		if ComponentGetValue2(c, "name") == MARKER then return true end
	end
	return false
end

-- Whether the spell row can take a card now: it has an empty slot, and holds no spell card but
-- Spellbook's own (the one given before has been stored).
local function row_free(player)
	local row = nil
	for _, child in ipairs(EntityGetAllChildren(player) or {}) do
		if EntityGetName(child) == "inventory_full" then row = child end
	end
	local inv2 = EntityGetFirstComponentIncludingDisabled(player, "Inventory2Component")
	if not row or not inv2 then return false end
	local held = EntityGetAllChildren(row) or {}
	for _, item in ipairs(held) do
		if EntityGetFirstComponentIncludingDisabled(item, "ItemActionComponent") and not is_spellbooks(item) then return false end
	end
	return #held < ComponentGetValue2(inv2, "full_inventory_slots_x") * ComponentGetValue2(inv2, "full_inventory_slots_y")
end

-- Gives the copies one at a time, as pickups.
local function give(id, list)
	local next_one = 1
	return function(player)
		if row_free(player) then
			local x, y = EntityGetTransform(player)
			local card = CreateItemActionEntity(id, x, y)
			if not card or card == 0 then return end
			local ic = EntityGetFirstComponentIncludingDisabled(card, "ItemComponent")
			if ic then ComponentSetValue2(ic, "uses_remaining", list[next_one]) end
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
	if perk_on() then
		lines[#lines + 1] = { "Remove the Unlimited spells perk", 2, remove_perk }
	else
		lines[#lines + 1] = { "Take the Unlimited spells perk", 2, take_perk }
	end
	lines[#lines + 1] = { "Spawn a spell refresher", 3, spawn_refresher }
	for i, id in ipairs(TEST_SPELLS) do
		local spell = limited_spell(id)
		if spell then
			local list = uses_given(spell.max_uses)
			lines[#lines + 1] = { "Give " .. #list .. " " .. GameTextGetTranslatedOrNot(spell.name) .. ": " .. table.concat(list, ", ") .. " uses", 10 + i, give(id, list) }
		end
	end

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

-- Each frame -------------------------------------------------------------------------------------

function test_controls_frame()
	if gui == nil then gui = GuiCreate() end
	GuiStartFrame(gui)
	local player = (EntityGetWithTag("player_unit") or {})[1]
	if not player then return end
	local open = GameIsInventoryOpen()
	if #queue > 0 and not (InputIsMouseButtonDown(1) or InputIsMouseButtonDown(2)) then
		if queue[1](player) ~= "again" then table.remove(queue, 1) end
	end
	-- (also once on the first frame, whether the inventory is open or not: an error in the
	-- drawing is then reported from the start, not only once the inventory is opened)
	if open or not drawn then
		drawn = true
		draw()
	end
end
