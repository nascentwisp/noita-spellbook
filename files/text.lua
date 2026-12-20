-- Spellbook: every piece of text a player reads, in one place, so that the wording can be
-- changed here without touching the code. Above each piece is where it is shown.
--
-- To change a piece, change what is between its quotes.
--   * A piece with several lines is a list, one line in quotes each, with a comma after each.
--     Lines can be added or taken away.
--   * Words in braces, such as {n} or {spell}, are filled in by the mod (what with is said
--     above the piece). They can be moved within the piece; keep their spelling.
--   * Words in braces with a name from the list T.name below, such as {merge_chapters}, stand
--     for that name: a name used in several places is written once, there, and a change to it
--     is a change everywhere. Where one place should say something else, write the words
--     there in place of the braces.
--   * For a double quote inside a piece write \" ; the settings menu's tooltips use 'single'.
--   * The names on the left (name, tip, ...) are what the code asks for: leave them as they are.
-- Then run the tests (sh tests/run_tests.sh): tests/text.lua says if a line is too long, a
-- {word} is missing, or the settings menu's copy is out of date. The tests of the mod itself
-- don't read this file (they have a copy of the wording as it once was, tests/support/text.lua),
-- so a change of wording here doesn't fail them.
--
-- The settings menu can't load this file for a Workshop subscriber, so its part, between the two
-- lines marked "menu text" below, is copied into settings.lua by
--   luajit dev/copy_text.lua
-- which dev/restart_game.ps1 runs before it starts the game. Don't edit the copy in settings.lua.
--
-- Not here: the names of keys ("Left Ctrl", in settings.lua), the log's lines (files/, for
-- whoever reads a report), the mod's name and description in mod.xml, and the docs.

SPELLBOOK_TEXT = {}
local T = SPELLBOOK_TEXT

-- [menu text: start]
-- =============================================================================================
-- NAMES USED IN SEVERAL PLACES
-- =============================================================================================
-- Each is a box in the SPELLBOOK panel (after "[x] " or "[ ] "), a setting in the menu, a
-- shortcut, or all three, and is named in tooltips and messages. Elsewhere in this file
-- {merge_chapters} stands for the name written here.
-- The first four are the panel's boxes. The panel is never narrower than its widest box: with
-- these, at the usual padding, it is as narrow as "Proj. modifiers" beside a card allows, and
-- "Merge Chapters" is the longest that fits in that (at the paddings 2 and 3 it is a little
-- wider than that already).
T.name = {
	show_unowned = "Show Unowned",
	favorites_only = "Favorites Only",
	merge_chapters = "Merge Chapters",
	group_uses = "Group Uses",
	show_panel_options = "Show Panel Options",
	filter_by_name = "Filter By Name",
}

-- =============================================================================================
-- THE MOD SETTINGS MENU
-- =============================================================================================
-- A setting's `name` is its line in the menu (the game adds ": On", ": Off" or the choice after
-- it), and its `tip` is the tooltip shown while the mouse is on that line. The menu draws a
-- tooltip to the right of its line and doesn't keep it on the screen: a tooltip's line can have
-- up to 74 characters.

T.set = {}

-- The first line. It reads "Panel: Expanded" or "Panel: Collapsed".
T.set.panel_collapsed = {
	name = "Panel",
	expanded = "Expanded",
	collapsed = "Collapsed",
	tip = "Whether the SPELLBOOK panel is expanded or collapsed to just a title bar.",
}

-- A tick box.
T.set.show_options = {
	name = "{show_panel_options}",
	tip = "Show the options section of the SPELLBOOK panel",
}

-- A line that is typed into. It reads "Filter by name: bomb", or "Filter by name: (nothing)"
-- while the filter is empty. This line gets long, so its tooltip's lines are short: up to 46
-- characters. `how` is the tooltip's last line.
T.set.filter_text = {
	name = "{filter_by_name}",
	nothing = "(nothing)",
	tip = {
		"Shows only spells containing this text.",
	},
	how = "Left-click, then type. Right-click to clear",
}

-- A tick box.
T.set.show_unowned = {
	name = "{show_unowned} Spells",
	tip = "Show placeholders in the SPELLS inventory for spells you don't own",
}

-- A tick box.
T.set.only_faves = {
	name = "{favorites_only}",
	tip = {
		"Only show the spells you have marked as favorites, with the star",
		"in the top right corner of a spell in the SPELLS inventory",
	},
}

