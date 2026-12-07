-- Spellbook: the SPELLBOOK panel: a title bar to drag it by (with an arrow that collapses the
-- panel to it), the "Merge chapters" and "Hide
-- unowned" boxes, the page list (one line per kind of page that has pages: each spell type, or All, then
-- Copies and Search), and the search box at the bottom.
--
-- The panel has focus (SB.ui.panel_focus) from a press of a mouse button on it until a press
-- anywhere else, or the inventory closing. With focus its border and title bar are brighter, and
-- the mouse wheel is its own: it scrolls the page list, and doesn't change the item held
-- (SB.keep_held_item).

local W = SB.widgets

-- The panel's usual place and width are where the user put it in play (2026-11-30): under the
-- spell row's panel, its right edge in line with that panel's right edge (the panel's area ends
-- at x 511, its top is at y 50), and wide enough for eleven page numbers on one row, 3 apart
-- (Projectile modifiers with every spell shown and the Sampo carried). Its usual height has room
-- for the eight spell types' lines; with more lines than fit, the page list scrolls. That is left of the
-- game's list of perks and effects down the right edge (their names reach about x 519, seen in
-- screenshots). The game's first wands have only a few slots, so their panels stay well left of
-- it; it can be dragged anywhere else by its title bar, partly off the screen too, and resized
-- by its right edge, its bottom edge, or both at their corner.
local PANEL_RIGHT = 513    -- the right end of its border, in its usual place
local PANEL_TOP = 50       -- its top, in its usual place (its border is drawn 2 above)
local PANEL_TEXT_W = 96    -- its usual width (PANEL_W, below) gives the text beside a card this much: room
                           -- for those eleven numbers (121 wide with the padding at 3, as the user had it)
local PANEL_LINES = 8      -- its usual height: room for this many lines of the page list
local PANEL_BORDER = 2     -- the game's panel graphic draws its border 2 outside the area given (seen in screenshots)
-- One measure, PAD, is both the space around what each part of the panel holds (the title bar,
-- the boxes, the page list, the search box) and the space between the things in it, as a web
-- page's padding and gap would be (the user's choice). It is measured to what is seen (a
-- letter, a card's frame, the search box's frame), from the border's line or a divider.
-- It is the mod setting "Panel padding", 4 unless set (the user asked for both): set_measures,
-- below, works out each frame what depends on it:
local PAD                -- the measure itself
local TEXT_PITCH         -- from one line of text to the next
local TITLE_H            -- the title bar's height: from the border's line down
local PANEL_PAD_X        -- from the area's left edge to what the panel holds; the same on its right
local ROW_H              -- height of a line of the page list: PAD between the cards' frames
local ICON_COL           -- from a card's left edge to the text: PAD after its frame
local LIST_PAD_TOP, LIST_PAD_BOTTOM   -- the list's lines start this far under its top and end this far above
                         -- its bottom: the first card's frame PAD under the divider, the last PAD above the next
local NUM_ROW_H          -- from one row of a line's page numbers to the next
local SCROLL_GUTTER      -- the panel is this much wider while the page list scrolls: room for the scroll
                         -- bar, PAD right of the list (which keeps its width) and PAD from the border's line
local WHEEL_STEP         -- a notch of the mouse wheel scrolls the list this far: a line
local PANEL_W            -- the panel's usual width
local PAD_USUAL, PAD_MIN, PAD_MAX = 4, 2, 8   -- (under 2, the buttons over two lines' cards, 18 tall, would overlap)
local TEXT_TOP, TEXT_INK = 2, 6   -- a line of text: its letters start 2 below its top and are 6 tall
                                  -- (measured in a screenshot; g and p reach 1 lower)
local INSIDE = PANEL_BORDER - 1   -- the panel's inside reaches this far outside its area: to the border's line
local LINE_H = W.LINE_H

-- Each line of the page list starts with a card, drawn as the inventory draws one (20 x 20, its
-- picture 16 x 16, 2 in from its edges): the icon of a spell typical of the line's type on the
-- type's card background. Beside it the line's name, and under that its page numbers; with only
-- one page, just the name, centred on the card.
local CARD_INSET = 2          -- the card graphic's transparent edge: the lines are drawn this much
                              -- further left, so the cards' frames line up with the search box (and
                              -- the page numbers have that much more room)
