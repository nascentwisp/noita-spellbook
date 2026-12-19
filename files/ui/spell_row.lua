-- Spellbook: what is drawn at the vanilla spell row: beside the SPELLS label, the name of the page
-- shown and "Store all: Held wand / All wands"; over the row, the group counts, the next copy in
-- the slot of a card being dragged, faded icons for spells you don't have (with "Show unowned") or
-- that can't be shown as a card (with a lock on one not unlocked yet), a bookmark in the open
-- slot, and the stars for favourite spells.

local W = SB.widgets

local BUTTON_GAP = 8        -- space before "Store all:"
local DRAG_START = 3        -- how far the mouse moves from a press on a card before it counts as dragged

-- Beside the SPELLS label -------------------------------------------------------------------

-- "Store all: Held wand / All wands": "Store all:" and "/" the grey of SPELLS; the two buttons white while
-- they can be used, with no tooltip. Otherwise a button is dark grey plain text (not a button, so
-- the game doesn't light it up under the mouse), and its tooltip says why it can't be used:
-- only that (chosen in play). A button that a click on it has just greyed out (its wands now
-- empty) doesn't show that tooltip until the mouse has moved off it (SB.ui.store_clicked: which
-- one).
local ROW = SB.text.row   -- (the words themselves are in files/text.lua)
local STORE_PARTS = {
	ROW.store_all .. " ",
	{ id = W.ID.FROM_HELD, which = "held", label = ROW.held },
	" " .. ROW.between .. " ",
	{ id = W.ID.FROM_ALL, which = "all", label = ROW.all },
}

local function store_button(gui, player, b, x, y)
	local cards, why = SB.from_wands_cards(player, b.which, true)
	local hovered
	if cards then
		local clicked
		clicked, hovered = W.button(gui, b.id, x, y, b.label, W.WHITE)
		if clicked then
			SB.from_wands(player, b.which)
			SB.ui.store_clicked = b.which
			return
		end
	else
		hovered = W.label(gui, x, y, b.label, W.DIM)
		if SB.ui.store_clicked ~= b.which then W.tooltip(gui, why) end
	end
	if SB.ui.store_clicked == b.which and not hovered then SB.ui.store_clicked = nil end
end

-- "Page: Projectiles 1", the name gold for the selected page and the hover yellow while looking
-- at another by resting the mouse on its name (the same yellow as that name); with no pages at
-- all, "Page: All pages hidden", the name grey. Then "Store all:
-- Held wand / All wands", at the right end of the spell row (or after the page name, if it is
-- long).
local function toolbar(gui, player, snap, x, y)
	local shown = SB.page(SB.shown or SB.selected)
	W.text(gui, x, y, ROW.page, W.LABEL)   -- the grey of the SPELLS label
	local nx = x + W.text_width(gui, ROW.page .. " ")
	W.text(gui, nx, y, shown.name, shown.key == "none" and W.DIM or (SB.previewing() and W.VIEW or W.GOLD))
	local right = nx + W.text_width(gui, shown.name)
	local function part_text(p) return type(p) == "table" and p.label or p end
	local width = 0
	for _, p in ipairs(STORE_PARTS) do width = width + W.text_width(gui, part_text(p)) end
	local bx = math.max(W.ROW_X + snap.sx * W.PITCH - 2 - width, right + BUTTON_GAP)
	for _, p in ipairs(STORE_PARTS) do
		if type(p) == "table" then store_button(gui, player, p, bx, y) else W.text(gui, bx, y, p, W.LABEL) end
		bx = bx + W.text_width(gui, part_text(p))
	end
end

-- Over the spell row ------------------------------------------------------------------------

-- How many copies a slot stands for: every copy of the spell (all its groups), or with "Group
-- uses" unticked its one group's.
local function entry_count(en)
	if not en or not en.group then return 0 end
	local n = 0
	for _, g in ipairs(en.groups or { en.group }) do n = n + g.count end
	return n
end

