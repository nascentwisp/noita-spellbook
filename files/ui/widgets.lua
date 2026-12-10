-- Spellbook: what the drawing shares: the game's inventory positions, colours, layers, widget IDs,
-- and small drawing helpers (text, images, buttons, areas that tell where the mouse is).
--
-- Tooltips have no full stops; a second sentence goes on its own line.

SB.ui = SB.ui or {}             -- the drawing's own state (the panel's drag, the search box, ...)
SB.widgets = SB.widgets or {}
local W = SB.widgets

W.NON_INTERACTIVE = (GUI_OPTION and GUI_OPTION.NonInteractive) or 2
W.NO_SOUND = GUI_OPTION and GUI_OPTION.NoSound
W.HITBOX = "mods/spellbook/files/gfx/hit_area.png"   -- transparent, 18 x 18
W.HITBOX_SIZE = 18
W.WHITE_PIXEL = "data/debug/whitebox.png"   -- the game's own plain white image (as Advanced Spell Inventory uses)
W.LINE_H = 11                               -- height of a line of text, as the game reports it
W.TEXT_TOP, W.TEXT_INK = 2, 6               -- its letters start 2 below its top and are 6 tall (measured
                                            -- in a screenshot; g and p reach 1 lower)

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

-- Colours: buttons are dark grey, and the game's hover yellow while the mouse is on them; the
-- selected page is gold, and a box white while it is ticked. Text that only informs is dark grey.
W.GOLD  = { 1, 0.85, 0.4 }
W.AMBER = { 1, 0.7, 0.2 }      -- a favourite spell's star
W.DIM   = { 0.6, 0.6, 0.6 }
W.VIEW  = { 1, 1, 0.7 }        -- the game's own yellow for a button under the mouse (measured: 252, 252, 176)
W.LABEL = { 0.8, 0.8, 0.8 }    -- the grey of the inventory's own WANDS, ITEMS and SPELLS (measured: 200 of 255)
W.WHITE = { 1, 1, 1 }
W.TITLE_TINT = { 0.85, 0.6, 0.25 }   -- the panel's title bar: amber (a muted gold)
W.PANEL_BG = { 0, 0, 0 }      -- the panel's inside: black (see-through behind the page list, solid above it)
W.PANEL_EDGE = { 148 / 255, 128 / 255, 100 / 255 }   -- the tan of the panel's border, and of its dividers

-- Layers: lower z is drawn in front; negative values sit above the vanilla inventory. The game's
-- own tooltips are in front of layers down to -500 and behind -1000 (seen in play), so everything
-- here stays behind -500: the panel (down to Z_PANEL - 50, the flying spells) in front of the
-- spellbook's own drawing over the spell row. W.z is the layer text() and button() draw at when
-- none is given: Z_PANEL while the panel is drawn.
-- The panel's layer can be changed in the mod settings ("Panel layer (z-index)", for a player
-- whose other mods draw in front of the panel, or behind it): Z_PANEL is read from it each frame,
-- and everything of the panel's (and the flying spells) is drawn relative to it.
W.Z_HUD, W.Z_PANEL_USUAL = -300, -400
W.Z_PANEL = W.Z_PANEL_USUAL
W.z = W.Z_HUD
local Z_LIMIT = 100000   -- the setting's value counts up to this far from 0
-- Reads the setting: a whole number; anything else (empty, a lone "-") means the usual layer.
function W.read_panel_z()
	local z = tonumber(SB.setting("panel_z"))
	W.Z_PANEL = (z and z == math.floor(z) and math.abs(z) <= Z_LIMIT) and z or W.Z_PANEL_USUAL
end

-- Widget IDs. The game keys a widget's hover highlight to its ID, so an ID depends only on what
-- the widget is (a button, a slot, a page), never on how many widgets were drawn before it;
-- otherwise a change in the spell row would move the highlight to another button.
W.ID = {
	SHOW_UNOWNED = 102, FROM_HELD = 103, FROM_ALL = 104, SEARCH = 105, MERGE = 106, GROUP_USES = 107,
	ONLY_FAVES = 108,
	PANEL = 201, TITLE_BAR = 202, TITLE_LINE = 204,
	RESIZE_EDGE = 240,                  -- + 0..1: the panel's right and bottom edges, lit while the mouse is on them
	CURSOR_MARK = 242,                  -- the marker at the mouse where a press resizes or moves the panel
	SCROLL_TRACK = 244, SCROLL_THUMB = 245,   -- the page list's scroll bar
	COVER = 246,                        -- what hides the lines scrolled out of the page list's top
	FOCUS_EDGE = 248,                   -- + 0..3: the panel's border, brighter while it has focus
	DIVIDER = 252,                      -- the line above the page list
	ARROW_HIT = 206, ARROW = 230,       -- + 0..3: the title bar's arrow, its rows
	OPTIONS_HIT = 210, OPTIONS = 234,   -- + 0..1, + 0..2: the title bar's button for the options, its rows
	PAGE_PREV = 300, PAGE_NEXT = 320,   -- + type: the "<" and ">" of a line with too many pages
	SEARCH_FRAME = 340,                 -- + 1..4: the white frame around the search box
	SEARCH_CURSOR = 346,
	OPEN_SLOT = 364,                    -- the bookmark in the spell row's open slot
	DRAG_BG = 360, DRAG_ICON = 361,     -- the next copy drawn in the slot of a card being dragged
	PAGE_FIRST = 370, PAGE_LAST = 385,  -- + type: the "<<" and ">>" of a line with too many pages
	ROW_CARD = 400, ROW_ICON = 420,     -- + type: the card at the start of a line of the page list
	FIRST_NUM = 600, ROW_BUTTON = 620,  -- + type: a line's "0", and the button over its card
	PAGE_COUNT = 640,                   -- + type: the counter of a line with too many pages, while it is a button
	LIST_HIT = 700, TITLE_HIT = 720, SEARCH_HIT = 740,   -- + 0..19: see hit_area
	SEARCH_CLEAR_HIT = 760,             -- the "x" at the search box's right end
	SLOT_HITBOX = 1000, SLOT_FADED = 2000,               -- + slot
	STAR = 4000,                        -- + slot: the star in a slot's corner (a favourite spell)
	LOCK = 5000,                        -- + slot: the lock in a slot's corner (a spell not unlocked yet)
	FLIGHT = 3000,                      -- + 2 * n, + 1: a stored spell flying to where it went (flights.lua)
	MOUSE = 8000,                       -- + 0..99: the squares the mouse is looked for with (draw.lua), in a GUI of their own
	PAGE = 10000,                       -- + type * 1000 + page number
}

