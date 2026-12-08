-- Spellbook: the page list's view: the part of the list that is in sight in the SPELLBOOK
-- panel, how far the list is scrolled, and its scroll bar. page_list.lua draws the lines; what
-- it uses from here is at the end of this file (SB.list_view).

local W = SB.widgets

SB.list_view = SB.list_view or {}
local View = SB.list_view

local SCROLL_W = 2               -- the scroll bar's width
local SCROLL_MIN = 8             -- the least height of its thumb
local SCROLL_EASE = 0.35         -- each frame the list moves this much of the way to where it is going

-- What depends on the panel's padding (page_list.lua gives it here each frame):
local PAD                -- the padding itself
local SCROLL_GUTTER      -- the panel is this much wider while the page list scrolls: room for the scroll
                         -- bar, PAD right of the list (which keeps its width) and PAD from the border's line
local WHEEL_STEP         -- a notch of the mouse wheel scrolls the list this far: a line
local LIST_PAD           -- the space above the list's first line and below its last, together
function View.set_padding(pad, line_h, list_pad)
	PAD, SCROLL_GUTTER, WHEEL_STEP, LIST_PAD = pad, SCROLL_W + pad, line_h, list_pad
end

-- Scrolling the page list ---------------------------------------------------------------------
-- When its lines don't all fit in the panel's height, the list is scrolled, by pixels: a line can
-- be partly in view at its top. The game can't clip a drawing, so what is scrolled out of the
-- list's top is hidden behind the panel's top part (the title bar, the search box and the
-- boxes): a solid black cover in front of the list, taller than any part of a line, and what
-- it holds is drawn in front of it. (The cover is always there, so the panel looks the same
-- whether the list scrolls or not; a thin divider on it, at the list's edge, shows where the
-- list's part ends: chosen in play.) Nothing is below the list to hide what is scrolled out of
-- its bottom (the controls are all above it: chosen in play, knowing this), so a part of a
-- line (its card, its name, a number) is only drawn there once all that is seen of it is
-- above the border's line. A click on a part that is partly hidden only counts with the mouse
-- in the list.

-- The list's area this frame, down to the border's line. above: the height of the panel's part
-- above it (the cover); inset: from the area's sides to the cards' frames and the text.
local view = { top = 0, bottom = 0, left = 0, right = 0, above = 0, inset = 0 }
-- Whether a part of a line at y, h tall as seen, is drawn.
local function shown(y, h) return y < view.bottom and y + h > view.top and y + h <= view.bottom end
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
--     a line is added or one is made taller: so the selected page is seen (with the space above
--     the first line, or below the last, when it is one of those).
--     Not when a line has gone (the search box's text leaves none of its spells): the list then
--     stays where it is, at its end if it was scrolled there (chosen in play).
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
		elseif top_of(rows, at + 1) + LIST_PAD > goal + avail then
			goal = top_of(rows, at + 1) + LIST_PAD - avail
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
-- and height): a track, PAD from the divider above the list and the border's line below it, and a thumb as tall as
-- the part of the list that is in view, lit (the hover yellow) under the mouse and while dragged. A press on the
-- thumb drags it; a press elsewhere in the gutter brings the thumb's middle there, and drags it
-- (the mouse held by "scroll": at, how far below the thumb's top the mouse holds it).
-- Returns how far the list is scrolled.
local function scroll_bar(gui, x, top, avail, total, scroll)
	local max = total - avail
	local y, len = top + PAD, avail - 2 * PAD
	local thumb_h = math.max(SCROLL_MIN, math.floor(len * avail / total))
	local travel = len - thumb_h
	local on_bar = W.mouse_in(view.right, top, SCROLL_GUTTER, avail)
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

-- For the page list ------------------------------------------------------------------------------

View.area = view
View.shown, View.mouse_in, View.acts, View.top_of = shown, mouse_in_view, acts, top_of

-- Where the list is this frame: { x, y, w, h: its part of the panel, from the panel's left edge
-- to its right (the scroll bar's gutter not counted); above, inset: as in view, above }.
function View.set(area)
	view.top, view.bottom, view.left, view.right = area.y, area.y + area.h, area.x, area.x + area.w
	view.above, view.inset = area.above, area.inset
end

-- Whether a text button whose own rows are top to top + h is plain text this frame (see
-- W.button): while the mouse is on the panel, on other rows than those.
function View.plain(top, h)
	local x, w, panel_top = view.left, view.right - view.left + SCROLL_GUTTER, view.top - view.above
	return W.mouse_in(x, panel_top, w, view.bottom - panel_top) and not W.mouse_in(x, top, w, h)
end

-- How much wider the panel is while the list scrolls.
function View.gutter() return SCROLL_GUTTER end

-- How far the list is scrolled this frame: 0 while its lines (rows; total: their height) all
-- fit; otherwise as list_scroll and the scroll bar, which is drawn, have it. focus: whether the
-- panel has it (the mouse wheel scrolls the list then).
function View.scroll(gui, rows, total, focus)
	local avail = view.bottom - view.top
	if total <= avail then
		SB.ui.list_goal, SB.ui.list_scroll, SB.ui.list_lines = nil, nil, nil
		if W.grabbed("scroll") then W.let_go() end
		return 0
	end
	local scroll = list_scroll(rows, avail, total, focus)
	return scroll_bar(gui, view.right - view.inset + PAD, view.top, avail, total, scroll)
end
