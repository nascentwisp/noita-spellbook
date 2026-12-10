-- Spellbook: what is drawn each frame while the inventory is open, in order: at the spell row
-- (spell_row.lua), the SPELLBOOK panel (panel.lua, with page_list.lua, list_view.lua and
-- search.lua) and stored spells flying to where they went (flights.lua).
--
-- The drawing tells the rest of the mod what is under the mouse, for the next frame's presses:
-- SB.mouse (the mouse in UI pixels), SB.hover_card (one of the spellbook's cards in the row),
-- SB.hover_ui (any of the spellbook's buttons, or the panel) and SB.hover_target (the page whose
-- button is under the mouse).

local W = SB.widgets

-- The mouse position in UI pixels (with its fraction): the game's own report of where the mouse
-- is on the screen, which is in units of a 1280 x 720 screen whatever the window's size (seen
-- with the dev tools: 1279.67 at the right edge of a window 3840 wide), scaled to the UI's size.
--
-- Not on every game, though: a player of 1.3.0 reported the mouse counted "in two different
-- places", the favourites' star answering at the second only, which is what a screen in other
-- units gives (another mod, EZMouse, has a setting for the units for that reason). The mouse's
-- position in the world, relative to the camera, scaled from the world view to the UI, doesn't
-- depend on those units, but is less exact (seen with the dev tools: 1.5 UI pixels off at a
-- quarter of the screen from its middle). So it is used to check the first: where the two are
-- more than MOUSE_APART apart for MOUSE_FRAMES frames running, with the camera at rest and the
-- mouse on the screen, the world's is used from then on (SB.ui.mouse_by_world, until the game
-- is started again). It is also what a build of the game without the first function has, as
-- Spell Lab Shugged does.
--
-- The world view's scale is the same across and down (the view shown is 240 world pixels tall,
-- not the 242 of VIRTUAL_RESOLUTION_Y: scaled by that, a marker centred on the mouse sat about
-- 1 below the game's cursor near the screen's top, seen in a screenshot).
local SCREEN_W, SCREEN_H = 1280, 720
local MOUSE_APART, MOUSE_FRAMES = 6, 10
local last_cam, apart = nil, 0

local function mouse_ui(gui)
	local sw, sh = GuiGetScreenDimensions(gui)
	local wx, wy = DEBUG_GetMouseWorld()
	local cx, cy = GameGetCameraPos()
	local scale = sw / (tonumber(MagicNumbersGetValue("VIRTUAL_RESOLUTION_X")) or 427)
	local by_world_x, by_world_y = (wx - cx) * scale + sw * 0.5, (wy - cy) * scale + sh * 0.5
	if not InputGetMousePosOnScreen or SB.ui.mouse_by_world then return by_world_x, by_world_y end
	local mx, my = InputGetMousePosOnScreen()
	local x, y = mx * sw / SCREEN_W, my * sh / SCREEN_H
	local at_rest = last_cam ~= nil and math.abs(cx - last_cam[1]) < 0.5 and math.abs(cy - last_cam[2]) < 0.5
	last_cam = { cx, cy }
	if at_rest and by_world_x >= 2 and by_world_x <= sw - 2 and by_world_y >= 2 and by_world_y <= sh - 2 then
		if math.abs(x - by_world_x) > MOUSE_APART or math.abs(y - by_world_y) > MOUSE_APART then
			apart = apart + 1
			if apart >= MOUSE_FRAMES then
				SB.ui.mouse_by_world = true
				SB.log(string.format("the mouse's position on the screen (%.1f, %.1f, taken as of 1280 x 720: %.1f, %.1f of the interface's %.0f x %.0f) "
					.. "isn't where its place in the world puts it (%.1f, %.1f): this screen's units are others; the place in the world is used from now on",
					mx, my, x, y, sw, sh, by_world_x, by_world_y))
				return by_world_x, by_world_y
			end
		else
			apart = 0
		end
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
