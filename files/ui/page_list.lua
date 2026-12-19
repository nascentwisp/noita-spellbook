-- Spellbook: the page list in the SPELLBOOK panel: one line for each kind of page that has
-- pages (each spell type, or All), with a card, the line's name and its
-- pages' numbers. The panel (the panel kit's: files/kit/panel.lua) gives the list its place and
-- size, and draws what is around it; what it uses from here is at the end of this file
-- (SB.page_list, which files/ui/panel.lua hands to it). The list's scrolling and its scroll
-- bar are the kit's too (files/kit/list_view.lua).

local W = SB.widgets
local View = SB.list_view

SB.page_list = SB.page_list or {}
local List = SB.page_list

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
local NUM_GAPS = { 3, 2 }        -- space between a line's page numbers: the first that fits
local ARROW_GAPS = { 3, 2 }      -- space between the parts of "« < 11/62 > »": the first that fits
local MAX_NUM_ROWS = 2           -- a line whose numbers would take more rows has "« < 11/62 > »" instead
local LIST_W = 56                -- the least width of the page list's text: as wide as "Proj. modifiers"
                                 -- (chosen in play), which leaves room beside the card for
                                 -- "« < 00/28 > »" with its parts 2 apart: 58 wide as the game reports
                                 -- them (the numbers and arrows have CARD_INSET more than the text)
local ARROW_TRIM = 2             -- the font reports "<" and ">" 2 wider than it draws them (measured: 6
                                 -- to the number after "<", against 4 from the number to ">"), so
                                 -- what follows them moves 2 closer
-- "«" and "»" (UTF-8): the font draws each as two chevrons 2 apart, filling its width
local FIRST_ARROW, LAST_ARROW = "\194\171", "\194\187"
local LINE_H, TEXT_TOP, TEXT_INK = W.LINE_H, W.TEXT_TOP, W.TEXT_INK
-- What is seen of a line's parts, from their tops: a text's letters with the tails of g and p
-- (2 under them), and a card's frame. A part is drawn while that much of it is above the list's
-- bottom (View.shown); the rest of what the game takes it to be tall is empty.
local TEXT_SEEN = TEXT_TOP + TEXT_INK + 2
local CARD_H = CARD_INSET + CARD_SEEN

-- What depends on the panel's padding, PAD: the space around what each part of the panel holds
-- and between the things in it (a mod setting; the panel reads it and gives it here each frame).
local PAD                -- the measure itself
local ROW_H              -- height of a line of the page list: PAD between the cards' frames
local ICON_COL           -- from a card's left edge to the text: PAD after its frame
local LIST_PAD_TOP, LIST_PAD_BOTTOM   -- the list's lines start this far under its top and end this far above
                         -- its bottom: the first card's frame PAD under the divider, the last PAD above the
                         -- border's line
local NUM_ROW_H          -- from one row of a line's page numbers to the next
function List.set_padding(pad)
	PAD = pad
	ROW_H = CARD_SEEN + PAD
	ICON_COL = CARD_INSET + CARD_SEEN + PAD
	LIST_PAD_TOP, LIST_PAD_BOTTOM = PAD - CARD_INSET, PAD - (ROW_H - CARD_INSET - CARD_SEEN)
	NUM_ROW_H = TEXT_INK + PAD
	View.set_padding(PAD, ROW_H, LIST_PAD_TOP + LIST_PAD_BOTTOM)
end

