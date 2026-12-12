-- Spellbook: the player's inventory and spell cards, as entities: finding them, reading a card,
-- the mark on the spellbook's own cards, removing cards, and telling the game to show changes.
-- Also what else is changed on the player: the item held, and the controls.

function SB.get_player()
	local players = EntityGetWithTag("player_unit")
	return players and players[1] or nil
end

function SB.inventory2(player)
	return player and EntityGetFirstComponentIncludingDisabled(player, "Inventory2Component") or nil
end

-- The player's child entity holding the spell row's cards.
function SB.inventory_full(player)
	for _, child in ipairs(EntityGetAllChildren(player) or {}) do
		if EntityGetName(child) == "inventory_full" then return child end
	end
	return nil
end

-- The spell on a card and its uses left (-1: unlimited), or nil if it isn't a spell card.
function SB.card_spell(e)
	local iac = EntityGetFirstComponentIncludingDisabled(e, "ItemActionComponent")
	if not iac then return nil end
	local ic = EntityGetFirstComponentIncludingDisabled(e, "ItemComponent")
	return ComponentGetValue2(iac, "action_id"), ic and ComponentGetValue2(ic, "uses_remaining") or -1
end

function SB.set_card_uses(e, uses)
	local ic = EntityGetFirstComponentIncludingDisabled(e, "ItemComponent")
	if ic then ComponentSetValue2(ic, "uses_remaining", uses) end
end

-- The uses the game gives a new card of a spell, now. The game is asked: a card is made and
-- removed again at once (it is never in the inventory). Read in the game's program: a card it
-- makes gets the spell's max uses as the game has them (-1: none), and with the Unlimited
-- spells perk taken it is unlimited, unless the spell is one the perk leaves limited. Seen in
-- play: with the perk a new Bomb read -1. What the game has needn't be what the spell list
-- says (groups.lua has what this is for). Asked once for each spell and each state of the
-- perk: the game's answer doesn't change while it runs. nil: the game made no card.
function SB.new_card_uses(id)
	if not SB.asked_uses then SB.asked_uses = { [true] = {}, [false] = {} } end
	local perk = SB.unlimited_spells()
	local known = SB.asked_uses[perk]
	if known[id] == nil then
		local x, y = 0, 0
		if SB.player and EntityGetIsAlive(SB.player) then x, y = EntityGetTransform(SB.player) end
		local card = CreateItemActionEntity(id, x, y)
		local uses = false
		if card and card ~= 0 then
			local _, u = SB.card_spell(card)
			uses = u or false
			SB.remove_card(card)
		end
		known[id] = uses
		local info = SB.limited_info(id)
		if uses and not perk and info and uses ~= info.max_uses then
			SB.log(info.name .. ": the game gives a new card " .. uses .. " uses, the spell list " .. info.max_uses)
		end
	end
	return known[id] or nil
end

-- A card the spellbook placed in the row carries a VariableStorageComponent with this name, so
-- that one still there when the game is saved, or when the player entity is replaced, is known
-- as the spellbook's (its copy is already counted in its group).
local MARKER = "spellbank_rep"

local function find_marker(e)
	for _, c in ipairs(EntityGetComponentIncludingDisabled(e, "VariableStorageComponent") or {}) do
		if ComponentGetValue2(c, "name") == MARKER then return c end
	end
	return nil
end

function SB.is_marked(e) return find_marker(e) ~= nil end

function SB.mark(e)
	if not find_marker(e) then EntityAddComponent2(e, "VariableStorageComponent", { name = MARKER }) end
end

function SB.unmark(e)
	local c = find_marker(e)
	if c then EntityRemoveComponent(e, c) end
end

-- For the log: where a card is (the row, a wand and which slot, the world), and watching a card
-- the player pressed on: each change of where it is is logged, from the press until WATCH_FRAMES
-- frames with no mouse button held have passed. It shows what the game did with a dragged card,
-- frame by frame (which slot of a wand it gave it, and whether that changed afterwards).
local WATCH_FRAMES = 30
SB.watched = SB.watched or {}   -- card entity -> { where, frames }

function SB.card_place(e)
	if not EntityGetIsAlive(e) then return "gone" end
	local ic = EntityGetFirstComponentIncludingDisabled(e, "ItemComponent")
	local x, y = 0, 0
	if ic then x, y = ComponentGetValue2(ic, "inventory_slot") end
	local at = "slot " .. tostring((x or 0) + 1) .. ((y or 0) ~= 0 and (" (row " .. tostring(y + 1) .. ")") or "")
	local parent = EntityGetParent(e)
	if parent == 0 then return "in the world (was " .. at .. ")" end
	if EntityHasTag(parent, "wand") then
		local k = "?"
		for i, w in ipairs(SB.player and SB.all_wands(SB.player) or {}) do if w == parent then k = i end end
		return "in wand " .. k .. ", " .. at
	end
	return "in the spell row, " .. at
end

function SB.watch_card(e)
	if not SB.logging() then return end
	local where = SB.card_place(e)
	SB.watched[e] = { where = where, frames = WATCH_FRAMES }
	SB.log("card " .. e .. " is " .. where)
end

-- Each frame (SB.tick).
function SB.log_watched()
	local held = SB.button_held()
	for e, w in pairs(SB.watched) do
		local now = SB.card_place(e)
		if now ~= w.where then
			w.where = now
			SB.log("card " .. e .. " is now " .. now)
		end
		if not held then w.frames = w.frames - 1 end
		if w.frames <= 0 or now == "gone" then SB.watched[e] = nil end
	end
