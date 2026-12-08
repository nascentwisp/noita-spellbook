-- Spellbook: the pages, worked out from the groups.
--
-- Pages are never stored: SB.layout() is the one place they are worked out. Each spell type has
-- its own pages (with "Merge chapters" ticked, every spell is on the pages of one line,
-- "All spells", in the same order), in the game's spell order, one spell row (SB.capacity slots) to a
-- page. Five things in the panel decide what is on them. Three say which spells are listed:
--   * the search box ("Filter by name"): while it has text (SB.search_text), only the spells
--     whose name holds it;
--   * "Show unowned": ticked, a spell you have none of takes a slot too, drawn faded;
--   * "Favorites only": ticked, only the favourite spells (SB.faves), owned or not.
-- Two say how they are laid out:
--   * "Merge chapters": one line, All, in place of the spell types';
--   * "Group uses": ticked, one slot per spell (all its groups together; the card shown is its
--     first group by uses left); unticked, a slot for each of its groups (its copies with the
--     same uses left: entries marked `one_group`), ordered by uses left as in the settings.
-- A line with nothing to show has no pages. Some slots are left free on every page (SB.reserved,
-- row.lua): those of the items the game keeps in the row (the Sampo), and the open slot, the
-- last of the others, which stays empty. No entity code.

SB.ALL = 10   -- the page type of the line All (the spell types are 0 to 7)
SB.LIST_ORDER = { 10, 0, 1, 2, 3, 4, 5, 6, 7 }   -- the order of the lines in the page list
-- Each line's name in the page list, and its pages' ("Projectiles 2": a page has the same name
-- above the spell row as its line has in the list, a rule chosen in play). The game's
-- own names for the spell types (inventory_actiontype_* in its translations), written out in
-- full: it shortens some ("Static proj.", "Proj. modifier").
-- (the names themselves are in files/text.lua)
local CHAPTER = SB.text.chapter
SB.TYPE_NAMES = {
	[0] = CHAPTER.projectiles, CHAPTER.static, CHAPTER.modifiers, CHAPTER.multicasts, CHAPTER.materials,
	CHAPTER.other, CHAPTER.utility, CHAPTER.passives,
	[SB.ALL] = CHAPTER.all,
}
-- The shorter names the page list shows where the panel is too narrow for the full ones (the
-- game's own short forms, from a spell's tooltip). Everything else uses the full names.
SB.SHORT_NAMES = { [1] = CHAPTER.static_short, [2] = CHAPTER.modifiers_short }
SB.FIRST_PAGE = "0:1"
SB.capacity = SB.capacity or 16   -- slots on a page: the spell row's (read by SB.row_snapshot)

