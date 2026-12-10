-- Spellbook: what is drawn each frame while the inventory is open, in order: at the spell row
-- (spell_row.lua), the SPELLBOOK panel (panel.lua, with page_list.lua, list_view.lua and
-- search.lua) and stored spells flying to where they went (flights.lua).
--
-- The drawing tells the rest of the mod what is under the mouse, for the next frame's presses:
-- SB.mouse (the mouse in UI pixels), SB.hover_card (one of the spellbook's cards in the row),
-- SB.hover_ui (any of the spellbook's buttons, or the panel) and SB.hover_target (the page whose
-- button is under the mouse).

local W = SB.widgets

-- The mouse position in UI pixels (with its fraction): the mouse's place in the world against
-- the camera's, scaled from the world view to the UI. It is worked out the same way on every
-- game (chosen so that what is tried here is what every player has).
--
-- Not from InputGetMousePosOnScreen, as up to 1.3.0: that is in units of a 1280 x 720 screen
-- on most games (seen with the dev tools: 1279.67 at the right edge of a window 3840 wide)
-- but not on all. A player of 1.3.0 reported the mouse counted "in two different places", the
-- favourites' star answering at the second only, which is what other units give (another mod,
-- EZMouse, has a setting for the units for that reason).
--
-- The view: VIRTUAL_RESOLUTION_X world pixels across the UI's width, the same scale down, the
-- camera in the middle of a view VIRTUAL_RESOLUTION_X by _Y, moved by VIRTUAL_RESOLUTION_OFFSET_X
-- and _Y (-1 and -1). Measured against the position on the screen with the dev tools, on a game
-- where that is right: both scales 1.499 (640 / 427; scaled by 242 down, a marker centred on
-- the mouse sat about 1 below the game's cursor near the screen's top), 1.49 UI pixels to add
-- across and 0.13 to take off down, which is what the offsets come to this way round.
local function mouse_ui(gui)
	local sw = GuiGetScreenDimensions(gui)
	local wx, wy = DEBUG_GetMouseWorld()
	local cx, cy = GameGetCameraPos()
	local rw = tonumber(MagicNumbersGetValue("VIRTUAL_RESOLUTION_X")) or 427
	local rh = tonumber(MagicNumbersGetValue("VIRTUAL_RESOLUTION_Y")) or 242
	local ox = tonumber(MagicNumbersGetValue("VIRTUAL_RESOLUTION_OFFSET_X")) or -1
	local oy = tonumber(MagicNumbersGetValue("VIRTUAL_RESOLUTION_OFFSET_Y")) or -1
	local scale = sw / rw
	return (wx - cx + rw / 2 - ox) * scale, (wy - cy + rh / 2 + oy) * scale
end

function SB.draw_ui(gui, player)
	SB.hover_ui, SB.hover_target = nil, nil
	SB.ui.hot, SB.ui.hot_next = SB.ui.hot_next or {}, {}   -- buttons the game had under the mouse last frame, and this frame
	SB.ui.lit, SB.ui.lit_next = SB.ui.lit_next or {}, {}   -- buttons lit by an area standing for them (see W.button)
	local snap = SB.row_snapshot(player)
	if not snap then return end
	local sw, sh = GuiGetScreenDimensions(gui)
	SB.mouse = { mouse_ui(gui) }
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
