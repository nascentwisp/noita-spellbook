# Changelog

The version is in `files/version.lua`. It is shown at the bottom of the mod's settings and at the
start of each session's log. Each release has a heading here, newest first, and a git tag
(`v1.1.0`); its Workshop change note starts with the version.

## 1.2.0

Not released yet.

- The row's empty last slot shows a faint red bookmark (a new picture: a tag with a gold ring
  and a string), whose tooltip, "SPELLBOOK BOOKMARK", says why it is kept empty.
- What players read says "SPELLS inventory" where it said "SPELLS bar".
- At its least height the panel's page list shows its first chapter and no more.
- Each chapter remembers its last selected page, saved with the run. A chapter with the arrows
  keeps showing that page's number while another chapter is selected; click the number to go
  back to it.
- Fixed: an item (the Sampo) dragged from the slot beside the bookmark onto the bookmark was
  drawn over it; the bookmark now moves to the slot the item left.
- The SPELLBOOK panel has a fixed height, with the search box at its bottom. Its usual height has
  room for the eight spell types. With more lines than fit, the page list scrolls smoothly, with
  a scroll bar in a gutter of its own (the panel is 4 wider while it scrolls). It scrolls with
  the bar, with the mouse wheel while the panel has focus, and by itself to the line of a page
  just selected.
- The panel has focus from a click on it until a click elsewhere: its border and title bar are
  brighter, and the mouse wheel scrolls its list and doesn't change the wand or item you hold.
- The panel's bottom edge resizes its height, and the corner between the right and bottom edges
  resizes both. A small arrow at the mouse shows which way an edge resizes, and four arrows
  on the title bar show that it moves the panel. "Reset panel position and size" in the mod
  settings resets the height too.
- A spell type's set of pages is called a chapter: the "Merge types" box is "Merge chapters",
  and the shortcuts "Previous line" and "Next line" are "Previous chapter" and "Next chapter".
  The two boxes have no tooltips.
- Collapsed, the panel keeps the extra width it has while its page list scrolls.
- A new setting, "Panel layer (z-index)", sets the layer the panel is drawn at, with a button
  to reset it.
- The mod settings' tooltips are reworded, in full sentences.
- The Store all buttons have a tooltip only while they are grey, saying why, and not straight
  after the click that made them grey.
- The panel can be made a little narrower (85 pixels with its border, from 89) and as wide as
  the screen (it stopped at 140 more than its narrowest).
- The search box says "Search spells..." until something is typed, also after it is clicked,
  exactly where typed text appears. It has no tooltip any more (it covered the box).
- The README and the Workshop description are reworded, and the long details file is split into
  a shorter reference for players (docs/DETAILS.md) and notes on the code (docs/DEVELOPMENT.md).

## 1.1.0

- A page holds 15 spells, not 16: the row's last slot is left open on every page, so the game
  always has an empty slot to put a spell in. Double-clicking or Left Shift + clicking a wand
  spell now stores it from any wand, on any page: the game moves it into the open slot itself.
  (Before, on a full page the game did nothing, and the mod's own handling of those clicks missed
  wands with an always-cast spell, wands below a wand with a tall picture, and wands with more
  than 26 slots. That handling is removed.)
- The SPELLBOOK panel is narrower: 89 pixels with its border, from 106. At the screen's right
  edge it no longer covers the end of a 26-slot wand. For that, two names are short in the page
  list ("Static proj.", "Proj. modifiers"), the "Merge categories" box and setting are now
  "Merge types", and a line's page numbers go on a second row beside its card when one isn't
  enough. The arrows and counter ("« < 00/24 > »") are for a line with more pages than fit on
  two rows (they were for more than 10).
- The panel can be made wider or narrower by dragging its right edge (from 89 pixels with its
  border to 229): the names are in full and the page numbers on one row, as far as they fit.
  The width is kept, and "Reset panel position" in the mod settings is now "Reset panel
  position and size".
- The panel's usual place and width are new: under the spell row's panel with their right edges
  in line, and 125 pixels wide with its border, enough for eleven page numbers on one row. (At
  89 it clears a 26-slot wand at the screen's right edge.)
- The cards at the start of the page list's lines and the title bar's arrow have no tooltip any
  more.
- The panel can be dragged partly off the screen; enough of its title bar stays on to drag it
  back.
- A spell dragged from the row onto a wand lands in the slot it was dropped on. It could land in
  the wand's slot with the number of its slot in the row (dropped on the first slot from the row's
  seventh, it went to the wand's seventh).
- The log is kept all the time (the "Keep a log" setting, on to begin with; it replaces "Debug
  log", which was off to begin with). It starts each session with the mod's version, the mods
  enabled and the settings, says where each mouse press was and whether Left Shift was held, and
  follows a pressed card to where the game puts it.
- The log's last lines are listed in the mod settings, under "Log", for a screenshot.
- Keyboard shortcuts for the spellbook's buttons, set in the mod settings; none has a key to begin
  with. Store all works by its shortcut with the inventory closed too.
- The mod has a version number, shown at the bottom of its settings.

## Before 1.1.0

Versions weren't numbered. The git history has every change.
