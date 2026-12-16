-- The panel kit: the player entity, and what the panel changes on it: the item held while the
-- panel has the mouse wheel, and the controls while its search box has the keyboard.

local H = KIT_HOST

function H.get_player()
	local players = EntityGetWithTag("player_unit")
	return players and players[1] or nil
end

function H.inventory2(player)
	return player and EntityGetFirstComponentIncludingDisabled(player, "Inventory2Component") or nil
end

-- The mouse wheel and the held item. The game takes a turn of the wheel as "hold the next wand
-- or item", with the inventory open too. While the panel has focus (clicked on, and
-- nothing else since: H.ui.panel_focus, from the drawing) the wheel is the panel's, so what the game
-- did with it is undone: the item held before the wheel turned is held again. Seen in play: a
-- script setting Inventory2Component.mActiveItem (with a refresh) changes the held item, and the
-- game keeps it. For a few frames after each notch, as the game may change the item a frame late.
-- mActualActiveItem is left as the game has it: it names the item the game took in hand, which
-- the game puts away when it sees mActiveItem name another. A 0 written there, as after a
-- change to a wand's cards, kept the item the wheel had turned to from ever being put away:
-- it stayed switched on as held (seen in play: a flask that poured when the wand was fired).
local WHEEL_FRAMES = 3
function H.keep_held_item(player, open)
	local inv2 = H.inventory2(player)
	if not (inv2 and open and H.ui.panel_focus) then
		H.kept = nil
		return
	end
	local now = ComponentGetValue2(inv2, "mActiveItem")
	local k = H.kept
	if not k then
		H.kept = { item = now, last = -100 }
		return
	end
	if (H.buttons.wheel or 0) ~= 0 then k.last = H.frame end
	if H.frame - k.last > WHEEL_FRAMES then
		k.item = now   -- (changed some other way: a number key, an item picked up)
	elseif now ~= k.item and k.item and k.item ~= 0 and EntityGetIsAlive(k.item) and not H.button_held() then
		ComponentSetValue2(inv2, "mActiveItem", k.item)
		ComponentSetValue2(inv2, "mForceRefresh", true)
		H.log("mouse wheel while the panel has focus: the game held another item; the one held before is held again")
	end
end

-- The player's controls -----------------------------------------------------------------------
-- While the search box has the keyboard, the player's controls are switched off, so typing
-- doesn't also work the game's keys (as Advanced Spell Inventory does). A global value notes it,
-- so a run saved meanwhile gets its controls back when it is loaded.

local CONTROLS_KEY = H.kit.run .. "controls_off"

function H.set_controls(player, on)
	local cc = player and EntityGetFirstComponentIncludingDisabled(player, "ControlsComponent")
	if cc then ComponentSetValue2(cc, "enabled", on) end
	-- Switched back on for a player entity without an inventory (polymorphed): the real player
	-- comes back from its stored copy, which still has them off, so they are still to be switched
	-- on then.
	local still_to_do = on and not H.inventory2(player)
	local off = (not on) or still_to_do
	H.set_run_value(CONTROLS_KEY, off and "1" or "")
	H.controls_off = off
	H.log("controls " .. (on and "on" or "off") .. " (search box)" .. (still_to_do and ", again when the player is back" or ""))
end

function H.restore_controls(player)
	if H.controls_off or GlobalsGetValue(CONTROLS_KEY, "") == "1" then H.set_controls(player, true) end
end