-- A tick box.
T.set.merge_categories = {
	name = "{merge_chapters}",
	tip = {
		"Merge chapters for each spell type in the SPELLBOOK panel,",
		"into a single chapter for all spells",
	},
}

-- A tick box.
T.set.group_uses = {
	name = "{group_uses}",
	tip = {
		"Group copies of a limited-uses spell with different numbers of uses left,",
		"into a single slot of the SPELLS inventory",
	},
}

-- A choice of two. It reads "Show Limited-Uses Spells With: Most uses on top".
T.set.uses_order = {
	name = "Show limited-uses spells with",
	most = "Most uses on top",
	fewest = "Least uses on top",
	tip = {
		"When limited-uses spells are grouped in a single slot of the SPELLS",
		"inventory, the mod has to decide what order to show them in.",
		"Either copies with most uses left should be shown on top,",
		"or copies with least uses left.",
		"(You can also untick '{group_uses}' to give each number of uses left",
		"a slot of its own.)",
	},
}

-- A tick box.
T.set.show_locked = {
	name = "Show Locked Spells",
	tip = "Show spells you haven't unlocked yet in the SPELLBOOK panel",
}

-- A choice of two. It reads "Upon Storing A Spell: Switch to that spell's page".
T.set.on_store = {
	name = "Upon storing a spell",
	switch = "Switch to that spell's page",
	keep = "Keep the currently selected page",
	tip = {
		"When a spell is stored, the mod can automatically switch to the",
		"page it was stored at so it remains visible in the SPELLS inventory.",
		"Or it can stay on the page you currently have selected.",
	},
}

-- A line that is typed into. It reads "Panel Layer (Z-Index): -400". `how` is the tooltip's
-- last line.
T.set.panel_z = {
	name = "Panel Layer (Z-Index)",
	tip = {
		"Making this number lower causes the SPELLBOOK panel",
		"to be drawn in front of more things in the UI.",
		"Making it higher causes it to be drawn behind more things in the UI.",
	},
	how = "Left-click, then type a number. Right-click to reset",
}

-- A slider.
T.set.panel_pad = {
	name = "Panel Padding",
	tip = "The space around and between the things in the SPELLBOOK panel.",
}

-- The list "Unmanaged Spells", under a heading that folds ("+ Unmanaged Spells").
T.unmanaged = {
	heading = "Unmanaged Spells",
	-- The list's first line, grey, and the last lines of its tooltip (its first lines are
	-- `exact_tip`, below).
	sampo = "Sampo (exact match)",
	sampo_how = {
		"Matches 1 spell: Sampo",
		"Sampo can't be removed from this list",
	},
	-- An entry's line is the keyword alone ("bomb"), or this once a left-click has made it an
	-- exact match. {keyword}: what was typed.
	exact = "{keyword} (exact match)",
	-- An entry's tooltip begins with one of these two: for a keyword, and for an exact match.
	part_tip = {
		"Spells with this keyword in their name are left unmanaged.",
		"When unmanaged spells are added to a slot, they permanently occupy",
		"that slot, regardless of the page.",
	},
	exact_tip = {
		"The spell with exactly this name is unmanaged.",
		"When unmanaged spells are added to a slot, they permanently occupy",
		"that slot, regardless of the page.",
	},
	-- Then, while a game is running, which spells it matches: one of these three, with the
	-- spells' names after the last two ("Matches 6 spells: Bomb, Glitter bomb, ..."), and after
	-- six lines of names, `more`. {n}: how many.
	matches_none = "Matches no spells",
	matches_one = "Matches 1 spell:",
	matches_many = "Matches {n} spells:",
	more = "and {n} more",
	-- And an entry's tooltip ends with one of these two: for a keyword, and for an exact match.
	part_how = {
		"Left-click to make it an exact match",
		"Right-click to remove",
	},
	exact_how = {
		"Left-click to make it a general match",
		"Right-click to remove",
	},
	-- The list's last line, which is clicked and then typed into, and what it reads while it is
	-- typed into. {typed}: what was typed so far.
	add = "Add a keyword...",
	typing = "Add: {typed}",
	-- That line's tooltip while it isn't typed into, and the tooltip's last line.
	tip = {
		"Add a keyword: Spellbook doesn't manage spells that match this keyword.",
		"An unmanaged spell permanently occupies its slot in the SPELLS inventory,",
		"and 'Store all' doesn't automatically store an unmanaged spell.",
		"Spells from other mods that store extra data to enable special",
		"functionality should be set as unmanaged to avoid breaking that",
		"functionality when they're picked up.",
	},
	add_how = "Left-click, type a keyword, then press Enter",
}

