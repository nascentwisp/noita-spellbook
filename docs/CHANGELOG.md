# Changelog

The version is in `files/version.lua`. It is shown at the bottom of the mod's settings and at the
start of each session's log. Each release has a heading here, newest first, and a git tag
(`v1.1.0`); its Workshop change note starts with the version.

## 1.1.0

- Left Shift + click on a wand spell stores it on a full page from any wand. Before, it did nothing
  on a wand with an always-cast spell, on any wand below one in the inventory, or on a wand with
  more than 26 slots. While Left Shift is held on a full page, the last card's slot is kept free
  (the card is drawn there), so the game moves the spell itself.
- Double-clicking a wand spell works in wands it missed before: in a wand with an always-cast
  spell (and the wands below it), and in the lower wands when a wand above has a tall picture
  (the game gives such a wand a taller panel; the mod took every panel to be the same height).
- A spell dragged from the row onto a wand lands in the slot it was dropped on. It could land in
  the wand's slot with the number of its slot in the row (dropped on the first slot from the row's
  seventh, it went to the wand's seventh).
- The log is kept all the time (the "Keep a log" setting, on to begin with; it replaces "Debug
  log", which was off to begin with). It starts each session with the mod's version, the mods
  enabled and the settings, says where each mouse press was and why no wand spell was found, and
  follows a pressed card to where the game puts it.
- The log's last lines are listed in the mod settings, under "Log", for a screenshot.
- Keyboard shortcuts for the spellbook's buttons, set in the mod settings; none has a key to begin
  with. Store all works by its shortcut with the inventory closed too.
- The mod has a version number, shown at the bottom of its settings.

## Before 1.1.0

Versions weren't numbered. The git history has every change.
