-- Spellbook: keyboard shortcuts. Each has a mod setting, "key_<id>", holding the key's SDL scancode
-- as text ("" for none: no shortcut has a key to begin with, so none clashes with the game's keys
-- or another mod's). settings.lua lists the same ids, and sets a key by having it pressed.
--
-- A shortcut acts once when its key goes down. Storing a wand's spells works with the inventory
-- open or closed; the others only while it is open. None act while the search box has the
-- keyboard (the keys are typed there), or while a mouse button is held (the row is never changed
-- then).

SB.SHORTCUTS = {
	"store_held", "store_all",                           -- Store all: Held wand / All wands
	"page_prev", "page_next", "line_prev", "line_next",  -- through the page list
	"merge_categories", "group_uses", "show_unowned",    -- the panel's boxes
	"only_faves",
	"show_options",                                      -- the title bar's button for the options
	"collapse", "search",                                -- the panel's arrow; the search box
}

local was_down = {}   -- shortcut id -> its key was down last frame

local function key_of(id)
	local code = tonumber(SB.setting("key_" .. id))
	return code and code > 0 and code or nil
end

-- The page list's lines that have pages, in its order: each a list of pages.
local function lines()
	local L, out = SB.layout(), {}
	for _, t in ipairs(SB.LIST_ORDER) do
		local list = L.by_type[t]
		if list and #list > 0 then out[#out + 1] = list end
	end
	return out
end

-- Selects another page. by "page": the next or previous page of the selected page's line, round
-- from its last page to its first and back (chosen in play: these stay in the line). by
-- "line": the first page of the next or previous line, round from the last line to the first.
local function turn(player, by, step)
	local all = lines()
	if #all == 0 then return end
	local cur = SB.resolve(SB.selected)
	local li, pi
	for i, list in ipairs(all) do
		for k, page in ipairs(list) do
			if page.key == cur then li, pi = i, k end
		end
	end
	local target
	if not li then
		target = all[1][1]
	elseif by == "line" then
		target = all[(li - 1 + step) % #all + 1][1]
	else
		target = all[li][(pi - 1 + step) % #all[li] + 1]
	end
	SB.switch_page(player, target.key)
end

local ACTIONS = {
	store_held = function(player) SB.from_wands(player, "held") end,
	store_all = function(player) SB.from_wands(player, "all") end,
	page_prev = function(player) turn(player, "page", -1) end,
	page_next = function(player) turn(player, "page", 1) end,
	line_prev = function(player) turn(player, "line", -1) end,
	line_next = function(player) turn(player, "line", 1) end,
	merge_categories = function(player) SB.set_merge_categories(player, SB.categorize()) end,
	group_uses = function(player) SB.set_group_uses(player, not SB.group_uses()) end,
	show_unowned = function(player) SB.set_show_unowned(player, not SB.show_unowned()) end,
	only_faves = function(player) SB.set_only_faves(player, not SB.only_faves()) end,
	-- (as the button: nothing while the panel is collapsed)
	show_options = function(player)
		if not SB.panel_collapsed() then SB.set_show_options(player, not SB.show_options()) end
	end,
	collapse = function(player) SB.set_panel_collapsed(player, not SB.panel_collapsed()) end,
	search = function(player, code) SB.focus_search(player, code) end,
}
local WHEN_CLOSED = { store_held = true, store_all = true }

-- Each frame (SB.run_frame, after the sync, where the panel's buttons act too).
function SB.run_shortcuts(player, open)
	local typing = SB.ui.search_focus == true
	local held = SB.button_held()
	for _, id in ipairs(SB.SHORTCUTS) do
		local code = key_of(id)
		local down = code ~= nil and InputIsKeyDown(code)
		if down and not was_down[id] and not typing and not held and (open or WHEN_CLOSED[id]) then
			SB.log("shortcut: " .. id .. " (key " .. code .. ")")
			ACTIONS[id](player, code)
		end
		was_down[id] = down
	end
end