-- The count in a slot's bottom-right corner, drawn like the game's uses count in the top-left
-- (1 in from the corner, measured from a screenshot). Only for more than one copy. It is on the
-- icon's corner, so it is a layer in front of the icons drawn here (Z_HUD): two things on one
-- layer are drawn in no order to rely on (seen in play: a dragged card's next copy once had
-- its icon over the count).
local function count_label(gui, x, y, n)
	if n <= 1 then return end
	local label = tostring(n)
	W.small_number(gui, x + W.SLOT_BOX - W.COUNT_DIGIT_W * #label, y + W.SLOT_BOX - 1 - W.COUNT_DIGIT_H, label, W.Z_HUD - 1)
end

-- A spell's icon, faded, in a slot (a spell you have none of).
local function faded_icon(gui, slot, x, y, info)
	GuiZSetForNextWidget(gui, W.Z_HUD)
	GuiImage(gui, W.ID.SLOT_FADED + slot, x + 1, y + 1, info.sprite, 0.3, 1)
end

-- The lock at the bottom-left corner of a faded slot whose spell isn't unlocked yet (there is
-- such a slot only with the setting "Show locked spells"). The picture (dev/make_icons.py) is
-- 9 x 9 as the star's is, a lock 7 x 7 with a dark outline, drawn as far out of the slot box's
-- corner as the star is out of its own (LOCK_OUT left and down) and see-through as a
-- favourite's star is at rest. It only shows: the mouse on the slot doesn't change it, and it
-- has no tooltip (the slot's own says "Not unlocked yet").
local LOCK = "mods/spellbook/files/gfx/lock.png"
local LOCK_H = 9
local LOCK_OUT = 3
local LOCK_ALPHA = 0.5
local function lock_mark(gui, slot, x, y)
	W.image(gui, W.ID.LOCK + slot, x - LOCK_OUT, y + W.SLOT_BOX - LOCK_H + LOCK_OUT, LOCK, LOCK_ALPHA, W.Z_HUD - 2)
end

-- A card drawn in a slot as the game draws one (lined up with a real card, seen in play): the
-- card's background, the icon, its uses (top-left) and the count. id: the background's widget ID;
-- the icon's is the next one.
local function drawn_card(gui, id, x, y, g, count)
	local info = SB.info(g.id)
	W.image(gui, id, x - 1, y - 1, W.CARD_BG[info.type] or W.CARD_BG[SB.TYPE_OTHER], 1, W.Z_HUD + 1)
	W.image(gui, id + 1, x + 1, y + 1, info.sprite, 1, W.Z_HUD)
	if g.uses >= 0 then W.small_number(gui, x + 1, y + 1, tostring(g.uses), W.Z_HUD - 1) end
	count_label(gui, x, y, count)
end

-- While a card is dragged out of the row, the game shows its slot empty, and the row isn't
-- changed until the button is let go. So the slot shows what will take its place: the next copy
-- (the card's background, the icon, its uses (top-left, as the game draws them) and the count one
-- less), or for the spell's last copy the spell faded, if the page will keep a slot for it
-- (unowned spells shown); nothing for the last copy of a group with a slot of its own ("Group
-- uses" unticked) while the spell has other groups (its slot goes).
local function next_copy(gui, slot, x, y, en, kind)
	if not en or not en.groups then return end
	local left = entry_count(en) - 1
	if left < 1 then
		if en.one_group then
			for _, other in pairs(SB.groups) do
				if other.id == en.id and other.kind ~= kind then return end
			end
		end
		local info = SB.info(en.id)
		local locked = SB.is_locked(info)
		if SB.show_unowned() and (SB.show_locked() or not locked) then
			faded_icon(gui, slot, x, y, info)
			if locked then lock_mark(gui, slot, x, y) end
		end
		return
	end
	local g, nextg = SB.groups[kind], nil
	if g and g.count > 1 then
		nextg = g
	else
		for i, gg in ipairs(en.groups) do if gg == g then nextg = en.groups[i + 1] end end
	end
	if not nextg then return end
	drawn_card(gui, W.ID.DRAG_BG, x, y, nextg, left)
end

-- The game lifts a pressed card out of its slot only once the mouse moves (seen in play: a press
-- alone left it there), so the next copy is drawn from when the mouse has moved DRAG_START from
-- where it was pressed, until the button is let go.
local function card_lifted()
	if not (SB.dragging and SB.buttons.left) then return false end
	if not SB.drag_started and SB.drag_from and SB.mouse then
		local dx, dy = SB.mouse[1] - SB.drag_from[1], SB.mouse[2] - SB.drag_from[2]
		if dx * dx + dy * dy >= DRAG_START * DRAG_START then
			SB.drag_started = true
			SB.log("card dragged (the mouse moved " .. math.floor(math.sqrt(dx * dx + dy * dy)) .. " from where it was pressed)")
		end
	end
	return SB.drag_started
end

-- Spells you don't have (with "Show unowned"), and groups that can't be shown as a card (usually: the
-- mod that added the spell is disabled), faded, with a tooltip. (Spell names in capitals, like the
-- game's own tooltips for cards.)
local function placeholder(gui, snap, i, en)
	local g = en.group
	local info = SB.info(en.id)
	local x, y = W.slot_pos(snap, i)
	faded_icon(gui, i, x, y, info)
	if g then
		local n = entry_count(en)
		local SLOT = SB.text.slot
		local why = info.unknown and SB.fill(SLOT.unknown, { id = en.id }) or SLOT.not_shown
		W.tooltip(gui, string.upper(info.name), why .. "\n" .. (n == 1 and SLOT.stays_one or SB.fill(SLOT.stays_many, { n = n })))
		count_label(gui, x, y, n)
	else
		local locked = SB.is_locked(info)
		W.tooltip(gui, string.upper(info.name), SB.text.slot.unowned .. (locked and ("\n" .. SB.text.slot.locked) or ""))
		if locked then lock_mark(gui, i, x, y) end
	end
end

-- The open slot (row.lua), which every page leaves empty: a red bookmark, faint, whose tooltip
-- says why (the author's own wording). Not while a spell is in it (one the game has
-- just moved there, about to be stored).
-- The picture is 16 x 16 (dev/make_icons.py). The bookmark's body, without its string above and
-- the longer point of its notch below, is the picture's columns 3 to 11 and rows 3 to 14: 9 wide
-- and 12 tall. It is that body which is centred in the slot's box, 18 x 18, so the picture is
-- drawn 1.5 right of the box's corner and level with its top.
local OPEN_SLOT_ICON = "mods/spellbook/files/gfx/bookmark_icon.png"
local OPEN_SLOT_DX, OPEN_SLOT_DY = 1.5, 0
local OPEN_SLOT_TIP = { SB.text.bookmark.title, SB.text.bookmark.tip }   -- (files/text.lua)
local function open_slot_mark(gui, snap)
	local slot = SB.open_slot
	if not slot or slot > snap.cap or snap.by_slot[slot] then return end
	local x, y = W.slot_pos(snap, slot)
	GuiZSetForNextWidget(gui, W.Z_HUD)
	GuiImage(gui, W.ID.OPEN_SLOT, x + OPEN_SLOT_DX, y + OPEN_SLOT_DY, OPEN_SLOT_ICON, 0.55, 1)
	W.tooltip(gui, OPEN_SLOT_TIP[1], OPEN_SLOT_TIP[2])
end

-- The star at the top-right corner of a spell's slot: every slot of the page shown, a spell's
-- you have or a faded one. A favourite's (SB.is_fave) is amber and always drawn: see-through
-- (STAR_REST) until the mouse is on its slot or on the star, so that it doesn't stand out on
-- the spells' pictures, and brightens as every star does under the mouse (chosen in
-- play; at first only a spell's you have none of was see-through). Any other is
-- drawn only while the mouse is on its slot or on the star: white, faint until the mouse is on
-- the star itself. A click on it makes the spell a favourite, or no longer one.
-- The star is partly on a card the game drags, so a click is a press and a release, both on
-- the star, with the mouse not moved as far as lifts the card (DRAG_START): a card dragged by
-- that corner isn't a click. Nor is a click with Left Shift held, at the press or the release:
-- that is the game's Shift-click, which moves the spell to a wand (seen in play: it took the
-- spell out of the favourites as well).
-- Where the mouse is comes from its position (W.mouse_in). No tooltip.
-- The picture (dev/make_icons.py) is 9 x 9: a star 7 x 7 with a dark outline. It is drawn
-- STAR_OUT up and right of where its corner would be the slot box's (chosen in play: further
-- from the middle of the spell's picture, where a card is pressed to drag it): the star then
-- reaches 1 into the next card's background on the right (its border), and starts 1 above
-- the card's own.
local STAR = "mods/spellbook/files/gfx/star.png"
local STAR_W, STAR_H = 9, 9
local STAR_OUT = 3
local STAR_FAINT = 0.5
local STAR_REST = 0.5
local function stars(gui, player, snap, entries)
	local function star_pos(slot)
		local x, y = W.slot_pos(snap, slot)
		return x + W.SLOT_BOX - STAR_W + STAR_OUT, y - STAR_OUT, x, y
	end
	local function on_star(slot)
		local sx, sy = star_pos(slot)
		return W.mouse_in(sx, sy, STAR_W, STAR_H)
	end
	local function spell_in(slot)
		local en = entries[slot]   -- (a slot no page uses has an entry with no spell)
		return en and en.id or nil
	end
	-- the click: let go on the star it was pressed on (SB.ui.star_press), without having dragged
	local press = SB.ui.star_press
	local shift = InputIsKeyDown(SB.KEY_LSHIFT)
	if press and shift then
		SB.ui.star_press, press = nil, nil
	end
	if press and not SB.buttons.left then
		SB.ui.star_press = nil
		local dx, dy = SB.mouse and SB.mouse[1] - press.from[1] or DRAG_START, SB.mouse and SB.mouse[2] - press.from[2] or 0
		if spell_in(press.slot) == press.id and on_star(press.slot) and dx * dx + dy * dy < DRAG_START * DRAG_START then
			-- (a sound of its own each way, chosen in play: the game's for gold picked up, and
			-- for a spell fizzling out)
			local on = not SB.is_fave(press.id)
			if on then
				W.sound("event_cues/goldnugget/create", "data/audio/Desktop/event_cues.bank")
			else
				W.sound("player_projectiles/fizzle/create", "data/audio/Desktop/projectiles.bank")
			end
			SB.set_fave(player, press.id, on)
		end
	end
	local held = SB.button_held()
	for i = 1, snap.cap do
		local id = spell_in(i)
		if id then
			local sx, sy, x, y = star_pos(i)
			local over = on_star(i)
			local on_slot = over or W.mouse_in(x, y, W.SLOT_BOX, W.SLOT_BOX)
			if over and SB.buttons.pressed and not shift then
				SB.ui.star_press = { id = id, slot = i, from = { SB.mouse[1], SB.mouse[2] } }
			end
			if SB.is_fave(id) then
				W.image(gui, W.ID.STAR + i, sx, sy, STAR, on_slot and 1 or STAR_REST, W.Z_HUD - 2, W.AMBER)
			elseif on_slot and (not held or (SB.ui.star_press and SB.ui.star_press.slot == i)) then
				W.image(gui, W.ID.STAR + i, sx, sy, STAR, over and 1 or STAR_FAINT, W.Z_HUD - 2)
			end
		end
	end
end

-- Draws over the row. Returns the spellbook's card under the mouse, if any.
local function row_overlay(gui, player, snap)
	local lifted = card_lifted()
	local hovered_card = nil
	local entries = SB.shown and SB.page(SB.shown).entries or {}
	for e, kind in pairs(SB.reps) do
		local c = snap.by_entity[e]
		if c then
			local x, y = W.slot_pos(snap, c.slot)
			local en = entries[c.slot]
			if lifted and e == SB.dragging then
				next_copy(gui, c.slot, x, y, en, kind)
			elseif en and en.group and en.group.kind == kind then
				count_label(gui, x, y, entry_count(en))
			end
			-- a transparent area over the card, only to tell where the mouse is
			GuiZSetForNextWidget(gui, W.Z_HUD + 10)
			if W.NO_SOUND then GuiOptionsAddForNextWidget(gui, W.NO_SOUND) end
			GuiImage(gui, W.ID.SLOT_HITBOX + c.slot, x, y, W.HITBOX, 1, 1)
			if W.hovered(gui) then hovered_card = e end
		elseif SB.left[e] and SB.rep_slot[e] and not snap.by_slot[SB.rep_slot[e]] then
			-- it has left the row, and the sync is waiting for it to settle: its slot goes on showing
			-- what will take its place, as during the drag
			local slot = SB.rep_slot[e]
			local x, y = W.slot_pos(snap, slot)
			next_copy(gui, slot, x, y, entries[slot], kind)
		end
	end
	for i, en in ipairs(entries) do
		if i <= snap.cap and not en.reserved and not snap.by_slot[i] and (not en.group or SB.unshown[en.group.kind]) then
			placeholder(gui, snap, i, en)
		end
	end
	open_slot_mark(gui, snap)
	stars(gui, player, snap, entries)
	return hovered_card
end

-- Draws everything at the spell row; sets SB.hover_card.
function SB.draw_spell_row(gui, player, snap)
	toolbar(gui, player, snap, W.ROW_X + 40, W.ROW_Y - 14)
	SB.hover_card = row_overlay(gui, player, snap)
end
