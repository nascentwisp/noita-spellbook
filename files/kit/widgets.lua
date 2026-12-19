-- The panel kit: what the drawing shares: colours, layers, the panel's widget IDs, and small
-- drawing helpers (text, images, buttons, areas that tell where the mouse is).
--
-- Tooltips have no full stops; a second sentence goes on its own line.

local H = KIT_HOST

H.ui = H.ui or {}             -- the drawing's own state (the panel's drag, the search box, ...)
H.widgets = H.widgets or {}
local W = H.widgets

-- The game's widget options, as data/scripts/lib/utilities.lua numbers them (GUI_OPTION), which a
-- mod has only if it loads that file: the numbers themselves otherwise. (NoSound was nil without
-- it, seen in play: a quiet button clicked as the game's do.)
W.NON_INTERACTIVE = (GUI_OPTION and GUI_OPTION.NonInteractive) or 2
W.NO_SOUND = (GUI_OPTION and GUI_OPTION.NoSound) or 47
W.HITBOX = H.kit.gfx .. "hit_area.png"      -- transparent, 18 x 18
W.HITBOX_SIZE = 18
W.WHITE_PIXEL = "data/debug/whitebox.png"   -- the game's own plain white image (as Advanced Spell Inventory uses)
W.LINE_H = 11                               -- height of a line of text, as the game reports it
W.TEXT_TOP, W.TEXT_INK = 2, 6               -- its letters start 2 below its top and are 6 tall (measured
                                            -- in a screenshot; g and p reach 1 lower)

-- Colours: buttons are dark grey, and the game's hover yellow while the mouse is on them; what
-- is selected is gold, and a box white while it is ticked. Text that only informs is dark grey.
W.GOLD  = { 1, 0.85, 0.4 }
W.DIM   = { 0.6, 0.6, 0.6 }
W.VIEW  = { 1, 1, 0.7 }        -- the game's own yellow for a button under the mouse (measured: 252, 252, 176)
W.LABEL = { 0.8, 0.8, 0.8 }    -- the grey of the inventory's own WANDS, ITEMS and SPELLS (measured: 200 of 255)
W.WHITE = { 1, 1, 1 }
W.TITLE_TINT = { 0.85, 0.6, 0.25 }   -- the panel's title bar: amber (a muted gold)
W.PANEL_BG = { 0, 0, 0 }      -- the panel's inside: black (see-through behind the list, solid above it)
W.PANEL_EDGE = { 148 / 255, 128 / 255, 100 / 255 }   -- the tan of the panel's border, and of its dividers

-- Layers: lower z is drawn in front; negative values sit above the vanilla inventory. The game's
-- own tooltips are in front of layers down to -500 and behind -1000 (seen in play), so everything
-- here stays behind -500: the panel (and what a mod draws in front of it, down to Z_PANEL - 50)
-- in front of what a mod draws over the inventory, at Z_HUD. W.z is the layer text() and
-- button() draw at when none is given: Z_PANEL while the panel is drawn.
-- The panel's layer can be changed in the mod settings ("Panel layer (z-index)", for a player
-- whose other mods draw in front of the panel, or behind it): Z_PANEL is read from it each frame,
-- and everything of the panel's is drawn relative to it.
W.Z_HUD, W.Z_PANEL_USUAL = -300, -400
W.Z_PANEL = W.Z_PANEL_USUAL
-- The panel's box as the panel appears (see files/kit/panel.lua): how far a frame takes it,
-- the game's own number for its wand panels, and the most it is then larger than its size,
-- across and down (a half of it on each side).
W.APPEAR_STEP, W.APPEAR_MOST = 0.07, 8
W.z = W.Z_HUD
local Z_LIMIT = 100000   -- the setting's value counts up to this far from 0
-- Reads the setting: a whole number; anything else (empty, a lone "-") means the usual layer.
function W.read_panel_z()
	local z = tonumber(H.setting("panel_z"))
	W.Z_PANEL = (z and z == math.floor(z) and math.abs(z) <= Z_LIMIT) and z or W.Z_PANEL_USUAL
end

