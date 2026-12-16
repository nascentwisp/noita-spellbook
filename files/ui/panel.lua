-- Spellbook: what the SPELLBOOK panel holds. The panel itself is the panel kit's
-- (files/kit/panel.lua: its place and size, resizing, the title bar with its two buttons, the
-- background, and the drawing of the search box and the boxes); this file tells it the
-- spellbook's part, in the order chosen in play: the search box ("Filter by name") and the
-- boxes "Show unowned" and "Favorites only", which say which spells are listed, then the
-- boxes "Merge chapters" and "Group uses", which say how they are laid out; and under them
-- the page list (page_list.lua).

local W = SB.widgets

-- The panel's usual place and width are where it was put in play: under the
-- spell row's panel, its right edge in line with that panel's right edge (the panel's area ends
-- at x 511, its top is at y 50), and wide enough for eleven page numbers on one row, 3 apart
-- (Projectile modifiers with every spell shown and the Sampo carried). Its usual height has room
-- for the eight spell types' lines; with more lines than fit, the page list scrolls. That is left of the
-- game's list of perks and effects down the right edge (their names reach about x 519, seen in
-- screenshots). The game's first wands have only a few slots, so their panels stay well left of
-- it.
local PANEL_RIGHT = 513    -- the right end of its border, in its usual place
local PANEL_TOP = 50       -- its top, in its usual place (its border is drawn 2 above)
local PANEL_TEXT_W = 96    -- its usual width gives the text beside a card this much: room
                           -- for those eleven numbers (121 wide with the padding at 3, as it was then)
local PANEL_LINES = 8      -- its usual height: room for this many lines of the page list

-- A box: its widget ID, its name (SB.BOX_NAMES, from files/text.lua), whether it is ticked,
-- and what a click on it does (view.lua: the mod setting of the same name, a message, the
-- pages laid out again). They have no tooltips (removed on purpose); the mod settings of the
-- same names say what they do.
local function a_box(id, name, on, set) return { id = id, name = name, on = on, set = set } end

SB.set_panel({
	usual = { right = PANEL_RIGHT, top = PANEL_TOP, text_w = PANEL_TEXT_W, lines = PANEL_LINES },
	-- (the search box's text only filters the pages: SB.set_search, in view.lua)
	filter = {
		text = function() return SB.search_text end,
		set = function(player, text) SB.set_search(player, text) end,
	},
	boxes = {
		a_box(W.ID.SHOW_UNOWNED, SB.BOX_NAMES.show_unowned, function() return SB.show_unowned() end,
			function(player, on) SB.set_show_unowned(player, on) end),
		a_box(W.ID.ONLY_FAVES, SB.BOX_NAMES.only_faves, function() return SB.only_faves() end,
			function(player, on) SB.set_only_faves(player, on) end),
		-- ("Merge chapters" is ticked while the pages are not a line for each spell type)
		a_box(W.ID.MERGE, SB.BOX_NAMES.merge_categories, function() return not SB.categorize() end,
			function(player, on) SB.set_merge_categories(player, on) end),
		a_box(W.ID.GROUP_USES, SB.BOX_NAMES.group_uses, function() return SB.group_uses() end,
			function(player, on) SB.set_group_uses(player, on) end),
	},
	list = SB.page_list,
})