-- Helpers ------------------------------------------------------------------------------------

function W.text_width(gui, s)
	local w = GuiGetTextDimensions(gui, s)
	return w
end

-- Holding the mouse ---------------------------------------------------------------------------
-- A press on one of the panel's controls that are dragged (its title bar, an edge that resizes
-- it, the scroll bar) holds the mouse until the button is let go: SB.ui.grab = { kind = "move",
-- "resize" or "scroll", and what that control keeps for its drag }. One control holds it at a
-- time. While it is held, nothing else of the spellbook's reacts to the mouse (before this,
-- dragging the scroll bar lit the lines it passed over, showed the resize marker at the
-- panel's edge, and selected the page whose number it was let go over):
--   * no area has the mouse in it (W.mouse_in, W.hit_area, W.hovered);
--   * buttons are drawn as plain text, so the game doesn't light them up or click them, and
--     tooltips aren't drawn (W.tooltip);
--   * the control that holds the mouse draws itself from W.grabbed(its kind) and SB.mouse;
--   * when it lets go, the click the game then reports on a button under the mouse is ignored,
--     as after a dragged spell is let go (just_released, below).
function W.grab(kind, kept)
	kept.kind = kind
	SB.ui.grab = kept
end
-- What holds the mouse (kind: only if it is that control), or nil.
function W.grabbed(kind)
	local g = SB.ui.grab
	if g and (kind == nil or g.kind == kind) then return g end
	return nil
end
function W.let_go()
	SB.ui.grab = nil
	SB.drag_released = SB.frame
end

-- Whether the mouse is over the widget just drawn.
function W.hovered(gui)
	if SB.ui.grab then return false end
	local _, _, hovered = GuiGetPreviousWidgetInfo(gui)
	return hovered
end

-- A tooltip for the widget just drawn (the game shows it while the mouse is on that widget).
function W.tooltip(gui, title, text)
	if SB.ui.grab then return end
	GuiTooltip(gui, title, text or "")
end

-- Text that only shows.
function W.text(gui, x, y, s, color, z)
	GuiZSetForNextWidget(gui, z or W.z)
	GuiOptionsAddForNextWidget(gui, W.NON_INTERACTIVE)
	if color then GuiColorSetForNextWidget(gui, color[1], color[2], color[3], 1) end
	GuiText(gui, x, y, s)
end

-- Text the mouse can be over (for a tooltip): returns whether it is.
function W.label(gui, x, y, s, color, z)
	if SB.ui.grab then W.text(gui, x, y, s, color, z) return false end
	GuiZSetForNextWidget(gui, z or W.z)
	if color then GuiColorSetForNextWidget(gui, color[1], color[2], color[3], 1) end
	GuiText(gui, x, y, s)
	local hovered = W.hovered(gui)
	if hovered then SB.hover_ui = true end
	return hovered
end

-- A number in the game's small numbers font and grey, no shadow, like a card's uses count.
function W.small_number(gui, x, y, s, z)
	GuiZSetForNextWidget(gui, z)
	GuiOptionsAddForNextWidget(gui, W.NON_INTERACTIVE)
	GuiColorSetForNextWidget(gui, COUNT_COLOR[1], COUNT_COLOR[2], COUNT_COLOR[3], 1)
	GuiText(gui, x, y, s, 1, W.COUNT_FONT, true)
end

-- An image that only shows. scale_y: as scale_x if not given.
function W.image(gui, id, x, y, sprite, alpha, z, color, scale_x, scale_y)
	GuiZSetForNextWidget(gui, z or W.z)
	GuiOptionsAddForNextWidget(gui, W.NON_INTERACTIVE)
	if color then GuiColorSetForNextWidget(gui, color[1], color[2], color[3], 1) end
	if scale_y then
		GuiImage(gui, id, x, y, sprite, alpha, scale_x, scale_y)
	else
		GuiImage(gui, id, x, y, sprite, alpha, scale_x or 1)
	end
