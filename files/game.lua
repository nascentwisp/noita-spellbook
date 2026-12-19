-- Spellbook: what runs each frame. The game's callbacks (init.lua hands them over: SB.run_frame
-- and, while the game is paused, SB.paused_frame) run a frame: the mouse buttons, the player
-- entity, SB.tick, the shortcuts, the drawing. SB.tick is the mouse, the spell refresher, the
-- Unlimited spells perk and the sync, in that order. Also here: taking over the player entity
-- when the game is loaded or the player is replaced (polymorph and back).

-- The spell refresher's script (appends/spell_refresh.lua, in another Lua state) sets this global
-- value when a refresher is picked up. The last request done is kept with the run, so one still
-- waiting when the game is saved (picked up during a drag) is done after loading.
SB.REFRESH_KEY = "spellbank_refresh_request"
local REFRESH_DONE_KEY = "spellbank2_refresh_done"
-- Whether the Unlimited spells perk was on when the spellbook last acted on it ("1" or "0"),
-- kept with the run: taken or removed during a drag and saved, it is still acted on after
-- loading.
local PERK_KEY = "spellbank2_perk"

-- The player ------------------------------------------------------------------------------

function SB.prepare(player)
	SB.carry_over_settings()
	SB.restore_controls(player)
	SB.load_actions()
	SB.asked_uses = nil   -- (the game is asked again what uses it gives a new card)
	SB.row_snapshot(player)   -- reads the row's size before loading
	SB.load()
	-- ("-": none done yet. Not there at all: a run saved before this was kept, whose request is
	-- taken as done, as it was then.)
	local done = GlobalsGetValue(REFRESH_DONE_KEY, "")
	if done == "" then done = GlobalsGetValue(SB.REFRESH_KEY, "") elseif done == "-" then done = "" end
	SB.last_refresh = done
	SB.set_run_value(REFRESH_DONE_KEY, done ~= "" and done or "-")
	-- (not there at all: a run saved before this was kept; the perk is taken as it is now)
	local perk = GlobalsGetValue(PERK_KEY, "")
	if perk == "" then SB.perk_on = SB.unlimited_spells() else SB.perk_on = perk == "1" end
	SB.set_run_value(PERK_KEY, SB.perk_on and "1" or "0")
	SB.player = player
	SB.take_over_row(player)
	SB.save()
end

-- The inventory was closed, or the player entity replaced: what was under the mouse and any press
-- in progress are forgotten, and the next time the inventory opens, the row shows the selected
-- page.
function SB.inventory_closed(player)
	SB.hover_card, SB.hover_target, SB.hover_ui = nil, nil, nil
	SB.press = nil
	SB.dragging, SB.drag_from, SB.drag_started = nil, nil, false
	SB.preview, SB.hover_cand = nil, nil
	SB.shown = nil
	SB.ui_closed()
	SB.restore_controls(player)
end

-- The player entity was replaced (polymorph and back). The spellbook's cards in the old row are
-- gone; the new row holds copies of them, which are already counted.
function SB.player_changed(player)
	SB.log("player entity changed: " .. tostring(SB.player) .. " to " .. tostring(player))
	SB.player = player
	SB.inventory_closed(player)
	SB.take_over_row(player)
	SB.save()
end

-- The mouse ----------------------------------------------------------------------------------
-- Presses and releases, with the inventory open. What is under the mouse comes from the previous
-- frame's drawing (SB.hover_card: one of the spellbook's cards; SB.hover_ui: the spellbook's
-- buttons and panel; SB.mouse: the mouse in UI pixels). A press elsewhere in the inventory is the
-- game's: it moves a double-clicked or Shift-clicked wand spell into the row's open slot itself,
-- and the sync stores it from there.

local function mouse_at()
	local m = SB.mouse
	return m and (" at " .. math.floor(m[1]) .. "," .. math.floor(m[2])) or ""
end

local function on_press()
	local e = SB.hover_card
	SB.press = true
	if e and SB.reps[e] then
		-- on one of the spellbook's cards: it may be dragged (the drawing shows the next copy in its
		-- slot once the mouse moves away with the button held)
		SB.card_pressed(e)
		SB.dragging, SB.drag_from, SB.drag_started = e, SB.mouse and { SB.mouse[1], SB.mouse[2] }, false
		local g = SB.groups[SB.reps[e]]
		SB.log("mouse pressed on " .. SB.info(g and g.id or "?").name)
		SB.watch_card(e)
	elseif not SB.hover_ui then
		SB.log("mouse pressed" .. mouse_at() .. (InputIsKeyDown(SB.KEY_LSHIFT) and ", Left Shift held" or ""))
	else
		SB.press = nil
		SB.log("mouse pressed on the spellbook's panel or one of its buttons")
	end
end

