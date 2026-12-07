-- Spellbook: which page is selected, and which page the spell row shows: storing a spell selects
-- its page; clicking a page in the page list selects it; resting the mouse on one shows it for a
-- while; text in the search box leaves only the pages of the spells it names.

SB.selected    = SB.selected or SB.FIRST_PAGE  -- the selected page's key
SB.search_text = SB.search_text or ""          -- the search box's text: only spells whose name holds it are listed
-- SB.shown: the page the row shows (nil: none yet). SB.preview: the page shown because the mouse
-- rests on its name, or nil.

-- Each line's page that was selected last: SB.line_page[type] is its number. Kept for every
-- line, however it is drawn (a rule chosen in play: resizing the panel, which changes a line between
-- numbers and arrows, must not lose it), and saved with the run (SB.save). A line with the arrows
-- shows it and goes back to it (the panel's pager).
-- SB.keep_line_page notes the selected page; it is called before the pages are saved and before
-- the panel is drawn.
SB.line_page = SB.line_page or {}
function SB.keep_line_page()
	local t, n = string.match(SB.selected or "", "^(%d+):(%d+)$")
	if t then SB.line_page[tonumber(t)] = tonumber(n) end
end

-- While the search box has text the pages are other pages (fewer spells on them), so what was
-- selected before is set aside: SB.unfiltered = { selected, line_page }, the selected page and
-- each line's page as they were when the text was started. They come back when the box is
-- emptied, and they are what is saved meanwhile (SB.saved_selection), so nothing chosen among
-- the fewer pages is kept.
function SB.saved_selection()
	SB.keep_line_page()
	local u = SB.unfiltered
	if u then return u.selected, u.line_page end
	return SB.selected, SB.line_page
end

-- Stores one copy of a spell, and selects the page it is on, so it stays in view (unless the
-- setting "Upon storing a spell" is "Keep the currently selected page", or the search box's
-- text leaves the spell out: it has no page then). Returns its group and the key of the page it
-- went to (nil with no page).
function SB.store(id, uses, how)
	local g = SB.add(id, uses, 1)
	local key = SB.layout().page_of[g.kind]
	if key and SB.follow_stored() then SB.selected = key end
	local where
	if not key then
		where = "on no page (the search box's text leaves it out)"
	elseif key == SB.selected then
		where = "on " .. SB.page(key).name
	else
		where = "on " .. SB.page(key).name .. " (the page shown stays: Keep the currently selected page)"
	end
	SB.log(SB.info(id).name .. " (" .. uses .. " uses): " .. how .. "; stored, now " .. g.count .. ", " .. where)
	return g, key
end

-- What the row shows ---------------------------------------------------------------------
-- The selected page, unless the mouse rests on one of a page's buttons in the page list (its name,
-- number or card) for PREVIEW_FRAMES frames: then that page. Once a page is shown that way,
-- moving onto another page's button shows that one at once, so a sweep along a line's numbers
-- shows each page in turn; off the buttons, the selected page is shown again at once. The drawing
-- sets SB.hover_target (a page key).

local PREVIEW_FRAMES = 8

function SB.previewing() return SB.shown ~= nil and SB.shown ~= SB.resolve(SB.selected) end

function SB.update_display(player)
	if not SB.row_quiet() then return end
	local h = SB.hover_target
	if h ~= SB.hover_cand then SB.hover_cand, SB.hover_since = h, SB.frame end
	if h == nil then
		SB.preview = nil
	elseif SB.preview ~= nil or SB.frame - (SB.hover_since or 0) >= PREVIEW_FRAMES then
		SB.preview = h
	end
	if SB.preview and not SB.layout().by_key[SB.preview] then SB.preview, SB.hover_cand = nil, nil end
	SB.selected = SB.resolve(SB.selected)
	local want = SB.resolve(SB.preview or SB.selected)
	if want == SB.shown and SB.page_sig(SB.page(want)) == SB.row_sig then return end
	SB.log("showing " .. SB.page(want).name .. (want ~= SB.selected and " (mouse over its name)" or ""))
	SB.relayout(player, function() SB.shown = want end)
end

-- Selects a page: it stays shown.
function SB.switch_page(player, key)
	if not SB.layout().by_key[key] then return end
	SB.selected = key
	SB.preview, SB.hover_cand, SB.hover_since = nil, key, SB.frame
	SB.save()
	SB.update_display(player)
end

-- The panel's boxes, the same as the mod settings of those names.
local function set_box(player, id, on)
	SB.set_setting(id, on)
	SB.log(id .. " " .. (on and "on" or "off"))
	SB.update_display(player)
end
function SB.set_merge_categories(player, on) set_box(player, "merge_categories", on) end
function SB.set_merge_uses(player, on) set_box(player, "merge_uses", on) end
function SB.set_hide_unowned(player, on) set_box(player, "hide_unowned", on) end

-- The search box's text changed. With text, the page selected is the first of the selected
-- line's if the line still has pages, otherwise the first page there is, so what was typed is
-- in view; with nothing matching, there is no page. Emptied, the page selected before the text
-- was started comes back, and each line's page with it.
function SB.set_search(player, text)
	text = text or ""
	if text == SB.search_text then return end
	if SB.search_text == "" then
		SB.keep_line_page()
		SB.unfiltered = { selected = SB.selected, line_page = SB.line_page }
		SB.line_page = {}
	end
	SB.search_text = text
	if text == "" then
		local u = SB.unfiltered
		SB.unfiltered = nil
		if u then SB.selected, SB.line_page = u.selected, u.line_page end
		SB.selected = SB.resolve(SB.selected)
	else
		local L = SB.layout()
		local line = L.by_type[SB.key_type(SB.selected) or -1]
		local first = (line and line[1]) or L.pages[1]
		if first then SB.selected = first.key end
	end
	SB.preview, SB.hover_cand, SB.hover_since = nil, SB.selected, SB.frame
	SB.save()
	SB.update_display(player)
end
