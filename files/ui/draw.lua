-- Spellbook: what is drawn each frame while the inventory is open, in order: at the spell row
-- (spell_row.lua), the SPELLBOOK panel (the panel kit's, files/kit/panel.lua, with what
-- panel.lua and page_list.lua give it) and stored spells flying to where they went (flights.lua).
--
-- The drawing tells the rest of the mod what is under the mouse, for the next frame's presses:
-- SB.mouse (the mouse in UI pixels) and SB.hover_ui (any of the spellbook's buttons, or the
-- panel), both the kit's (files/kit/mouse.lua has how the mouse is found); SB.hover_card (one
-- of the spellbook's cards in the row) and SB.hover_target (the page whose button is under the
-- mouse).

local W = SB.widgets

function SB.draw_ui(gui, player)
	SB.hover_target = nil
	SB.start_ui_frame()
	local snap = SB.row_snapshot(player)
	if not snap then return end
	local sw, sh = GuiGetScreenDimensions(gui)
	SB.read_mouse(gui)
	W.read_panel_z()
	SB.draw_spell_row(gui, player, snap)
	SB.draw_panel(gui, player, sw, sh)
	SB.draw_flights(gui, snap)
end

-- The inventory was closed (see SB.inventory_closed): the drawing's own state is forgotten. A drag
-- of the panel ends, and the search box gives the keyboard back (the kit's part); a press on
-- a star is forgotten and the flights end.
function SB.ui_closed()
	SB.kit_ui_closed()
	SB.ui.star_press = nil
	SB.flights_closed()
end
