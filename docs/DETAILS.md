# Spellbook: full details

Everything about the mod: how it behaves, the settings, what has been confirmed in play, troubleshooting, and how the code works. The short version is in the [README](../README.md).

The spell row in the inventory screen (Tab) shows one page of the spellbook at a time. The pages
are made by the spellbook: every spell you have, sorted by type and in the game's own order. The
cards in the row are real cards, so you move spells between the spellbook and your wands with the
normal drag-and-drop.

Contents: [Install](#install) · [Quick start](#quick-start) · [How it works](#how-it-works) ·
[Moving spells](#moving-spells) · [The page list](#the-page-list) · [Store all](#store-all) ·
[Keyboard shortcuts](#keyboard-shortcuts) · [Settings](#settings) · [Save data](#save-data) ·
[Status](#status-what-has-been-confirmed-in-play) · [Troubleshooting](#troubleshooting) ·
[Reporting a problem](#reporting-a-problem) · [Development](#development) ·
[Changelog](CHANGELOG.md)

## Install

1. Copy the `spellbook` folder into Noita's `mods` folder (Steam: right-click Noita >
   Manage > Browse local files > `mods`). Replace any older copy.
2. Enable "Spellbook Inventory Manager" in the Mods menu on the main screen. It does not need unsafe mods.
3. Other inventory mods may not work well alongside it; turn them off if anything goes wrong.

The `tests` and `dev` folders are for development only; they do nothing in the game.

## Quick start

- Pick up spells as usual. They go into the spellbook.
- Open the inventory. The spell row shows one page of your spells. Drag a spell from it into
  a wand to take one copy; drag a spell from a wand into the row to store it.
- The pages are listed in the SPELLBOOK panel at the top right, like a table of contents: one
  line per spell type, with every spell in the game you have unlocked, faded where you have none.
  Rest the mouse on a name to look at that page; click it to select it. Drag the panel by its
  title bar to move it.
- Tick "Merge types" (at the top of the panel) to put every spell on one line, "All";
  tick "Hide unowned" to see only the spells you have.
- Type in the search box (at the bottom of the page list) to see the spells whose name holds the text.
- Right-click a spell to see every copy of it, one per slot, by uses left.
- In a Holy Mountain, double-click (or Left Shift + click) a spell in a wand to store it, or use "Store all: Held
  wand / All wands" (beside the game's "SPELLS" label) to store a whole wand's spells.
- Beside "SPELLS", "Page: Projectiles 0" (for example) says which page the row shows.
- Each of the spellbook's buttons can have a key: see [Keyboard shortcuts](#keyboard-shortcuts).

## How it works

### Groups

The spellbook keeps copies in groups: every copy of one spell with one exact number of uses left.
"Black Hole, 3 uses" and "Black Hole, 0 uses" are two groups.

- On the spell type and search pages, each spell takes one slot, however many groups it has.
  The card shown is the copy with the most uses left (or the fewest, as set in the settings);
  the number in the bottom-right corner is how many copies of the spell you have in all (shown
  when there is more than one). The number in the top-left is the game's own uses count of the
  copy shown; the count is drawn the same way (the game's small numbers font and grey, no
  shadow), in the opposite corner.
- Dragging the card out takes that copy; the next one by uses left then shows in the slot.
  Once you drag it (the mouse moved a little with the button held: a press alone doesn't lift
  the card), the slot already shows that next copy, with the count one
  less; the real card is put there when you let go. For the last copy it already shows the
  spell faded, as it will be (unowned spells shown), or stays empty ("Hide unowned").
- To pick an exact copy (for example a 0-use copy for Greek letter spells), right-click the card:
  its copies pages give each number of uses a slot of its own, with its count (see [Pages](#pages)).
- When a spell's last copy leaves, the spells after it move up a slot.

### Pages

Each spell type (Projectiles, Static projectiles, Projectile modifiers, Multicasts, Materials,
Other, Utility, Passives: the game's own names for them, which it shortens to "Static proj." and
"Proj. modifier" in a spell's tooltip) has its own pages, one slot per spell, in the game's spell order,
15 spells to a page: a spell row has 16 slots, and the last is left open (see
[The spell row](#the-spell-row)). Pages are numbered from 0 ("Projectiles 0", "Projectiles 1",
...). Projectile modifiers, the longest with 143 spells, needs 10 pages (11 with the Sampo
carried, when a page holds 14). Where its panel is too narrow for them, the page list shows two
of the names short, as the game's tooltips do: "Static proj." and "Proj. modifiers"; everywhere
else they are in full.

With "Merge types" ticked there is one line of pages instead, "All 0", "All 1", ...: every
spell, in the same order as the type pages put them one after another (all the projectiles, then
the static projectiles, and so on). Its card is the game's "All spells" spell. Everything else
below is the same, with All in place of the type pages.

- A type only has as many pages as it needs. With "Hide unowned" ticked, a type you have no
  spells of has no pages: with just two Spark Bolts, the only page is Projectiles 0.
- Every spell in the game you have unlocked has a slot, faded where you have none (spells not
  unlocked yet too, with the "Show locked spells" setting; one you own is always shown), so the
  pages are the same every time. With "Hide unowned" ticked, only the spells you have get slots,
  so the pages close up.
- Spells from a mod that is disabled stay in the spellbook, at the end of "Other", drawn as a faded
  placeholder; the tooltip gives the spell's ID and how many copies are kept. When the mod is
  enabled again, the cards come back.

Two more kinds of page are listed below the spell types while they exist:

- **Search** ("Search 'mana' 0", ...): the spells whose name holds the text in the search box
  (any case), grouped and ordered as on the type pages, the ones you have none of
  too, faded (unless "Hide unowned" is ticked). A search with no results has one empty page. Typing selects it; clearing the
  box (delete the text, or right-click the box) goes back to the type page you were on.
- **Copies** ("Copies of Black Hole 0", ...): right-click any card (also a spell with unlimited uses, for consistency,
  though then every copy is the same).
  Each group of that spell (its copies with the same number of uses left) gets a slot of its
  own, with its count, ordered by uses left as in the settings, so you can take exactly the copy
  you want (copies with the same uses are the same). Taking one shows the group's next copy in
  its slot; taking a group's last copy, its slot goes and the slots after it move up. The copies pages close when you
  select another page: by clicking it, or by typing a search (which selects the search page). If you take every copy out, the copies
  page stays, empty, so a copy put back shows on it again.
  Until you first do it, a hint at the bottom of the screen says "SPELLBOOK: Right-click a
  limited-uses spell in your inventory to see all its copies" while the mouse is on a spell
  with limited uses in the spell row (one of the spellbook's cards, which right-clicking works
  on) whose copies have at least two different numbers of uses, so there is a copy to choose; it
  hides again when the mouse moves off. It shows while the mod setting "Show right-click hint" is on (as it is to begin with); the first
  right-click on a card turns the setting off. It can be turned on or off there at any time.

When a spell is stored while a search or copies page is selected and that page shows it, the
page stays selected. These pages aren't saved: a run loads on the type page you were last on.

### The spell row

While the inventory is open, the spell row shows the selected page as real cards (or the page
whose name the mouse is resting on; see [The page list](#the-page-list)). While the inventory
is closed, the spellbook keeps the row empty, so picking up a spell always has room; the spell goes
straight into the spellbook.

The spellbook never changes the row while a mouse button is held, so it never interferes with a
drag in progress. It acts once you let go.

The row's last slot is left open on every page: no spell is shown there. The game needs an empty
slot in the row to put a spell in, when you double-click or Left Shift + click a spell in a wand
(with no empty slot the game does nothing). Whatever arrives there is stored at once, so the slot
is empty again. You can also drop a wand spell on it. (The game doesn't let you pick a spell up
while the inventory is open, so that isn't a way one arrives; a script or another mod can put
one in the inventory then, and it is stored from whichever empty slot it lands in.)

Items the game keeps in the spell row (the Sampo) stay where they are, and every page leaves
their slot free, so no spell is hidden under one: with the Sampo in the row, a page holds 14
spells, and the open slot is the last one the Sampo isn't in. The game puts a picked-up Sampo in the first free slot (slot 1, as the row is empty
while the inventory is closed); drag it to the last slot to keep it at the end of the row, and
the pages follow. (The spellbook can't move it there itself: the game undoes a script setting
the slot of something already in the row.)

## Moving spells

Everything uses the game's normal controls. A card in the row stands for one copy.

| You do this | Result |
|---|---|
| Drag a card into a wand | One copy goes in. If the group has more, the next copy shows in the slot. |
| Drag a card onto a spell in a wand | The game swaps them: one copy goes into the wand, and the wand's spell is stored. |
| Drag a card out of the inventory | One copy is thrown. |
| Drag a card to another slot of the row | It goes back to its slot as soon as you let go: pages are always in order. |
| Drag a wand spell into the spell row | It is stored, wherever you drop it (onto a card too: the spellbook's card stays in the spellbook). |
| Double-click, or Left Shift + click, a spell in a wand | It is stored. Both are the game's own: it moves the spell into an empty slot of the row (the row's last slot is always open for that), and it is stored from there. The spellbook does nothing of its own for them. Right Shift doesn't do it, as in the game. |
| Press "Store all: Held wand" / "All wands" | Every spell in the wand you hold / in all your wands is stored; always-cast spells stay. |
| Pick up a spell | It is stored. (The game only lets you pick one up with the inventory closed.) |
| Right-click a card | Its copies pages open (see [Pages](#pages)). Nothing moves. |
| Pick up a spell refresher | Limited-use spells in the spellbook are refilled, as the game refills the spells you carry (see below). |

The spell refresher refills every limited-use group to full uses; groups of a spell that end
up with the same uses combine. Groups with unlimited uses (for example after the Unlimited
Spells perk) stay unlimited. With the inventory open, the refill waits until no mouse button is
held. (This used to be a setting; it always happens now.)

When a spell is stored, the page it is on is selected, so it stays in view (except with Store
all, which stores many at once, and with the setting "Upon storing a spell" set to "Keep the
currently selected page": then the page shown stays the same). A spell picked up with the inventory closed gives a message
saying which page it went to.

With "Keep the currently selected page", a spell the game put in the row that belongs to another
page (one from a wand: dropped there, double-clicked or Shift-clicked; or one a script or
another mod put there) is drawn flying from that slot to its page's button in the SPELLBOOK panel:
- the line's first page: the line's card;
- other pages: the page's number, the card shrinking as it lands;
- a line with "< 11/62 >": the line's card;
- the panel collapsed: its title bar.

The page's button then blinks three times in the hover yellow. (If the page shown by then holds
the spell, the flight ends at its slot in the row.) The spellbook plays no sound: the game plays
its own when it moves a spell. The flight is fast at first and slows as it lands, and takes 6 to
16 frames depending on the distance. Store all doesn't fly its spells.

Moving spells into or out of wands only works where wands can be edited. For dragging,
double-clicking and Shift-clicking, the game itself refuses (with no message). The spellbook's
own way (Store all) checks the same thing as a level: a Holy Mountain counts 1, each "Tinker with Wands Everywhere" effect (the perk, its
potion effect, the meditation cube) adds 1, and each "No wand editing" effect (the perk, or its
potion effect) takes 1 away. Wands can be edited while the level is above 0, so the two perks
cancel out: editing only in a Holy Mountain. Picking up spells and throwing them work anywhere.

One of the spellbook's cards that turns up in a wand is a copy taken out, however it got there
(with the mouse, or a gamepad), unless a wand spell turned up in its slot of the row at the same
time: then the game swapped the two (a wand spell dropped onto the card), and the card is taken
back out of the wand.

## The page list

The page list is in a panel titled SPELLBOOK. Its usual place is at the top, under the spell
row's panel, with its right edge in line with that panel's right edge (its border ends at
x 513, and its top is at y 50): left of the game's own list of your perks, stains and other
effects, whose names reach about x 519. Its usual width is 125 with its border: enough for
eleven page numbers on one row, 3 apart, which is what Projectile modifiers needs with every
spell shown and the Sampo carried. (The place and the width are where the user put the panel in
play.) The game's first wands have only a few slots, so their boxes stay well clear of it (a
wand box reaches past it only from 19 slots). At its least width, 89 with its border, it can be
dragged to the screen's right edge clear of every wand: a 26-slot wand's last slot ends at
x 544, 7 before it.

The panel is drawn in front of the inventory, but behind the game's own tooltips, so a spell's
tooltip is never hidden under it. Its title bar, an amber strip with SPELLBOOK
in it, gets lighter under the mouse: press on it and move the mouse to drag the panel. It stays
where it is let go, and is in the same place in later runs (a hidden mod setting). It can be
dragged partly off the screen, to the left, the right or the bottom: 30 pixels of its title
bar's width always stay on the screen, and its title bar never goes above or below the screen,
so it can be dragged back. Dragging it doesn't change the spell row or the page selected.

The panel's right edge can be dragged to make the panel wider or narrower: the edge lights up
(the hover yellow) under the mouse, within 4 pixels outside the panel. The panel's left edge
stays where it is. It can be as narrow as 89 with its border, and up to 140 wider than that;
the width is kept for later runs like the place. The page list fills the width it is given (see
below): from 103 wide every name is in full, from 112 Projectile modifiers' ten page numbers
are on one row, 3 apart, and at its usual 125 its eleven with the Sampo are too. The edge can't
be dragged while the panel is collapsed. "Reset panel position and size" in the mod settings
puts the panel back in its usual place, at its usual width.

At the right end of the title bar is an arrow, grey, white under the mouse (drawn as a small
triangle, not a character of the font). While the panel is open it points up: click it to
collapse the panel to just its title bar, and it points down; click it again to expand the panel.
It has no tooltip.
Pressing on the arrow doesn't drag the panel; the rest of the title bar still does, collapsed or
not. The spell row keeps showing the page selected. Collapsing gives back the search box's
keyboard (and your controls). The panel stays collapsed in later runs (a hidden mod setting).

Each line of the page list starts with a card, drawn as the inventory draws one: the type's
card background with the icon of a spell typical of the type, as a quick reference. They are
Spark bolt (Projectiles), Explosion (Static projectiles), Homing (Projectile modifiers), Double spell
(Multicasts), Water (Materials), Alpha (Other), Long-distance cast (Utility) and Energy shield
(Passives). The Copies line shows the spell whose copies are open. The Search line has a
magnifying glass (the mod's own `files/search_icon.png`, drawn in the game's style) on the
inventory's empty slot box. Beside the card is the line's name, and
under it its page numbers, from 0, so the two lines of text are about as tall as the card's
picture; a line with only one page has just its name, centred on the card. The lines are 20
apart (4 between the cards' pictures). The card graphic has a transparent edge 2 wide, so the
cards are drawn 2 further left than the boxes and the search box: their frames line up with the
search box's left edge (and the page numbers have 2 more pixels). At its least the panel is as
wide as "« < 00/28 > »" needs beside a card (see below); nothing else in it needs more. The
search box is as wide as the panel.

- "Merge types", at the top, then "Hide unowned": see [Pages](#pages). Both are
  unticked to begin with. Each is drawn as "[x]" while ticked and "[ ]" while not, white while ticked, dark grey otherwise, and is the same as the
  mod setting of that name.
- One line per spell type, then a "Copies" line and a "Search" line while those pages exist (see
  [Pages](#pages)). The numbers under a line's name (0, 1, 2, ...) are its pages; a line with
  only one page has no numbers. The card, the name and the "0" are one button for the first
  page: with the mouse on any of them (or anywhere else on the line, see below) all three light
  up, for the selected page all three are gold, and a click on
  any selects it. The names and numbers are dark grey, the game's hover yellow while the mouse is
  on one or in its area, and the selected page is gold.
  The name also stands for the whole line: it is gold while any of the line's pages is
  selected, and lights up while any of the line's page buttons is under the mouse (another
  number, or an arrow of "< 11/62 >"); the card and the "0" only for the first page. Each line is
  laid out for the panel's width, by itself, with the first of these that fits: its name in full
  or short ("Static proj.", "Proj. modifiers"); its page numbers on one row, 3 pixels apart,
  then 2 apart; then on two rows (as many on the first as fit beside the card, the rest under
  them, starting under the "0", the line 9 taller), 3 apart, then 2. At the panel's least width,
  with every spell shown, Projectiles has 7 and 2 and Proj. modifiers 7 and 3 (7 and 4 with the
  Sampo carried). A line with more pages than fit on two rows (at the least width 15 or more:
  the All line, copies of a spell you have hundreds of, a big search) shows "« < 11/62 > »"
  under its name instead: white buttons for the first, previous,
  next and last page (« and » are single characters of the game's font, two chevrons
  close together), dark grey (and not buttons) where they would go nowhere, and
  which page out of the last: the page number gold when one of the line's pages is selected, the
  "/62" (the last page's number) dark grey (the line's name is gold while any of its pages is
  selected). The number has as many digits as the last, with leading zeros ("< 00/20 >",
  "< 000/124 >"), so "/62" and the
  arrows stay in the same place on every page. Resting the mouse on an arrow or the counter doesn't look at another page (the
  selected page stays shown), and a press on the counter does nothing.
  Like a line's last page number, "»" stands for the rest of its row, to the panel's right edge:
  anywhere there it lights up and a press goes to the last page (a press on "»" itself is the
  game's click on it, when the press is let go). Nothing in the page list has a tooltip (the cards, the names, the numbers, the arrows): it
  would cover most of the panel (the cards below a name, the numbers along) while the mouse
  moves over them, and the page under the mouse is shown in the spell row anyway.
- Rest the mouse on a line for a moment to look at its first page in the spell row, or on one
  of its other page numbers to look at that page. A whole line stands for its first page: the
  panel's full width and the line's full height, so the lines touch, apart from the areas of the
  numbers from 1 up (and the arrows of "< 11/62 >"). Each page number's area reaches halfway into
  the gaps beside it, so the areas touch too, and the last one of a row reaches the panel's right
  edge, so moving on past it doesn't go back to the first page. The two rows of numbers touch as
  well, and the first number of the second row reaches the panel's left edge, under the card. The number
  areas take the lower part of the line, where the numbers are; right of the name above them is
  still the first page. Once a page is shown that way, moving to another
  line or number shows that page at once, so a sweep down the lines or along the numbers shows
  each page in turn, never the selected page in between; moving off the lines (the boxes, the
  title bar, the search box, or off the panel) shows the selected page again at once. A click
  anywhere on a line selects its first page, and anywhere in a number's area that page. Which
  area the mouse is in is worked out from its position, so exactly one is lit at a time, and a
  page's name or number lights up in the same hover yellow whether the mouse is on its text or
  elsewhere in its area.
  Beside SPELLS, "Page:" (the same grey as SPELLS) is followed by the page's name: gold for the
  selected page, and the game's hover yellow while you look at another (the same yellow as the
  name under the mouse). The cards can't be moved while
  looking, since the mouse is on the list.
- Click a name to select that page: it stays shown.
- If the selected page stops existing (its last spells left), the last page of that type is
  selected, or else the first page.
- The search box, at the bottom: click it to type (it says "Search..." while empty). It
  takes no typing until you click it, so running with the mouse over it types nothing. Once
  clicked, typing works with the mouse anywhere (letters, Shift for capitals, digits, space and
  - ' , .; keys are read by their position, so other keyboard layouts type what a QWERTY keyboard
  would), and holding Backspace keeps deleting. Its border
  lights up white while it has the keyboard. While it has
  the keyboard, your controls are switched off so typing doesn't also work the game's keys
  (switching wands with the number keys, for example); clicking again (anywhere, the box too), Enter or
  Escape gives the keyboard back, and so does closing the inventory. Right-click it to clear it;
  if it has the keyboard, it keeps it, so you can type a new search straight away. (With your
  controls off the game's GUI may not follow the mouse, so then whether the mouse is on the box
  comes from the mouse's position in the world, which does.)

## Store all

"Store all: Held wand / All wands" is on the line beside the game's "SPELLS" label, at the
right end of the spell row (further right if the page name is long). "Held wand" stores every
spell in the wand selected in the quickbar; "All wands" every spell in all the wands in the
quickbar. Always-cast spells stay in their wands. "Store all:" and "/" are the same grey as SPELLS.

The two buttons are white while they can be used; their tooltips say what they do in one line.
When they can't be used (wands can't be edited here, see [Moving spells](#moving-spells); no
wand selected; nothing to store, e.g. "Your held wand has no spells to store"), they are dark grey and don't light up under the mouse, and the
tooltip says why under what it does, briefly ("You cannot tinker with wands here"). The
message when one is used anyway says it in full (a Holy
Mountain or Tinker With Wands Everywhere needed; or blocked by No Wand Tinkering).

## Keyboard shortcuts

Each of the spellbook's buttons can have a key. None has one to begin with, so nothing clashes
with the game's keys or another mod's. Set them in the mod settings, under the heading "+ Keyboard
shortcuts" (click it to unfold it): click a shortcut's line, then press the key, with the mouse
still on the line. Right-click a line for no key. Escape can't be a shortcut's key. The game's own
keys still do what they do, so pick keys the game doesn't use.

| Shortcut | What it does |
|---|---|
| Store all: Held wand | Stores every spell in your held wand, with the inventory open or closed (where wands can be edited, like the button; a message says what was stored, or why not). |
| Store all: All wands | The same for all your wands. |
| Previous page / Next page | Selects the page before or after the selected one, in the page list's order: after a line's last page comes the next line's first page, and after the last page of all, the first. |
| Previous line / Next line | Selects the first page of the line above or below, round in the same way. |
| Merge types / Hide unowned | Ticks or unticks the box. |
| Collapse or expand the panel | The same as the arrow on the panel's title bar. |
| Search | Gives the search box the keyboard (expanding the panel if it is collapsed); Enter or Escape gives it back. |

A shortcut acts once each time its key goes down. Apart from the two Store all shortcuts, they
only work while the inventory is open. None works while the search box has the keyboard (the keys
are typed there) or while a mouse button is held.

## Settings

Mod settings, in the game's Mods menu:

| Setting | Default | What it does |
|---|---|---|
| Merge types | Off | Every spell on the pages of one line, "All", in the same order, instead of a line per spell type. The same as the "Merge types" box in the page list. |
| Hide unowned spells | Off | No placeholders for spells you own no copies of. The same as the "Hide unowned" box in the page list. |
| Show locked spells | Off | With Hide unowned off, also placeholders for spells you haven't unlocked yet. |
| Show limited-uses spells with | Most uses on top | Which copy of a limited-uses spell its slot shows (Most uses on top or Least uses on top); copies pages, opened by right-clicking it, are ordered the same way. |
| Upon storing a spell | Switch to that spell's page | Switch to that spell's page: the spell row shows the page a stored spell went to. Keep the currently selected page: the page shown stays the same (the message for a spell picked up with the inventory closed still says which page it went to). |
| Show right-click hint | On | The hint at the bottom of the screen about right-clicking a spell to see its copies, shown while the mouse is on a limited-uses spell in the spell row whose copies differ in uses. Turned off by itself the first time you right-click a card. |
| Reset panel position and size | (a button) | Puts the SPELLBOOK panel back in its usual place and at its usual width, after it has been dragged or resized; greyed out while it is so. |
| + Keyboard shortcuts | (a heading, folded) | A key for each of the spellbook's buttons, none to begin with (see [Keyboard shortcuts](#keyboard-shortcuts)). |
| Keep a log | On | Records what the spellbook does. The last 400 lines are saved with the run (see [Reporting a problem](#reporting-a-problem)). |
| + Log | (a heading, folded) | The log's last 30 lines as they were when the game was paused, newest at the bottom, under a line with the mod's version: for a screenshot. |
| Version | (text, such as "Version 1.1.0") | The version of the mod you have. |


## Save data

- The spellbook is saved with the run, in the world's global values. It survives save-and-quit and
  is reset by a new game.
- If the game is saved while the inventory is open, the cards shown in the row are not counted
  twice when the save is loaded.
- When the player entity is replaced (polymorph and back), the spellbook takes over the new spell
  row without counting its cards again.

## Status: what has been confirmed in play

The mod was written without access to the game and tested against a stand-in for the Noita API
(see [Development](#development)). Everything below has been confirmed by playing:

- The spell row shows a page as real cards; dragging them into and out of wands works. One copy
  per drag into a wand or out of the inventory, and the next copy appearing in the slot (drawn
  in the dragged card's slot as soon as the card is lifted, lined up with a real card); for the
  last copy, the spell drawn faded there straight away (unowned spells shown).
- A card moved within the row (or two swapped) going back to its slot and staying there: it is
  replaced by a new card in its slot, as setting its slot back didn't stick (the game moved it
  back again every two frames).
- A wand spell dropped into the row being stored, and its page selected; one dropped onto one
  of the spellbook's cards: that card taken back out of the wand.
- Double-clicking, and Left Shift + clicking, a wand spell: stored. (Confirmed while the
  spellbook had handling of its own for both; that was removed once the row always had an open
  slot for the game to move the spell to.)
- The "Upon storing a spell" setting.
- A stored spell flying to its page's button in the panel, which blinks.
- "Store all: Held wand / All wands": placement beside SPELLS, greyed out when they can't be
  used, their tooltips.
- Pickups and their messages; the spell refresher waiting for the mouse button, unlimited groups
  staying unlimited.
- Group counts lining up with the game's inventory and looking the same as its uses count.
- The pages: filled in order, appearing and disappearing as spells come and go, placeholders
  for unowned spells, one line, All, in type order, the last page of a line being selected when
  the selected page goes, placeholders for spells from a disabled mod.
- The SPELLBOOK panel: its usual place (4 pixels below the spell row's panel, as the wand panels
  sit below theirs), the title bar, dragging it, the arrow collapsing it to its title bar and
  expanding it again, in the same place in later runs, "Reset panel
  position" (now "Reset panel position and size"; the panel was then kept wholly on the screen); its two boxes, "Merge types" (called "Merge categories" then) and "Hide unowned", both unticked to begin with
  (the mod settings menu not undoing a change made with them).
- Everything the spellbook draws (the panel, the counts and faded spells over the spell row, the
  flying spells) in front of the game's world and UI but behind its tooltips.
- The page list: the cards at the start of the lines, the names and page numbers beside them,
  the card, name and 1 lighting up together, page numbers spaced the same on every line,
  "« < 12/63 > »" for a line with too many pages (« and » for the first and last pages, close
  together; » standing for the rest of its row, to the panel's edge; the number with leading
  zeros, so the arrows stay in the same place on every page; the counter not selecting page 1,
  which once moved > under the mouse so the release clicked it); looking at a page by resting
  the mouse on its name (a whole line standing for its first page, each number's area reaching
  into the gaps beside it, a sweep down the lines or along the numbers showing each page at
  once, and the selected page again as soon as the mouse leaves the lines), clicking to select
  it, a release over a name not counting as a click, the hover highlight staying on the button
  under the mouse when the row changes.
- Search and copies pages: right-clicking a card opens its copies pages, taking a copy from
  them; the search box (typing, the controls switched off while it has the keyboard and back on
  afterwards, right-click to clear, the white frame, only the box itself counting as under the
  mouse).
- The right-click hint and the "Show right-click hint" setting.
- Loading a save keeps the spells shown in the row.
- The log being saved with the run (in `world_state.xml`).
- Items in the spell row (the Sampo): its slot left free on every page, wherever it is dragged
  to (any slot), and the pages following.
- Page numbers from 0 everywhere (the page list, the page names beside SPELLS, in tooltips and
  messages).
- The page list's cards drawn 2 further left, their frames in line with the search box.
- Copies pages grouped: one slot per number of uses, with its count.
- The game moving a Shift-clicked wand spell into an empty slot of a row otherwise full, from a
  wand with an always-cast spell, and the spell being stored from there (seen in the log, when
  that slot was emptied only while Left Shift was held; the slot is now always open).
- The version as the last line of the mod settings.
- Keyboard shortcuts: setting a key in the mod settings, and using them.
- A card dragged from the row onto a wand landing in the slot it was dropped on (before the
  spellbook waited for it to settle, it landed in the wand's slot with the number of its slot in
  the row; the log shows the game giving it its wand slot one frame after it is let go).
- The open slot: the row's last slot empty on every page, 15 spells to a page (14 with the
  Sampo); a double-clicked or Left Shift + clicked wand spell landing there and being stored,
  both moved by the game, with nothing of the spellbook's own handling those clicks. (It
  replaces a slot emptied only while Left Shift was held, with the card drawn in it: the drawn
  card didn't move as the game's cards do, seen in play.)
- The narrow panel, 89 wide with its border at the least (it was 106): the box "Merge types",
  and a line's page numbers on two rows beside its card when one isn't enough, then the arrows
  and counter ("« < 12/63 > »") for a line with more pages than fit on two rows (they were for
  more than 10). (Tried first at 76 wide, with every page a number on as many rows as it took
  and no arrows: the user asked for the arrows back, and the panel is at least as wide as they
  need.)
- Dragging the panel's right edge to resize it: the edge lighting up, the width following the
  mouse and kept, the names in full and the numbers on one row as it gets wider, and back to
  two rows and the short names ("Static proj.", "Proj. modifiers") at its least.
- Dragging the panel partly off the screen, and enough of its title bar staying on to drag it
  back by.
- The panel's usual place and width, which the user set in play (its area at 390,50, 121 wide).
- No tooltip on the cards at the start of the page list's lines, or on the title bar's arrow
  (both had one: "View page: Projectiles 0", "Collapse the panel" / "Expand the panel").
- The log's last lines in the mod settings, under the heading "Log": filled in when the game is
  paused, long lines carried on to fit the menu's width.
- The headings "+ Keyboard shortcuts" and "+ Log" in the mod settings ("-" while unfolded):
  white, with no tooltip, their lines hidden while folded. (A fold arrow picture beside the name
  was covered by the menu's yellow arrow for the line under the mouse, seen in play.)

Not yet confirmed (new behaviour is listed here until it has been seen working in play):

- Spells added by other mods. They should get slots in their spell type's pages, after the
  game's own; a spell whose type isn't one of the game's eight goes under Other, so the panel
  keeps its eight lines however many spells are added (more spells only means more pages: a
  second row of page numbers, then the arrows). Not tried with any spell mod yet.
- The code reorganised into smaller files (see [Files](#files)), with no change meant except
  one: mouse presses are read once a frame for every part of the mod, so a button already held
  when the inventory opens is never a press. The tests pass; it hasn't been played yet.
- Polymorph (the spellbook taking over the new player entity's row, with the inventory open or
  closed).
- The Holy Mountain detection for the Store all buttons, and the
  wand-editing level ("No Wand Tinkering" blocking the spellbook's own ways, and cancelling out
  "Tinker With Wands Everywhere").
- No tooltips on the page numbers or the lines' names.
- The right-click hint shown only while the mouse is on a limited-uses spell in the spell row
  whose copies have at least two different numbers of uses.
- "Page:", "Store all:" and the "/" between the Store all buttons in the same grey as SPELLS.
- A line's name gold while any of its pages is selected, and lit up with any of its page
  buttons under the mouse.
- Fixes from the review (each with a test, in `tests/edge_*.lua`): the Unlimited spells perk
  taken with the inventory closed leaving the row empty; the controls coming back after
  polymorph while typing in the search box; one of the spellbook's cards in a wand at a save or
  polymorph not counted twice; a card moved into a wand without its press being seen (or with a gamepad)
  kept there; a refresher still waiting at a save done after loading; storing a spell with
  copies open closing them, or selecting the page with the new copy; "<" dark grey on a line
  whose page isn't selected; a spell unlocked during the run getting its placeholder; the panel
  not jumping to the mouse after the inventory was closed mid-drag, and its place kept as whole
  pixels.
- The "Unlimited spells" perk. The game makes the spell cards the player has unlimited when the
  perk is taken (`GameRegenItemActionsInPlayer`), but the spellbook keeps its copies as counts.
  So once the perk is taken (`perk_infinite_spells` in the world state), every group with uses
  left of a spell the perk affects is combined into the spell's unlimited group, and so are
  limited copies stored later; spells the game marks `never_unlimited` keep their uses (and the
  spell refresher still refills them), and so do spells from a mod that isn't loaded. The row
  is refilled, not while a mouse button is held.

## Troubleshooting

- **Counts or buttons don't line up with the spell row**: the positions are fixed values for a
  640 × 360 UI (see `ROW_X`, `ROW_Y`, `PITCH` in `files/ui/widgets.lua`). Send a screenshot.
- **Clicking the SPELLBOOK panel picks up a card under it**: the game still sees clicks on what
  is under the panel (a mod can't stop that), so don't leave it over the spell row or a wand.
- **The SPELLBOOK panel is in the way**: drag it by its title bar somewhere else, partly off the screen if you like. "Reset panel
  position" in the mod settings puts it back in its usual place.
- **The Store all buttons stay grey in a Holy Mountain**: the mod looks for the game's workshop area by
  tag (`workshop_aabb`, then `workshop`); the tag may be wrong. Send the log.
- **Double-clicking or Shift-clicking a wand spell does nothing**: both are the game's own, and
  only work where wands can be edited. The game moves the spell into the row's last slot, which
  the spellbook keeps empty: if that slot isn't empty, or the spell stays in it, send the log.
- **Something went to the wrong place, or anything else**: see
  [Reporting a problem](#reporting-a-problem).

## Reporting a problem

The spellbook keeps a log of what it does, all the time (the mod setting "Keep a log", on to begin
with), so what led to a problem is already recorded when it happens. To send it:

1. Pause the game (Esc) and open the mod's settings.
2. Click the heading "+ Log", near the bottom. The log's last 30 lines are listed, newest at the
   bottom, under a line with the mod's version.
3. Take a screenshot (F12 with Steam; two if the lines don't fit on one) and post it in the
   Workshop comments or a GitHub issue, with what you did and what you expected.

The lines are the log as it was when the game was paused. The log holds its last 400 lines, more
than the menu shows. For all of them, save and quit:
they are saved with the run in `%USERPROFILE%/AppData/LocalLow/Nolla_Games_Noita/save00/world_state.xml`,
under the key `spellbank2_debug_log`. (The normal game, `noita.exe`, doesn't write a mod's log
lines to `logger.txt`; `noita_dev.exe` does, starting with `[spellbook]`.)

Each session's lines start with the mod's version, the mods enabled and the spellbook's settings.
After that the log records mouse presses (where, and whether Left Shift was held), releases,
keyboard shortcuts, every card the
spellbook places, and every copy stored or taken out. A card of the row that is pressed on is
followed for a moment: each change of where it is (the row, which wand and slot, the world) is a
line, so the log shows where the game put a dragged card and whether that changed afterwards. The version is also the last line of the
mod's settings.

## Development

### Files

Each Lua file starts with a comment saying what it holds. They all share one global table, `SB`.
`init.lua` loads them in the order below; when it is loaded, a file only uses what the files
before it define (once running, any of them calls any other through `SB`).

| File | What it holds |
|---|---|
| `init.lua` | Entry point: loads the files below, and runs the spellbook every frame (also while the game is paused by the inventory). |
| `settings.lua` | The mod settings (the game's `mod_settings` format). The mod reads them with `SB.setting(id)`. Also the menu's own drawing: the two folding headings, a shortcut's line taking a key, the log's last lines. |
| `mod.xml` | The mod's name and description. |
| `workshop.xml`, `workshop_preview_image.png` | For the Steam Workshop upload (`noita_dev.exe -workshop_upload`): the name, tags, the folders left out (`tests`, `dev`, `docs`: so the GIFs in `docs/media` stay on GitHub), and the preview picture. The description is set on the Workshop page itself. |
| `files/version.lua` | The mod's version (`SPELLBOOK_VERSION`), read by `init.lua` and by `settings.lua`. |
| `files/core.lua` | What every part shares: reading and changing settings (`SB.setting`, `SB.set_setting`, which also updates the mod settings menu), the log (`SB.log`), messages, the mouse buttons (`SB.buttons`, `SB.button_held`), the Shift keys' codes. |
| `files/spells.lua` | The game's spell list (`SB.actions`, `SB.info`), locked spells, whether the Unlimited spells perk has been taken. |
| `files/groups.lua` | What the spellbook holds, as groups (`SB.add`, `SB.change_count`); the refresher and the Unlimited spells perk changing them; saving and loading. No entity code. |
| `files/pages.lua` | The pages, worked out from the groups (`SB.layout`, `SB.resolve`, `SB.page_sig`): spell types (or All), search results, copies. No entity code. |
| `files/cards.lua` | Entities: the player's inventory, reading a card, the mark on the spellbook's own cards, removing cards, telling the game to show changes. |
| `files/row.lua` | Keeping the spell row in line with the spellbook (`SB.reconcile`); emptying and refilling the row; pickups; taking over a new player entity's row. |
| `files/wands.lua` | Wands: their spells, the wand-editing level, Store all. |
| `files/view.lua` | Which page is selected and which one the row shows: storing a spell selects its page; looking at a page by resting the mouse on its name; search and copies pages; the two boxes; the right-click hint. |
| `files/keys.lua` | Keyboard shortcuts: each one's key (a mod setting) and what it does (`SB.run_shortcuts`). |
| `files/game.lua` | Each frame's order (`SB.tick`): mouse presses, the refresher, the Unlimited spells perk, the sync; loading, and the player entity being replaced. |
| `files/ui/widgets.lua` | What the drawing shares: the inventory's measured positions, colours, layers, every widget ID (`W.ID`), and helpers (text, images, buttons, `hit_area`). |
| `files/ui/spell_row.lua` | At the spell row: the page name and Store all beside SPELLS; over the row, counts, the next copy of a dragged card, faded placeholders. |
| `files/ui/search.lua` | The search box: typing, and the player's controls switched off while it has the keyboard. |
| `files/ui/panel.lua` | The SPELLBOOK panel: its place and width, the title bar and its collapse / expand arrow, the edge it is resized by, the two boxes, the page list. |
| `files/ui/flights.lua` | Stored spells drawn flying to where they went (their page's button in the panel, which then blinks). |
| `files/ui/draw.lua` | Each frame's drawing in order (`SB.draw_ui`), the mouse position, the right-click hint. |
| `files/spell_refresh_append.lua` | Appended to the game's spell refresher script; signals a refresh through a global value. |
| `files/slot_hitbox.png` | An 18×18 transparent image placed over each card to tell where the mouse is. |
| `files/search_icon.png` | The magnifying glass at the start of the Search line in the page list (16×16, drawn in the game's style). |
| `tests/` | The stand-in Noita API and the tests (see below). |
| `dev/restart_game.ps1` | (`-Dev`: starts the game's dev build, `noita_dev.exe`, which has its own save, key bindings and mod list.) Restarts the game so it loads the mod's latest files, as the Mods menu's "Restart with enabled mods active" does: closes it the way its window's X does, then starts it with that button's options (`-no_logo_splashes -gamemode 4294967295 -save_slot 0`), which continue the run without the main menu. |
| `dev/workshop_description.txt` | The Steam Workshop page's description (Steam's BBCode), to paste into the page. |
| `dev/spellbook_dev/` | A second mod, "Spellbook dev tools", for development only. It needs unsafe mods. It writes Spellbook's log to `io/log.txt` as it grows, and runs the Lua in `io/command.lua` each time that file changes, putting what it returns in `io/result.txt`. `dev/setup_dev_tools.ps1` links it into the game's mods folder; `dev/in_game.ps1 -Code '...'` runs a command and prints the result. It is off unless enabled in the Mods menu. |
| `docs/CHANGELOG.md` | What changed in each version, newest first. |
| `dev/release.ps1` | Releases the version in `files/version.lua` (see [Versions and releases](#versions-and-releases)). |
| `dev/title/make_title.py` | Draws the "Noita Spellbook" title in the style of the Noita logo and puts it in the bottom-left corner of `dev/title/screenshot.png`, making `workshop_preview_image.png`. N, o, i, t and a are copied from the logo (`dev/title/noita_logo.png`, 1 pixel per pixel); other letters come from u/Viowlet's Noita Blackletter font (downloaded on the first run into `dev/title/font/`, which git leaves out), shaded by rules fitted to the logo. Run `python dev/title/make_title.py` (needs Pillow and numpy); `--help` lists the options (text, scale, margin, glow). `--check` makes sure "Noita" comes out as the logo, pixel for pixel, and says how close the shading rules come to the logo's hand-drawn shading. It also writes the title alone, transparent and 1 pixel per pixel, to `dev/title/title_1x.png`. |

### Data model (`files/groups.lua`, `files/pages.lua`)

- `SB.groups`: kind (`"ID#uses"`) → `{ kind, id, uses, count }`. `id` is the spell's action id;
  `uses` is -1 for unlimited spells. There is one group per kind. `SB.add` and
  `SB.change_count` are the only ways groups are made and removed; they raise `SB.version`.
- Pages aren't stored. `SB.layout()` works them out, and keeps the result until something it
  depends on changes (`layout_key`: `SB.version`, the settings, which spells are unlocked, the
  row's size and the slots items are in, the search text, the spell whose copies are open and
  its counts). It returns
  `pages`, `by_key`, `by_type`, and `page_of[kind]`. A page is
  `{ key = "type:number", type, number, name, entries }` (`number` and the saved keys count from
  1; the numbers shown, in `name` and the page list, from 0: `SB.page_label`); an entry is `{ id, group, groups }`:
  one per spell, `groups` all its groups by uses left and `group` the first (the card shown;
  reps stand for that group); neither for a spell shown faded. Entries are by slot: the slot of
  an item in the row (`SB.reserved`, set by `SB.row_snapshot` from the row's children that have
  an `ItemComponent` but no `ItemActionComponent`) holds `SB.RESERVED` instead, so entry n is
  always slot n. The count drawn is worked out from
  `groups` when drawn (counts change without `SB.version` changing). With no pages, `by_key`
  holds one empty page, `"none"`.
- Page types 0 to 7 are the spell types; 10 (`SB.ALL`) is the All line, with "Merge types" ticked.
  Search results (8, `SB.SEARCH`, while `SB.search_text` isn't empty) and copies (9,
  `SB.COPIES`, while `SB.copies_of` is a spell id) are in `by_type` and `by_key` but not in
  `pages` or `page_of` (`SB.is_special(key)`). Copies entries are one group each
  (`groups = { group }`, marked `one_group`), so the count drawn is that group's. `SB.LIST_ORDER` is the order of the
  page list's lines, and `SB.TYPE_NAMES` their names.
- `SB.selected` is the selected page's key; `SB.home` the last spell type page selected (what
  is saved, and what a search or copies page that has gone falls back to). `SB.resolve(key)`
  gives the nearest page that exists (the key itself, the last page of its type, `SB.home` for
  a search or copies page, the first page).
- `SB.page_sig(page)` is what a page holds, slot by slot, as one string. The row is refilled
  when it changes.
- Saved in global values: `spellbank2_stacks` (`ID#uses=count;...`) and
  `spellbank2_selected`. The keys keep the mod's old name, Spell Bank, so runs saved before the
  rename still load ("stacks" is an old name for groups). A save from the version with your own
  pages still loads (the `@page.slot` after each group is ignored, and groups of a kind
  combine); the first version's storage (`spellbank_stacks`) is no longer read.

### The sync (`files/row.lua`, `files/game.lua`)

- **Reps**: the cards the spellbook puts in the row. Each is created with `CreateItemActionEntity`
  and `GamePickUpInventoryItem`, given its slot, and marked with a `VariableStorageComponent`
  named `spellbank_rep` (so a save made with the inventory open can be cleaned up on load).
  `SB.reps` maps card entity → group kind; `SB.rep_slot` the slot it was placed in.
- **`SB.reconcile(snap)`** runs every frame while the inventory is open. It does nothing while
  a mouse button is held, or until every card (and item) in the row has reported the same slot
  two frames running ("settled"), or until each of the spellbook's cards that has left the row
  has been in the same place (the same wand and slot, or the world) three frames running
  (`SB.left`): a card dropped on a wand is in the wand at once but still has its slot of the row
  then, and gets the slot it was dropped on a frame later; a refresh of the inventory in between
  left it in the wand's slot with that number (seen in play, in the log). Its slot in the row
  goes on showing the next copy while the sync waits.
  Then, in order:
  1. reps no longer in the row: one copy taken off their group (into a wand, or thrown). A rep
     in a wand, not pressed on, with a wand spell now in its slot of the row, was swapped there by
     the game (a wand spell dropped onto it), so it is taken back out of the wand;
  2. reps still in the row: removed if their group has gone (its copies joined another group,
     which counts the rep's copy too); stored again if their uses changed; replaced (removed, and
     a new card placed in their slot in step 4) if they moved, as the game undoes a script
     setting a card's slot;
  3. cards in the row the spellbook didn't place (from a wand, or picked up): stored with
     `SB.store`, which also selects their page;
  4. if the page shown still holds what the row was filled with (`SB.row_sig`), empty slots
     that should show a card get one (worked out by slot, since a copies page shows one group in
     several slots); otherwise `SB.update_display` refills the whole row.
- **The open slot** (`SB.open_slot`, set by `SB.set_reserved` with the items' slots): the last
  slot no item is in is left out of every page, like an item's slot (`SB.reserved`), so the row
  always has an empty slot for the game to put a spell in. Step 3 stores whatever arrives there.
  Not if that would leave no slot for spells.
- **Emptying the row** (`SB.empty_row`): a last sync, then the reps are removed (their copies
  are already counted). Done when the inventory closes, when a refresher is picked up with it
  open, and before the row is refilled (`SB.relayout`).
- **Mouse buttons**: read once a frame, at its start (`SB.read_buttons` in `init.lua`), into
  `SB.buttons` (`left`, `right`, `pressed`, `released`, `right_pressed`), so every part sees the
  same press; a button already held when the inventory opens isn't a press. Whether a button is
  held right now is `SB.button_held()`.
- **Presses**: a left press on a rep (known from the hitbox under the mouse in the previous
  frame's drawing) goes in `SB.pressed`, kept through 3 syncs that ran to the end after the
  release (the game moves a released card within a few frames; frames waiting for a held
  button don't count). A press elsewhere that isn't on one of the mod's buttons is the game's,
  and only logged: the game moves a double-clicked or Shift-clicked wand spell into the row's
  open slot itself, and step 3 stores it from there.
- **Right presses**: a right press on a rep opens its spell's copies pages
  (`SB.show_copies`); the row changes once no button is held, like any page change.
- **Clicks on release**: the game reports letting go of a drag over a button as a click on it
  (seen in play), so the spellbook's buttons ignore clicks for 2 frames after a release that
  followed a press on a card or in the inventory.
- **What the row shows** (`SB.update_display`, `files/view.lua`): the selected page, or the page
  whose button (name, number or card) the mouse has rested on for 8 frames (`SB.hover_target`,
  set by the drawing; a whole line counts as its first page's button); once one is shown that
  way, another page's button shows its page at once, and none shows the selected page at once. It only changes
  the row when `SB.row_quiet()`: no button held, the last sync ran to the end, no press waiting.
- **The game changing the player's spells**: a refresher (`SB.refresh_uses`) or the Unlimited
  spells perk (`SB.make_unlimited`) changes the groups. The game changes the row's cards too, so
  they first get their group's uses back (`SB.reset_row_uses`) and are then replaced.
- **Player entity replaced** (`SB.player_changed`): the spellbook's record of its cards is
  dropped (their copies are counted in groups) and the new row is taken over as at load
  (`SB.take_over_row`).
- **Inventory closed** (`SB.inventory_closed`): the row is emptied, what was under the mouse and
  any press in progress are forgotten, and any card that appears in the row is a pickup and is
  stored immediately (`SB.store_pickups`).
- **Refreshing**: the game only shows cards the mod adds after `Inventory2Component.mForceRefresh`
  is set; wands are reloaded by also setting `mActualActiveItem` to 0. Both are only done
  outside drags.

### Assumptions about the game

Measured or confirmed:

- The game doesn't let the player pick a spell up while the inventory is open (as the user knows
  the game). A script can still put one in the inventory then (`GamePickUpInventoryItem`): it
  goes into the row's first empty slot (seen in the log, with the dev tools' `give`).
- The game moves a double-clicked or Shift-clicked wand spell into an empty slot of the row
  itself, and does nothing when there is none (Shift-click seen in the log; double-click as the
  user knows the game). The mod has no handling of its own for either, and doesn't work out where
  the inventory draws wand spells. (It did, for a double-click of its own, from measured wand
  panels; the measurements are in the git history, before 1.1.0's release.)
- A wand's slots start at x ≈ 26, 20 apart, 18 wide; a 26-slot wand fits on one line, its last
  slot ending at x 544. The SPELLBOOK panel is 89 wide with its border, so at the screen's right
  edge it starts 7 after that slot. (It was 106 wide, and covered the slot's last 10 pixels.)
- The UI is 640 × 360; the first spell slot's box starts at (191, 21), slots are 20 apart and
  18 wide (measured from screenshots). The inventory's
  wands, items and spells panels end at y = 43, and the wand panels' border starts at y = 47. The
  SPELLBOOK panel's border is at y = 48 in its usual place (its area's top is y = 50, where
  the user put it in play; it was 49, for a border at 47 like the wand panels').
- With the inventory open, the game lists stains, other effects and perks down the right edge,
  one per line, with their names to the left of the icons (reaching about x = 519 in the
  screenshots seen; a longer name may reach further). Many kinds of effects can be listed, so
  the panel doesn't try to stay below that list: it sits left of it, its border ending at
  x = 513 (the game's panel graphic draws its border about 2 outside the area it is given).
  A wand's box reaches x ≈ 26 + 20 × its slots (a 26-slot wand's reaches ≈ 552).
- The spell row is a single line. Changing `Inventory2Component.full_inventory_slots_x/y`
  makes it run off the screen (26 × 1) or hides the second row (13 × 2), so 16 × 1 is the
  only usable size.
- A dragged card stays in the spell row until the mouse is released.
- A card dropped into the row from a wand reports its old wand slot for a frame.
- Mod GUI widgets don't block the inventory's own mouse input.
- Letting go of a dragged card over a mod's GUI button counts as a click on the button.
- The game keys a GUI widget's hover highlight to its ID, so each widget's ID depends only on
  what it is (a slot, a page, a button).

Assumed, not confirmed:

- The mod settings menu has its own Lua, which can't read the mod's values: the log's newest
  lines reach it in a hidden mod setting (`log_view`), written when `OnPausedChanged` says the
  game was paused (not by the inventory).
- The game's Lua API has no clipboard function (none in its documentation), so the log can't be
  copied by a button; and the game doesn't copy text out of a text box (tried in play, with the
  log in one in the mod settings: Ctrl+A and Ctrl+C did nothing).
- `ModGetActiveModIDs()` lists the mods enabled (for the log's first lines; "?" without it).
- A wand whose spells are removed while the inventory is closed (Store all by a shortcut) is
  reloaded by the same refresh as with it open (`mForceRefresh`, `mActualActiveItem` set to 0).
- Wands can be edited while a level is above 0: a Holy Mountain counts 1, each
  `EDIT_WANDS_EVERYWHERE` game effect adds 1 and each `NO_WAND_EDITING` takes 1 away (both
  effects are in the game's data: perks, potion effects, the meditation cube; how the game
  combines them is the user's understanding, not seen in the data). The game refuses drags into
  or out of wands by itself where they can't be edited.
- With `ControlsComponent.enabled` false, the game's GUI may not follow the mouse (a click
  elsewhere wasn't seen as elsewhere, in play), so while the search box has the keyboard any
  left click gives it back. The log records each click on it with what the GUI saw.
- `ControlsComponent.enabled` set to false stops the game's keys (moving, switching wands,
  opening the inventory) while the search box has the keyboard. `GuiTextInput` takes typing
  whenever the mouse is over it, without a click (seen in play), and none when drawn with
  `GUI_OPTION.NonInteractive`. With the mouse off it, it takes none (seen in play). So the game's box
  only shows the text, drawn non-interactive, and the spellbook reads the keys itself with
  `InputIsKeyDown` (SDL scancodes, the same for every keyboard layout).
- Nothing in the game uses a right press on a card in the spell row.
- A card dropped onto an occupied slot swaps with the card there (in the row, and between the
  row and a wand).
- A card released outside the inventory loses its parent (lands in the world) within 3 frames.
- A wand spell pressed and let go without moving goes back into its wand slot.
- The Holy Mountain's editing area is an entity tagged `workshop_aabb` with a
  `HitboxComponent`; the perk is the game effect `EDIT_WANDS_EVERYWHERE`.
- The spell refresher's script is `data/scripts/items/spell_refresh.lua` with an
  `item_pickup` function.
- `GuiText(gui, x, y, text, scale, font, is_pixel_font)` draws with another font; the card
  counts use `data/fonts/font_small_numbers.xml`, the font of the game's uses count.
- Lower GUI z values draw in front; negative values draw above the inventory. The game's own
  tooltips are in front of layers down to -500 and behind -1000 (seen in play, with boxes drawn
  at several layers under a spell's tooltip). Everything the spellbook draws is between 0 and
  -500: its drawing over the spell row at -300, the panel at -400, the flying spells at -450.
- `GuiImageNinePiece` with no sprite given draws the game's own panel graphic
  (`data/ui_gfx/decorations/9piece0_gray.png`), used for the SPELLBOOK panel.
- The mouse position in UI pixels is the mouse's world position (`DEBUG_GetMouseWorld`)
  relative to the camera, scaled by `VIRTUAL_RESOLUTION_X/Y` to the UI, as Spell Lab Shugged
  works it out.
- A transparent `GuiImage` behind the page list reports the mouse over it without stopping
  the page names (buttons drawn in front of it) from being hovered and clicked.
- The game's report of the mouse over transparent images is unreliable for areas that touch or
  sit behind buttons (seen in play, sweeping along page numbers that each had such an area): two
  areas sharing an edge both counted as under the mouse there, and an area behind a number's
  text didn't count while the mouse was on the text, though one drawn earlier did. So the page
  list's line and number areas are worked out from the mouse's position (`W.mouse_in`), not from
  the game. The names and numbers are still the game's buttons (for their hover sound and
  clicks), and the game's own hover of a button's text reaches a pixel or so past the text, so at
  the edge between two numbers both can light up for a pixel (seen in play; left as it is: drawing
  them as buttons the game doesn't react to fixed it but lost the sound). A button lit by an area
  is drawn in the game's hover yellow (`W.button`); one the game has the mouse on is asked for in
  white, which the game draws in that yellow.
- `GamePickUpInventoryItem` puts the card in the row at once (one of the mod's cards found on the ground
  that was never seen in the row is taken as the game not showing it).
- `ModSettingSet` together with `ModSettingSetNextValue` changes a runtime setting so that
  the mod settings menu shows and keeps the new value.
- The Sampo (`data/entities/animals/boss_centipede/sampo.xml`, 三宝磨 in Chinese) is an item
  with `preferred_inventory="FULL"` and no `ItemActionComponent`, so it goes in the spell row,
  in the first free slot, and can be dragged within it like a card (swapping with one dropped
  onto). Other mods' items like it are treated the same.
- Polymorph replaces the player entity, and the new one's spell row holds copies of the old
  row's cards, with their components.
- The game counts an image as under the mouse within a square as wide as it is drawn, whatever
  its height scale (seen in play: a transparent image drawn 98 × 11 over the search box showed
  its tooltip and took clicks 85 below the box). So the transparent areas that tell where the
  mouse is (the search box, the title bar, the whole panel) are made of squares as big as the
  area's shorter side (`W.hit_area` in `files/ui/widgets.lua`); the tests' stand-in counts images the same
  way. (A height scale of 0 also means "the same as the width scale"; the height the game
  reports for the search box is only used if it looks right, 6 to 22, and is written to the
  log.)
- The game keeps its own record of where each card in the spell row is: setting the slot of a
  card already there (`ItemComponent.inventory_slot`) is undone (seen in play: a card moved
  within the row and put back that way went back to where it was dropped, every two frames).
  A new card takes the slot it is given. The tests' stand-in does the same.
- `EntityKill` removes an entity only at the end of the frame: until then `EntityGetWithTag`
  still lists it (seen in play: when a save was loaded, the row's cards, just killed, were taken
  for cards left on the cursor, and every spell shown lost a copy). The tests' stand-in does the
  same.

### Tests

The tests run the mod's own files against a stand-in for the Noita API (`tests/stubs.lua`),
with LuaJIT, the Lua that Noita uses (on Windows, MSYS2's `mingw-w64-ucrt-x86_64-luajit`
works):

```
cd spellbook
sh tests/run.sh
```

Each test sets up groups, acts out what the game would do (for example moving a card into a
wand with `set_parent`, or into a slot with `set_slot`), steps frames with
`OnWorldPostUpdate`, and checks the spellbook's state with `check(condition, message)`. GUI calls
are recorded in `gui_log`; tests click widgets with `click = { match = label_or_sprite }` and
hover with `hover_label` / `hover_xy`. `tests/helpers.lua` has the shared helpers: stepping,
reading the row and wand (`row_str()`), a page's contents (`page_str(key)`), and `where(id)`,
which counts a spell's copies everywhere (spellbook, wand, ground). `tests/game_sizes.lua` gives
a test the panel as the game lays it out: text as wide as the game reports it, and the game's
own number of spells of each type (both asked in the game).

| Test | Covers |
|---|---|
| `layout.lua` | Pages worked out from groups: order, one slot per spell (the copy shown, the count of all copies, the next copy showing), uses order, page breaks, pages closing up, unowned spells shown, spells from a disabled mod. |
| `row_drags.lua` | One copy into a wand or thrown, the next copy showing, a card moved within the row (or two swapped) replaced in its slot, a quick second press. |
| `wand_to_spellbook.lua` | Wand spells dropped into the row; the two kinds of swap. |
| `follow_stored.lua` | The "Upon storing a spell" setting: "Switch to that spell's page" to begin with; "Keep the currently selected page": a pickup, a spell dropped into the row and one the game moved into the open slot leaving the page shown as it was, the pickup message still naming the spell's page; Switch again. |
| `store_all.lua` | Store all (Held wand, All wands): everything but always-cast spells, the wand-editing level, greyed out with the reason, empty wands, no wand selected. |
| `pickups.lua` | Pickups with the inventory closed; a spell put in the inventory while it is open (by a script or another mod: the game doesn't let the player pick one up then); the page selected. |
| `page_numbers.lua` | A line's page numbers: their areas reaching into the gaps, a rest before the first page shows, a sweep showing each page at once, the selected page at once off the numbers, a click in a gap; the last number's area reaching the panel's right edge; the rest of a line (its whole width, the lines touching) standing for its first page, not over the 3's area, a click on it. |
| `page_list.lua` | Looking by hovering, selecting by clicking, a line's name lit up and gold with its other pages, a release over a name not being a click, Hide unowned, widget IDs, a selected page that goes. |
| `row_icons.lua` | The card at the start of each line of the page list: each type's spell and card background, the Copies line's spell, the Search symbol, the spacing, the page numbers under the name from 0, the card, name and 0 as one button (hover, gold, no tooltip, click), the name gold with page 2 selected, the search box's width; the cards drawn 2 left of the boxes, their frames in line with the search box. |
| `panel_collapse.lua` | The title bar's arrow: up, then collapsing the panel to its title bar and pointing down, no tooltip, not dragging it, giving back the search box's keyboard, kept when the inventory is opened again, the collapsed panel still dragged by its title bar, expanding again, the hidden setting. |
| `panel_position.lua` | The SPELLBOOK panel: its usual place, the title bar, in front of everything, dragged by the title bar (following the mouse, kept where let go, not started by a press elsewhere), partly off the screen as far as leaves 30 of its title bar's width on, the place kept for later runs; "Reset panel position and size" clearing the place and the width. |
| `panel_resize.lua` | The panel's usual width (121: the names in full, Projectile modifiers' numbers on one row, eleven with the Sampo, 3 apart). Its right edge: lit under the mouse, dragged to make the panel wider (its left edge staying), the width kept; names in full or short and page numbers on one row (3 apart, 2 apart) or two as the width allows; never under its least width or over 140 more; 14 pages on two rows 2 apart, 15 the arrows, and numbers again in a wider panel; not while collapsed. |
| `full_spell_list.lua` | The page list with the game's own number of spells of each type and its text widths, unowned spells shown, at the panel's least width: 85 wide, clear of a 26-slot wand at the screen's right edge; page numbers on two rows where one isn't enough (Projectiles 7 and 2, Proj. modifiers 7 and 3, with the Sampo 7 and 4), 3 apart, inside the panel, such a line 9 taller; the areas of a second row's numbers; Merge types: the All line's 31 pages with "< 00/30 >", its arrows fitting beside the card; the list on the screen. |
| `saves.lua` | Loading, the selection saved, a save with the inventory open, spells shown in the row kept over two loads, the refresher. |
| `debug_log.lua` | The log kept in a saved value unless "Keep a log" is off: capped at 400 lines, carried on from an earlier session, each session starting with the version, the mods enabled and the settings; a press in the inventory saying where and whether Left Shift was held; a pressed card followed to where the game puts it; the last 30 lines handed to the mod settings when the game is paused, and listed there under the heading "+ Log" (one button, folded to begin with, white, no tooltip), long lines carried on. |
| `drag_settle.lua` | A card dragged from the row onto a wand: nothing counted, placed or refreshed until it has been in the same place three frames running (the game gives it its wand slot a moment after it is let go), its slot showing the next copy meanwhile; thrown: the same wait; the inventory closed while waiting. |
| `open_slot.lua` | The open slot: 15 spells to a page, slot 16 never filled or drawn in; Left Shift held changing nothing; a wand spell the game moves there stored once, the slot open again (also with "Keep the currently selected page"); a spell put in the inventory while it is open (by a script or another mod) landing there and being stored; every copy counted once. |
| `shortcuts.lua` | Keyboard shortcuts: the mod settings' heading (white, no tooltip, folded to begin with, its lines not drawn until it is clicked), none with a key, a key set by a click and a press (not without the click, not once the mouse has left, not Escape), right-click for none; each shortcut; one page a press however long it is held; not with a mouse button held, the inventory closed (except Store all, the row staying empty) or the search box typing; Search not typing its own key. |
| `version.lua` | The version: three numbers, the same as the newest heading of `docs/CHANGELOG.md`, the last line of the mod settings; "Keep a log" on to begin with. |
| `new_player.lua` | A replaced player entity. |
| `items_in_row.lua` | An item in the row (the Sampo): no card under it, its slot left free on every page, the pages following it dragged to the last slot (swapped with the card there), kept after closing the inventory, nothing faded drawn there, the slot used again once it is gone; every copy counted once. |
| `drag_view.lua` | The next copy drawn in a dragged card's slot: icon, card background, uses, count one less; for a last copy the spell faded (unowned shown) or nothing; on a copies page the group's next copy, and nothing for its last. |
| `hint.lua` | The right-click hint: shown while the mouse is on a limited-uses card whose copies differ in uses (not one whose copies are all the same, not an unlimited one, not off the cards) and its setting is on, the first right-click on a card turning the setting off, the setting turning it on and off. |
| `grouping.lua` | Copies joining their group however they arrive (picked up, from a wand, back from the ground), a copy whose uses changed moving group, unlimited copies of a limited spell. |
| `merge_categories.lua` | The defaults: a line per type with unowned spells shown, both boxes unticked; Hide unowned ticked; Merge types ticked: one line, All, every spell in type order, its card, a stored spell selecting it, a second page, Copies and Search as usual, unticking and ticking it, saving the selection; the boxes' order, colours and tooltips, and the settings' order and defaults. (The other tests have Hide unowned ticked.) |
| `edge_unlimited_closed.lua` | The Unlimited spells perk taken with the inventory closed: the row stays empty, a refresher then makes no extra copy. |
| `edge_player_change.lua` | Polymorph while typing in the search box: the controls come back; a card in a wand at a save not counted twice; a refresher waiting at a save done after loading. |
| `edge_wand_moves.lua` | A card moved into a wand without its press seen, or with no mouse button (a gamepad): kept there. |
| `edge_pages.lua` | Storing with copies open: the page with the new copy, or its own page with the copies closed; "<" on a line whose page isn't selected; a spell unlocked during the run. |
| `edge_panel.lua` | The inventory closed mid-drag of the panel; a screen width with a fraction; a button already held when the inventory opens starting no drag. |
| `unlimited.lua` | The Unlimited spells perk: limited groups combined into unlimited ones (not while a button is held, once), never_unlimited spells and spells from a disabled mod left alone, later pickups made unlimited, the refresher, saving. |
| `copies.lua` | Right-click copies pages: one slot per group (same uses) with its count, order, taking and returning copies, two pages, staying (empty) when every copy is taken, "< 00/24 >" for 25 pages (clicking > to the last page with the mouse resting on it shows that page; the counter not the first page's; > and "/24" in the same place on the 12th page and the first; « and » for the first and last pages; » standing for the rest of its row), closing when another page is selected, not saved. |
| `flights.lua` | With Keep the currently selected page: a wand spell the game moved into the open slot flying from there to its page's card in the panel and the line's name blinking, then dark grey; a spell of another page dropped into the row flying from its slot; none for a spell of the page shown, or with Switch; the inventory closed mid-flight. |
| `search.lua` | The search page: matches, grouping, unowned spells, no results, clearing, the controls switched off while typing. |

The stand-in is a model, so a passing test shows the logic is consistent with the assumptions
above, not that the game behaves that way. When something misbehaves in play, reproduce it as
a test first (the log usually shows what the game did), then fix it.

### Versions and releases

The version is in `files/version.lua` (three numbers, such as 1.1.0). It is shown as the last line
of the mod's settings, above the log's lines there and at the start of each session's log, so
a report says which version it came from. `docs/CHANGELOG.md` has a heading for each
version; `tests/version.lua` fails if its newest heading isn't the version in the file.

To release: raise the version, add its heading and lines to the changelog, commit, then

```
powershell -ExecutionPolicy Bypass -File dev/release.ps1 -Notes "What changed"
```

It refuses if the changelog has no heading for the version, if a git tag for it exists already
(so no two releases share a version), if anything is uncommitted, if the tests fail, or if the
notes aren't one line of plain ASCII. Then it uploads to the Workshop with the change note
"1.1.0: What changed" and tags the commit `v1.1.0`. `-CheckOnly` runs the checks alone. Push the
commit and the tag afterwards (`git push origin main v1.1.0`).

### Ideas not built yet

- To wand: putting a saved wand layout back into a wand (removed with your own pages, which
  held the layouts).
- Undoing an accidental throw.
