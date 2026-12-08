-- Spellbook: wands: their spells, whether they can be edited here, and storing every spell from
-- them (Store all: Held wand / All wands). Single wand spells are the game's to move: it puts a
-- double-clicked or Shift-clicked one into the row's open slot, and it is stored from there.

-- A wand's spell cards that can be moved (not always-cast), left to right: { entity, x, id, uses }.
function SB.wand_spells(wand)
	local cards = {}
	for _, card in ipairs(EntityGetAllChildren(wand) or {}) do
		local id, uses = SB.card_spell(card)
		local ic = EntityGetFirstComponentIncludingDisabled(card, "ItemComponent")
		if id and ic and not ComponentGetValue2(ic, "permanently_attached") then
			cards[#cards + 1] = { entity = card, x = ComponentGetValue2(ic, "inventory_slot"), id = id, uses = uses }
		end
	end
	table.sort(cards, function(a, b) return a.x < b.x end)
	return cards
end

-- The wand selected in the quickbar, or nil and why there isn't one.
function SB.selected_wand(player)
	local inv2 = SB.inventory2(player)
	local item = inv2 and ComponentGetValue2(inv2, "mActiveItem")
	if not item or item == 0 or not EntityGetIsAlive(item) or not EntityHasTag(item, "wand") then
		return nil, SB.text.store.no_held
	end
	return item
end

-- The wands in the quickbar, in quickbar order.
function SB.all_wands(player)
	local wands = {}
	for _, child in ipairs(EntityGetAllChildren(player) or {}) do
		if EntityGetName(child) == "inventory_quick" then
			for _, item in ipairs(EntityGetAllChildren(child) or {}) do
				if EntityHasTag(item, "wand") then
					local ic = EntityGetFirstComponentIncludingDisabled(item, "ItemComponent")
					wands[#wands + 1] = { entity = item, q = ic and ComponentGetValue2(ic, "inventory_slot") or 0 }
				end
			end
		end
	end
	table.sort(wands, function(a, b) return a.q < b.q or (a.q == b.q and a.entity < b.entity) end)
	local list = {}
	for i, w in ipairs(wands) do list[i] = w.entity end
	return list
end

-- Editing wands ---------------------------------------------------------------------------

local function in_workshop(player)
	local px, py = EntityGetTransform(player)
	for _, tag in ipairs({ "workshop_aabb", "workshop" }) do
		for _, e in ipairs(EntityGetWithTag(tag) or {}) do
			local ex, ey = EntityGetTransform(e)
			for _, hb in ipairs(EntityGetComponentIncludingDisabled(e, "HitboxComponent") or {}) do
				local x1 = ex + ComponentGetValue2(hb, "aabb_min_x")
				local x2 = ex + ComponentGetValue2(hb, "aabb_max_x")
				local y1 = ey + ComponentGetValue2(hb, "aabb_min_y")
				local y2 = ey + ComponentGetValue2(hb, "aabb_max_y")
				if px >= x1 and px <= x2 and py >= y1 and py <= y2 then return true end
			end
		end
	end
	return false
end

-- How much the player may edit wands, as a level (how the game is understood to work; not
-- confirmed): a Holy Mountain's workshop area counts 1, each EDIT_WANDS_EVERYWHERE effect
-- ("Tinker With Wands Everywhere": the perk, the potion effect, the meditation cube) adds 1,
-- and each NO_WAND_EDITING effect ("No Wand Tinkering": the perk, or its potion effect) takes 1
-- away. Wands can be edited while it is above 0, so the two perks cancel out: editing only in a
-- Holy Mountain.
function SB.wand_edit_level(player)
	return (in_workshop(player) and 1 or 0)
		+ GameGetGameEffectCount(player, "EDIT_WANDS_EVERYWHERE")
		- GameGetGameEffectCount(player, "NO_WAND_EDITING")
end

-- Why wands can't be edited here, or nil if they can. short: for a button's tooltip, under what
-- the button does: just that it can't be done here.
function SB.wand_edit_blocked(player, short)
	if SB.wand_edit_level(player) > 0 then return nil end
	if short then return SB.text.store.not_here end
	if GameGetGameEffectCount(player, "NO_WAND_EDITING") > 0 then
		return SB.fill(SB.text.store.blocked, { perk = GameTextGetTranslatedOrNot("$perk_no_wand_editing") })
	end
	return SB.fill(SB.text.store.only_mountain, { perk = GameTextGetTranslatedOrNot("$perk_edit_wands_everywhere") })
end

-- Storing from wands ----------------------------------------------------------------------

-- The spells "Store all" would take: from the held wand (which = "held") or from every wand
-- ("all"). Returns the cards, or nil and why the button can't be used now (short: for its
-- tooltip). A wand another mod hasn't finished with (SB.other_mod_has: one another player
-- dropped, just picked up) is left alone until that mod has. An unmanaged spell
-- (SB.unmanaged) is not among the cards: it stays in its wand.
function SB.from_wands_cards(player, which, short)
	local wands
	if which == "held" then
		local wand, why = SB.selected_wand(player)
		if not wand then return nil, why end
		wands = { wand }
	else
		wands = SB.all_wands(player)
		if #wands == 0 then return nil, SB.text.store.no_wands end
	end
	local why = SB.wand_edit_blocked(player, short)
	if why then return nil, why end
	local cards = {}
	for _, w in ipairs(wands) do
		for _, c in ipairs(SB.wand_spells(w)) do
			local mod = SB.other_mod_has(c.entity)
			if mod then
				return nil, SB.fill(which == "held" and SB.text.store.other_mod_held or SB.text.store.other_mod_all, { mod = mod })
			end
			if not SB.unmanaged(c.id) then cards[#cards + 1] = c end
		end
	end
	if #cards == 0 then
		return nil, which == "held" and SB.text.store.empty_held or SB.text.store.empty_all
	end
	return cards
end

-- Store all: Held wand / All wands: every spell in the wand(s) is stored (always-cast spells
-- stay). With the inventory closed (a keyboard shortcut), the row stays empty: only the groups
-- change.
function SB.from_wands(player, which)
	local cards, why = SB.from_wands_cards(player, which)
	if not cards then SB.message(why) return end
	local function store()
		for _, c in ipairs(cards) do
			if SB.remove_card(c.entity) then SB.add(c.id, c.uses, 1) end
		end
	end
	if GameIsInventoryOpen() then
		SB.relayout(player, store)
	else
		store()
		SB.save()
	end
	SB.refresh_wands(player)
	SB.log("from " .. (which == "held" and "your held wand" or "your wands") .. ": " .. #cards .. " spells stored")
	local M = SB.text.message
	local one, many = M.stored_one_all, M.stored_many_all
	if which == "held" then one, many = M.stored_one_held, M.stored_many_held end
	SB.message(#cards == 1 and one or SB.fill(many, { n = #cards }))
end