local CARD_SEEN = 16          -- a card's frame, as seen
local NAME_IN_ROW = 0         -- the name's top below the card's (the font's letters start about 2
                              -- below a text's top and are about 6 tall)
local NUMS_IN_ROW = 9         -- the page numbers' top below the card's
local NAME_ALONE_IN_ROW = 5   -- the name's top below the card's when it is alone: centred on it
local TYPE_ICONS = { [0] = "LIGHT_BULLET", "EXPLOSION", "HOMING", "BURST_2", "MATERIAL_WATER", "ALPHA", "LONG_DISTANCE_CAST", "ENERGY_SHIELD",
	[SB.ALL] = "ALL_SPELLS" }   -- the All line: the game's "All spells" spell
-- The Search line: a magnifying glass (the mod's own, drawn in the game's style) on the
-- inventory's empty slot box: plain, and not a spell type's colour. The Copies line shows the
-- spell whose copies are open.
local SPECIAL_BG = "data/ui_gfx/inventory/full_inventory_box.png"
local SPECIAL_ICONS = { [SB.SEARCH] = "mods/spellbook/files/gfx/search_icon.png" }
local NUM_GAPS = { 3, 2 }        -- space between a line's page numbers: the first that fits
local ARROW_GAPS = { 3, 2 }      -- space between the parts of "« < 11/62 > »": the first that fits
local MAX_NUM_ROWS = 2           -- a line whose numbers would take more rows has "« < 11/62 > »" instead
local LIST_W = 56                -- the least width of the page list's text: as wide as "Proj. modifiers"
                                 -- (the user's choice), which leaves room beside the card for
                                 -- "« < 00/28 > »" with its parts 2 apart: 58 wide as the game reports
                                 -- them (the numbers and arrows have CARD_INSET more than the text)
-- Its background: the border of the game's panel around a wand, and the inside of the one around
-- the held wand, black and partly see-through (dev/make_icons.py draws it and has both). That
-- shows behind the page list; the parts above and below the list are solid black, with a thin
-- line between each and the list.
local PANEL_PICTURE = "mods/spellbook/files/gfx/panel.png"
local RESIZE_W = 4               -- the strips along the panel's right and bottom edges that it is resized by
local CORNER = 8                 -- this close to the bottom-right corner, either strip resizes both ways
local SCROLL_W = 2               -- the scroll bar's width
local SCROLL_MIN = 8             -- the least height of its thumb
local SCROLL_EASE = 0.35         -- each frame the list moves this much of the way to where it is going

-- The padding as set: a whole number from PAD_MIN to PAD_MAX (the settings menu's slider gives
-- fractions), PAD_USUAL when it isn't a number.
local function pad_setting()
	local p = tonumber(SB.setting("panel_pad"))
	if not p then return PAD_USUAL end
	return math.max(PAD_MIN, math.min(math.floor(p + 0.5), PAD_MAX))
end
local function set_measures(pad)
	PAD = pad
	TEXT_PITCH = TEXT_INK + PAD
	TITLE_H = PAD + TEXT_INK + PAD
	PANEL_PAD_X = PAD - INSIDE
	ROW_H = CARD_SEEN + PAD
	ICON_COL = CARD_INSET + CARD_SEEN + PAD
	LIST_PAD_TOP, LIST_PAD_BOTTOM = PAD - CARD_INSET, PAD - (ROW_H - CARD_INSET - CARD_SEEN)
	NUM_ROW_H = TEXT_PITCH
	SCROLL_GUTTER = SCROLL_W + PAD
	WHEEL_STEP = ROW_H
	PANEL_W = ICON_COL + PANEL_TEXT_W + 2 * PANEL_PAD_X
end
set_measures(PAD_USUAL)

-- Layers within the panel (a lower z is in front): the page list is behind the covers that hide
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
	across = { "mods/spellbook/files/gfx/resize_across.png", 13, 7 },
	down = { "mods/spellbook/files/gfx/resize_down.png", 7, 13 },
	both = { "mods/spellbook/files/gfx/resize_both.png", 11, 11 },
	move = { "mods/spellbook/files/gfx/move.png", 15, 15 },
}
local FOCUS_EDGE = { 0.95, 0.83, 0.65 }   -- the border's line while the panel has focus: its tan
                                          -- (W.PANEL_EDGE), brighter
local KEEP_ON_SCREEN = 30        -- this much of the title bar's width always stays on the screen
local ARROW_TRIM = 2             -- the font reports "<" and ">" 2 wider than it draws them (measured: 6
                                 -- to the number after "<", against 4 from the number to ">"), so
                                 -- what follows them moves 2 closer
-- "«" and "»" (UTF-8): the font draws each as two chevrons 2 apart, filling its width
local FIRST_ARROW, LAST_ARROW = "\194\171", "\194\187"

local function cursor_mark(gui, kind)
	local m, mark = SB.mouse, MARKS[kind]
	if not m then return end
	W.image(gui, W.ID.CURSOR_MARK, m[1] - mark[2] / 2, m[2] - mark[3] / 2, mark[1], 1, W.Z_PANEL - 60)
end

-- Where it is -------------------------------------------------------------------------------------
-- Its usual place, or where it was last dragged to (kept in a hidden mod setting, "x,y", so it
-- stays there in later runs). x, y is the top-left of its area; the border is drawn 2 outside.

local function panel_place(width)
	local x, y = string.match(tostring(SB.setting("panel_pos") or ""), "^(%-?[%d%.]+),(%-?[%d%.]+)$")
	if x and tonumber(x) and tonumber(y) then return tonumber(x), tonumber(y) end
	return PANEL_RIGHT - PANEL_BORDER - width, PANEL_TOP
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
	local d = W.grabbed("move")
	if not (d and SB.mouse) then
		if d then W.let_go() end
		local x0, y0 = panel_place(width)
		return keep_reachable(x0, y0, width, sw, sh)
	end
	local px, py = math.floor(SB.mouse[1] - d.dx + 0.5), math.floor(SB.mouse[2] - d.dy + 0.5)
	px, py = keep_reachable(px, py, width, sw, sh)
	if not SB.buttons.left then
		W.let_go()
		SB.set_setting("panel_pos", px .. "," .. py)
		SB.log("spellbook panel moved to " .. px .. "," .. py)
	end
	return px, py
end

-- The panel's size: its usual size, or what its right and bottom edges were dragged to: from the
-- least its contents need (min_w, and min_h_at(w): the least height at the width w) up to the
-- screen's width and height (max_w, max_h).
-- Kept in hidden mod settings, so it stays so in later runs. While an edge is dragged (the mouse
-- held by "resize": the mouse and the size at the press, and which of the two it changes) the
-- size follows the mouse; what it is when the edge is let go is kept.
local function panel_size(min_w, min_h_at, usual_h, max_w, max_h)
	local function fit_w(w) return math.max(min_w, math.min(w, math.max(min_w, max_w))) end
	local function fit_h(h, min_h) return math.max(min_h, math.min(h, math.max(min_h, max_h))) end
	local w = fit_w(tonumber(SB.setting("panel_width")) or PANEL_W)
	local r = W.grabbed("resize")
	if not (r and SB.mouse) then
		if r then W.let_go() end
		return w, fit_h(tonumber(SB.setting("panel_height")) or usual_h, min_h_at(w))
	end
	if r.wide then w = fit_w(r.w + math.floor(SB.mouse[1] - r.x + 0.5)) end
	local min_h = min_h_at(w)
	local h = fit_h(tonumber(SB.setting("panel_height")) or usual_h, min_h)
	if r.tall then h = fit_h(r.h + math.floor(SB.mouse[2] - r.y + 0.5), min_h) end
	if not SB.buttons.left then
		W.let_go()
		if r.wide then SB.set_setting("panel_width", tostring(w)) end
		if r.tall then SB.set_setting("panel_height", tostring(h)) end
		SB.log("spellbook panel made " .. w .. " wide, " .. h .. " tall")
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
	if not r and SB.mouse then
		local right = W.mouse_in(px + width, py - PANEL_BORDER, RESIZE_W, height + PANEL_BORDER + RESIZE_W)
		local bottom = W.mouse_in(px - PANEL_BORDER, py + height, width + PANEL_BORDER + RESIZE_W, RESIZE_W)
		wide = right or (bottom and SB.mouse[1] >= px + width - CORNER)
		tall = bottom or (right and SB.mouse[2] >= py + height - CORNER)
	end
	if not (wide or tall) then return end
	SB.hover_ui = true
	local z = W.Z_PANEL + 10
	if wide then W.rect(gui, W.ID.RESIZE_EDGE, px + width, py - PANEL_BORDER, PANEL_BORDER, height + 2 * PANEL_BORDER, 1, z, W.VIEW) end
	if tall then W.rect(gui, W.ID.RESIZE_EDGE + 1, px - PANEL_BORDER, py + height, width + 2 * PANEL_BORDER, PANEL_BORDER, 1, z, W.VIEW) end
	cursor_mark(gui, (wide and tall) and "both" or (wide and "across" or "down"))
	if not r and SB.buttons.pressed then
		W.grab("resize", { x = SB.mouse[1], y = SB.mouse[2], w = own_w, h = height, wide = wide, tall = tall })
		SB.set_setting("panel_pos", px .. "," .. py)
	end
end

-- Scrolling the page list ---------------------------------------------------------------------
-- When its lines don't all fit in the panel's height, the list is scrolled, by pixels: a line can
-- be partly in view. The game can't clip a drawing, so what is scrolled out of the list is hidden
-- behind the panel's top part (the title bar and the boxes) and its bottom part (the search box):
-- each is a solid black cover in front of the list, and what it holds is drawn in front of it.
-- (The covers are always there, so the panel looks the same whether the list scrolls or not; a
-- thin divider on each, at the list's edge, shows where the list's part ends: the user's choice.)
-- A part of a
-- line (its card, its name, a number) is only drawn while what is out of view fits behind a cover:
-- the top part is taller than any of them, and the bottom part as tall as a card's frame and
-- the space under it. A click on a part that is partly hidden only counts with the mouse in the list.

local view = { top = 0, bottom = 0, left = 0, right = 0, under = 0 }   -- the list's area this frame; under: the bottom cover's height
local function shown(y, h) return y < view.bottom and y + h > view.top and y + h <= view.bottom + view.under end
local function mouse_in_view() return W.mouse_in(view.left, view.top, view.right - view.left, view.bottom - view.top) end
-- Whether the game's click on, or its mouse over, a button at y, h tall, counts: always for one
-- wholly in view; for one partly hidden, only with the mouse in the list (the game would also
-- report a click on the part behind a cover).
local function acts(y, h) return (y >= view.top and y + h <= view.bottom) or mouse_in_view() end

-- The height of the lines before line i.
local function top_of(rows, i)
	local h = 0
	for k = 1, i - 1 do h = h + rows[k].height end
	return h
end

-- How far the list is scrolled this frame, in pixels (0: its first line at the top). It moves
-- smoothly towards where it is going (SB.ui.list_goal), which changes:
--   * by a line for each notch of the mouse wheel, while the panel has focus;
--   * when the scroll bar is dragged (scroll_bar, below: then it is there at once);
--   * by itself, to bring the selected page's line into view, when another line's page is selected,
--     a line is added (Copies, Search) or one is made taller: so what was just opened is seen
--     (with the space above the first line, or below the last, when it is one of those).
--     Not when a line has gone (a search cleared, the copies closed): the list then stays where it
--     is, at its end if it was scrolled there to show that line (the user asked for this).
-- SB.ui.list_lines: the selected line and each line's height, as they were the frame before.
local function list_scroll(rows, avail, total, focus)
	local max = total - avail
	local goal = SB.ui.list_goal or 0
	if focus then goal = goal + (SB.buttons.wheel or 0) * WHEEL_STEP end
	local selected = SB.key_type(SB.resolve(SB.selected))
	local was = SB.ui.list_lines
	local heights, at, more, gone = {}, nil, was == nil or was.selected ~= selected, false
	for i, row in ipairs(rows) do
		heights[row.type] = row.height
		if row.type == selected then at = i end
		if was and row.height > (was.heights[row.type] or 0) then more = true end
	end
	for t in pairs(was and was.heights or {}) do gone = gone or heights[t] == nil end
	SB.ui.list_lines = { selected = selected, heights = heights }
	if more and not gone and at then
		if top_of(rows, at) < goal then
			goal = top_of(rows, at)
		elseif top_of(rows, at + 1) + LIST_PAD_TOP + LIST_PAD_BOTTOM > goal + avail then
			goal = top_of(rows, at + 1) + LIST_PAD_TOP + LIST_PAD_BOTTOM - avail
		end
	end
	goal = math.max(0, math.min(goal, max))
	local now = SB.ui.list_scroll or 0
	now = now + (goal - now) * SCROLL_EASE
	if math.abs(goal - now) < 0.5 then now = goal end
	SB.ui.list_goal, SB.ui.list_scroll = goal, now
	return math.floor(now + 0.5)
end

-- The scroll bar, in the gutter right of the list (x: the bar's left; top, avail: the list's top
-- and height): a track, PAD from the dividers above and below the list, and a thumb as tall as
-- the part of the list that is in view, lit (the hover yellow) under the mouse and while dragged. A press on the
-- thumb drags it; a press elsewhere in the gutter brings the thumb's middle there, and drags it
-- (the mouse held by "scroll": at, how far below the thumb's top the mouse holds it).
-- Returns how far the list is scrolled.
local function scroll_bar(gui, x, top, avail, total, scroll)
	local max = total - avail
	local y, len = top + PAD, avail - 2 * PAD
	local thumb_h = math.max(SCROLL_MIN, math.floor(len * avail / total))
	local travel = len - thumb_h
	local on_bar = W.mouse_in(x - (PAD - PANEL_PAD_X), top, SCROLL_GUTTER, avail)
	local m = SB.mouse
	if on_bar and SB.buttons.pressed then
		local ty = y + travel * scroll / max
		W.grab("scroll", { at = (m[2] >= ty and m[2] < ty + thumb_h) and (m[2] - ty) or thumb_h / 2 })
	end
	local drag = W.grabbed("scroll")
	if drag and m and SB.buttons.left then
		local to = max * math.max(0, math.min(m[2] - drag.at - y, travel)) / math.max(travel, 1)
		SB.ui.list_goal, SB.ui.list_scroll = to, to
		scroll = math.floor(to + 0.5)
	elseif drag then
		W.let_go()
		drag = nil
	end
	local lit = on_bar or drag
	if lit then SB.hover_ui = true end
	W.rect(gui, W.ID.SCROLL_TRACK, x, y, SCROLL_W, len, 0.25, W.Z_PANEL + 12, W.LABEL)
	W.rect(gui, W.ID.SCROLL_THUMB, x, y + math.floor(travel * scroll / max + 0.5), SCROLL_W, thumb_h, 1, W.Z_PANEL + 11, lit and W.VIEW or W.LABEL)
	return scroll
end

-- Collapsed: only the title bar is drawn (kept in a hidden mod setting, so it stays so in later
-- runs). Collapsing gives back the search box's keyboard, as the box isn't drawn to do it.
local function panel_collapsed() return SB.setting("panel_collapsed") == true end
SB.panel_collapsed = panel_collapsed
local function set_panel_collapsed(player, on)
	SB.set_setting("panel_collapsed", on)
	SB.log("spellbook panel " .. (on and "collapsed" or "expanded"))
	if on and SB.ui.search_focus then
		SB.ui.search_focus = false
		SB.set_controls(player, true)
	end
end

SB.set_panel_collapsed = set_panel_collapsed

-- The arrow at the right end of the title bar: up while the panel is open, down while it is
-- collapsed; the title grey, white under the mouse. A triangle 7 wide and 4 tall made of 1-pixel
-- rows: PAD from the border's line on its right, and level with the middle of the title's
-- letters. The mouse is on it in a square as tall as the title bar, at the bar's right end
-- (right: the end of the panel's area; top: the bar's). Returns whether it was pressed, and
-- whether the mouse is on it.
local ARROW_W, ARROW_H = 7, 4
local function collapse_arrow(gui, right, top, collapsed)
	local hovered = W.hit_area(gui, W.ID.ARROW_HIT, right - TITLE_H, top, TITLE_H, TITLE_H, Z_ARROW_HIT)
	if hovered then SB.hover_ui = true end
	local ax, ay = right + INSIDE - PAD - ARROW_W, top + PAD + math.floor((TEXT_INK - ARROW_H) / 2)
	for i = 0, ARROW_H - 1 do
		local w = 2 * (collapsed and (ARROW_H - 1 - i) or i) + 1   -- the point at the top (up) or the bottom (down)
		W.rect(gui, W.ID.ARROW + i, ax + (ARROW_W - w) / 2, ay + i, w, 1, 1, Z_ARROW, hovered and W.WHITE or W.LABEL)
	end
	return hovered and SB.buttons.pressed, hovered
end

-- The title bar: an amber strip from the border's line at the panel's top and sides, with
-- SPELLBOOK in it, PAD from its edges, and the arrow; under it a line, unless the panel is
-- collapsed (the border is there then). x, y: the panel's area. The strip is stronger under
-- the mouse, and stronger still, with the title white, while the panel has focus. Pressing on
-- it (not on the arrow) starts a drag; the marker for that is drawn at the mouse while it is on
-- the bar (not on the arrow) and while the panel is dragged.
local function title_bar(gui, player, x, y, width, collapsed, focus)
	local top, left, across = y - INSIDE, x - INSIDE, width + 2 * INSIDE
	local hovered = W.hit_area(gui, W.ID.TITLE_HIT, x, top, width, TITLE_H, Z_TITLE_HIT)
	if hovered then SB.hover_ui = true end
	local strong = hovered or W.grabbed("move")
	W.rect(gui, W.ID.TITLE_BAR, left, top, across, TITLE_H, (focus and 0.45 or 0.22) + (strong and 0.18 or 0), Z_TITLE, W.TITLE_TINT)
	if not collapsed then W.rect(gui, W.ID.TITLE_LINE, left, top + TITLE_H, across, 1, focus and 1 or 0.6, Z_TITLE, W.TITLE_TINT) end
	-- (unfocused: the grey of the inventory's own WANDS, ITEMS and SPELLS)
	W.text(gui, x + PANEL_PAD_X, top + PAD - TEXT_TOP, "SPELLBOOK", focus and W.WHITE or W.LABEL)
	local pressed, on_arrow = collapse_arrow(gui, x + width, top, collapsed)
	if pressed then
		set_panel_collapsed(player, not collapsed)
	elseif hovered and SB.buttons.pressed and SB.mouse then
		W.grab("move", { dx = SB.mouse[1] - x, dy = SB.mouse[2] - y })
	end
	if W.grabbed("move") or (hovered and not on_arrow) then cursor_mark(gui, "move") end
end

-- With focus, the border's line is brighter: a 1-pixel frame over the game's own (which is drawn
-- 2 outside the panel's area: measured in a screenshot).
local function focus_frame(gui, px, py, w, h)
	local x, y, fw, fh = px - PANEL_BORDER, py - PANEL_BORDER, w + 2 * PANEL_BORDER, h + 2 * PANEL_BORDER
	local lines = { { x, y, fw, 1 }, { x, y + fh - 1, fw, 1 }, { x, y, 1, fh }, { x + fw - 1, y, 1, fh } }
	for i, l in ipairs(lines) do W.rect(gui, W.ID.FOCUS_EDGE + i - 1, l[1], l[2], l[3], l[4], 1, W.Z_PANEL + 29, FOCUS_EDGE) end
end

-- The page list -----------------------------------------------------------------------------------
-- A line's first page opens from its card, its name or the "0" under it; the numbers after it
-- (1, 2, ...) are its other pages (the numbers shown start at 0, SB.page_label). How a line is
-- laid out depends on the panel's width; each line takes the first of these that fits:
--   * its name in full, or the shorter one (SB.SHORT_NAMES: "Proj. modifiers");
--   * its numbers on one row, 3 apart, then 2 apart; then on two rows (as many on the first as
--     fit, the rest under them, the line that much taller), 3 apart, then 2;
--   * with more pages than that, "« < 11/62 > »" instead: buttons for the first, previous, next
--     and last page, and which page out of the last; its parts 3 apart, or 2 if that is all
--     that fits.
-- At its least width the panel has room for those arrows, 2 apart, beside a card.

-- The two boxes at the top. They have no tooltips (the user had them removed); the mod settings
-- of the same names say what they do.
local MERGE_BOX, HIDE_BOX = "Merge chapters", "Hide unowned"
local function box_label(name, on) return (on and "[x] " or "[ ] ") .. name end

-- The least width of the page list's text: room for the arrows (LIST_W), for every line's name
-- at its shortest, and for the boxes, which start at the cards' left edge.
local function min_text_width(gui)
	local w = LIST_W
	for _, t in ipairs(SB.LIST_ORDER) do w = math.max(w, W.text_width(gui, SB.SHORT_NAMES[t] or SB.TYPE_NAMES[t])) end
	for _, b in ipairs({ MERGE_BOX, HIDE_BOX }) do w = math.max(w, W.text_width(gui, box_label(b, true)) - ICON_COL) end
	return w
end

-- A line's name: in full if that fits beside the card, otherwise its shorter one.
local function line_name(gui, t, text_w)
	local full, short = SB.TYPE_NAMES[t], SB.SHORT_NAMES[t]
	if short and W.text_width(gui, full) > text_w then return short end
	return full
end

-- Which row of numbers each of n pages is on, with as many to a row as fit in num_w, gap apart;
-- and how many rows that takes.
local function wrap(gui, n, num_w, gap)
	local row_of, r, x = {}, 1, 0
	for k = 1, n do
		local w = W.text_width(gui, SB.page_label(k))
		if x > 0 and x + gap + w > num_w then r, x = r + 1, 0 end
		x = (x > 0 and x + gap or 0) + w
		row_of[k] = r
	end
	return row_of, r
end

-- The lines to draw, one for each kind of page that has pages: { type, label, list (its pages),
-- height, and either row_of (page number -> the row of numbers it is on) and gap (between its
-- numbers), or pager (too many pages for numbers: "« < 11/62 > »" instead) }.
local function page_rows(gui, L, text_w)
	local rows = {}
	for _, t in ipairs(SB.LIST_ORDER) do
		local list = L.by_type[t] or {}
		if #list > 0 then
			local row = { type = t, label = line_name(gui, t, text_w), list = list, pager = true, height = ROW_H }
			for most_rows = 1, MAX_NUM_ROWS do
				for _, gap in ipairs(NUM_GAPS) do
					local row_of, r = wrap(gui, #list, text_w + CARD_INSET, gap)
					if row.pager and r <= most_rows then
						-- (with a second row of numbers the line is taller: PAD under them to the next card's frame)
						local under = NUMS_IN_ROW + (r - 1) * NUM_ROW_H + TEXT_TOP + TEXT_INK + PAD - CARD_INSET
						row.pager, row.row_of, row.gap, row.height = false, row_of, gap, math.max(ROW_H, under)
					end
				end
			end
			rows[#rows + 1] = row
		end
	end
	return rows
end

-- A page's button: dark grey, the hover yellow under the mouse or while the mouse is in its area
-- (see number_areas and line_area), gold for the selected page. id and color: for the parts of a
-- line's first page, which share them. No tooltip (nothing in the page list has one): it would
-- cover most of the panel (the cards below, the numbers along) while the mouse moves over it. Returns its
-- width.
local function page_button(gui, player, x, y, page, label, id, color)
	if not shown(y, LINE_H) then return W.text_width(gui, label) end
	local selected = page.key == SB.resolve(SB.selected)
	local clicked, hovered = W.button(gui, id or (W.ID.PAGE + page.type * 1000 + page.number), x, y, label, color or (selected and W.GOLD or W.DIM))
	if hovered and acts(y, LINE_H) then SB.hover_target = page.key end
	if clicked and acts(y, LINE_H) then SB.switch_page(player, page.key) end
	return W.text_width(gui, label)
end

-- "« < 11/62 > »" after a line's name, for a line with too many pages for numbers (page_rows): the first, previous,
-- next and last pages. « and » are single characters of the game's font, two chevrons close
-- together ("<<" looked like two separate buttons). The arrows are white; the
-- number is the selected page's (gold) if it is one of this line's pages; otherwise it is the page
-- of this line that was selected last (SB.line_page, see view.lua; page 1 if none was), dark
-- grey and a button that selects that page again, and the arrows count from it (the user asked
-- for this: a line with the arrows doesn't lose its page when another line's page is clicked). The
-- "/62" (the last page's number) is dark grey. The number has as many digits as the last
-- ("< 00/20 >", "< 000/124 >"),
-- and is right-aligned in the width of the widest (the font's digits may differ in width), so "/63"
-- and the arrows never move (seen in play: from page 12, page 1's narrower "1" moved > under the
-- mouse between a press and its release, which then clicked it; the numbers then counted from 1). The counter isn't page 1's: the
-- mouse on an arrow, or on the selected page's counter, keeps the selected page shown; on the
-- counter of a line whose page isn't selected it shows that line's page, as on a page number.
-- "»" stands for the rest of its row, to the panel's right edge (right_end), like a line's last
-- page number: in that area it lights up, and a press goes to the last page. A press on "»"
-- itself is left to the game's click on it (when the press is let go); after a press elsewhere in
-- the area, that click is ignored (SB.ui.pager_pressed).
-- Returns whether the mouse is on the counter, an arrow or "»"'s area.
local function pager(gui, player, x, y, row, right_end)
	local list, cur, here, over = row.list, 1, false, false
	if not shown(y, LINE_H) then return false end
	local start = x
	local selected = SB.resolve(SB.selected)   -- (once: with copies open, working it out walks every group)
	for k, page in ipairs(list) do
		if page.key == selected then cur, here = k, true end
	end
	if not here then cur = math.max(1, math.min(SB.line_page[row.type] or 1, #list)) end
	local digits = #SB.page_label(#list)
	local function padded(k) return string.format("%0" .. digits .. "d", k - 1) end
	local num, total = padded(cur), "/" .. SB.page_label(#list)
	local num_w = 0   -- the widest number
	for k = 1, #list do num_w = math.max(num_w, W.text_width(gui, padded(k))) end
	-- the space between its parts: the widest that fits inside the panel
	local parts = W.text_width(gui, FIRST_ARROW) + W.text_width(gui, "<") + num_w + W.text_width(gui, total)
		+ W.text_width(gui, ">") + W.text_width(gui, LAST_ARROW) - 2 * ARROW_TRIM
	local gap = ARROW_GAPS[#ARROW_GAPS]
	for i = #ARROW_GAPS, 1, -1 do
		if x + parts + 4 * ARROW_GAPS[i] <= right_end - PANEL_PAD_X then gap = ARROW_GAPS[i] end
	end
	-- An arrow that would go nowhere (on the first or last page, the line's page selected or not)
	-- is dark grey plain text, not a button, so it doesn't light up under the mouse.
	-- Resting on an arrow doesn't look at the page it leads to (confusing for an arrow): the
	-- selected page is shown (worked out after a click, so it is the newly selected page). No
	-- tooltip either: at the screen's right edge the game moves it over the arrow.
	local function arrow(id, label, k, ignore_click)
		if k == cur then
			W.text(gui, x, y, label, W.DIM)
		else
			local clicked, hovered = W.button(gui, id, x, y, label, W.WHITE)
			if clicked and not ignore_click and acts(y, LINE_H) then SB.switch_page(player, list[k].key) end
			if hovered and acts(y, LINE_H) then SB.hover_target, over = SB.resolve(SB.selected), true end
		end
		-- ("<" and ">" are drawn 2 narrower than the font reports; « and » fill their width)
		x = x + W.text_width(gui, label) + gap - ((label == "<" or label == ">") and ARROW_TRIM or 0)
	end
	arrow(W.ID.PAGE_FIRST + row.type, FIRST_ARROW, 1)
	arrow(W.ID.PAGE_PREV + row.type, "<", math.max(cur - 1, 1))
	local count_hot = false
	if here then
		W.text(gui, x + num_w - W.text_width(gui, num), y, num, W.GOLD)
	else
		local clicked
		clicked, count_hot = W.button(gui, W.ID.PAGE_COUNT + row.type, x + num_w - W.text_width(gui, num), y, num, W.DIM)
		count_hot = count_hot and acts(y, LINE_H)
		if clicked and acts(y, LINE_H) then SB.switch_page(player, list[cur].key) end
	end
	W.text(gui, x + num_w, y, total, W.DIM)
	x = x + num_w + W.text_width(gui, total) + gap
	arrow(W.ID.PAGE_NEXT + row.type, ">", math.min(cur + 1, #list))
	local last_id = W.ID.PAGE_LAST + row.type
	local area_left = x - gap / 2
	local in_area = mouse_in_view() and W.mouse_in(area_left, y, right_end - area_left, ROW_H - NUMS_IN_ROW)
	local turn = false
	if in_area and cur ~= #list then
		SB.ui.lit_next[last_id] = true
		if SB.buttons.pressed and not W.mouse_in(x, y, W.text_width(gui, LAST_ARROW), W.LINE_H) then
			turn, SB.ui.pager_pressed = true, true
		end
	end
	arrow(last_id, LAST_ARROW, #list, SB.ui.pager_pressed)
	if turn then SB.switch_page(player, list[#list].key) end
	if in_area or (mouse_in_view() and W.mouse_in(start, y, area_left - start, W.LINE_H)) then
		SB.hover_ui, SB.hover_target, over = true, SB.resolve(SB.selected), true
	end
	if count_hot then SB.hover_target, over = list[cur].key, true end
	return over
end

-- The card at the start of a line: a spell typical of the line's type on the type's card
-- background (on the Copies line, the spell whose copies are open), or the Search symbol on the
-- empty slot box.
local function row_card(gui, row, x, y)
	if not shown(y, ROW_H) then return end
	local bg, sprite = SPECIAL_BG, SPECIAL_ICONS[row.type]
	if not sprite then
		local id = row.type == SB.COPIES and SB.copies_of or TYPE_ICONS[row.type]
		local info = SB.actions and SB.actions[id or ""]
		if not info then return end
		bg, sprite = W.CARD_BG[info.type] or W.CARD_BG[SB.TYPE_OTHER], info.sprite
	end
	W.image(gui, W.ID.ROW_CARD + row.type, x, y, bg, 1, W.z + 1)
	W.image(gui, W.ID.ROW_ICON + row.type, x + 2, y + 2, sprite, 1, W.z)
end

-- A line's first page is one button made of three parts: the card, the line's name, and the "0"
-- under it (none on a line with "< 11/62 >", and none on a line with only one page, whose name is
-- then centred on the card). Under the
-- mouse (or with the mouse on the line, see line_area), any of them lights up all three (the
-- game's hover yellow); for the selected page they are gold. None has a tooltip, and a click
-- on any selects the page. The name also stands for the whole line: it is
-- gold while any of the line's pages is selected, and lights up while any of its page buttons is
-- under the mouse (another number, or an arrow of "< 11/62 >"). Returns where the line's other
-- page numbers start.
local function first_page_button(gui, player, row, x, y)
	local page = row.list[1]
	local name_id, num_id, card_id = W.ID.PAGE + page.type * 1000 + 1, W.ID.FIRST_NUM + row.type, W.ID.ROW_BUTTON + row.type
	local hot, lit = SB.ui.hot or {}, SB.ui.lit or {}
	local function on(id) return hot[id] or lit[id] end
	local selected = SB.resolve(SB.selected)
	local first_hot = on(name_id) or on(num_id) or on(card_id)
	local line_hot = first_hot or on(W.ID.PAGE_PREV + row.type) or on(W.ID.PAGE_NEXT + row.type)
		or on(W.ID.PAGE_FIRST + row.type) or on(W.ID.PAGE_LAST + row.type) or on(W.ID.PAGE_COUNT + row.type)
	for k = 2, #row.list do line_hot = line_hot or on(W.ID.PAGE + page.type * 1000 + k) end
	local color = (page.key == selected and W.GOLD) or (first_hot and W.VIEW) or W.DIM
	local name_color = (SB.key_type(selected) == row.type and W.GOLD) or (line_hot and W.VIEW) or W.DIM
	-- the card: a transparent button over its picture
	if shown(y, ROW_H) then
		local clicked, hovered = W.hitbox_button(gui, card_id, x + 1, y + 1, W.z - 1)
		if hovered and acts(y, ROW_H) then SB.hover_target = page.key end
		if clicked and acts(y, ROW_H) then SB.switch_page(player, page.key) end
	end
	-- (where a stored spell of this line's pages flies to, see flights.lua: page 1 to the card, the
	-- others to their numbers, set where those are drawn, or to the card on a line with
	-- "< 11/62 >"; and the button that blinks)
	-- (not for a line whose card is scrolled out of view: its spells fly to the title bar)
	for k, p in ipairs(shown(y, ROW_H) and row.list or {}) do
		SB.ui.page_spots[p.key] = { x = x + 10, y = y + 10, scale = 1, lit = k == 1 and name_id or (W.ID.PAGE + p.type * 1000 + k) }
	end
	local tx = x + ICON_COL
	if #row.list == 1 then
		page_button(gui, player, tx, y + NAME_ALONE_IN_ROW, page, row.label, name_id, name_color)
		return tx
	end
	page_button(gui, player, tx, y + NAME_IN_ROW, page, row.label, name_id, name_color)
	if row.pager then return tx end
	return tx + page_button(gui, player, tx, y + NUMS_IN_ROW, page, SB.page_label(1), num_id, color)
end

-- A line's page numbers' areas (spots: where each number is drawn, { x, y }): each reaches halfway
-- into the gap on either side, so they touch and a sweep along the numbers never leaves them (the
-- text alone has gaps between). In its area a number lights up, shows its page as when the mouse
-- is on the number (SB.update_display), and takes a click. A row's last number reaches the
-- panel's right edge, so moving on past it doesn't go back to the first page; the first number of
-- a row under the first reaches the panel's left edge, below the card (the card is the first
-- page's). The rows touch, and the last reaches down to the next line. Returns whether the area
-- of a number other than 0 is under the mouse.
local function number_areas(player, row, spots, left_edge, right_edge, top)
	if not mouse_in_view() then return false end
	local half, over = row.gap / 2, false
	local below_card = SB.mouse ~= nil and SB.mouse[2] >= top + ROW_H
	for k, page in ipairs(row.list) do
		local s, before, after = spots[k], spots[k - 1], spots[k + 1]
		local left = (before and before.y ~= s.y and below_card) and left_edge or (s.x - half)
		local right = (after and after.y == s.y) and (after.x - half) or right_edge
		local h = (s.y == spots[#spots].y) and (top + row.height - s.y) or NUM_ROW_H
		if W.mouse_in(left, s.y, right - left, h) then
			SB.hover_ui, SB.hover_target = true, page.key
			SB.ui.lit_next[k == 1 and (W.ID.FIRST_NUM + row.type) or (W.ID.PAGE + page.type * 1000 + page.number)] = true
			if SB.buttons.pressed then SB.switch_page(player, page.key) end
			over = over or k > 1
		end
	end
	return over
end

-- The rest of a line stands for its first page: the panel's whole width and the line's whole
-- height (the lines touch, so moving between them never leaves a line), apart from the areas of
-- the numbers other than 0 and the arrows of "< 11/62 >" (over, from them). Under the mouse it lights up the first page's
-- parts, shows that page, and takes a click. Acted on after the line is drawn, once it is known
-- whether one of those is under the mouse.
local function line_area(player, row, px, y, width, over)
	if over or not mouse_in_view() or not W.mouse_in(px, y, width, row.height) then return end
	local page = row.list[1]
	SB.hover_ui, SB.hover_target = true, page.key
	SB.ui.lit_next[W.ID.PAGE + page.type * 1000 + 1] = true
	if SB.buttons.pressed then SB.switch_page(player, page.key) end
end

-- A box ("[x]" ticked, "[ ]" not), white while
-- ticked. Returns whether it was clicked.
-- rows: how many rows are its own, from its top; the game takes a line of text to be taller than
-- the lines are apart, so with the mouse lower than that the click is the next box's.
local function box(gui, id, x, y, name, on, rows)
	local clicked = W.button(gui, id, x, y, box_label(name, on), on and W.WHITE or W.DIM)
	if rows and SB.mouse and SB.mouse[2] >= y + rows then return false end
	return clicked
end

-- The panel --------------------------------------------------------------------------------------

function SB.draw_panel(gui, player, sw, sh)
	set_layers()
	set_measures(pad_setting())
	local L = SB.layout()
	SB.keep_line_page()
	-- the title bar, the two boxes, the page list, then the search box. Its top part, within its
	-- area: the title bar and the line under it, PAD, the two boxes' letters PAD apart, PAD, the
	-- divider. Its bottom part: the divider, PAD, the search box, PAD to the border's line
	local head_h = (TITLE_H - INSIDE) + 1 + PAD + 2 * TEXT_PITCH + 1
	local foot_h = 1 + PAD + LINE_H + PAD - INSIDE
	local list_pad = LIST_PAD_TOP + LIST_PAD_BOTTOM
	-- (at its least height the list shows its first line and no more: the user's choice. A line's
	-- height depends on the panel's width, as its numbers take one row or two)
	local rows
	local function min_h_at(w)
		rows = page_rows(gui, L, w - ICON_COL - PANEL_PAD_X * 2)
		return head_h + (rows[1] and rows[1].height or ROW_H) + list_pad + foot_h
	end
	local width, full_h = panel_size(ICON_COL + min_text_width(gui) + PANEL_PAD_X * 2, min_h_at,
		head_h + PANEL_LINES * ROW_H + list_pad + foot_h, math.floor(sw) - 2 * PANEL_BORDER, sh - 2 * PANEL_BORDER)
	local collapsed = panel_collapsed()
	local height = collapsed and (TITLE_H - PANEL_BORDER) or full_h   -- (collapsed: the title bar, from border to border)
	-- the page list scrolls when its lines don't all fit; the panel is then wider by the scroll
	-- bar's gutter, on its right (its place is worked out without it, so the list doesn't move).
	-- Collapsed too, so the title bar is as wide as the panel it opens to (the user asked for this)
	local avail, total = full_h - head_h - foot_h, top_of(rows, #rows + 1) + list_pad
	local scrolling = total > avail
	local drawn_w = width + (scrolling and SCROLL_GUTTER or 0)
	local px, py = place_panel(width, sw, sh)
	W.z = W.Z_PANEL

	-- the background, behind everything else here (the same picture with the mouse on it)
	GuiZSetForNextWidget(gui, W.Z_PANEL + 30)
	GuiImageNinePiece(gui, W.ID.PANEL, px, py, drawn_w, height, 1, PANEL_PICTURE, PANEL_PICTURE)
	-- its top and bottom parts, the covers: solid black out to the border's line (collapsed, the
	-- title bar is all there is). On each, at the list's edge, a divider: a line of the border's
	-- tan from one side of the border to the other, in the top part's last row and the bottom
	-- part's first
	local edge = PANEL_BORDER - 1
	local cx, cw, foot_y = px - edge, drawn_w + 2 * edge, py + full_h - foot_h
	W.rect(gui, W.ID.COVER, cx, py - edge, cw, (collapsed and height + edge or head_h) + edge, 1, Z_COVER, W.PANEL_BG)
	if not collapsed then
		W.rect(gui, W.ID.COVER + 1, cx, foot_y, cw, foot_h + edge, 1, Z_COVER, W.PANEL_BG)
		W.rect(gui, W.ID.DIVIDER, cx, py + head_h - 1, cw, 1, 1, Z_TITLE, W.PANEL_EDGE)
		W.rect(gui, W.ID.DIVIDER + 1, cx, foot_y, cw, 1, 1, Z_TITLE, W.PANEL_EDGE)
	end
	-- a transparent area over the whole panel: a press on it isn't a press in the inventory
	SB.ui.list_box = { px, py }
	SB.ui.page_spots = {}
	SB.ui.title_spot = { px + drawn_w / 2, py - INSIDE + TITLE_H / 2 }
	-- (and while one of the panel's controls holds the mouse, wherever the mouse is)
	if W.hit_area(gui, W.ID.LIST_HIT, px, py, drawn_w, height, Z_AREA) or W.grabbed() then SB.hover_ui = true end
	-- focus: from a press on the panel (its border and the strips that resize it too) until a
	-- press anywhere else
	if SB.buttons.pressed or SB.buttons.right_pressed then
		local on_panel = W.mouse_in(px - PANEL_BORDER, py - PANEL_BORDER, drawn_w + PANEL_BORDER + RESIZE_W, height + PANEL_BORDER + RESIZE_W)
		if on_panel ~= (SB.ui.panel_focus == true) then SB.log("spellbook panel " .. (on_panel and "has focus" or "lost focus")) end
		SB.ui.panel_focus = on_panel
	end
	local focus = SB.ui.panel_focus == true
	if focus then focus_frame(gui, px, py, drawn_w, height) end

	title_bar(gui, player, px, py, drawn_w, collapsed, focus)
	if collapsed then
		W.z = W.Z_HUD
		return
	end
	resize_edges(gui, px, py, drawn_w, height, width)
	local x, y = px + PANEL_PAD_X, py - INSIDE + TITLE_H + 1 + PAD - TEXT_TOP
	if SB.buttons.pressed then SB.ui.pager_pressed = nil end   -- (a new press: see pager)

	local merged = not SB.categorize()
	if box(gui, W.ID.MERGE, x, y, MERGE_BOX, merged, TEXT_PITCH) then SB.set_merge_categories(player, not merged) end
	y = y + TEXT_PITCH
	local hidden = not SB.show_unowned()
	if box(gui, W.ID.HIDE_UNOWNED, x, y, HIDE_BOX, hidden) then SB.set_hide_unowned(player, not hidden) end

	-- the page list
	local list_top = py + head_h
	view.top, view.bottom, view.left, view.right, view.under = list_top, list_top + avail, px, px + width, foot_h
	if #rows == 0 then W.text(gui, x, list_top + PAD - TEXT_TOP, "No spells yet", W.DIM) end
	local scroll = 0
	if scrolling then
		scroll = list_scroll(rows, avail, total, focus)
		scroll = scroll_bar(gui, px + width - PANEL_PAD_X + PAD, list_top, avail, total, scroll)
	else
		SB.ui.list_goal, SB.ui.list_scroll, SB.ui.list_lines = nil, nil, nil
		if W.grabbed("scroll") then W.let_go() end
	end
	W.z = Z_LIST
	local rx, right_edge = x - CARD_INSET, px + width   -- (the lines' left edge, and where their areas end)
	y = list_top + LIST_PAD_TOP - scroll
	for _, row in ipairs(rows) do
		if y < view.bottom and y + row.height > view.top then
			local over = false
			row_card(gui, row, rx, y)
			local nx, ny = first_page_button(gui, player, row, rx, y), y + NUMS_IN_ROW
			if row.pager then
				over = pager(gui, player, nx, ny, row, right_edge)
			elseif #row.list > 1 then
				local tx = rx + ICON_COL
				local spots = { { x = tx, y = ny } }
				for k = 2, #row.list do
					-- (on to the next row of numbers, or along this one)
					if row.row_of[k] ~= row.row_of[k - 1] then nx, ny = tx, ny + NUM_ROW_H else nx = nx + row.gap end
					local w = page_button(gui, player, nx, ny, row.list[k], SB.page_label(k))
					spots[k] = { x = nx, y = ny }
					local spot = SB.ui.page_spots[row.list[k].key]
					if spot and shown(ny, LINE_H) then spot.x, spot.y, spot.scale = nx + w / 2, ny + 5, 0.4 end
					nx = nx + w
				end
				over = number_areas(player, row, spots, px, right_edge, y)
			end
			line_area(player, row, px, y, right_edge - px, over)
		end
		y = y + row.height
	end
	-- the search box at the panel's bottom: PAD under the divider, and from the border's line
	-- on its other sides
	W.z = W.Z_PANEL
	SB.draw_search_box(gui, player, x, view.bottom + 1 + PAD, drawn_w - PANEL_PAD_X * 2)
	W.z = W.Z_HUD
end