-- Widget IDs. The game keys a widget's hover highlight to its ID, so an ID depends only on what
-- the widget is (a button, a line, a box), never on how many widgets were drawn before it;
-- otherwise a change in what is drawn would move the highlight to another button.
-- These are the panel's own. A mod adds the IDs of what it draws itself to this one table, with
-- other numbers (the panel's are 105, 201 to 256, 340 to 348 and 30000 to 32999).
W.ID = {
	SEARCH = 105,
	PANEL = 201, TITLE_BAR = 202, TITLE_LINE = 204,
	RESIZE_EDGE = 240,                  -- + 0..1: the panel's right and bottom edges, lit while the mouse is on them
	CURSOR_MARK = 242,                  -- the marker at the mouse where a press resizes or moves the panel
	SCROLL_TRACK = 244, SCROLL_THUMB = 245,   -- the list's scroll bar
	COVER = 246,                        -- what hides the lines scrolled out of the list's top
	FOCUS_EDGE = 248,                   -- + 0..3: the panel's border, brighter while it has focus
	DIVIDER = 252,                      -- the line above the list
	OPTIONS_DIVIDER = 253,              -- the line above the options, under a mod's own part
	APPEAR_FADE = 254,                  -- the game's fade-in the panel appears with (no widget)
	BOTTOM_COVER = 255,                 -- what is behind a mod's own part under the list
	BOTTOM_DIVIDER = 256,               -- the line between the list and that part
	ARROW_HIT = 206, ARROW = 230,       -- + 0..3: the title bar's arrow, its rows
	OPTIONS_HIT = 210, OPTIONS = 234,   -- + 0..1, + 0..2: the title bar's button for the options, its rows
	SEARCH_FRAME = 340,                 -- + 1..4: the white frame around the search box
	SEARCH_CURSOR = 346,
	SEARCH_CLEAR_HIT = 348,             -- the "x" at the search box's right end
	-- (+ 0..999 each, a number for each square of the area: see hit_area. A title bar or a
	-- search box as wide as the screen has more squares than twenty, which is what each had
	-- room for before: the numbers after ran into the next area's)
	LIST_HIT = 30000, TITLE_HIT = 31000, SEARCH_HIT = 32000,
}

-- Helpers ------------------------------------------------------------------------------------

function W.text_width(gui, s)
	local w = GuiGetTextDimensions(gui, s)
	return w
end

-- Holding the mouse ---------------------------------------------------------------------------
-- A press on one of the panel's controls that are dragged (its title bar, an edge that resizes
-- it, the scroll bar) holds the mouse until the button is let go: H.ui.grab = { kind = "move",
-- "resize" or "scroll", and what that control keeps for its drag }. One control holds it at a
-- time. While it is held, nothing else of the mod's reacts to the mouse (before this,
-- dragging the scroll bar lit the lines it passed over, showed the resize marker at the
-- panel's edge, and clicked the button it was let go over):
--   * no area has the mouse in it (W.mouse_in, W.hit_area, W.hovered);
--   * buttons are drawn as plain text, so the game doesn't light them up or click them, and
--     tooltips aren't drawn (W.tooltip);
--   * the control that holds the mouse draws itself from W.grabbed(its kind) and H.mouse;
--   * when it lets go, the click the game then reports on a button under the mouse is ignored,
--     as after a dragged spell is let go (just_released, below).
function W.grab(kind, kept)
	kept.kind = kind
	H.ui.grab = kept
end
-- What holds the mouse (kind: only if it is that control), or nil.
function W.grabbed(kind)
	local g = H.ui.grab
	if g and (kind == nil or g.kind == kind) then return g end
	return nil
end
function W.let_go()
	H.ui.grab = nil
	H.drag_released = H.frame
end

-- Whether the mouse is over the widget just drawn.
function W.hovered(gui)
	if H.ui.grab then return false end
	local _, _, hovered = GuiGetPreviousWidgetInfo(gui)
	return hovered
end

-- A tooltip for the widget just drawn (the game shows it while the mouse is on that widget).
function W.tooltip(gui, title, text)
	if H.ui.grab then return end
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
	if H.ui.grab then W.text(gui, x, y, s, color, z) return false end
	GuiZSetForNextWidget(gui, z or W.z)
	if color then GuiColorSetForNextWidget(gui, color[1], color[2], color[3], 1) end
	GuiText(gui, x, y, s)
	local hovered = W.hovered(gui)
	if hovered then H.hover_ui = true end
	return hovered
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

-- A sound of the game's interface (its ui.bank: "button_click", "item_move_success", ...), or
-- with bank given that bank's event, played where the camera is. Only for a mod that asks for
-- them (H.ui_sounds = true): a panel without stays silent. The kit's own: the game's click on
-- the search box (clicked into, cleared) and the options button, and the inventory's opening and
-- closing sounds on the collapse arrow (expanding, collapsing).
function W.sound(event, bank)
	if not H.ui_sounds then return end
	local cx, cy = GameGetCameraPos()
	GamePlaySound(bank or "data/audio/Desktop/ui.bank", bank and event or ("ui/" .. event), cx, cy)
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
	if size <= 0 or H.ui.grab then return false end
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
-- play), so clicks are ignored for 2 frames after such a release (the mod notes it in
-- H.drag_released), and after one of the panel's controls lets go of the mouse (W.let_go).
local function just_released() return H.drag_released ~= nil and H.frame - H.drag_released <= 2 end

