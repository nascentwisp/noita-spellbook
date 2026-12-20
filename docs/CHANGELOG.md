# Changelog

The version is in `files/version.lua`. It is shown at the bottom of the mod's settings and at the
start of each session's log. Each release has a heading here, newest first, and a git tag
(`v1.1.0`); its Workshop change note starts with the version.

## 1.3.5

Not released yet.

- The longer names in the mod settings are written in sentence case: "Show limited-uses
  spells with", "Upon storing a spell", "Collapse or expand the panel", "Reset panel position
  and size".

## 1.3.4

- The panel appears as the game's own wand panels do when the inventory opens: its box with
  the same small bounce, and what is in it fading in.
- The panel's options, its other labels and the names of the mod's settings and keyboard
  shortcuts are written with a capital on every word: "Filter By Name", "Show Unowned",
  "Store All: Held Wand / All Wands", "Show Panel Options", "Keep A Log".
- The panel has sounds: collapsing and expanding it sound as the inventory closing and
  opening, and its options button, a click on a page and the filter box (clicked into or
  cleared) click as the game's buttons do. The mouse coming onto a page in the page list has
  the game's sound for a button the cursor moves onto, and starring a spell and taking its
  star off each have a sound of their own.

## 1.3.3

- Fixed: with a mod that makes spells unlimited without the Unlimited Spells perk (the
  Workshop mod "Unlimited Spells", for one), a spell put into the spellbook had limited uses
  from then on, also when it was put back into a wand.

## 1.3.2

- Fixed: a spell stored while the filter box's text or "Favorites only" left it off the pages
  broke the run's save. After a save and quit the run came back without the spellbook's
  spells, and without some of the game's own records of the run (the perks picked among
  them). In 1.3.0 and 1.3.1, while "Keep a log" was on, as it is unless turned off. The
  update can't bring back what a run already lost.

## 1.3.1

- Fixed: on a game whose internal size was changed in config.xml (for a wide screen, for
  example) the mouse was taken to be in a second place, away from the game's cursor, and the
  favorites' star, the panel's edges, its title bar and the scroll bar only answered there.

## 1.3.0

- The search box is now "Filter by name": while it has text, every chapter holds only the
  spells whose names contain it, and a chapter with none isn't listed. There is no Search
  Results chapter any more: with "Merge chapters" ticked the results are together on the
  pages of All spells, and without it they stay in their own chapters. You stay on the page you are on
  while it has spells left, and clearing the box leaves you on the page you are on.
- While the filter box has text it has an "x" at its right end: click it to clear the box.
- Text too long for the filter box no longer runs out of the box and the panel: the box shows
  the part that fits.
- A key held down in the filter box repeats, as Backspace already did.
- The chapter "All" is now "All spells".
- A chapter no longer remembers a page that went away: it is on its last page then, and stays
  there if it gets more pages again.
- A new box, "Group uses", ticked to begin with. Unticked, a spell has a slot for each number
  of uses left among its copies, on its usual pages. It takes the place of the Copies pages:
  right-clicking a spell no longer does anything, and the right-click hint and its setting are
  gone.
- "Hide unowned" is now "Show unowned", ticked to begin with: untick it to list only the
  spells you have. If you had "Hide unowned" ticked, it starts unticked, and its shortcut
  keeps its key.
- Favorite spells: every spell's slot in the SPELLS inventory has a star at its top-right
  corner while the mouse is on the slot. Click the star to make the spell a favorite; its
  star then stays shown. Click it again to undo that. A new box, "Favorites only", leaves
  only your favorites on the pages; it has a setting and a keyboard shortcut of the same
  name. Favorites are the same in every run; the settings' "Remove all favorites" button
  removes them all.
- With "Show locked spells" on, the slot of a spell you haven't unlocked has a small lock at
  its bottom-left corner.
- The panel's controls are all above the page list, in this order: the filter box, "Show
  unowned", "Favorites only", "Merge chapters", "Group uses". The list reaches down to the panel's border; when
  it scrolls, a chapter at its bottom edge shows once it is wholly in view.
- A new button on the panel's title bar, left of the arrow, hides the filter box and the
  boxes and shows them again; the panel is shorter while they are hidden. They still
  apply while hidden. It has a setting, "Show panel options", and a keyboard shortcut.
- More messages at the bottom left of the screen: for a page selected, a spell added to or
  removed from your favorites, a box ticked or unticked, and the panel collapsed or expanded
  and its options hidden or shown.
- A new list in the mod's settings, "Unmanaged spells". The spellbook leaves a spell on it
  alone: it stays in the SPELLS inventory when you pick it up, as the Sampo does, and Store
  all leaves it in its wand. It is for spells from other mods that store extra data to enable
  special functionality, which they would lose in the spellbook. Add a keyword, part of a
  spell's name; left-click an entry to make it an exact match, for one spell alone;
  right-click it to remove it. While a game is running, an entry's tooltip says which
  spells it matches.
- The mod's settings begin with the panel's own controls: "Panel" (expanded or collapsed),
  "Show panel options", "Filter by name" (the filter box's text, which can be typed there
  too), then the four boxes in the panel's order.
- A new button in the mod's settings, "Reset all settings", puts every setting back to its
  default. It leaves the unmanaged spells alone, and the panel's position and
  size and your favorites, which have buttons of their own.
