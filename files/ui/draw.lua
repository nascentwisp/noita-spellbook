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
-- is on the screen, scaled to the UI's size. That report is in units of the game's internal
-- size (config.xml's internal_size_w and _h: 1280 x 720 unless a player changed it, as guides
-- for wide screens say to), whatever the window's size, fullscreen or not (seen with the dev
-- tools: 1279.67 at the right edge of a window 3840 wide). The internal size is what a new GUI
-- gives as the screen's size before its first frame (1280 x 720 here, 640 x 360 after: seen
-- with the dev tools; other mods read it so, Penman and Wand Editor among them). It is read
-- each time the inventory is opened.
--
-- Up to 1.3.0 the units were taken to be 1280 x 720 on every game, and a player reported the
-- mouse counted "in two different places", the favourites' star answering at the second only.
-- Tried in between and measured with the dev tools, against squares the game was asked whether
-- the mouse was on: the mouse's place in the world against the camera's is up to 12 off while
-- the screen shakes; asking the game about squares finds the mouse exactly, but a square under
-- the mouse takes the left click from the game (no wand fired). The position on the screen was
-- under the mouse in every frame.
--
-- On a build of the game without that function, as Spell Lab Shugged does: the mouse's place in
-- the world against the camera's (VIRTUAL_RESOLUTION_X world pixels across the UI's width, the
-- same scale down, the view moved by VIRTUAL_RESOLUTION_OFFSET_X and _Y: measured at rest, to
-- 0.14 of a UI pixel).
local units = nil   -- { w, h }: the size of the screen the mouse's position is reported in

local function screen_units()
	if not units then
		local fresh = GuiCreate()
		local w, h = GuiGetScreenDimensions(fresh)
		GuiDestroy(fresh)
		units = { (w and w > 0) and w or 1280, (h and h > 0) and h or 720 }
		if SB.ui.units_logged ~= units[1] .. " x " .. units[2] then
			SB.ui.units_logged = units[1] .. " x " .. units[2]
			SB.log("the mouse's position on the screen is in units of a screen " .. SB.ui.units_logged)
		end
	end
	return units[1], units[2]
end

local function mouse_ui(gui)
	local sw, sh = GuiGetScreenDimensions(gui)
	if InputGetMousePosOnScreen then
		local uw, uh = screen_units()
		local mx, my = InputGetMousePosOnScreen()
		return mx * sw / uw, my * sh / uh
	end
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
	units = nil
	SB.flights_closed()
end
