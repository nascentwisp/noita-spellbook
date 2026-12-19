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
-- Only a page there is is kept (chosen in play: a page that went away isn't gone back to when
-- there is such a page again). A line with fewer pages than the number kept keeps its last
-- page, as the selected page does (SB.resolve); a line with no pages keeps none.
-- SB.keep_line_page sees to that and notes the selected page; it is called before the pages
-- are saved, before the panel is drawn, and when one of the panel's boxes changes.
SB.line_page = SB.line_page or {}
function SB.keep_line_page()
	local L = SB.layout()
	for t, n in pairs(SB.line_page) do
		local pages = L.by_type[t] and #L.by_type[t] or 0
		if pages == 0 then SB.line_page[t] = nil elseif n > pages then SB.line_page[t] = pages end
	end
	local page = L.by_key[SB.selected or ""]
	if page and page.type then SB.line_page[page.type] = page.number end
end

-- Stores one copy of a spell, and selects the page it is on, so it stays in view (unless the
-- setting "Upon storing a spell" is "Keep the currently selected page", or the search box's
-- text or "Favorites only" leaves the spell out: it has no page then). Returns its group and the key of the page it
-- went to (nil with no page).
function SB.store(id, uses, how)
	local g = SB.add(id, uses, 1)
	local key = SB.layout().page_of[g.kind]
	if key and SB.follow_stored() then SB.selected = key end
	local where
	if not key then
		where = "on no page (the search box's text or 'Favorites only' leaves it out)"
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

-- A page newly under the mouse in the page list (its name, a number, its card, its line, an
-- arrow): the game's sound for a button the cursor moves onto (asked for in play), once as the
-- mouse comes onto it, not again while it stays there.
function SB.hover_sound()
	local h = SB.hover_target
	if h ~= nil and h ~= SB.ui.hover_heard then SB.widgets.sound("button_select") end
	SB.ui.hover_heard = h
end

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

-- Selects a page: it stays shown. A message names it, unless it was the selected page already.
function SB.switch_page(player, key)
	if not SB.layout().by_key[key] then return end
	if key ~= SB.selected then SB.message(SB.fill(SB.text.message.page_selected, { page = SB.page(key).name })) end
	SB.selected = key
	SB.preview, SB.hover_cand, SB.hover_since = nil, key, SB.frame
	SB.save()
	SB.update_display(player)
end

-- The panel's boxes, the same as the mod settings of those names. SB.BOX_NAMES: each box's
-- name as the panel draws it, by its setting's id. A message says which was ticked or unticked.
SB.BOX_NAMES = SB.text.box   -- (the names themselves are in files/text.lua)
local function set_box(player, id, on)
	SB.set_setting(id, on)
	SB.log(id .. " " .. (on and "on" or "off"))
	SB.message(SB.fill(on and SB.text.message.ticked or SB.text.message.unticked, { box = SB.BOX_NAMES[id] }))
	SB.keep_line_page()
	SB.update_display(player)
end
function SB.set_merge_categories(player, on) set_box(player, "merge_categories", on) end
function SB.set_group_uses(player, on) set_box(player, "group_uses", on) end
function SB.set_show_unowned(player, on) set_box(player, "show_unowned", on) end
function SB.set_only_faves(player, on) set_box(player, "only_faves", on) end

-- Marks a spell as a favourite, or no longer one (the star in its slot of the spell row). With
-- "Favorites only" ticked that changes the pages, as a box does.
function SB.set_fave(player, id, on)
	local ids = {}
	for other in pairs(SB.faves()) do
		if other ~= id then ids[#ids + 1] = other end
	end
	if on then ids[#ids + 1] = id end
	table.sort(ids)
	SB.set_setting("faves", table.concat(ids, ","))
	SB.log(SB.info(id).name .. (on and ": marked as a favourite" or ": no longer a favourite") .. " (" .. #ids .. " now)")
	SB.message(SB.fill(on and SB.text.message.fave_added or SB.text.message.fave_removed, { spell = SB.info(id).name }))
	if SB.only_faves() then
		SB.keep_line_page()
		SB.update_display(player)
	end
end

-- The search box's text changed. It only filters the pages (chosen in play): the selected
-- page stays while there is such a page, and so does each line's page (SB.keep_line_page, from
-- SB.save). A page filtered away isn't kept to go back to, also once the box is emptied: the
-- nearest page there is is selected in its place (SB.resolve), the line's last, or with no
-- pages left in the line the first page there is; with nothing matching, there is no page.
-- The text is also the mod setting "Filter by name" (filter_text), so that the settings menu
-- has it: set_search writes it there, and SB.follow_filter_setting takes what the menu typed.
local function new_search(text)
	SB.search_text = text
	SB.set_setting("filter_text", text)
	SB.selected = SB.resolve(SB.selected)
	SB.preview, SB.hover_cand, SB.hover_since = nil, SB.selected, SB.frame
	SB.save()
end
function SB.set_search(player, text)
	text = text or ""
	if text == SB.search_text then return end
	new_search(text)
	SB.update_display(player)
end

-- Each frame: the setting's text, if the settings menu changed it, is the search box's. With
-- the inventory closed the row is left empty: it shows the page when the inventory opens.
-- The first time (a game started or loaded) it goes the other way: the setting gets the
-- box's text, which is none, so the text isn't kept from game to game, as it never was.
local followed = false
function SB.follow_filter_setting(player, open)
	if not followed then
		followed = true
		SB.set_setting("filter_text", SB.search_text)
		return
	end
	local text = tostring(SB.setting("filter_text") or "")
	if text == SB.search_text then return end
	if open then SB.set_search(player, text) else new_search(text) end
end