end

-- A filled rectangle: the white pixel image, scaled to it.
function W.rect(gui, id, x, y, w, h, alpha, z, color)
	local size = GuiGetImageDimensions(gui, W.WHITE_PIXEL, 1) or 20
	W.image(gui, id, x, y, W.WHITE_PIXEL, alpha, z, color, w / size, h / size)
end

-- A transparent area that tells when the mouse is over it; returns whether it is. The game
-- counts an image as under the mouse within a square as wide as it is drawn, whatever its height
-- scale (seen in play: a transparent image drawn 98 x 11 over the search box counted as under the
-- mouse 85 below it), so the area is made of squares as big as its shorter side, overlapping at
-- the end (IDs id, id + 1, ...). tip: a tooltip for it ({ title, text }), on every square.
function W.hit_area(gui, id, x, y, w, h, z, tip)
	local size = math.min(w, h)
	if size <= 0 or SB.ui.grab then return false end
	local n = math.ceil(math.max(w, h) / size - 0.001)
	local over = false
	for i = 0, n - 1 do
		local sx, sy = x, y
		if w >= h then sx = math.min(x + i * size, x + w - size) else sy = math.min(y + i * size, y + h - size) end
		GuiZSetForNextWidget(gui, z)
		if W.NO_SOUND then GuiOptionsAddForNextWidget(gui, W.NO_SOUND) end
		GuiImage(gui, id + i, sx, sy, W.HITBOX, 1, size / W.HITBOX_SIZE, size / W.HITBOX_SIZE)
		if W.hovered(gui) then over = true end
		if tip then W.tooltip(gui, tip[1], tip[2]) end
	end
	return over
end

-- Letting go of a dragged spell over a button isn't a click on it: the game reports one (seen in
-- play), so clicks are ignored for 2 frames after such a release, and after one of the panel's
-- controls lets go of the mouse (W.let_go).
local function just_released() return SB.drag_released ~= nil and SB.frame - SB.drag_released <= 2 end

-- Whether the mouse (SB.mouse, UI pixels) is in an area. Worked out from the mouse's position,
-- not from the game's hover report, so of areas that touch exactly one holds the mouse (the game
-- counted two touching transparent images as both under the mouse at their shared edge, and an
-- image behind a button as not under it while the button was; seen in play). In no area while one
-- of the panel's controls holds the mouse.
function W.mouse_in(x, y, w, h)
	local m = SB.mouse
	return m ~= nil and not SB.ui.grab and m[1] >= x and m[1] < x + w and m[2] >= y and m[2] < y + h
end

-- A text button. Returns clicked, hovered. color is the button's colour, except in gold: while the
-- game has the mouse on it (known from the previous frame) it is asked for in white, as the game
-- then draws it in its hover yellow (seen in play), and white keeps that yellow at full
-- brightness; while it is only lit (SB.ui.lit: the mouse in an area that stands for it, not on its
-- text), it is drawn in that same yellow, so it looks the same either way.
-- plain: drawn as plain text this frame, in the same place (lit in the same way), and not a
-- button: neither clicked nor hovered. The game takes a line of text to be 11 tall, and the
-- mouse to be on a button a little past that, so of two buttons closer together than that it
-- has the mouse on both where they meet: the upper one lit up, and a click went to both (seen
-- in play). So where buttons are that close, each has rows of its own, and is plain while the
-- mouse is on the panel but not on those rows (the panel's boxes, and View.plain for the page
-- list).
function W.button(gui, id, x, y, label, color, plain)
	if SB.ui.grab then W.text(gui, x, y, label, color) return false, false end
	if color ~= W.GOLD then
		if SB.ui.hot and SB.ui.hot[id] and not plain then color = W.WHITE
		elseif SB.ui.lit and SB.ui.lit[id] then color = W.VIEW end
	end
	if plain then W.text(gui, x, y, label, color) return false, false end
	GuiZSetForNextWidget(gui, W.z)
	if color then GuiColorSetForNextWidget(gui, color[1], color[2], color[3], 1) end
	local clicked = GuiButton(gui, id, x, y, label) and not just_released()
	local hovered = W.hovered(gui)
	if hovered then SB.hover_ui = true; SB.ui.hot_next[id] = true end
	return clicked, hovered
end

-- A transparent button over 18 x 18 pixels (a card's picture). Returns clicked, hovered.
function W.hitbox_button(gui, id, x, y, z)
	if SB.ui.grab then return false, false end
	GuiZSetForNextWidget(gui, z)
	if W.NO_SOUND then GuiOptionsAddForNextWidget(gui, W.NO_SOUND) end
	local clicked = GuiImageButton(gui, id, x, y, "", W.HITBOX) and not just_released()
	local hovered = W.hovered(gui)
	if hovered then SB.hover_ui = true; SB.ui.hot_next[id] = true end
	return clicked, hovered
end