-- The keyboard shortcuts, under a heading that folds ("+ Keyboard Shortcuts"). A shortcut's
-- line reads "Next Page: F", "Next Page: none", or "Next Page: press a key..." once it is
-- clicked. {code}: the number of a key that has no name. `how` is the last line of every
-- shortcut's tooltip.
T.shortcuts = {
	heading = "Keyboard Shortcuts",
	none = "none",
	waiting = "Press a key...",
	unknown_key = "key {code}",
	how = "Left-click, then press a key. Right-click to unbind",
}

-- Each shortcut's line and the first line of its tooltip.
T.key = {
	store_held = { name = "Store All: Held Wand", tip = "Stores every spell in your held wand" },
	store_all = { name = "Store All: All Wands", tip = "Stores every spell in all your wands" },
	page_prev = { name = "Previous Page", tip = "Switches to the previous page in the current chapter" },
	page_next = { name = "Next Page", tip = "Switches to the next page in the current chapter" },
	line_prev = { name = "Previous Chapter", tip = "Switches to the first page of the previous chapter" },
	line_next = { name = "Next Chapter", tip = "Switches to the first page of the next chapter" },
	merge_categories = { name = "{merge_chapters}", tip = "Triggers '{merge_chapters}' setting above" },
	group_uses = { name = "{group_uses}", tip = "Triggers '{group_uses}' setting above" },
	show_unowned = { name = "{show_unowned}", tip = "Triggers '{show_unowned}' setting above" },
	only_faves = { name = "{favorites_only}", tip = "Triggers '{favorites_only}' setting above" },
	show_options = { name = "{show_panel_options}", tip = "Triggers '{show_panel_options}' setting above" },
	collapse = { name = "Collapse or expand the panel", tip = "Collapses/expands the panel" },
	search = { name = "{filter_by_name}", tip = "Focuses the '{filter_by_name}' bar" },
}

-- A button. Clicked once it reads `again`. Its tooltip is `tip`, then `hint`; while there is
-- nothing to reset the button is grey and the tooltip ends with `at_default`.
T.set.reset_all = {
	name = "Reset All Settings",
	again = "Click again to reset all settings",
	tip = {
		"Resets every setting to its default, including the keyboard shortcuts.",
		"Left alone: the unmanaged spells, the panel's position and size",
		"and your favorites, which have buttons of their own below.",
	},
	hint = "Right-click a single setting to reset only that one.",
	at_default = "(Every setting is already at its default.)",
}

-- A button. While the panel is where it is to begin with, the button is grey and its tooltip
-- ends with `at_default`.
T.set.reset_panel_pos = {
	name = "Reset panel position and size",
	tip = {
		"The SPELLBOOK panel can be dragged around by its title bar,",
		"and resized by dragging the bottom and right edges.",
		"This button resets the size and position to the default.",
	},
	at_default = "(The panel is already at its default size and position.)",
}

-- A button. Clicked once it reads `again`. Its tooltip is `tip`, then how many favorites
-- there are: `none` (the button is grey then), `one` or `many`. {n}: how many.
T.set.remove_faves = {
	name = "Remove All Favorites",
	again = "Click again to remove all favorites",
	tip = "Remove the star from every spell you have marked as a favorite.",
	none = "(You have no favorites.)",
	one = "You have 1 favorite.",
	many = "You have {n} favorites.",
}

-- A tick box.
T.set.keep_log = {
	name = "Keep A Log",
	tip = "Keep a log of the mod's behaviour, for debugging and reporting issues.",
}

-- The log's last lines, under a heading that folds ("+ Log"). `empty` is shown, grey, while
-- there are no lines.
T.log = {
	heading = "Log",
	empty = "Nothing yet: the lines are filled in when a game is paused",
}

-- The menu's last line, grey. {version}: the mod's version, such as 1.3.0.
T.set.version = {
	name = "Version {version}",
	tip = {
		"The version of Spellbook Inventory your game is currently running.",
		"Please provide this version number when reporting a problem.",
	},
}
-- [menu text: end]

-- =============================================================================================
-- IN THE GAME
-- =============================================================================================
-- Tooltips drawn in the game have no full stops, and the game doesn't keep one on the screen:
-- a line of one can be as wide as the bookmark's first line below (67 characters), and no wider.

-- The SPELLBOOK panel: its title, on the title bar; what the filter box says while it is
-- empty; and what the page list says when it has no chapter to list.
T.panel = {
	title = "SPELLBOOK",
	filter_empty = "{filter_by_name}...",
	list_empty = "All Spells Hidden",
}

