-- Spellbook: what the spellbook holds, as groups, and saving it with the run.
--
-- A group is every copy of one spell with one exact number of uses left: "Bomb, 3 uses" and
-- "Bomb, 0 uses" are two groups. There is only ever one group of each kind ("ID#uses"). Groups
-- are made and removed only by SB.add and SB.change_count, which raise SB.version when they do,
-- so the pages (pages.lua) are worked out again. No entity code.

SB.groups  = SB.groups or {}    -- kind -> { kind, id, uses, count }; uses -1: unlimited
SB.version = SB.version or 0    -- goes up whenever a group is made or removed

function SB.kind(id, uses) return id .. "#" .. uses end

-- Adds n copies of a spell: to its group, or as a new group. Returns the group.
function SB.add(id, uses, n)
	local k = SB.kind(id, uses)
	local g = SB.groups[k]
	if g then
		g.count = g.count + n
	else
		g = { kind = k, id = id, uses = uses, count = n }
		SB.groups[k] = g
		SB.version = SB.version + 1
	end
	return g
end

-- Changes a group's count. A group with no copies left is removed.
function SB.change_count(g, d)
	g.count = g.count + d
	if g.count <= 0 and SB.groups[g.kind] == g then
		SB.groups[g.kind] = nil
		SB.version = SB.version + 1
	end
end

-- Moves every copy of a group to the spell's group with other uses (combining with it, if there
-- is one).
local function move_group(g, uses)
	local n = g.count
	SB.change_count(g, -n)
	SB.add(g.id, uses, n)
end

-- Within one spell: the group with the most uses left first (or the fewest, if chosen in the
-- mod settings). Unlimited uses (-1) count as the most.
function SB.uses_order(a, b)
	local ua = a.uses < 0 and math.huge or a.uses
	local ub = b.uses < 0 and math.huge or b.uses
	if SB.fewest_first() then return ua < ub end
	return ua > ub
end

-- All groups, in a fixed order (Lua's table order varies between runs).
local function sorted_groups(keep)
	local list = {}
	for _, g in pairs(SB.groups) do
		if keep(g) then list[#list + 1] = g end
	end
	table.sort(list, function(a, b) return a.kind < b.kind end)
	return list
end

-- What the game does to the copies -----------------------------------------------------------
-- The game changes the uses of the cards a player carries: a spell refresher does, and the
-- Unlimited spells perk, taken or removed. The spellbook's copies are counts, so the same is
-- done to its groups, and it is the game that says what that is, not the spell list. The list
-- is only where the game's own numbers come from, and a mod can change them on the way: the
-- Workshop mod "Unlimited Spells" keeps every max_uses from the game, so that no card is
-- limited, and the list still has them. (Up to 1.3.2 the list was gone by, and with that mod
-- a spell put into the spellbook came out with limited uses: reported by a player.)
-- SB.new_card_uses(id) (cards.lua) is the uses the game gives a new card of the spell now.
-- Read in the game's program, with N the spell's max uses as the game has them (-1: none):
--   * a card with unlimited uses gets N: when it is made, and at other times (seen in play:
--     one picked up, one in a wand whose perk was removed);
--   * a refresher, and the perk taken or removed, give a card with uses left to count N;
--   * after either, with the perk taken, the card is made unlimited, unless the spell is one
--     the perk leaves limited (never_unlimited).
-- So a new card has what a carried one ends up with. The spell list only says which copies are
-- worth asking about: none of a spell it gives no limit, and with the perk no unlimited copy
-- of a spell it doesn't mark never_unlimited. A spell not in the list (from a mod that is
-- disabled) is left alone.

-- The uses the game would give a group's copies, or nil if they are as the game leaves them.
-- regen: a refresher, or the perk taken or removed.
local function settled_uses(g, regen, perk)
	local info = SB.limited_info(g.id)
	if not info then return nil end
	if g.uses < 0 then
		if perk and not info.never_unlimited then return nil end
		local n = SB.new_card_uses(g.id)
		if n and n >= 0 then return n end
	elseif regen or perk then
		local n = SB.new_card_uses(g.id)
		if n and n ~= g.uses and (regen or n < 0) then return n end
	end
	return nil
end

local function limited_by_the_list(g) return SB.limited_info(g.id) ~= nil end

-- Whether a group isn't as the game would leave its copies (one stored since, a run loaded).
function SB.unsettled()
	local perk = SB.unlimited_spells()
	for _, g in ipairs(sorted_groups(limited_by_the_list)) do
		if settled_uses(g, false, perk) then return true end
	end
	return false
end

-- Gives every group the uses the game would give its copies, each joining the spell's group
-- with those uses. regen: after a refresher, or the perk taken or removed. Returns how many
-- groups changed.
function SB.settle_groups(regen)
	local perk, n = SB.unlimited_spells(), 0
	for _, g in ipairs(sorted_groups(limited_by_the_list)) do
		local uses = SB.groups[g.kind] == g and settled_uses(g, regen, perk)
		if uses then
			move_group(g, uses)
			n = n + 1
		end
	end
	return n
end

-- Saving ---------------------------------------------------------------------------------
-- In the run's global values: the groups, "ID#uses=count;...", the selected page,
-- "type:number", and each line's page selected last (SB.line_page), "type:number;...". The
-- search box's text isn't saved: a run loads with the box empty. The keys keep the mod's old
-- name, Spell Bank, so existing runs still load ("stacks" is an old name for groups).

local K_GROUPS, K_SELECTED, K_LINE_PAGES = "spellbank2_stacks", "spellbank2_selected", "spellbank2_line_pages"

function SB.save()
	local parts = {}
	for _, g in pairs(SB.groups) do
		parts[#parts + 1] = string.format("%s#%d=%d", g.id, g.uses, g.count)
	end
	table.sort(parts)
	SB.set_run_value(K_GROUPS, table.concat(parts, ";"))
	SB.keep_line_page()
	SB.set_run_value(K_SELECTED, SB.selected or "")
	local kept = {}
	for t, n in pairs(SB.line_page) do kept[#kept + 1] = SB.page_key(t, n) end
	table.sort(kept)
	SB.set_run_value(K_LINE_PAGES, table.concat(kept, ";"))
end

function SB.load()
	SB.groups = {}
	SB.version = SB.version + 1
	for entry in string.gmatch(GlobalsGetValue(K_GROUPS, ""), "[^;]+") do
		local id, u, c = string.match(entry, "^(.-)#(%-?%d+)=(%d+)")
		if id and id ~= "" and tonumber(c) > 0 then SB.add(id, tonumber(u), tonumber(c)) end
	end
	SB.selected = GlobalsGetValue(K_SELECTED, "")
	-- (an older version could save a page of a kind there no longer is: search results, copies)
	local t = SB.key_type(SB.selected)
	if not t or not SB.TYPE_NAMES[t] then SB.selected = SB.FIRST_PAGE end
	SB.line_page = {}
	for t, n in string.gmatch(GlobalsGetValue(K_LINE_PAGES, ""), "(%d+):(%d+)") do
		if SB.TYPE_NAMES[tonumber(t)] then SB.line_page[tonumber(t)] = tonumber(n) end
	end
end
