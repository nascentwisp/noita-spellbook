-- Spellbook: what its drawing adds to the panel kit's helpers (SB.widgets, from
-- files/kit/widgets.lua: colours, layers, text, images, buttons, areas that tell where the
-- mouse is): the game's inventory positions, a spell card's look, and the widget IDs of what
-- the spellbook draws itself.

local W = SB.widgets

-- The game's spell row, in UI pixels (640 x 360), measured from screenshots: the first slot's box,
-- the distance between slots, and a slot box's size.
W.ROW_X, W.ROW_Y, W.PITCH, W.SLOT_BOX = 191, 21, 20, 18
-- A slot of the row's box (top-left), from the row's size (snap.sx: slots across).
function W.slot_pos(snap, slot)
	local i = slot - 1
	return W.ROW_X + (i % snap.sx) * W.PITCH, W.ROW_Y + math.floor(i / snap.sx) * W.PITCH
end
-- A card's background, by spell type (the game's own; 20 x 20, drawn 1 up and left of the slot box)
W.CARD_BG = {}
for t, name in pairs({ [0] = "projectile", "static_projectile", "modifier", "draw_many", "material", "other", "utility", "passive" }) do
	W.CARD_BG[t] = "data/ui_gfx/inventory/item_bg_" .. name .. ".png"
end
-- The game's font for a card's uses count (data/fonts/font_small_numbers.xml: white digits 4
-- wide, the last column blank, 6 tall), and the grey the game draws it in (measured: 218, 210, 207)
W.COUNT_FONT = "data/fonts/font_small_numbers.xml"
W.COUNT_DIGIT_W, W.COUNT_DIGIT_H = 4, 6
local COUNT_COLOR = { 0.85, 0.82, 0.81 }

W.AMBER = { 1, 0.7, 0.2 }      -- a favourite spell's star (the kit has the other colours: the selected page is its gold)

-- Widget IDs. Every one is in the one table, W.ID: the panel's own are the kit's
-- (files/kit/widgets.lua, which says why an ID depends only on what the widget is), and these
-- are the spellbook's, with other numbers (tests/widgets.lua checks that no two are the same).
for name, id in pairs({
	SHOW_UNOWNED = 102, FROM_HELD = 103, FROM_ALL = 104, MERGE = 106, GROUP_USES = 107,
	ONLY_FAVES = 108,
	PAGE_PREV = 300, PAGE_NEXT = 320,   -- + type: the "<" and ">" of a line with too many pages
	OPEN_SLOT = 364,                    -- the bookmark in the spell row's open slot
	DRAG_BG = 360, DRAG_ICON = 361,     -- the next copy drawn in the slot of a card being dragged
	PAGE_FIRST = 370, PAGE_LAST = 385,  -- + type: the "<<" and ">>" of a line with too many pages
	ROW_CARD = 400, ROW_ICON = 420,     -- + type: the card at the start of a line of the page list
	FIRST_NUM = 600, ROW_BUTTON = 620,  -- + type: a line's "0", and the button over its card
	PAGE_COUNT = 640,                   -- + type: the counter of a line with too many pages, while it is a button
	SLOT_HITBOX = 1000, SLOT_FADED = 2000,               -- + slot
	STAR = 4000,                        -- + slot: the star in a slot's corner (a favourite spell)
	LOCK = 5000,                        -- + slot: the lock in a slot's corner (a spell not unlocked yet)
	FLIGHT = 3000,                      -- + 2 * n, + 1: a stored spell flying to where it went (flights.lua)
	PAGE = 10000,                       -- + type * 1000 + page number
}) do
	W.ID[name] = id
end

-- A number in the game's small numbers font and grey, no shadow, like a card's uses count.
function W.small_number(gui, x, y, s, z)
	GuiZSetForNextWidget(gui, z)
	GuiOptionsAddForNextWidget(gui, W.NON_INTERACTIVE)
	GuiColorSetForNextWidget(gui, COUNT_COLOR[1], COUNT_COLOR[2], COUNT_COLOR[3], 1)
	GuiText(gui, x, y, s, 1, W.COUNT_FONT, true)
end