-- (the game also counts letting go of a dragged spell over a button as a click on it, seen in
-- play; the spellbook's buttons ignore that click: SB.drag_released)
local function on_release()
	SB.drag_released = SB.frame
	SB.press, SB.dragging, SB.drag_from, SB.drag_started = nil, nil, nil, false
	SB.log("mouse released" .. mouse_at() .. " (under the mouse " .. tostring(SB.hover_target) .. ")")
end

local function track_mouse(player)
	local b = SB.buttons
	-- (a press in progress with the button up is released, also if the release came on a frame
	-- this didn't run: no player entity for a frame, say)
	if b.pressed then on_press() elseif SB.press and not b.left then on_release() end
end

-- The game changing the spells the player carries -----------------------------------------

-- The Unlimited spells perk, taken or removed, and copies that aren't as the game would leave
-- them (one stored since, a run loaded): the groups are given the uses the game gives their
-- cards (SB.settle_groups, in groups.lua, which has the game's rules). The game changes the
-- cards the player carries itself, the row's too; the row's get their group's uses back
-- first, and are then replaced. With the inventory open the row is emptied and refilled, so
-- this waits while a mouse button is held. Returns true if anything changed.
local function apply_unlimited_spells(player, snap, open, held)
	if held then return false end
	local on = SB.unlimited_spells()
	local turned = on ~= SB.perk_on
	if not (turned or SB.unsettled()) then return false end
	SB.perk_on = on
	SB.set_run_value(PERK_KEY, on and "1" or "0")
	SB.reset_row_uses(snap)
	local function change()
		local n = SB.settle_groups(turned)
		SB.log((turned and ("Unlimited spells " .. (on and "taken" or "removed")) or "uses as the game gives them")
			.. ": " .. n .. " groups changed")
	end
	-- (with the inventory closed the row is empty, and stays so: only the groups change)
	if open then SB.relayout(player, change) else change() end
	return true
end

-- A spell refresher picked up: every group is given the uses the game gives its cards then.
-- With the inventory open the row is emptied first (it is refilled by the sync), so this waits
-- while a mouse button is held. Returns true if anything changed.
local function apply_refresher(snap, was_open, held)
	local request = GlobalsGetValue(SB.REFRESH_KEY, "")
	if request == SB.last_refresh or (was_open and held) then return false end
	SB.last_refresh = request
	SB.set_run_value(REFRESH_DONE_KEY, request)
	if was_open then
		-- the game refills the cards in the row as well
		SB.reset_row_uses(snap)
		SB.empty_row(snap)
	end
	SB.settle_groups(true)
	return true
end

-- Each frame -------------------------------------------------------------------------------

function SB.tick(player, open, was_open)
	SB.frame = SB.frame + 1
	local snap = SB.row_snapshot(player)
	if not snap then return end
	local held = SB.button_held()
	if open then track_mouse(player) end

	local changed = apply_unlimited_spells(player, snap, open, held)
	changed = apply_refresher(snap, was_open, held) or changed

	if open then
		if not was_open then changed = SB.store_pickups(snap) or changed end
		changed = SB.reconcile(snap) or changed
		SB.hover_sound()
		SB.update_display(player)
	else
		if was_open then
			SB.empty_row(snap)
			changed = true
		end
		changed = SB.store_pickups(snap) or changed
	end

	SB.log_watched()
	if SB.wands_changed then
		SB.wands_changed = false
		SB.needs_refresh = false
		SB.refresh_wands(player)
	elseif SB.needs_refresh then
		SB.needs_refresh = false
		SB.force_refresh(player)
	end
	if changed then SB.save() end
end

-- The game's callbacks -------------------------------------------------------------------

local gui = nil
local ready = false               -- the run has been loaded (SB.prepare)
local inventory_was_open = false
local inventory_pause = false     -- the game is paused by the inventory being open

local function with_player()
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
	SB.follow_filter_setting(player, open)
	SB.tick(player, open, inventory_was_open)
	SB.run_shortcuts(player, open)
	SB.keep_held_item(player, open)
	if open then
		SB.draw_ui(gui, player)
	elseif inventory_was_open then
		SB.inventory_closed(player)
	end
	inventory_was_open = open
end

-- One frame (OnWorldPostUpdate).
function SB.run_frame()
	if gui == nil then gui = GuiCreate() end
	GuiStartFrame(gui)
	SB.read_buttons()
	with_player()
	SB.flush_log()
end

-- The game was paused or went on (OnPausedChanged).
function SB.paused_changed(is_paused, is_inventory_pause)
	inventory_pause = is_paused and is_inventory_pause
	-- the pause screen (where the mod settings are opened): they show the log's newest lines
	if is_paused and not is_inventory_pause then SB.publish_log() end
end

-- A frame while the game is paused (OnPausePreUpdate). If the game is set to pause while the
-- inventory is open, world updates stop, so the spellbook runs from here instead.
function SB.paused_frame()
	-- (the mod settings, on the pause screen, ask which spells the entries of a list name)
	SB.answer_names_asked()
	if inventory_pause then
		SB.run_frame()
	elseif gui ~= nil then
		GuiStartFrame(gui)
	end
end