-- The panel's four boxes, each drawn after "[x] " or "[ ] ": the names at the top of this file.
T.box = {
	show_unowned = "{show_unowned}",
	only_faves = "{favorites_only}",
	merge_categories = "{merge_chapters}",
	group_uses = "{group_uses}",
}

-- The chapters' names, in the page list. A page has its chapter's name and its number
-- ("Projectiles 2") in the page list's messages and above the SPELLS inventory.
-- `all` is the one chapter that "Merge chapters" makes.
T.chapter = {
	all = "All spells",
	projectiles = "Projectiles",
	static = "Static projectiles",
	modifiers = "Projectile modifiers",
	multicasts = "Multicasts",
	materials = "Materials",
	other = "Other",
	utility = "Utility",
	passives = "Passives",
	-- The shorter names the page list uses for two of them while the panel is too narrow for
	-- the full ones. The panel's least width is what `modifiers_short` needs beside a card.
	static_short = "Static proj.",
	modifiers_short = "Proj. modifiers",
}

-- The line above the SPELLS inventory. It reads "Page: Projectiles 2" (or "Page: All Pages
-- Hidden" with no page to show), and at its right end "Store All: Held Wand / All Wands",
-- of which "Held Wand" and "All Wands" are buttons.
T.row = {
	page = "Page:",
	no_pages = "All Pages Hidden",
	store_all = "Store All:",
	held = "Held Wand",
	between = "/",
	all = "All Wands",
}

-- Why a Store all button is grey: its tooltip, and the message when its shortcut is pressed.
-- {perk}: the game's name for the perk. {mod}: another mod's name.
T.store = {
	no_held = "You have no held wand. Equip a wand first",
	no_wands = "You have no wands",
	not_here = "You cannot tinker with wands here",
	blocked = "Wand editing is blocked by {perk}",
	only_mountain = "Wands can only be edited in a Holy Mountain, or anywhere with {perk}",
	other_mod_held = "{mod} has not handed this wand over yet",
	other_mod_all = "{mod} has not handed one of your wands over yet",
	empty_held = "Your held wand has no spells to store",
	empty_all = "Your wands have no spells to store",
}

-- The tooltip of a faded slot in the SPELLS inventory, under the spell's name in capitals.
-- A spell you have no copy of: `unowned`, and under it `locked` if it isn't unlocked yet.
-- A spell whose copies can't be shown as a card: `unknown` or `not_shown`, and under it
-- `stays_one` or `stays_many`. {id}: the spell's id. {n}: how many copies.
T.slot = {
	unowned = "You own no copies of this spell",
	locked = "Not unlocked yet",
	unknown = {
		"Not in the game's spell list (ID {id})",
		"The mod that added it may be disabled",
	},
	not_shown = "The game didn't show this spell",
	stays_one = "Its 1 copy stays in the spellbook",
	stays_many = "Its {n} copies stay in the spellbook",
}

-- The tooltip of the bookmark in the SPELLS inventory's last slot.
T.bookmark = {
	title = "SPELLBOOK BOOKMARK",
	tip = {
		"This bookmark stops the SPELLS inventory from filling up completely",
		"The game can't move a spell into a full inventory,",
		"even one managed by a magical spellbook",
	},
}

-- The messages at the bottom left of the screen. Every one is written as `all` says, with the
-- message in place of {message}. {page}: a page's name ("Projectiles 2"). {box}: a box's name.
-- {spell}: a spell's name. {n}: how many spells.
T.message = {
	all = "Spellbook: {message}",
	-- a page selected in the page list, or with a shortcut
	page_selected = "{page} selected",
	-- one of the panel's boxes clicked
	ticked = "{box} ticked",
	unticked = "{box} unticked",
	-- a spell's star clicked
	fave_added = "{spell} added to favorites",
	fave_removed = "{spell} removed from favorites",
	-- the title bar's arrow, and the button beside it
	collapsed = "panel collapsed",
	expanded = "panel expanded",
	options_shown = "panel options shown",
	options_hidden = "panel options hidden",
	-- a spell picked up with the inventory closed: with the page it went to, or with none
	-- (the filter leaves the spell out)
	picked_up = "{spell} stored ({page})",
	picked_up_no_page = "{spell} stored",
	-- Store all
	stored_one_held = "stored 1 spell from your held wand",
	stored_many_held = "stored {n} spells from your held wand",
	stored_one_all = "stored 1 spell from your wands",
	stored_many_all = "stored {n} spells from your wands",
}