-- Whether the mouse (H.mouse, UI pixels) is in an area. Worked out from the mouse's position,
-- not from the game's hover report, so of areas that touch exactly one holds the mouse (the game
-- counted two touching transparent images as both under the mouse at their shared edge, and an
-- image behind a button as not under it while the button was; seen in play). In no area while one
-- of the panel's controls holds the mouse.
function W.mouse_in(x, y, w, h)
	local m = H.mouse
	return m ~= nil and not H.ui.grab and m[1] >= x and m[1] < x + w and m[2] >= y and m[2] < y + h
end

-- A text button. Returns clicked, hovered. color is the button's colour, except in gold: while the
-- game has the mouse on it (known from the previous frame) it is asked for in white, as the game
-- then draws it in its hover yellow (seen in play), and white keeps that yellow at full
-- brightness; while it is only lit (H.ui.lit: the mouse in an area that stands for it, not on its
-- text), it is drawn in that same yellow, so it looks the same either way.
-- plain: drawn as plain text this frame, in the same place (lit in the same way), and not a
-- button: neither clicked nor hovered. The game takes a line of text to be 11 tall, and the
-- mouse to be on a button a little past that, so of two buttons closer together than that it
-- has the mouse on both where they meet: the upper one lit up, and a click went to both (seen
-- in play). So where buttons are that close, each has rows of its own, and is plain while the
-- mouse is on the panel but not on those rows (the panel's boxes, and View.plain for the
-- list).
-- quiet: without the game's own click (for a button whose clicks the mod sounds itself, over an
-- area larger than its text).
function W.button(gui, id, x, y, label, color, plain, quiet)
	if H.ui.grab then W.text(gui, x, y, label, color) return false, false end
	if color ~= W.GOLD then
		if H.ui.hot and H.ui.hot[id] and not plain then color = W.WHITE
		elseif H.ui.lit and H.ui.lit[id] then color = W.VIEW end
	end
	if plain then W.text(gui, x, y, label, color) return false, false end
	GuiZSetForNextWidget(gui, W.z)
	if color then GuiColorSetForNextWidget(gui, color[1], color[2], color[3], 1) end
	if quiet and W.NO_SOUND then GuiOptionsAddForNextWidget(gui, W.NO_SOUND) end
	local clicked = GuiButton(gui, id, x, y, label) and not just_released()
	local hovered = W.hovered(gui)
	if hovered then H.hover_ui = true; H.ui.hot_next[id] = true end
	return clicked, hovered
end

-- A transparent button over 18 x 18 pixels. Returns clicked, hovered.
function W.hitbox_button(gui, id, x, y, z)
	if H.ui.grab then return false, false end
	GuiZSetForNextWidget(gui, z)
	if W.NO_SOUND then GuiOptionsAddForNextWidget(gui, W.NO_SOUND) end
	local clicked = GuiImageButton(gui, id, x, y, "", W.HITBOX) and not just_released()
	local hovered = W.hovered(gui)
	if hovered then H.hover_ui = true; H.ui.hot_next[id] = true end
	return clicked, hovered
end
