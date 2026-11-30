-- Spellbook: development tools. Loaded by init.lua only while the "Spellbook dev tools" mod
-- (dev/spellbook_dev) is enabled, and only if this file is there: the dev folder isn't part of the
-- Workshop upload, so players never have either. It runs as part of Spellbook, with the same
-- restricted API.
--
-- With the inventory open it draws a line of buttons at the bottom left, "DEV:", for setting up
-- cases that are awkward to reach by playing:
--   * Always cast +: gives the held wand an always-cast Spark bolt, as the Always Cast perk does
--     (one more slot of capacity, then the spell, permanently attached);
--   * Always cast -: takes the held wand's always-cast spells away again (and that capacity);
--   * Own this page: one copy of every spell on the page shown that you have none of, so the
--     page fills the row;
--   * Log state: writes the wands (capacity, each spell's slot, always-cast or not) and the row
--     to the log.
-- (The log itself can be read while the game runs in dev/spellbook_dev/io/log.txt, which that
-- mod writes.)

local W = SB.widgets
local DEV_X, DEV_FROM_BOTTOM = 20, 14   -- the line's left end, and its top from the bottom of the screen
local ALWAYS_CAST_SPELL = "LIGHT_BULLET"

local function capacity_add(wand, n)
	local ability = EntityGetFirstComponentIncludingDisabled(wand, "AbilityComponent")
	if not ability then return end
	local cap = ComponentObjectGetValue2(ability, "gun_config", "deck_capacity") or 0
	ComponentObjectSetValue2(ability, "gun_config", "deck_capacity", math.max(0, cap + n))
end

local function always_cast_add(player)
	local wand = SB.selected_wand(player)
	if not wand then SB.message("dev: select a wand in the quickbar first") return end
	capacity_add(wand, 1)
	local x, y = EntityGetTransform(wand)
	local card = CreateItemActionEntity(ALWAYS_CAST_SPELL, x, y)
	EntityAddChild(wand, card)
	EntitySetComponentsWithTagEnabled(card, "enabled_in_world", false)
	local ic = EntityGetFirstComponentIncludingDisabled(card, "ItemComponent")
	if ic then ComponentSetValue2(ic, "permanently_attached", true) end
	SB.refresh_wands(player)
	SB.log("dev: the held wand (entity " .. wand .. ") given an always-cast " .. ALWAYS_CAST_SPELL)
	SB.message("dev: the held wand now always casts " .. SB.info(ALWAYS_CAST_SPELL).name)
end

local function always_cast_remove(player)
	local wand = SB.selected_wand(player)
	if not wand then SB.message("dev: select a wand in the quickbar first") return end
	local n = 0
	for _, card in ipairs(EntityGetAllChildren(wand) or {}) do
		local ic = EntityGetFirstComponentIncludingDisabled(card, "ItemComponent")
		if SB.card_spell(card) and ic and ComponentGetValue2(ic, "permanently_attached") then
			SB.remove_card(card)
			n = n + 1
		end
	end
	capacity_add(wand, -n)
	SB.refresh_wands(player)
	SB.log("dev: " .. n .. " always-cast spells taken off the held wand (entity " .. wand .. ")")
	SB.message("dev: " .. n .. " always-cast spells removed")
end

local function own_page(player)
	local ids = {}
	for _, en in ipairs(SB.page(SB.shown or SB.selected).entries) do
		if en.id and not en.group then ids[#ids + 1] = en.id end
	end
	SB.relayout(player, function()
		for _, id in ipairs(ids) do
			local info = SB.limited_info(id)
			SB.add(id, info and info.max_uses or -1, 1)
		end
	end)
	SB.log("dev: " .. #ids .. " spells added, one of each you had none of on the page shown")
	SB.message("dev: " .. #ids .. " spells added")
end

local function log_state(player, snap)
	SB.log("dev: state. Page shown " .. tostring(SB.shown) .. ", selected " .. tostring(SB.selected) .. ", free slot " .. tostring(SB.free_slot))
	local held = SB.selected_wand(player)
	for k, wand in ipairs(SB.all_wands(player)) do
		local cards, usable, always = SB.wand_layout(wand)
		local parts = {}
		for _, c in ipairs(cards) do parts[#parts + 1] = (c.x + 1) .. ":" .. c.id end
		SB.log("dev: wand " .. k .. (wand == held and " (held)" or "") .. ", entity " .. wand .. ", slots " .. usable
			.. ", always-cast " .. always .. ", spells by slot: " .. table.concat(parts, " "))
	end
	local row = {}
	for s = 1, snap.cap do
		local c = snap.by_slot[s]
		if c then row[#row + 1] = s .. ":" .. c.id .. (SB.reps[c.entity] and "" or "(not the spellbook's)") end
	end
	SB.log("dev: row: " .. table.concat(row, " "))
	SB.message("dev: state written to the log")
end

local BUTTONS = {
	{ "Always cast +", always_cast_add },
	{ "Always cast -", always_cast_remove },
	{ "Own this page", own_page },
	{ "Log state", log_state },
}

-- Drawn at the end of each frame's drawing (ui/draw.lua).
function SB.dev_draw(gui, player, snap, sw, sh)
	local x, y = DEV_X, sh - DEV_FROM_BOTTOM
	W.text(gui, x, y, "DEV:", W.LABEL)
	x = x + W.text_width(gui, "DEV: ")
	for i, b in ipairs(BUTTONS) do
		if W.button(gui, W.ID.DEV + i, x, y, b[1], W.WHITE) then b[2](player, snap) end
		x = x + W.text_width(gui, b[1]) + 8
	end
end