-- What is in view (the kit's list_view.lua): the list's area this frame; whether a part of a line at y,
-- h tall, is drawn (shown); whether the mouse is in the list; whether the game's click on, or
-- its mouse over, a button there counts (acts); and the height of the lines before line i.
local view, shown, mouse_in_view, acts, top_of = View.area, View.shown, View.mouse_in, View.acts, View.top_of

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

-- The lines to draw, one for each kind of page that has pages: { type, key (the type again:
-- what the list's view knows a line by), label, list (its pages), height, and either row_of (page number -> the row of numbers it is on) and gap (between its
-- numbers), or pager (too many pages for numbers: "« < 11/62 > »" instead) }.
local function page_rows(gui, L, text_w)
	local rows = {}
	for _, t in ipairs(SB.LIST_ORDER) do
		local list = L.by_type[t] or {}
		if #list > 0 then
			local row = { type = t, key = t, label = line_name(gui, t, text_w), list = list, pager = true, height = ROW_H }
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

-- A press in a page's area (a number's, a line's, the area around "»"): the page selected, with
-- the game's click (asked for in play: it was heard only when the press was on the text, the
-- game's own button, about two times in three). The texts in those areas are quiet buttons, so
-- a press on one clicks once.
local function click_page(player, key)
	W.sound("button_click")
	SB.switch_page(player, key)
end

-- A page's button: dark grey, the hover yellow under the mouse or while the mouse is in its area
-- (see number_areas and line_area), gold for the selected page. id and color: for the parts of a
-- line's first page, which share them. No tooltip (nothing in the page list has one): it would
-- cover most of the panel (the cards below, the numbers along) while the mouse moves over it.
-- top, h: the button's own rows, those of its area; with the mouse on the panel's other rows it
-- is plain text (View.plain). Returns its width.
local function page_button(gui, player, x, y, page, label, id, color, top, h)
	if not shown(y, TEXT_SEEN) then return W.text_width(gui, label) end
	local selected = page.key == SB.resolve(SB.selected)
	-- (quiet: the areas around it, which take the same press, give the click its sound)
	local clicked, hovered = W.button(gui, id or (W.ID.PAGE + page.type * 1000 + page.number), x, y, label,
		color or (selected and W.GOLD or W.DIM), View.plain(top, h), true)
	if hovered and acts(y, LINE_H) then SB.hover_target = page.key end
	if clicked and acts(y, LINE_H) then SB.switch_page(player, page.key) end
	return W.text_width(gui, label)
end

-- "« < 11/62 > »" after a line's name, for a line with too many pages for numbers (page_rows): the first, previous,
-- next and last pages. « and » are single characters of the game's font, two chevrons close
-- together ("<<" looked like two separate buttons). The arrows are white; the
-- number is the selected page's (gold) if it is one of this line's pages; otherwise it is the page
-- of this line that was selected last (SB.line_page, see view.lua; page 1 if none was), dark
-- grey and a button that selects that page again, and the arrows count from it (so that
-- a line with the arrows doesn't lose its page when another line's page is clicked). The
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
-- Its parts' own rows are from their top to the line's bottom (bottom); with the mouse on the
-- panel's other rows they are plain text (View.plain).
-- Returns whether the mouse is on the counter, an arrow or "»"'s area.
local function pager(gui, player, x, y, row, right_end, bottom)
	local list, cur, here, over = row.list, 1, false, false
	if not shown(y, TEXT_SEEN) then return false end
	local rows = bottom - y
	local plain = View.plain(y, rows)
	local start = x
	local selected = SB.resolve(SB.selected)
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
		if x + parts + 4 * ARROW_GAPS[i] <= right_end - view.inset then gap = ARROW_GAPS[i] end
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
			local clicked, hovered = W.button(gui, id, x, y, label, W.WHITE, plain)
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
		clicked, count_hot = W.button(gui, W.ID.PAGE_COUNT + row.type, x + num_w - W.text_width(gui, num), y, num, W.DIM, plain)
		count_hot = count_hot and acts(y, LINE_H)
		if clicked and acts(y, LINE_H) then SB.switch_page(player, list[cur].key) end
	end
	W.text(gui, x + num_w, y, total, W.DIM)
	x = x + num_w + W.text_width(gui, total) + gap
	arrow(W.ID.PAGE_NEXT + row.type, ">", math.min(cur + 1, #list))
	local last_id = W.ID.PAGE_LAST + row.type
	local area_left = x - gap / 2
	local in_area = mouse_in_view() and W.mouse_in(area_left, y, right_end - area_left, rows)
	local turn = false
	if in_area and cur ~= #list then
		SB.ui.lit_next[last_id] = true
		if SB.buttons.pressed and not W.mouse_in(x, y, W.text_width(gui, LAST_ARROW), rows) then
			turn, SB.ui.pager_pressed = true, true
		end
	end
	arrow(last_id, LAST_ARROW, #list, SB.ui.pager_pressed)
	if turn then click_page(player, list[#list].key) end
	if in_area or (mouse_in_view() and W.mouse_in(start, y, area_left - start, rows)) then
		SB.hover_ui, SB.hover_target, over = true, SB.resolve(SB.selected), true
	end
	if count_hot then SB.hover_target, over = list[cur].key, true end
	return over
end

-- The card at the start of a line: a spell typical of the line's type on the type's card
-- background.
local function row_card(gui, row, x, y)
	if not shown(y, CARD_H) then return end
	local info = SB.actions and SB.actions[TYPE_ICONS[row.type] or ""]
	if not info then return end
	W.image(gui, W.ID.ROW_CARD + row.type, x, y, W.CARD_BG[info.type] or W.CARD_BG[SB.TYPE_OTHER], 1, W.z + 1)
	W.image(gui, W.ID.ROW_ICON + row.type, x + 2, y + 2, info.sprite, 1, W.z)
end

-- A page number's own rows, from its top (ny): down to the next row of numbers, or for the
-- last row to the line's bottom (y: the line's top). The same as its area's (number_areas).
local function number_rows(row, k, ny, y)
	return row.row_of[k] == row.row_of[#row.list] and (y + row.height - ny) or NUM_ROW_H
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
	-- the card: a transparent button over its picture (its rows: the line's)
	if shown(y, CARD_H) and not View.plain(y, row.height) then
		local clicked, hovered = W.hitbox_button(gui, card_id, x + 1, y + 1, W.z - 1)
		if hovered and acts(y, ROW_H) then SB.hover_target = page.key end
		if clicked and acts(y, ROW_H) then SB.switch_page(player, page.key) end
	end
	-- (where a stored spell of this line's pages flies to, see flights.lua: page 1 to the card, the
	-- others to their numbers, set where those are drawn, or to the card on a line with
	-- "< 11/62 >"; and the button that blinks)
	-- (not for a line whose card is scrolled out of view: its spells fly to the title bar)
	for k, p in ipairs(shown(y, CARD_H) and row.list or {}) do
		SB.ui.page_spots[p.key] = { x = x + 10, y = y + 10, scale = 1, lit = k == 1 and name_id or (W.ID.PAGE + p.type * 1000 + k) }
	end
	-- (the name's rows: down to the numbers or arrows under it; alone, the line's)
	local tx = x + ICON_COL
	if #row.list == 1 then
		page_button(gui, player, tx, y + NAME_ALONE_IN_ROW, page, row.label, name_id, name_color, y, row.height)
		return tx
	end
	page_button(gui, player, tx, y + NAME_IN_ROW, page, row.label, name_id, name_color, y, NUMS_IN_ROW)
	if row.pager then return tx end
	local ny = y + NUMS_IN_ROW
	return tx + page_button(gui, player, tx, ny, page, SB.page_label(1), num_id, color, ny, number_rows(row, 1, ny, y))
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
			if SB.buttons.pressed then click_page(player, page.key) end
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
	if SB.buttons.pressed then click_page(player, page.key) end
end

-- For the panel ----------------------------------------------------------------------------------

-- Once a frame, before the panel measures the list: the pages as they are now (SB.layout), each
-- line's page kept (SB.keep_line_page), and no page's button drawn yet (SB.ui.page_spots:
-- where each page's button is, for the flights).
local L
function List.begin()
	L = SB.layout()
	SB.keep_line_page()
	SB.ui.page_spots = {}
end

-- The lines to draw in a list this wide: from the first card's left edge to the end of the text
-- (the space at the panel's sides not counted).
function List.rows(gui, width) return page_rows(gui, L, width - ICON_COL) end

-- The list's least width: a card, and beside it room for the arrows (LIST_W) and for every
-- line's name at its shortest.
function List.min_width(gui)
	local w = LIST_W
	for _, t in ipairs(SB.LIST_ORDER) do w = math.max(w, W.text_width(gui, SB.SHORT_NAMES[t] or SB.TYPE_NAMES[t])) end
	return ICON_COL + w
end

-- The list's width when the text beside a card is to be text_w wide.
function List.width_for_text(text_w) return ICON_COL + text_w end

-- Heights, each with the space above the first line and below the last: what these lines take;
-- the least a list of them is given (room for its first line and no more: chosen in play);
-- and what n lines with one row of numbers take.
function List.height(rows) return top_of(rows, #rows + 1) + LIST_PAD_TOP + LIST_PAD_BOTTOM end
function List.least_height(rows) return (rows[1] and rows[1].height or ROW_H) + LIST_PAD_TOP + LIST_PAD_BOTTOM end
function List.height_of_lines(n) return n * ROW_H + LIST_PAD_TOP + LIST_PAD_BOTTOM end

-- How much wider the panel is while the list scrolls.
function List.gutter() return View.gutter() end

-- Draws the list: its lines (rows, from List.rows) and, when they don't all fit, its scroll bar.
-- area: { x, y, w, h: the list's part of the panel, from the panel's left edge to its right
-- (the scroll bar's gutter not counted), down to the border's line; above: the height of the
-- panel's part above it, which hides what is scrolled out there; inset: from the area's
-- sides to the cards' frames and the text; z: the layer for its lines, behind the panel's cover }.
-- focus: whether the panel has
-- it (the mouse wheel scrolls the list then).
function List.draw(gui, player, rows, area, focus)
	if SB.buttons.pressed then SB.ui.pager_pressed = nil end   -- (a new press: see pager)
	View.set(area)
	local x = area.x + area.inset
	if #rows == 0 then W.text(gui, x, area.y + PAD - TEXT_TOP, SB.text.panel.list_empty, W.DIM) end
	-- (the list brings the line of the selected page into view)
	local scroll = View.scroll(gui, rows, List.height(rows), focus, SB.key_type(SB.resolve(SB.selected)))
	local z = W.z
	W.z = area.z
	local px, rx, right_edge = area.x, x - CARD_INSET, view.right   -- (the panel's left edge, the lines' left edge, and where their areas end)
	local y = area.y + LIST_PAD_TOP - scroll
	for _, row in ipairs(rows) do
		if y < view.bottom and y + row.height > view.top then
			local over = false
			row_card(gui, row, rx, y)
			local nx, ny = first_page_button(gui, player, row, rx, y), y + NUMS_IN_ROW
			if row.pager then
				over = pager(gui, player, nx, ny, row, right_edge, y + row.height)
			elseif #row.list > 1 then
				local tx = rx + ICON_COL
				local spots = { { x = tx, y = ny } }
				for k = 2, #row.list do
					-- (on to the next row of numbers, or along this one)
					if row.row_of[k] ~= row.row_of[k - 1] then nx, ny = tx, ny + NUM_ROW_H else nx = nx + row.gap end
					local w = page_button(gui, player, nx, ny, row.list[k], SB.page_label(k), nil, nil, ny, number_rows(row, k, ny, y))
					spots[k] = { x = nx, y = ny }
					local spot = SB.ui.page_spots[row.list[k].key]
					if spot and shown(ny, TEXT_SEEN) then spot.x, spot.y, spot.scale = nx + w / 2, ny + 5, 0.4 end
					nx = nx + w
				end
				over = number_areas(player, row, spots, px, right_edge, y)
			end
			line_area(player, row, px, y, right_edge - px, over)
		end
		y = y + row.height
	end
	W.z = z
end
