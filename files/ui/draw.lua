-- Spellbook: what is drawn each frame while the inventory is open, in order: at the spell row
-- (spell_row.lua), the SPELLBOOK panel (panel.lua, with page_list.lua, list_view.lua and
-- search.lua) and stored spells flying to where they went (flights.lua).
--
-- The drawing tells the rest of the mod what is under the mouse, for the next frame's presses:
-- SB.mouse (the mouse in UI pixels), SB.hover_card (one of the spellbook's cards in the row),
-- SB.hover_ui (any of the spellbook's buttons, or the panel) and SB.hover_target (the page whose
-- button is under the mouse).

local W = SB.widgets

-- The mouse position in UI pixels (with its fraction), found from the game's own answer to "is
-- the mouse on this square": a square that holds the screen and 4096 around it (a drag may
-- leave the window), then the quarter of it the mouse is on, and so on down to squares 1/32
-- wide. So it is where the game itself has the mouse, the same as for its buttons and the
-- cards, on every game and screen (chosen so that what is tried here is what every player
-- has). About 45 transparent squares a frame, in a GUI of their own, in front of everything;
-- nil with the mouse further off than that.
--
-- Not from InputGetMousePosOnScreen, as up to 1.3.0: that is in units of a 1280 x 720 screen
-- on most games (seen with the dev tools: 1279.67 at the right edge of a window 3840 wide) but
-- not on all. A player of 1.3.0 reported the mouse counted "in two different places", the
-- favourites' star answering at the second only, which is what other units give (another mod,
-- EZMouse, has a setting for the units for that reason). Nor from the mouse's place in the
-- world against the camera's: that is right while the screen is at rest and up to 12 off
-- while it shakes (measured with the dev tools against squares the game was asked about).
--
-- Measured the same way, the place found here was never more than half the last square from
-- the position on the screen, on a game where that is right; a square 2 away from the mouse
-- was never answered as under it.
local FIRST, FINEST = 8192, 1 / 32   -- the first square's width (from -4096 to 4096 both ways) and the last's
local Z_MOUSE = -1000000
local mouse_gui = nil

local function mouse_on(id, x, y, size)
	GuiZSetForNextWidget(mouse_gui, Z_MOUSE)
	GuiImage(mouse_gui, id, x, y, W.HITBOX, 1, size / W.HITBOX_SIZE, size / W.HITBOX_SIZE)
	local _, _, hovered = GuiGetPreviousWidgetInfo(mouse_gui)
	return hovered
end

-- The squares' GUI starts a frame every frame the mod's own does (SB.run_frame), also with the
-- inventory closed, when no square is drawn. A GUI whose frame isn't started keeps what it
-- drew last: seen in play, with the first square left under the mouse a left click did
-- nothing while the inventory was closed (no wand fired).
function SB.start_mouse_frame()
	if mouse_gui ~= nil then GuiStartFrame(mouse_gui) end
end

local function mouse_ui()
	if mouse_gui == nil then
		mouse_gui = GuiCreate()
		GuiStartFrame(mouse_gui)
	end
	local size = FIRST
	local x, y = -FIRST / 2, -FIRST / 2
	if not mouse_on(W.ID.MOUSE, x, y, size) then return nil end
	local id = W.ID.MOUSE
	while size > FINEST do
		local half, found = size / 2, false
		-- (the lower right quarter first: the game has the mouse on both of two squares that
		-- touch, where they meet, and a point there belongs to the one it is the corner of)
		for quarter = 3, 0, -1 do
			id = id + 1
			local qx, qy = x + (quarter % 2) * half, y + math.floor(quarter / 2) * half
			if not found and mouse_on(id, qx, qy, half) then x, y, found = qx, qy, true end
		end
		if not found then return nil end
		size = half
	end
	return x, y
end

function SB.draw_ui(gui, player)
	SB.hover_ui, SB.hover_target = nil, nil
	SB.ui.hot, SB.ui.hot_next = SB.ui.hot_next or {}, {}   -- buttons the game had under the mouse last frame, and this frame
	SB.ui.lit, SB.ui.lit_next = SB.ui.lit_next or {}, {}   -- buttons lit by an area standing for them (see W.button)
	local snap = SB.row_snapshot(player)
	if not snap then return end
	local sw, sh = GuiGetScreenDimensions(gui)
	-- (off the screen: where it was last; before it was ever on it, far off)
	local mx, my = mouse_ui()
	if mx then SB.mouse = { mx, my } elseif not SB.mouse then SB.mouse = { -10000, -10000 } end
	W.read_panel_z()
	SB.draw_spell_row(gui, player, snap)
	SB.draw_panel(gui, player, sw, sh)
	SB.draw_flights(gui, snap)
end

-- The inventory was closed (see SB.inventory_closed): the drawing's own state is forgotten. A drag
-- of the panel ends, and the search box gives the keyboard back.
function SB.ui_closed()
	SB.ui.hot, SB.ui.hot_next, SB.ui.lit, SB.ui.lit_next = nil, nil, nil, nil
	SB.ui.search_focus = false
	SB.ui.grab, SB.ui.panel_focus = nil, nil
	SB.ui.star_press = nil
	SB.flights_closed()
end