- Taking the Unlimited Spells perk now gives the spells it never makes unlimited (Black hole
  is one) their full uses in the spellbook, as the game does for the ones you carry. If the
  perk is taken away again, every limited-use spell in the spellbook is at its full uses.
- With no spell to list, the panel reads "All spells hidden" and the line above the SPELLS
  inventory "Page: All pages hidden", in place of "No spells yet" and "No pages yet"; the
  same when the filter box's text is what leaves none.
- The setting "Panel layer (z-index)" is a line you click and then type a number into, in
  place of a text box; a right-click on it puts -400 back. The button "Reset panel layer
  (z-index)" is gone.
- "Group uses" has a setting and a keyboard shortcut of its own; the shortcut "Search" is now
  "Filter by name".
- While a spell is dragged off several copies, the number of copies left is always in front
  of the next copy's picture: the picture could cover it.
- The Store all shortcuts act only while the inventory is open, as the other shortcuts do:
  a key pressed during play can no longer empty a wand.
- Fixed: turning the mouse wheel over the panel after clicking on it could leave the next
  wand or item switched on as if held, beside the one you held: a flask left so poured when
  you fired your wand. An item left so by an earlier version is put right by holding it and
  then holding another.

## 1.2.2

- Fixed: for Workshop subscribers the last line of the mod's settings read "Version ?"
  instead of the mod's version.
- The search's chapter is called "Search Results" ("Search" where the panel is too narrow).
- A search page is named as its chapter is, "Search Results 0", without the search text.
- With no pages yet, the line above the SPELLS inventory reads "Page: No pages yet".
- The bookmark sits in the middle of its slot.
- The panel's page list has the held wand panel's background, black and slightly see-through,
  with a thin line above and below the list.
- The panel's spacing is even: the same space around and between its title, its boxes, the
  page list's cards and the search box. A new setting, "Panel padding", sets how much.
- The panel is a little larger for it: 128 by 226 pixels with its border at its usual size
  (from 125 by 222), and 88 wide at its narrowest (from 85).
- Fixed: a click near the top of a page number, or between two chapters, could select one
  page and then at once another (the number above it, or its chapter's first page).
- Fixed: while the panel's scroll bar was dragged, the lines and numbers the mouse passed over
  lit up, the resize marker showed at the panel's edge, and letting go over a page number
  selected that page. Now nothing else reacts to the mouse while the scroll bar, an edge or
  the title bar is dragged.

## 1.2.1

- Fixed, with the multiplayer mod Entangled Worlds: a spell another player dropped was stored
  when you picked it up but also stayed on the ground, so it could be picked up again and
  again. The Spellbook now waits until Entangled Worlds has handed the spell over before it
  stores it, and the Store all buttons wait the same way for a wand another player dropped.
- The mod is named "Spellbook Inventory" everywhere: on the Workshop, in the README and in the
  mod settings, as it already was in the Mods menu.

## 1.2.0

The SPELLBOOK panel:

- It has a fixed height, with the search box at its bottom. Its usual height has room for the
  eight spell types. With more chapters than fit, the page list scrolls smoothly, with a scroll
  bar beside it: drag the bar, turn the mouse wheel while the panel has focus, or select a page
  and the list scrolls to it.
- It has focus from a click on it until a click elsewhere: its border and title bar are
  brighter, and the mouse wheel scrolls its list and doesn't change the wand or item you hold.
- Its bottom edge resizes its height, down to one chapter, and the corner between the right and
  bottom edges resizes both. A small arrow at the mouse shows which way an edge resizes, and
  four arrows on the title bar show that it moves the panel. "Reset panel position and size" in
  the mod settings resets the height too.
- It can be made a little narrower (85 pixels with its border, from 89) and as wide as the
  screen (it stopped at 140 more than its narrowest).
- A new setting, "Panel layer (z-index)", sets the layer the panel is drawn at, with a button
  to reset it.

The page list:

- A spell type's set of pages is called a chapter: the "Merge types" box is "Merge chapters",
  and the shortcuts "Previous line" and "Next line" are "Previous chapter" and "Next chapter".
  The two boxes have no tooltips.
- Each chapter remembers its last selected page, saved with the run. A chapter with the arrows
  keeps showing that page's number while another chapter is selected; click the number to go
  back to it.
- The shortcuts "Previous page" and "Next page" stay in the selected chapter, going round from
  its last page to its first and back (they went on into the next chapter).

The SPELLS inventory:

- Its empty last slot shows a faint red bookmark, whose tooltip says why the slot is kept
  empty.
- The Store all buttons have a tooltip only while they are grey, saying why, and not straight
  after the click that made them grey.
- The search box says "Search spells..." until something is typed, also after it is clicked.
  It has no tooltip any more (it covered the box).

Wording:

- What players read says "SPELLS inventory" where it said "SPELLS bar".
- The mod settings' tooltips are reworded, in full sentences.
- In the Mods menu the mod is "Spellbook Inventory": its full name was too long for the list.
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
- The panel's usual place and width are new: under the SPELLS inventory's panel with their
  right edges in line, and 125 pixels wide with its border, enough for eleven page numbers on
  one row. (At 89 it clears a 26-slot wand at the screen's right edge.)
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
