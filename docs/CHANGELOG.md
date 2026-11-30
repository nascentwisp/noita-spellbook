# Changelog

The version is in `files/version.lua`. It is shown at the bottom of the mod's settings and at the
start of each session's log. Each release has a heading here, newest first, and a git tag
(`v1.1.0`); its Workshop change note starts with the version.

## 1.1.0

- A page holds 15 spells, not 16: the row's last slot is left open on every page, so the game
  always has an empty slot to put a spell in. Double-clicking or Left Shift + clicking a wand
  spell now stores it from any wand, on any page: the game moves it into the open slot itself.
  (Before, on a full page the game did nothing, and the mod's own handling of those clicks missed
  wands with an always-cast spell, wands below a wand with a tall picture, and wands with more
  than 26 slots. That handling is removed.) A spell picked up with the inventory open is stored
  on a full page too.
- The SPELLBOOK panel is narrower: 89 pixels with its border, from 106. At the screen's right
  edge it no longer covers the end of a 26-slot wand. For that, three names are shortened in the
  page list ("Proj.", "S. Proj.", "Proj. Mod."), the "Merge categories" box and setting are now
  "Merge types", and a line's page numbers go on a second row beside its card when one isn't
  enough. The arrows and counter ("« < 00/24 > »") are for a line with more pages than fit on
  two rows (14 or more; they were for more than 10).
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
