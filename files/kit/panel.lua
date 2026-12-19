-- The panel kit: the panel: a title bar to drag it by (with an arrow that collapses the panel
-- to it, and a button that hides its options; a fixed panel's has neither), then a part of the
-- mod's own if it has one,
-- then its options: the search box and the mod's
-- boxes; under them another part of the mod's own if it has one, and the mod's list, down to
-- the panel's border (or to a part of the mod's own under it, if it has one). This file has the panel
-- itself: its place and size, resizing, the title bar, the boxes and the background. The
-- search box is in search.lua, the list's view in list_view.lua.
--
-- What the panel holds is the mod's to say, once, with H.set_panel(parts):
--   usual = { right, top, text_w, lines }   its usual place and size: where its border ends on
--                                           the right, its top, how wide the text beside a
--                                           line's picture is, how many lines it has room for
--   or usual = { margin, top }              its usual place and size by the screen's: its
--                                           border margin from the screen's left, right and
--                                           bottom edges (on the right with the scroll
--                                           bar's gutter when the list scrolls), its top at top;
--                                           optional x, y, w, h: its area's left, top, width
--                                           and height given outright, each in place of the
--                                           margin's (the width without the gutter). A
--                                           fixed panel is put just so, partly off the
--                                           screen too (a margin of -2: its border just off
--                                           the screen's edges)
--   fixed = true                            optional: the panel stays as the mod puts it: in
--                                           its usual place and size (no kept ones are read),
--                                           not dragged, not resized, not collapsed (its title
--                                           bar has no arrow and no button for the options),
--                                           its options always shown, and no line under a
--                                           part of the mod's own
--   options_inside = true                   optional: showing the options leaves the panel's
--                                           height as it is, and the list is shorter by
--                                           them (without it the panel is taller by them,
--                                           and the list as tall either way)
--   filter = { text = function() end, set = function(player, text) end }
--                                           the search box's text, and what takes a change of it.
--                                           Optional: shown = function() end: while that is
--                                           false there is no search box (and it gives back
--                                           the keyboard); last = true: the search box is
--                                           under the boxes, not above them
--   boxes = { { id, name, on = function() end, set = function(player, on) end }, ... }
--                                           the boxes, from the top: a widget ID, the label,
--                                           whether it is ticked, and what a click on it does.
--                                           A box can also have disabled = function() end:
--                                           while that is so the box is drawn faint, ticked
--                                           or not as it is, and a click on it does nothing.
--                                           A box has a line of its own, unless it has a
--                                           group (any value): boxes one after another with
--                                           the same group share a line while the panel's
--                                           width has room, and go on on the next when not.
--                                           A group's first box can have label: a text that
--                                           stands before the group ("Show:"), the padding
--                                           between it and the first box; the group's next
--                                           lines begin under its first box
--   bar = {                                 optional: a part of the mod's own in the title bar,
--                                           right of the title, twice the padding after it, to
--                                           the bar's right end (or the padding before its
--                                           buttons); the bar is taller when it is:
--     height(w)                             how tall what is seen of it is in that width (a
--                                           line of text: the letters' height, W.TEXT_INK)
--     min_width(gui)                        the least width it needs
--     draw(gui, player, x, y, w, plain)     draws it: x, y the left and top of what is seen of
--                                           it (y the top of the title's letters), w its
--                                           width, at least what its height was asked for;
--                                           plain as for top, below
--   }
--   top = {                                 optional: a part of the mod's own between the title
--                                           bar and the options, there also while the
--                                           options are hidden (not while collapsed), a
--                                           line under it:
--     height()                              how tall what is seen of it is (0: none this frame)
--     min_width(gui)                        the least width it needs
--     draw(gui, player, x, y, w, plain)     draws it: x, y the left and top of what is seen of
--                                           it, w its width; plain(from, to): whether a text
--                                           button whose own rows are from to to is plain
--                                           text this frame (see W.button)
--   }
--   above_list = {                          optional: a part of the mod's own right above the
--                                           list, under the options, there also while the
--                                           options are hidden (not while collapsed):
--     height()                              how tall what is seen of it is (0: none this frame)
--     min_width(gui)                        the least width it needs
--     draw(gui, player, x, y, w)            draws it: x, y the left and top of what is seen of
--                                           it, w its width. It is drawn after the list's
--                                           lines were asked for (list.rows), and has no
--                                           rows of its own for text buttons
--   }
--   bottom = {                              optional: a part of the mod's own under the list, at
--                                           the panel's bottom: a divider between them, the
--                                           part the padding under it and the padding above
--                                           the border's line, solid behind (the list ends
--                                           at the divider). There also while the options
--                                           are hidden (not while collapsed):
--     height()                              how tall what is seen of it is (0: none this frame)
--     min_width(gui)                        the least width it needs
--     draw(gui, player, x, y, w, plain)     as for top
--   }
--   list = {                                the list under them:
--     set_padding(pad)                      the panel's padding, each frame before the rest
--     begin()                               once a frame, before the list is measured
--     rows(gui, width)                      its lines at that width, each { key, height, ... }
--     min_width(gui)                        the least width it needs
--     width_for_text(text_w)                its width with text that wide beside the pictures
--     height(rows), least_height(rows), height_of_lines(n)
--     gutter()                              how much wider the panel is while the list scrolls
--     draw(gui, player, rows, area, focus)  draws it (area: as list_view.lua's View.set takes it)
--     shown()                               optional: false while there is no list this frame
--                                           (a page of the mod's with none): nothing scrolls
--                                           under the top part then, which has no solid cover
--                                           and no divider under it
--   }
--
-- The panel has focus (H.ui.panel_focus) from a press of a mouse button on it until a press
-- anywhere else, or the inventory closing. With focus its border and title bar are brighter, and
-- the mouse wheel is its own: it scrolls the list, and doesn't change the item held
-- (H.keep_held_item).

local H = KIT_HOST
local W = H.widgets
local GFX = H.kit.gfx
local NAME = H.kit.mod .. " panel"   -- (what the log calls it)
local P                              -- the panel's parts, as the mod gave them (H.set_panel)

-- The panel's usual place and size are the mod's to say (P.usual). It can be dragged anywhere
-- else by its title bar, partly off the screen too, and resized by its right edge, its bottom
-- edge, or both at their corner.
local PANEL_BORDER = 2     -- the game's panel graphic draws its border 2 outside the area given (seen in screenshots)
-- One measure, PAD, is both the space around what each part of the panel holds (the title bar,
-- the boxes, the list, the search box) and the space between the things in it, as a web
-- page's padding and gap would be (chosen in play). It is measured to what is seen (a
-- letter, a card's frame, the search box's frame), from the border's line or a divider.
-- It is the mod setting "Panel padding", 4 unless set: set_measures,
-- below, works out each frame what depends on it here, and gives it to the mod's list, which
-- has its own measures:
local PAD                -- the measure itself
local TEXT_PITCH         -- from one line of text to the next
local TITLE_H            -- the title bar's height: from the border's line down
local BETWEEN            -- half of PAD: the title bar's two buttons' areas meet this far from the left one
local PANEL_PAD_X        -- from the area's left edge to what the panel holds; the same on its right
local PANEL_W            -- the panel's usual width
local PAD_USUAL, PAD_MIN, PAD_MAX = 4, 2, 8   -- (under 2, the buttons over two lines' cards, 18 tall, would overlap)
local TEXT_TOP, TEXT_INK = W.TEXT_TOP, W.TEXT_INK
local INSIDE = PANEL_BORDER - 1   -- the panel's inside reaches this far outside its area: to the border's line
local LINE_H = W.LINE_H
-- Its background: the border of the game's panel around a wand, and the inside of the one around
-- the held wand, black and partly see-through (dev/make_icons.py draws it and has both). That
-- shows behind the list; the part above the list is solid black, with a thin line
-- between it and the list.
local PANEL_PICTURE = GFX .. "panel.png"
local RESIZE_W = 4               -- the strips along the panel's right and bottom edges that it is resized by
local CORNER = 8                 -- this close to the bottom-right corner, either strip resizes both ways

-- The padding as set: a whole number from PAD_MIN to PAD_MAX (the settings menu's slider gives
-- fractions), PAD_USUAL when it isn't a number.
local function pad_setting()
	local p = tonumber(H.setting("panel_pad"))
	if not p then return PAD_USUAL end
	return math.max(PAD_MIN, math.min(math.floor(p + 0.5), PAD_MAX))
end
local function set_measures(pad)
	P.list.set_padding(pad)
	PAD = pad
	TEXT_PITCH = TEXT_INK + PAD
	TITLE_H = PAD + TEXT_INK + PAD
	BETWEEN = math.floor(PAD / 2)
	PANEL_PAD_X = PAD - INSIDE
	PANEL_W = P.usual.margin and 0 or P.list.width_for_text(P.usual.text_w) + 2 * PANEL_PAD_X
end
-- A usual size given by the screen's (P.usual.margin): the panel's usual width, the scroll
-- bar's gutter left room for on its right, and its usual height with its options shown.
local function usual_by_screen(sw, sh)
	local u = P.usual
	PANEL_W = u.w or math.floor(sw) - 2 * (u.margin + PANEL_BORDER) - P.list.gutter()
	return u.h or math.floor(sh) - u.margin - PANEL_BORDER - (u.y or u.top)
end

-- What the panel holds: the mod says it once, when its files are loaded (the parts are listed
-- at the top of this file).
function H.set_panel(parts)
	P = parts
	H.panel_parts = parts
	set_measures(PAD_USUAL)
end

-- Layers within the panel (a lower z is in front): the list is behind the covers that hide
-- what is scrolled out of it, and those are behind the title bar, the boxes and the search box.
-- (Worked out each frame from the panel's own layer, W.Z_PANEL, which a mod setting can change.)
local Z_AREA, Z_LIST, Z_COVER, Z_TITLE, Z_TITLE_HIT, Z_ARROW, Z_ARROW_HIT
local function set_layers()
	local z = W.Z_PANEL
	Z_AREA, Z_LIST, Z_COVER = z + 28, z + 22, z + 18
	Z_TITLE, Z_TITLE_HIT, Z_ARROW, Z_ARROW_HIT = z + 17, z + 15, z + 16, z + 14
end
-- The markers drawn at the mouse where a press would resize the panel (on its edges) or move it
-- (on its title bar): the mod's own pictures, as the game's cursor can't be changed. Each is
-- centred on the mouse, to the fraction of a pixel, as the game's own cursor is (it is drawn
-- over the marker, its middle on the marker's): { picture, width, height }.
local MARKS = {
	across = { GFX .. "resize_across.png", 13, 7 },
	down = { GFX .. "resize_down.png", 7, 13 },
	both = { GFX .. "resize_both.png", 11, 11 },
	move = { GFX .. "move.png", 15, 15 },
}
local FOCUS_EDGE = { 0.95, 0.83, 0.65 }   -- the border's line while the panel has focus: its tan
                                          -- (W.PANEL_EDGE), brighter
local KEEP_ON_SCREEN = 30        -- this much of the title bar's width always stays on the screen

local function cursor_mark(gui, kind)
	local m, mark = H.mouse, MARKS[kind]
	if not m then return end
	W.image(gui, W.ID.CURSOR_MARK, m[1] - mark[2] / 2, m[2] - mark[3] / 2, mark[1], 1, W.Z_PANEL - 60)
end

-- Where it is -------------------------------------------------------------------------------------
-- Its usual place, or where it was last dragged to (kept in a hidden mod setting, "x,y", so it
-- stays there in later runs). x, y is the top-left of its area; the border is drawn 2 outside.

-- A place or size kept (the mod settings panel_pos, panel_width, panel_height): none for a
-- fixed panel (P.fixed), which is always where and as large as the mod says.
local function kept(id)
	if P.fixed then return nil end
	return H.setting(id)
end

local function panel_place(width)
	local x, y = string.match(tostring(kept("panel_pos") or ""), "^(%-?[%d%.]+),(%-?[%d%.]+)$")
	if x and tonumber(x) and tonumber(y) then return tonumber(x), tonumber(y) end
	if P.usual.margin then return P.usual.x or P.usual.margin + PANEL_BORDER, P.usual.y or P.usual.top end
	return P.usual.right - PANEL_BORDER - width, P.usual.top
end

-- The panel can be dragged partly off the screen, to the left, right or bottom; enough of its
-- title bar stays on the screen to drag it back by. (Whole pixels: the screen's size can have a
-- fraction.)
local function keep_reachable(x, y, width, sw, sh)
	x = math.floor(math.max(KEEP_ON_SCREEN - width, math.min(x, sw - KEEP_ON_SCREEN)))
	y = math.floor(math.max(PANEL_BORDER, math.min(y, sh - PANEL_BORDER - TITLE_H)))
	return x, y
end

-- The panel's top-left this frame. While it is dragged (the mouse held by "move": dx, dy, where
-- on the panel the mouse holds it) it follows the mouse; where it is let go is kept.
local function place_panel(width, sw, sh)
	-- (a fixed panel: where the mod puts it, which needn't leave its title bar on the screen)
	if P.fixed then return panel_place(width) end
	local d = W.grabbed("move")
	if not (d and H.mouse) then
		if d then W.let_go() end
		local x0, y0 = panel_place(width)
		return keep_reachable(x0, y0, width, sw, sh)
	end
	local px, py = math.floor(H.mouse[1] - d.dx + 0.5), math.floor(H.mouse[2] - d.dy + 0.5)
	px, py = keep_reachable(px, py, width, sw, sh)
	if not H.buttons.left then
		W.let_go()
		H.set_setting("panel_pos", px .. "," .. py)
		H.log(NAME .. " moved to " .. px .. "," .. py)
	end
	return px, py
end

-- The panel's size: its usual size, or what its right and bottom edges were dragged to: from the
-- least its contents need (min_w, and min_h_at(w): the least height at the width w) up to the
-- screen's width and height (max_w, max_h).
-- Kept in hidden mod settings, so it stays so in later runs. While an edge is dragged (the mouse
-- held by "resize": the mouse and the size at the press, and which of the two it changes) the
-- size follows the mouse; what it is when the edge is let go is kept.
-- The height kept is the panel's with its options shown. less: how much shorter the panel is
-- now (the options' part while they are hidden, else 0; always 0 for a panel whose options
-- are inside its height, P.options_inside); min_h_at, usual_h and the height returned are
-- the panel's as it is now.
-- (The width alone, which doesn't depend on the height, is panel_width: how many lines the
-- boxes take depends on it, and the height on that.)
local function panel_width(min_w, max_w)
	local function fit_w(w) return math.max(min_w, math.min(w, math.max(min_w, max_w))) end
	local r = W.grabbed("resize")
	if r and H.mouse and r.wide then return fit_w(r.w + math.floor(H.mouse[1] - r.x + 0.5)) end
	return fit_w(tonumber(kept("panel_width")) or PANEL_W)
end
local function panel_size(min_w, min_h_at, usual_h, max_w, max_h, less)
	local function fit_h(h, min_h) return math.max(min_h, math.min(h, math.max(min_h, max_h))) end
	local function kept_h()
		local h = tonumber(kept("panel_height"))
		if h then return h - less end
		return usual_h
	end
	local w = panel_width(min_w, max_w)
	local r = W.grabbed("resize")
	if not (r and H.mouse) then
		if r then W.let_go() end
		return w, fit_h(kept_h(), min_h_at(w))
	end
	local min_h = min_h_at(w)
	local h = fit_h(kept_h(), min_h)
	if r.tall then h = fit_h(r.h + math.floor(H.mouse[2] - r.y + 0.5), min_h) end
	if not H.buttons.left then
		W.let_go()
		if r.wide then H.set_setting("panel_width", tostring(w)) end
		if r.tall then H.set_setting("panel_height", tostring(h + less)) end
		H.log(NAME .. " made " .. w .. " wide, " .. h .. " tall")
	end
	return w, h
end

-- The panel's right and bottom edges: strips RESIZE_W wide over its border, lit (the hover
-- yellow) under the mouse and while they are dragged, with a marker at the mouse saying which
-- way the panel will resize. The right edge changes its width, the bottom edge its height, and
-- either does both within CORNER of the bottom-right corner. A press starts a resize. The
-- panel's place is kept first, so its top-left corner stays where it is (in its usual place it is
-- set by where its right edge is). width: as drawn; own_w: without the scroll bar's gutter, which
-- is the width that is kept.
local function resize_edges(gui, px, py, width, height, own_w)
	local r = W.grabbed("resize")
	local wide, tall = r and r.wide, r and r.tall
	if not r and H.mouse then
		local right = W.mouse_in(px + width, py - PANEL_BORDER, RESIZE_W, height + PANEL_BORDER + RESIZE_W)
		local bottom = W.mouse_in(px - PANEL_BORDER, py + height, width + PANEL_BORDER + RESIZE_W, RESIZE_W)
		wide = right or (bottom and H.mouse[1] >= px + width - CORNER)
		tall = bottom or (right and H.mouse[2] >= py + height - CORNER)
	end
	if not (wide or tall) then return end
	H.hover_ui = true
	local z = W.Z_PANEL + 10
	if wide then W.rect(gui, W.ID.RESIZE_EDGE, px + width, py - PANEL_BORDER, PANEL_BORDER, height + 2 * PANEL_BORDER, 1, z, W.VIEW) end
	if tall then W.rect(gui, W.ID.RESIZE_EDGE + 1, px - PANEL_BORDER, py + height, width + 2 * PANEL_BORDER, PANEL_BORDER, 1, z, W.VIEW) end
	cursor_mark(gui, (wide and tall) and "both" or (wide and "across" or "down"))
	if not r and H.buttons.pressed then
		W.grab("resize", { x = H.mouse[1], y = H.mouse[2], w = own_w, h = height, wide = wide, tall = tall })
		H.set_setting("panel_pos", px .. "," .. py)
	end
end

-- Collapsed: only the title bar is drawn (kept in a mod setting, the menu's first line, so it
-- stays so in later runs). Collapsing gives back the search box's keyboard, as the box isn't drawn to do it.
-- A fixed panel is never collapsed, and its options are always shown: what would change
-- that does nothing to it.
local function fixed() return P ~= nil and P.fixed == true end
local function panel_collapsed() return not fixed() and H.setting("panel_collapsed") == true end
H.panel_collapsed = panel_collapsed
local function set_panel_collapsed(player, on)
	if fixed() then return end
	H.set_setting("panel_collapsed", on)
	H.log(NAME .. " " .. (on and "collapsed" or "expanded"))
	H.message(on and H.text.message.collapsed or H.text.message.expanded)
	if on and H.ui.search_focus then
		H.ui.search_focus = false
		H.set_controls(player, true)
	end
end

H.set_panel_collapsed = set_panel_collapsed

-- The options hidden (the mod setting "Show panel options" unticked: H.show_options): the
-- search box and the boxes aren't drawn, the list starts under the title bar's line,
-- and the panel is shorter by their part, so the list is as tall either way. They still apply.
-- Hiding them gives back the search box's keyboard, as the box isn't drawn to do it
-- (H.draw_panel does the same when the settings menu was what hid them).
function H.show_options() return fixed() or H.setting("show_options") ~= false end
local function drop_search_focus(player)
	if not H.ui.search_focus then return end
	H.ui.search_focus = false
	H.set_controls(player, true)
end
local function set_show_options(player, on)
	if fixed() then return end
	H.set_setting("show_options", on)
	H.log(NAME .. ": options " .. (on and "shown" or "hidden"))
	H.message(on and H.text.message.options_shown or H.text.message.options_hidden)
	if not on then drop_search_focus(player) end
end
H.set_show_options = set_show_options

-- Whether the mouse is on one of the title bar's two buttons: on its area, which is as tall as
-- the title bar. The two areas meet BETWEEN (half of PAD) right of the button for the options,
-- in the middle of the space between it and the arrow. The game counts both of two areas that
-- touch as under the mouse at their shared edge (the two buttons overlapped: seen in play), so
-- the mouse's place has to be in the area too: it is in one of them only.
local function title_button_hovered(gui, id, x, top, w)
	return W.hit_area(gui, id, x, top, w, TITLE_H, Z_ARROW_HIT) and W.mouse_in(x, top, w, TITLE_H)
end

-- The arrow at the right end of the title bar: up while the panel is open, down while it is
-- collapsed; the title grey, white under the mouse. A triangle 7 wide and 4 tall made of 1-pixel
-- rows: PAD from the border's line on its right, and level with the middle of the title's
-- letters. The mouse is on it at the bar's right end, as tall as the title bar: from the
-- middle of the space between it and the button for the options to the end of the panel's
-- area (right: that end; top: the bar's). Returns whether it was pressed, and whether the
-- mouse is on it.
local ARROW_W, ARROW_H = 7, 4
local function collapse_arrow(gui, right, top, collapsed)
	local ax, ay = right + INSIDE - PAD - ARROW_W, top + PAD + math.floor((TEXT_INK - ARROW_H) / 2)
	local from = ax - PAD + BETWEEN
	local hovered = title_button_hovered(gui, W.ID.ARROW_HIT, from, top, right - from)
	if hovered then H.hover_ui = true end
	for i = 0, ARROW_H - 1 do
		local w = 2 * (collapsed and (ARROW_H - 1 - i) or i) + 1   -- the point at the top (up) or the bottom (down)
		W.rect(gui, W.ID.ARROW + i, ax + (ARROW_W - w) / 2, ay + i, w, 1, 1, Z_ARROW, hovered and W.WHITE or W.LABEL)
	end
	return hovered and H.buttons.pressed, hovered
end

-- The button for the options, PAD left of the arrow: three lines 7 wide, every other row, from
-- the top of the title's letters; grey, and white under the mouse, the same whether or not
-- the hidden search box has text (chosen in play). The mouse is on it from PAD
-- left of it to where the arrow's area starts, as tall as the title bar. No tooltip.
-- off (the panel is collapsed): it is drawn faded and does nothing, chosen in play; its
-- area is still the button's, not the title bar's, so a press there doesn't drag the panel.
-- Faded is its own grey, see-through, so it is a paler shade of the title bar behind it,
-- however strong the bar is (a fixed dark grey looked bad on the bar lit under the mouse: seen
-- in play). Returns whether it was pressed, and whether the mouse is on it.
local OPTIONS_W, OPTIONS_ROWS = 7, 3
local OPTIONS_FADED = 0.35
local function options_button(gui, right, top, off)
	local ox = right + INSIDE - PAD - ARROW_W - PAD - OPTIONS_W
	local hovered = title_button_hovered(gui, W.ID.OPTIONS_HIT, ox - PAD, top, PAD + OPTIONS_W + BETWEEN)
	if hovered then H.hover_ui = true end
	local color = W.LABEL
	if hovered and not off then color = W.WHITE end
	for i = 0, OPTIONS_ROWS - 1 do
		W.rect(gui, W.ID.OPTIONS + i, ox, top + PAD + 2 * i, OPTIONS_W, 1, off and OPTIONS_FADED or 1, Z_ARROW, color)
	end
	return hovered and H.buttons.pressed and not off, hovered
end

-- The title bar: an amber strip from the border's line at the panel's top and sides, with
-- the mod's title in it (H.text.panel.title), PAD from its edges, the button for the options and the arrow; under it a
-- line, unless the panel is collapsed (the border is there then, and the button for the
-- options does nothing). x, y: the panel's area. The strip is stronger under
-- the mouse, and stronger still, with the title white, while the panel has focus. Pressing on
-- it (not on the arrow or the button) starts a drag; the marker for that is drawn at the mouse
-- while it is on the bar (not on those) and while the panel is dragged.
-- title_h: the bar's height (TITLE_H, or more for a mod's part in it that is taller). A
-- fixed panel's bar has no arrow and no button, isn't dragged, and isn't stronger under the
-- mouse (that says it can be dragged).
local function title_bar(gui, player, x, y, width, collapsed, focus, hidden, title_h)
	local top, left, across = y - INSIDE, x - INSIDE, width + 2 * INSIDE
	local hovered = not P.fixed and W.hit_area(gui, W.ID.TITLE_HIT, x, top, width, title_h, Z_TITLE_HIT)
	if hovered then H.hover_ui = true end
	local strong = hovered or W.grabbed("move")
	W.rect(gui, W.ID.TITLE_BAR, left, top, across, title_h, (focus and 0.45 or 0.22) + (strong and 0.18 or 0), Z_TITLE, W.TITLE_TINT)
	if not collapsed then W.rect(gui, W.ID.TITLE_LINE, left, top + title_h, across, 1, focus and 1 or 0.6, Z_TITLE, W.TITLE_TINT) end
	-- (unfocused: the grey of the inventory's own WANDS, ITEMS and SPELLS)
	W.text(gui, x + PANEL_PAD_X, top + PAD - TEXT_TOP, H.text.panel.title, focus and W.WHITE or W.LABEL)
	if P.fixed then return end
	local pressed, on_arrow = collapse_arrow(gui, x + width, top, collapsed)
	local options_pressed, on_options = options_button(gui, x + width, top, collapsed)
	-- (for a mod that has sounds, W.sound: the arrow the inventory's opening and closing sounds,
	-- asked for in play; the options button the game's click)
	if pressed then
		W.sound(collapsed and "inventory_open" or "inventory_close")
		set_panel_collapsed(player, not collapsed)
	elseif options_pressed then
		W.sound("button_click")
		set_show_options(player, hidden)
	elseif hovered and not on_options and H.buttons.pressed and H.mouse then
		W.grab("move", { dx = H.mouse[1] - x, dy = H.mouse[2] - y })
	end
	if W.grabbed("move") or (hovered and not on_arrow and not on_options) then cursor_mark(gui, "move") end
end

-- With focus, the border's line is brighter: a 1-pixel frame over the game's own (which is drawn
-- 2 outside the panel's area: measured in a screenshot).
local function focus_frame(gui, px, py, w, h)
	local x, y, fw, fh = px - PANEL_BORDER, py - PANEL_BORDER, w + 2 * PANEL_BORDER, h + 2 * PANEL_BORDER
	local lines = { { x, y, fw, 1 }, { x, y + fh - 1, fw, 1 }, { x, y, 1, fh }, { x + fw - 1, y, 1, fh } }
	for i, l in ipairs(lines) do W.rect(gui, W.ID.FOCUS_EDGE + i - 1, l[1], l[2], l[3], l[4], 1, W.Z_PANEL + 29, FOCUS_EDGE) end
end

-- The boxes (the mod's: P.boxes). They have no tooltips (removed on purpose); the mod settings
-- of the same names say what they do.
local function box_label(name, on) return (on and "[x] " or "[ ] ") .. name end

-- A mod's part in the title bar (P.bar): it starts this far right of the title's left (the
-- title and twice the padding), and ends this far left of the bar's right end (the room for
-- the bar's buttons, the arrow and the one for the options, with twice the padding before
-- them; none on a fixed panel's).
local function bar_lead(gui) return W.text_width(gui, H.text.panel.title) + 2 * PAD end
local function bar_buttons() return P.fixed and 0 or OPTIONS_W + PAD + ARROW_W + 2 * PAD end

-- The panel's least width: what the list needs, or the widest of the boxes (they start at
-- the left edge of the list's pictures), with the space at its sides.
local function min_width(gui)
	local w = P.list.min_width(gui)
	-- (a box of a group with a label is that much further right)
	local lead, group = 0, nil
	for _, b in ipairs(P.boxes) do
		if b.group == nil or b.group ~= group then lead = (b.group ~= nil and b.label) and W.text_width(gui, b.label) + PAD or 0 end
		group = b.group
		w = math.max(w, lead + W.text_width(gui, box_label(b.name, true)))
	end
	if P.top then w = math.max(w, P.top.min_width(gui)) end
	if P.bar then w = math.max(w, bar_lead(gui) + P.bar.min_width(gui) + bar_buttons()) end
	if P.above_list then w = math.max(w, P.above_list.min_width(gui)) end
	if P.bottom then w = math.max(w, P.bottom.min_width(gui)) end
	return w + PANEL_PAD_X * 2
end

-- The boxes' lines in a panel with w for them: each a list of { i (the box's place in
-- P.boxes), x (where it starts, from the first one's left) }. A box has a line of its own;
-- boxes one after another with the same group share one, twice the padding between two,
-- while they fit in w, and go on on the next line when one doesn't. A box takes the room of
-- its wider label, ticked or not, so that a click on one doesn't move the next.
-- A group whose first box has a label: its first line has that text at its start
-- (line.label), and every line of the group begins the label's width and the padding
-- further right.
local function box_lines(gui, w)
	local lines, line, at, group, lead = {}, nil, 0, nil, 0
	for i, b in ipairs(P.boxes) do
		local bw = math.max(W.text_width(gui, box_label(b.name, true)), W.text_width(gui, box_label(b.name, false)))
		local same = line and b.group ~= nil and b.group == group
		if same and at + 2 * PAD + bw <= w then
			at = at + 2 * PAD
		else
			line = {}
			if not same then
				line.label = b.group ~= nil and b.label or nil
				lead = line.label and W.text_width(gui, line.label) + PAD or 0
			end
			at = lead
			lines[#lines + 1] = line
		end
		line[#line + 1] = { i = i, x = at }
		at, group = at + bw, b.group
	end
	return lines
end

-- A box ("[x]" ticked, "[ ]" not), white while ticked. Returns whether it was clicked.
-- plain: plain text this frame, not a button (see W.button). disabled: it can't be changed
-- just now (what it says makes no difference while another box is ticked, say): it is text
-- in a fainter grey than an unticked box, still ticked or not as it is kept.
local BOX_DISABLED = { 0.35, 0.35, 0.35 }
local function box(gui, id, x, y, name, on, plain, disabled)
	if disabled then
		W.text(gui, x, y, box_label(name, on), BOX_DISABLED)
		return false
	end
	return (W.button(gui, id, x, y, box_label(name, on), on and W.WHITE or W.DIM, plain))
end

-- The panel --------------------------------------------------------------------------------------

-- The panel appears as the game's own wand panels do when the inventory opens (chosen in
-- play). Read in the game's program: the inventory draws them inside its two animations for
-- widgets. The fade-in brings everything drawn up from nothing by 0.1 a frame: the panel is
-- drawn inside the game's own (H.draw_panel, below). The scale-in moves a value from 0 to 1
-- by 0.07 a frame and makes of it a size for the boxed background, about its middle: the
-- square root of twice the value up to a half (full size after 7 frames), then a twentieth
-- more at the most, half a sine's wave (largest at 0.75, full size again at 1, after 15
-- frames). A twentieth of a wand panel is a few pixels, of a large panel far more (in play
-- it was too much), and the game's scale-in can't be told another: so the box's size is
-- worked out here, the game's way but for the most it is larger by, W.APPEAR_MOST. Texts,
-- pictures and buttons only fade, as in the game. Both start anew when the panel is drawn
-- after not having been.
local APPEAR_FADE = 0.1
local function appear_size(w, h)
	local t = H.ui.appear or 1
	if t >= 1 then return w, h end
	if t < 0.5 then
		local s = math.sqrt(2 * t)
		return w * s, h * s
	end
	local wave = math.sin((t - 0.5) * 2 * math.pi)
	return w + math.min(w / 20, W.APPEAR_MOST) * wave, h + math.min(h / 20, W.APPEAR_MOST) * wave
end

local function draw_panel(gui, player, sw, sh)
	set_layers()
	set_measures(pad_setting())
	local by_screen = P.usual.margin and usual_by_screen(sw, sh)   -- (its usual height, when by the screen's)
	local List = P.list
	List.begin()
	-- the title bar, the search box, the boxes, then the list. Its top part, within its
	-- area: the title bar and the line under it, PAD, the search box, PAD, the boxes'
	-- letters PAD apart, PAD, the divider. The list is the rest, to the border's line, which is
	-- INSIDE past the area's bottom (so what the last line shows is PAD from it, as from a divider)
	-- (a mod's own part, where it has one: PAD under the title bar's line, then PAD and a line
	-- under it, and the options PAD under that line)
	-- (a fixed panel: no line under the mod's own part)
	local top_h = P.top and P.top.height() or 0
	local top_part = top_h > 0 and PAD + top_h or 0
	local top_line = (top_h > 0 and not P.fixed) and PAD + 1 or 0
	-- (a mod's part right above the list, where it has one: PAD under the last line of boxes,
	-- and the divider PAD under it)
	local above_h = P.above_list and P.above_list.height() or 0
	local above_part = above_h > 0 and above_h + PAD or 0
	-- (a mod's part under the list, where it has one: the divider, PAD, the part, PAD to the
	-- border's line)
	local bottom_h = P.bottom and P.bottom.height() or 0
	local bottom_part = bottom_h > 0 and 1 + 2 * PAD + bottom_h or 0
	-- (the boxes' lines depend on the panel's width, and its height on them: the width first)
	-- (a fixed panel is as large as the mod says, even larger than the screen with its border)
	local least_w, most_w = min_width(gui), P.fixed and math.huge or math.floor(sw) - 2 * PANEL_BORDER
	local own_w = panel_width(least_w, most_w)
	local box_rows = box_lines(gui, own_w - PANEL_PAD_X * 2)
	local BOXES = #box_rows
	-- (the title bar: taller by what is more than a line of a mod's part in it, laid out in
	-- the panel's width without the scroll bar's gutter: it is drawn at least as wide)
	local title_h = TITLE_H
	if P.bar then
		title_h = TITLE_H + math.max(0, P.bar.height(own_w - PANEL_PAD_X * 2 - bar_lead(gui) - bar_buttons()) - TEXT_INK)
	end
	local bar_h = (title_h - INSIDE) + 1
	-- (the search box: none while the mod says so, P.filter.shown)
	local search_shown = P.filter.shown == nil or P.filter.shown() ~= false
	if not search_shown then drop_search_focus(player) end
	local search_part = search_shown and LINE_H + PAD or 0
	local full_head = bar_h + top_part + top_line + PAD + search_part + BOXES * TEXT_PITCH + above_part + 1
	-- (the options hidden: the title bar and its line alone, the line being the list's divider,
	-- and the panel shorter by the options' part, so the list is as tall either way: chosen in
	-- play. With a part of the mod's own: that part too, PAD and a divider under it; with a
	-- part right above the list: PAD, that part, PAD and the divider)
	local hidden = not H.show_options()
	if hidden then drop_search_focus(player) end
	local head_h = hidden and (bar_h + top_part + top_line + (above_h > 0 and PAD + above_part + 1 or 0)) or full_head
	-- (at its least height the list shows its first line and no more: chosen in play. A line's
	-- height depends on the panel's width, as its numbers take one row or two)
	local rows
	local function min_h_at(w)
		rows = List.rows(gui, w - PANEL_PAD_X * 2)
		return head_h + List.least_height(rows) - INSIDE + bottom_part
	end
	local less = P.options_inside and 0 or full_head - head_h
	local usual_h = by_screen and by_screen - less or head_h + List.height_of_lines(P.usual.lines) - INSIDE + bottom_part
	local width, full_h = panel_size(least_w, min_h_at, usual_h, most_w, P.fixed and math.huge or sh - 2 * PANEL_BORDER, less)
	local collapsed = panel_collapsed()
	-- (collapsed in the settings menu: the search box gives back the keyboard, as when the
	-- arrow collapses it)
	if collapsed then drop_search_focus(player) end
	local height = collapsed and (title_h - PANEL_BORDER) or full_h   -- (collapsed: the title bar, from border to border)
	-- the list scrolls when its lines don't all fit; the panel is then wider by the scroll
	-- bar's gutter, on its right (its place is worked out without it, so the list doesn't move).
	-- Collapsed too, so the title bar is as wide as the panel it opens to (chosen in play)
	local avail = full_h - head_h + INSIDE - bottom_part
	local scrolling = List.height(rows) > avail
	-- (a usual width by the screen's leaves the gutter room: a list that doesn't scroll has it)
	if by_screen and not scrolling and not W.grabbed("resize") and not tonumber(kept("panel_width")) and not P.usual.w then
		width = math.max(width, math.min(width + List.gutter(), most_w))
		rows = List.rows(gui, width - PANEL_PAD_X * 2)
	end
	local drawn_w = width + (scrolling and List.gutter() or 0)
	local px, py = place_panel(width, sw, sh)
	W.z = W.Z_PANEL

	-- the background, behind everything else here (the same picture with the mouse on it)
	GuiZSetForNextWidget(gui, W.Z_PANEL + 30)
	local box_w, box_h = appear_size(drawn_w, height)
	GuiImageNinePiece(gui, W.ID.PANEL, px - (box_w - drawn_w) / 2, py - (box_h - height) / 2, box_w, box_h, 1, PANEL_PICTURE, PANEL_PICTURE)
	-- its top part, the cover: solid black out to the border's line (collapsed, the title bar
	-- is all there is). In its last row, at the list's edge, a divider: a line of the border's
	-- tan from one side of the border to the other
	-- (no list this frame, the mod's List.shown: no cover and no divider, nothing being under them)
	local edge = PANEL_BORDER - 1
	local cx, cw = px - edge, drawn_w + 2 * edge
	local list_shown = List.shown == nil or List.shown() ~= false
	if collapsed or list_shown then W.rect(gui, W.ID.COVER, cx, py - edge, cw, (collapsed and height + edge or head_h) + edge, 1, Z_COVER, W.PANEL_BG) end
	if not collapsed and list_shown and (not hidden or top_h > 0 or above_h > 0) then W.rect(gui, W.ID.DIVIDER, cx, py + head_h - 1, cw, 1, 1, Z_TITLE, W.PANEL_EDGE) end
	-- a transparent area over the whole panel: a press on it isn't a press in the inventory
	H.ui.list_box = { px, py }
	H.ui.title_spot = { px + drawn_w / 2, py - INSIDE + TITLE_H / 2 }
	-- (and while one of the panel's controls holds the mouse, wherever the mouse is)
	if W.hit_area(gui, W.ID.LIST_HIT, px, py, drawn_w, height, Z_AREA) or W.grabbed() then H.hover_ui = true end
	-- focus: from a press on the panel (its border and the strips that resize it too) until a
	-- press anywhere else
	if H.buttons.pressed or H.buttons.right_pressed then
		local on_panel = W.mouse_in(px - PANEL_BORDER, py - PANEL_BORDER, drawn_w + PANEL_BORDER + RESIZE_W, height + PANEL_BORDER + RESIZE_W)
		if on_panel ~= (H.ui.panel_focus == true) then H.log(NAME .. " " .. (on_panel and "has focus" or "lost focus")) end
		H.ui.panel_focus = on_panel
	end
	local focus = H.ui.panel_focus == true
	if focus then focus_frame(gui, px, py, drawn_w, height) end

	title_bar(gui, player, px, py, drawn_w, collapsed, focus, hidden, title_h)
	-- (a text button that has rows of its own, from to to, is plain text while the mouse is on
	-- the panel's other rows)
	local function plain(from, to)
		return W.mouse_in(px, py - INSIDE, drawn_w, height + 2 * INSIDE) and not W.mouse_in(px, from, drawn_w, to - from)
	end
	-- a mod's part in the title bar, right of the title, level with its letters
	if P.bar then
		local bx = px + PANEL_PAD_X + bar_lead(gui)
		P.bar.draw(gui, player, bx, py - INSIDE + PAD, px + drawn_w - PANEL_PAD_X - bar_buttons() - bx, plain)
	end
	if collapsed then
		W.z = W.Z_HUD
		return
	end
	if not P.fixed then resize_edges(gui, px, py, drawn_w, height, width) end
	local list_top = py + head_h
	-- the mod's own part: PAD under the title bar's line
	local under_bar = py - INSIDE + title_h + 1
	if top_h > 0 then
		P.top.draw(gui, player, px + PANEL_PAD_X, under_bar + PAD, drawn_w - PANEL_PAD_X * 2, plain)
	end
	local x = px + PANEL_PAD_X
	-- the mod's part under the list: from where the list's area ends, the divider, then PAD
	-- (drawn after the list, as it is in front of it)
	local function draw_bottom()
		if bottom_h == 0 then return end
		local line_y = list_top + avail
		if list_shown then
			W.rect(gui, W.ID.BOTTOM_COVER, cx, line_y, cw, py + height + edge - line_y, 1, Z_COVER, W.PANEL_BG)
			W.rect(gui, W.ID.BOTTOM_DIVIDER, cx, line_y, cw, 1, 1, Z_TITLE, W.PANEL_EDGE)
		end
		P.bottom.draw(gui, player, x, line_y + 1 + PAD, drawn_w - PANEL_PAD_X * 2, plain)
	end
	-- Under a part of the mod's own, PAD under it: a line from one side of the border to the
	-- other, as the list's divider is (with the options hidden and nothing else above the list
	-- it is the list's divider, drawn above: the mod's part looks the same either way)
	if top_h > 0 and (not hidden or above_h > 0) and not P.fixed then
		W.rect(gui, W.ID.OPTIONS_DIVIDER, cx, under_bar + top_part + PAD, cw, 1, 1, Z_TITLE, W.PANEL_EDGE)
	end
	if hidden then
		if above_h > 0 then P.above_list.draw(gui, player, x, under_bar + top_part + top_line + PAD, drawn_w - PANEL_PAD_X * 2) end
		List.draw(gui, player, rows, { x = px, y = list_top, w = width, h = avail, above = head_h + INSIDE,
			inset = PANEL_PAD_X, z = Z_LIST }, focus)
		draw_bottom()
		W.z = W.Z_HUD
		return
	end

	-- The search box: PAD under the title bar's line (or the line under the mod's own part),
	-- PAD from the border's line at its sides; or, with the mod's P.filter.last, PAD under the
	-- last line of boxes (where the next line's letters would be)
	local options_top = under_bar + top_part + top_line + PAD
	local last = P.filter.last == true
	local search_top = last and options_top + BOXES * TEXT_PITCH or options_top
	if search_shown then H.draw_search_box(gui, player, x, search_top, drawn_w - PANEL_PAD_X * 2) end

	-- The boxes, their letters PAD under the search box and PAD apart, a line for each or
	-- several on a line (box_lines). They can be closer
	-- together, and to the search box and the list, than the game takes a line of text to
	-- be tall, and it then has the mouse on two buttons at once (see W.button). So each line has rows
	-- of its own: from the middle between its letters and what is above them (the search box,
	-- or the line before) to the middle between them and the next line's, and the last to the
	-- list. With the mouse on the panel's other rows a box is plain text.
	local top = (last or not search_shown) and options_top or options_top + search_part   -- the first box's letters
	local rows_top = top - PAD / 2            -- its rows
	-- (each box's state is read before any of them is clicked)
	local on = {}
	for i, b in ipairs(P.boxes) do on[i] = b.on() end
	for l, line in ipairs(box_rows) do
		-- (the last line's rows end at the list, or at the middle between it and a search box under it)
		local rows_end = (l == BOXES and not (last and search_shown)) and list_top or rows_top + TEXT_PITCH
		if line.label then W.text(gui, x, top - TEXT_TOP, line.label, W.LABEL) end
		for _, at in ipairs(line) do
			local i, b = at.i, P.boxes[at.i]
			local disabled = b.disabled ~= nil and b.disabled() == true
			if box(gui, b.id, x + at.x, top - TEXT_TOP, b.name, on[i], plain(rows_top, rows_end), disabled) then
				b.set(player, not on[i])
			end
		end
		top, rows_top = top + TEXT_PITCH, rows_top + TEXT_PITCH
	end
	-- the mod's part right above the list: where the next line of boxes would be (under the
	-- search box when that is under the boxes)
	if above_h > 0 then P.above_list.draw(gui, player, x, (last and search_shown) and top + search_part or top, drawn_w - PANEL_PAD_X * 2) end

	-- the list, from the divider to the border's line (or to the mod's part under it)
	List.draw(gui, player, rows, { x = px, y = list_top, w = width, h = avail, above = head_h + INSIDE,
		inset = PANEL_PAD_X, z = Z_LIST }, focus)
	draw_bottom()
	W.z = W.Z_HUD
end

function H.draw_panel(gui, player, sw, sh)
	local anew = not H.ui.shown
	H.ui.shown = true
	H.ui.appear = math.min(1, (anew and 0 or H.ui.appear or 1) + W.APPEAR_STEP)
	GuiAnimateBegin(gui)
	GuiAnimateAlphaFadeIn(gui, W.ID.APPEAR_FADE, APPEAR_FADE, 0, anew)
	draw_panel(gui, player, sw, sh)
	GuiAnimateEnd(gui)
end
