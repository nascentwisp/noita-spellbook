-- Spellbook: spells drawn flying to where they were stored, so a spell that leaves the view can
-- be followed. The game draws a spell it moves flying to its new slot, with a sound; when the
-- spellbook stores a spell itself (a double-clicked or Shift-clicked wand spell on a full page,
-- which the game leaves in the wand), it draws the same and plays the game's sound. And with
-- "Keep the currently selected page", a spell the game put in the row (picked up, or from a wand)
-- that belongs to another page flies from that slot. A flight ends at the spell's slot in the
-- row, if the page shown holds it; otherwise at its page's button in the SPELLBOOK panel, which
-- then blinks (the hover yellow); with the panel collapsed, at its title bar.

local W = SB.widgets

local SOUND_BANK, SOUND_MOVE = "data/audio/Desktop/ui.bank", "ui/item_move_success"   -- the game's own
local SPEED = 24                     -- UI pixels a frame; a short flight takes fewer frames
local MIN_FRAMES, MAX_FRAMES = 6, 16
local BLINKS, BLINK_FRAMES = 3, 6    -- a page's button: lit for 6 frames, dark for 6, 3 times
local CARD, ICON = 20, 16            -- a card's background and its icon, in UI pixels
local MAX_FLIGHTS = 40               -- (each has its own widget IDs: W.ID.FLIGHT + 2 * n, + 1)
local Z = W.Z_PANEL - 50             -- in front of the panel (still behind the game's tooltips)

SB.flights = SB.flights or {}        -- { kind, id, from = { x, y } (a centre) or { slot = n }, start, n }
SB.ui.blinks = SB.ui.blinks or {}    -- page key -> the frame its button started blinking
local next_n = 0

-- The slot of the page shown that holds a group's copies, or nil.
function SB.shown_slot(kind)
	local page = SB.shown and SB.page(SB.shown)
	for i, en in ipairs(page and page.entries or {}) do
		for _, g in ipairs(en.groups or { en.group }) do
			if g.kind == kind then return i end
		end
	end
	return nil
end

-- A stored copy of a group's spell flies from `from`: a point (the centre of a wand slot) or a
-- slot of the row ({ slot = n }).
function SB.fly(kind, id, from)
	if #SB.flights >= MAX_FLIGHTS then return end
	next_n = (next_n + 1) % MAX_FLIGHTS
	SB.flights[#SB.flights + 1] = { kind = kind, id = id, from = from, start = SB.frame, n = next_n }
	SB.log(SB.info(id).name .. " flies to where it was stored")
end

-- The game's sound for a spell moved in the inventory.
function SB.play_move_sound()
	local cx, cy = GameGetCameraPos()
	GamePlaySound(SOUND_BANK, SOUND_MOVE, cx, cy)
end

-- The centre of a slot of the row.
local function slot_centre(snap, slot)
	local x, y = W.slot_pos(snap, slot)
	return x + W.SLOT_BOX / 2, y + W.SLOT_BOX / 2
end

-- Where a flight ends this frame: its slot in the row (full size), its page's button in the panel
-- (SB.ui.page_spots: the page's card on its line, full size, or its number, smaller), or the
-- panel's title bar. Returns the centre, the scale at the end, and the page key to blink.
local function landing(f, snap)
	local slot = SB.shown_slot(f.kind)
	if slot and slot <= snap.cap then
		local x, y = slot_centre(snap, slot)
		return x, y, 1, nil
	end
	local key = SB.layout().page_of[f.kind]
	local spot = key and SB.ui.page_spots and SB.ui.page_spots[key]
	if spot then return spot.x, spot.y, spot.scale, key end
	local t = SB.ui.title_spot
	if t then return t[1], t[2], 0.5, nil end
	return nil
end

local function draw_card(gui, n, info, x, y, scale)
	local bg = W.CARD_BG[info.type] or W.CARD_BG[SB.TYPE_OTHER]
	W.image(gui, W.ID.FLIGHT + 2 * n, x - CARD / 2 * scale, y - CARD / 2 * scale, bg, 1, Z + 1, nil, scale)
	W.image(gui, W.ID.FLIGHT + 2 * n + 1, x - ICON / 2 * scale, y - ICON / 2 * scale, info.sprite, 1, Z, nil, scale)
end

-- Draws the flights (after the panel, so its page buttons' places are known) and lights the
-- buttons of the pages that are blinking (for the next frame's drawing, see W.button).
function SB.draw_flights(gui, snap)
	local still = {}
	for _, f in ipairs(SB.flights) do
		local fx, fy = f.from[1], f.from[2]
		if f.from.slot then fx, fy = slot_centre(snap, f.from.slot) end
		local tx, ty, end_scale, key = landing(f, snap)
		if tx then
			if not f.frames then
				local d = math.sqrt((tx - fx) ^ 2 + (ty - fy) ^ 2)
				f.frames = math.max(MIN_FRAMES, math.min(MAX_FRAMES, math.ceil(d / SPEED)))
			end
			local t = (SB.frame - f.start) / f.frames
			if t >= 1 then
				if key then SB.ui.blinks[key] = SB.frame end
			else
				local e = 1 - (1 - t) * (1 - t)   -- fast at first, slowing down at the end
				draw_card(gui, f.n, SB.info(f.id), fx + (tx - fx) * e, fy + (ty - fy) * e, 1 + (end_scale - 1) * e)
				still[#still + 1] = f
			end
		end
	end
	SB.flights = still
	for key, start in pairs(SB.ui.blinks) do
		local k = SB.frame - start
		local spot = SB.ui.page_spots and SB.ui.page_spots[key]
		if k >= BLINKS * 2 * BLINK_FRAMES or not spot then
			SB.ui.blinks[key] = nil
		elseif math.floor(k / BLINK_FRAMES) % 2 == 0 then
			SB.ui.lit_next[spot.lit] = true
		end
	end
end

-- The inventory was closed: flights and blinking end.
function SB.flights_closed()
	SB.flights = {}
	SB.ui.blinks = {}
end