end

-- Entities another mod hasn't finished with: the Spellbook must not take them (store them, and
-- so remove their cards) yet. { the mod's tag, the mod's name }.
-- Entangled Worlds (multiplayer): a spell or wand another player dropped is, on this side, a copy
-- that mod manages, tagged "ew_des" (the owner's own has the tag too). It checks its entities
-- every so often; when it finds one in this player's inventory it takes the tag off and tells
-- the owner to remove the original. A copy that is dead by then it takes for lost and makes
-- again from the owner's data, so the spell stayed on the ground and every pickup duplicated it
-- (reported on GitHub for 1.1.0; read in that mod's source,
-- ewext/src/modules/entity_sync/diff_model.rs). Seen with two games: a picked-up spell lost the
-- tag a frame later, and was stored then.
local OTHER_MODS = { { "ew_des", "Entangled Worlds" } }

-- The name of the mod that still manages an entity, or nil: the entity or something it is in
-- (a card's wand) has that mod's tag.
function SB.other_mod_has(e)
	while e and e ~= 0 do
		for _, m in ipairs(OTHER_MODS) do
			if EntityHasTag(e, m[1]) then return m[2] end
		end
		e = EntityGetParent(e)
	end
	return nil
end

-- Removes a card from the inventory or a wand, and says whether it did. (The game removes a
-- killed entity only at the end of the frame.) This is the one place the mod removes a spell
-- card, so it is the last guard: a card another mod still manages is never removed, whatever
-- asked for it. What lists the cards to take (SB.row_snapshot, SB.from_wands_cards) leaves
-- those out already, so this should never be reached: the log says so if it is.
function SB.remove_card(e)
	local mod = SB.other_mod_has(e)
	if mod then
		SB.log("card " .. e .. " NOT removed: " .. mod .. " still manages it")
		return false
	end
	EntityRemoveFromParent(e)
	EntityKill(e)
	return true
end

-- The game's inventory display only shows cards a mod added or removed after a refresh.
function SB.force_refresh(player)
	local inv2 = SB.inventory2(player)
	if inv2 then ComponentSetValue2(inv2, "mForceRefresh", true) end
end

-- The mouse wheel and the held item. The game takes a turn of the wheel as "hold the next wand
-- or item", with the inventory open too. While the SPELLBOOK panel has focus (clicked on, and
-- nothing else since: SB.ui.panel_focus, from the drawing) the wheel is the panel's, so what the game
-- did with it is undone: the item held before the wheel turned is held again. Seen in play: a
-- script setting Inventory2Component.mActiveItem (with a refresh) changes the held item, and the
-- game keeps it. For a few frames after each notch, as the game may change the item a frame late.
-- mActualActiveItem is left as the game has it: it names the item the game took in hand, which
-- the game puts away when it sees mActiveItem name another. Up to 1.2.2 a 0 was written there,
-- as after a change to a wand's cards, and the item the wheel had turned to was never put away:
-- it stayed switched on as held (seen in play: a flask that poured when the wand was fired).
local WHEEL_FRAMES = 3
function SB.keep_held_item(player, open)
	local inv2 = SB.inventory2(player)
	if not (inv2 and open and SB.ui.panel_focus) then
		SB.kept = nil
		return
	end
	local now = ComponentGetValue2(inv2, "mActiveItem")
	local k = SB.kept
	if not k then
		SB.kept = { item = now, last = -100 }
		return
	end
	if (SB.buttons.wheel or 0) ~= 0 then k.last = SB.frame end
	if SB.frame - k.last > WHEEL_FRAMES then
		k.item = now   -- (changed some other way: a number key, an item picked up)
	elseif now ~= k.item and k.item and k.item ~= 0 and EntityGetIsAlive(k.item) and not SB.button_held() then
		ComponentSetValue2(inv2, "mActiveItem", k.item)
		ComponentSetValue2(inv2, "mForceRefresh", true)
		SB.log("mouse wheel while the panel has focus: the game held another item; the one held before is held again")
	end
end

-- After cards are added to or removed from a wand, the game also needs to reload the wand.
function SB.refresh_wands(player)
	local inv2 = SB.inventory2(player)
	if inv2 then
		ComponentSetValue2(inv2, "mForceRefresh", true)
		ComponentSetValue2(inv2, "mActualActiveItem", 0)
	end
end

-- The player's controls -----------------------------------------------------------------------
-- While the search box has the keyboard, the player's controls are switched off, so typing
-- doesn't also work the game's keys (as Advanced Spell Inventory does). A global value notes it,
-- so a run saved meanwhile gets its controls back when it is loaded.

local CONTROLS_KEY = "spellbank2_controls_off"

function SB.set_controls(player, on)
	local cc = player and EntityGetFirstComponentIncludingDisabled(player, "ControlsComponent")
	if cc then ComponentSetValue2(cc, "enabled", on) end
	-- Switched back on for a player entity without an inventory (polymorphed): the real player
	-- comes back from its stored copy, which still has them off, so they are still to be switched
	-- on then.
	local still_to_do = on and not SB.inventory2(player)
	local off = (not on) or still_to_do
	SB.set_run_value(CONTROLS_KEY, off and "1" or "")
	SB.controls_off = off
	SB.log("controls " .. (on and "on" or "off") .. " (search box)" .. (still_to_do and ", again when the player is back" or ""))
end

function SB.restore_controls(player)
	if SB.controls_off or GlobalsGetValue(CONTROLS_KEY, "") == "1" then SB.set_controls(player, true) end
end