-- Page keys are "type:number", numbered from 1 (saved); the numbers shown start at 0 (SB.page_label).
function SB.page_key(t, n) return t .. ":" .. n end
-- The number shown for a page: from 0 (a line's first ten pages have one digit).
function SB.page_label(n) return tostring(n - 1) end
function SB.key_type(key) return tonumber(string.match(key or "", "^(%d+):")) end

-- SB.layout() returns { pages = { page, ... }, by_key = {}, by_type = { [type] = { page, ... } },
-- page_of = { [kind] = page key } }. A page is { key, type, number, name, entries }, and each
-- entry is { id, group, groups }: groups are all the spell's groups by uses left, group the first
-- (the card shown); both nil for a spell you don't have. With "Group uses" unticked an entry is
-- one group: { id, group, groups = { group }, one_group = true }. A page's entries are by slot:
-- an item's slot holds SB.RESERVED (no spell). With no pages at all, the one page is an empty
-- one, "none": "All pages hidden", whatever hides them (the search box's text too).
-- (There are no pages only while something hides them: with unowned spells shown, as they
-- are to begin with, every spell has a slot.)

local EMPTY = { key = "none", number = 1, name = SB.text.row.no_pages, entries = {} }
SB.RESERVED = { reserved = true }   -- the entry for a slot no page uses (an item's, or the open slot)

-- Which spells are unlocked, as a string, while it matters to the pages (unowned spells
-- shown, Show locked off): a spell unlocked during the run gets its placeholder. Worked out once a frame.
local function unlock_key()
	if not SB.show_unowned() or SB.show_locked() then return "" end
	if SB.unlock_frame ~= SB.frame then
		local bits = {}
		for i, fl in ipairs(SB.lock_flags or {}) do bits[i] = HasFlagPersistent(fl) and "1" or "0" end
		SB.unlock_frame, SB.unlock_bits = SB.frame, table.concat(bits)
	end
	return SB.unlock_bits
end

-- Everything the layout depends on, as one string: the layout is kept until it changes.
local function layout_key()
	local parts = {
		SB.version, tostring(SB.show_unowned()), tostring(SB.show_locked()), unlock_key(),
		tostring(SB.categorize()), SB.capacity, tostring(SB.fewest_first()), #SB.action_list,
		SB.search_text, tostring(SB.group_uses()), SB.reserved_key or "",
		SB.only_faves() and ("faves:" .. tostring(SB.setting("faves") or "")) or "",
	}
	return table.concat(parts, "|")
end

-- Cuts a list of entries into pages of one spell row each, named after their type: "<name> 0",
-- "<name> 1", ... (shown numbers start at 0, so a line's first ten pages have one digit; keys
-- count from 1), the slots items are in left free (SB.RESERVED).
local function add_pages(L, t, entries)
	L.by_type[t] = {}
	local k = 1   -- the next entry to place
	while k <= #entries do
		local n = #L.by_type[t] + 1
		local page = { key = SB.page_key(t, n), type = t, number = n, entries = {}, name = SB.TYPE_NAMES[t] .. " " .. (n - 1) }
		for slot = 1, SB.capacity do
			if k > #entries then break end
			if SB.reserved and SB.reserved[slot] then
				page.entries[slot] = SB.RESERVED
			else
				local e = entries[k]
				k = k + 1
				page.entries[slot] = e
				for _, g in ipairs(e.groups or {}) do L.page_of[g.kind] = page.key end
			end
		end
		L.pages[#L.pages + 1] = page
		L.by_type[t][n] = page
		L.by_key[page.key] = page
	end
end

function SB.layout()
	local key = layout_key()
	if SB.cached_layout and SB.cached_key == key then return SB.cached_layout end
	local unowned, locked_too = SB.show_unowned(), SB.show_locked()
	-- each spell's groups, by uses left
	local by_id = {}
	for _, g in pairs(SB.groups) do
		by_id[g.id] = by_id[g.id] or {}
		table.insert(by_id[g.id], g)
	end
	for _, list in pairs(by_id) do table.sort(list, SB.uses_order) end
	-- spells not in the game's list (the mod that added them is probably disabled) go at the
	-- end of their type, by id
	local extra = {}
	for id in pairs(by_id) do
		if not (SB.actions and SB.actions[id]) then extra[#extra + 1] = id end
	end
	table.sort(extra)

	-- the search box's text: only the spells whose name holds it (any case)
	local needle = SB.search_text ~= "" and string.lower(SB.search_text)
	local together = SB.group_uses()
	-- "Favorites only": only the favourite spells
	local faves = SB.only_faves() and SB.faves()

	-- Adds a type's entries to a list, in page order: its spells in the game's order (then the
	-- extra ones).
	local function add_type(list, t)
		local function add_spell(id)
			if needle and not string.find(string.lower(SB.info(id).name), needle, 1, true) then return end
			if faves and not faves[id] then return end
			local groups = by_id[id]
			if groups and together then
				-- one slot per spell: the card shown is its first group by uses left; the count
				-- drawn is every copy, of all its groups
				list[#list + 1] = { id = id, group = groups[1], groups = groups }
			elseif groups then
				-- a slot for each of its groups, with that group's count
				for _, g in ipairs(groups) do list[#list + 1] = { id = id, group = g, groups = { g }, one_group = true } end
			elseif unowned and (locked_too or not SB.is_locked(SB.info(id))) then
				-- (a spell not unlocked yet only with the setting for it; one you own is always shown)
				list[#list + 1] = { id = id }
			end
		end
		for _, id in ipairs(SB.action_list) do
			if SB.actions[id].type == t then add_spell(id) end
		end
		for _, id in ipairs(extra) do
			if SB.info(id).type == t then add_spell(id) end
		end
		return list
	end
	local function every_type()
		local list = {}
		for t = 0, SB.SPELL_TYPES - 1 do add_type(list, t) end
		return list
	end

	local L = { pages = {}, by_key = {}, by_type = {}, page_of = {} }
	if SB.categorize() then
		for t = 0, SB.SPELL_TYPES - 1 do add_pages(L, t, add_type({}, t)) end
	else
		add_pages(L, SB.ALL, every_type())
	end

	if #L.pages == 0 then L.by_key[EMPTY.key] = EMPTY end
	SB.cached_layout, SB.cached_key = L, key
	return L
end

-- The page a key stands for, or the nearest one that exists: the last page of the same type,
-- then the first page there is.
function SB.resolve(key)
	local L = SB.layout()
	if key and L.by_key[key] then return key end
	local t = SB.key_type(key)
	local list = t and L.by_type[t]
	if list and #list > 0 then return list[#list].key end
	if L.pages[1] then return L.pages[1].key end
	return EMPTY.key
end

function SB.page(key) return SB.layout().by_key[SB.resolve(key)] end

-- What a page holds, slot by slot, as one string: if it changes, the row is refilled.
function SB.page_sig(page)
	local parts = {}
	for i, e in ipairs(page.entries) do parts[i] = e.reserved and "#" or e.group and e.group.kind or ("-" .. e.id) end
	return page.key .. "=" .. table.concat(parts, ",")
end
