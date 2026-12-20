# Spellbook: how it works

A reference for players: what the mod does in each situation, the settings, and what to do when
something goes wrong. The short version is the [README](../README.md); how the code works is in
[DEVELOPMENT.md](DEVELOPMENT.md); what changed in each version is in [CHANGELOG.md](CHANGELOG.md).

Contents: [The idea](#the-idea) · [Pages](#pages) · [Copies](#copies) ·
[Favorites](#favorites) ·
[Moving spells](#moving-spells) · [The SPELLS inventory](#the-spells-inventory) ·
[The SPELLBOOK panel](#the-spellbook-panel) · [Filter By Name](#filter-by-name) ·
[Store all](#store-all) ·
[Keyboard shortcuts](#keyboard-shortcuts) · [Messages](#messages) · [Settings](#settings) · [Saving](#saving) ·
[Other mods](#other-mods) · [Troubleshooting](#troubleshooting) ·
[Reporting a problem](#reporting-a-problem)

## The idea

The SPELLS inventory (the row of spell slots at the top of the inventory) shows one page of the
spellbook at a time. The spellbook holds every spell you have stored, and sorts them into
chapters, one for each spell type, in the game's own order. The cards in the SPELLS inventory
are real cards, so you move spells between the spellbook and your wands with the game's normal
controls.

While the inventory is closed the SPELLS inventory is kept empty, so a spell you pick up always
has room; it goes straight into the spellbook, and a message says which page it went to.

## Pages

Each spell type has a chapter of its own: Projectiles, Static projectiles, Projectile
modifiers, Multicasts, Materials, Other, Utility and Passives. A chapter is a set of pages. A
page holds 15 spells, one slot per spell, and a chapter's pages are numbered from 0
("Projectiles 0", "Projectiles 1", ...).

- Every spell you have unlocked has a slot, shown faded while you have no copy of it, so a
  spell is always in the same place. Spells you haven't unlocked get slots too with the "Show
  locked spells" setting, each with a small lock at its bottom-left corner.
- With "Show Unowned" unticked, only the spells you have get slots, so the pages close up, and
  a chapter you have no spells of isn't there.
- With "Merge Chapters" ticked there is one chapter instead, All spells ("All spells 0", "All
  spells 1", ...): every spell, the types one after another.
- A chapter has only as many pages as it needs. Projectile modifiers is the longest: 143
  spells, 10 pages.
- If the page you are on stops existing (its last spell left), the last page of its chapter is
  selected.

Five controls in the panel decide what the pages hold. Three say which spells are listed: the
[Filter By Name](#filter-by-name) box, "Show Unowned" and "Favorites Only" (see
[Favorites](#favorites)). Two say how they are laid out: "Merge Chapters" and "Group Uses"
(see [Copies](#copies)). They work together, and on every chapter.

## Copies

A slot stands for every copy you have of its spell. The card in it is one copy; the number in
its bottom-right corner is how many you have (shown from 2 up), drawn like the game's own uses
count in the top-left.

- Dragging the card out takes that one copy, and the next copy shows in the slot. After the
  last copy the slot shows the spell faded (or closes up, with "Show Unowned" unticked).
- For a spell with limited uses, the card shown is the copy with the most uses left (or the
  fewest: the "Show limited-uses spells with" setting), so that is the copy you take.
- To take a particular copy, untick "Group Uses". A spell then has a slot for each number of
  uses left among its copies, with how many copies have it, in the order of the "Show
  Limited-Uses Spells With" setting. Its pages get longer for it, so spells move along. With
  the spell's name in the filter box as well, the pages hold its copies and nothing else.
  Only the numbers of uses you have get a slot: a spell you have no copy of has its one faded
  slot, as with the box ticked.

## Favorites

Every spell's slot in the SPELLS inventory has a star at its top-right corner, partly outside
the slot, shown while the mouse is on the slot. Click the star to make the spell a favorite: the star lights up and
stays shown wherever the mouse is, see-through until the mouse is on the slot. Click it again and the spell is no longer a favorite.
A spell you have no copy of (a faded slot) can be a favorite too.

- Tick "Favorites Only" in the panel and every chapter holds only your favorites. While it
  is ticked, a spell whose star you click off leaves the pages, and a spell you store that is
  no favorite is stored without being shown.
- Only a click on the star counts: dragging a card by that corner moves the card as usual,
  and so does a Shift-click there.
- Your favorites are kept with the mod's settings, so they are the same in every run. The
  settings' "Remove All Favorites" button removes every star at once.

## Moving spells

| You do this | Result |
|---|---|
| Pick up a spell | It is stored. (The game only lets you pick one up with the inventory closed.) |
| Drag a card into a wand | One copy goes in. |
| Drag a card onto a spell in a wand | The game swaps them: one copy goes into the wand, and the wand's spell is stored. |
| Drag a card out of the inventory | One copy is thrown. |
| Drag a card to another slot of the SPELLS inventory | It goes back to its slot when you let go: pages are always in order. |
| Drag a wand spell into the SPELLS inventory | It is stored, wherever you drop it. |
| Double-click, or Left Shift + click, a spell in a wand | It is stored. Both are the game's own moves: it puts the spell in the SPELLS inventory's empty slot, and the spellbook stores it from there. |
| Press "Store All: Held Wand" / "All Wands" | Every spell in that wand, or in all your wands, is stored. |
| Pick up a spell refresher | Limited-use spells in the spellbook are refilled, like the ones you carry. |

**After storing.** The page the spell went to is selected, so you see it arrive. With the setting
"Upon storing a spell" on "Keep the currently selected page", the page stays where it is, and a
spell that belongs to another page is drawn flying to that page's button in the panel, which
blinks. A spell that the filter box's text or "Favorites Only" leaves off the pages has no
page to go to: with either setting it is drawn flying to the panel's title bar. Store all
never changes the page.

**Where wands can be edited.** Moving spells into or out of wands only works where the game
allows it: in a Holy Mountain, or anywhere with Tinker With Wands Everywhere. The game refuses
drags and clicks elsewhere by itself; the Store all buttons go grey, and their tooltips say why.
No Wand Tinkering cancels Tinker With Wands Everywhere, as in the game.

**Unlimited spells.** Once you take the Unlimited Spells perk, limited-use copies of the spells
it affects become unlimited in the spellbook too, as do ones you store later. The spells it
never makes unlimited (Black hole is one) get their full uses when you take it, as the ones
you carry do. If the perk is taken away again, every limited-use spell in the spellbook is at
its full uses.

## The SPELLS inventory

- **One slot stays empty.** Its last slot holds a faint red bookmark instead of a spell.
  The game needs an empty slot there to move a spell into when you double-click or
  Shift-click it in a wand; with none, it leaves the spell in the wand. Whatever lands there is
  stored at once. That is why a page holds 15 spells and not 16.
- **Items in it** (the Sampo) stay where they are, and no spell is put under them. With
  the Sampo carried a page holds 14 spells. The game puts it in the first slot; you can drag it
  to another. An [unmanaged spell](#unmanaged-spells) is treated the same way.
- **Beside the SPELLS label** are the name of the page shown ("Page: Projectiles 0") and the
  [Store all](#store-all) buttons.
- The spellbook never changes the SPELLS inventory while a mouse button is held, so it doesn't
  interfere with a drag. It acts when you let go.

## The SPELLBOOK panel

The panel lists the pages. From top to bottom: the title bar; the filter box and the "Show
unowned" and "Favorites Only" boxes, for which spells are listed; the "Merge Chapters" and "Group Uses" boxes, for
how they are laid out; then the page list, down to the panel's border. When the inventory
opens it appears as the game's wand panels do: its box with a small bounce, the rest fading in.

**The page list** has a line for each chapter that has pages. A line starts with a card showing
a spell typical of the chapter, then the chapter's name (a shorter one where the panel is
narrow), and under the name its page numbers.

- Rest the mouse on a line to look at its first page in the SPELLS inventory, or on a number
  to look at that page. Once one is showing, moving to another shows it at once, so sweeping
  the mouse over the list flicks through the pages. Move off the list and the selected page is
  back.
- Click to select a page: it stays shown. The selected page is gold.
- A line is laid out for the panel's width. Its name is in full, or short if that doesn't fit
  ("Static proj.", "Proj. modifiers"). Its numbers go on one row, or on two; with more pages
  than fit on two rows it shows arrows and a counter instead ("« < 03/28 > »": first, previous,
  next and last page).
- Each chapter remembers the page of its that was selected last. A chapter with the arrows
  keeps showing that page's number, in grey, while another chapter's page is selected: click
  the number to go back to that page; the arrows count from it. A page that goes away isn't
  remembered: the chapter is then on its last page, and stays there if it gets more pages
  again.
- Nothing in the list has a tooltip: it would cover the list while you sweep over it.

**Focus.** Click anywhere on the panel and it has focus, until you click somewhere else or
close the inventory. Its border and title bar are brighter while it does. The mouse wheel is
then the panel's: it scrolls the page list, and doesn't change the wand or item you hold.

**Moving it.** Drag it by the title bar; four small arrows at the mouse show that it can be
moved there. It stays where you leave it, in later runs too, and can go partly off the screen;
enough of the title bar stays on to drag it back.

**Resizing it.** Drag its right edge for the width, its bottom edge for the height, or the
corner between them for both. The edge lights up under the mouse, and a small arrow at the
mouse shows which way it will resize. The size is kept for later runs. At its shortest, the
list shows its first chapter and no more.

- At its usual size it has room for the eight spell types' chapters, with Projectile
  modifiers' page numbers on one row even with the Sampo carried.
- At its narrowest, with the usual padding, it can sit at the screen's right edge without
  covering a 26-slot wand. It can be made as wide and as tall as the screen.

**Scrolling.** When the list has more chapters than fit in the panel's height, it scrolls, and a
scroll bar appears down its right side; the panel is a little wider while it does, so the bar
doesn't crowd the list. Drag the bar, or turn the mouse wheel while the panel has focus. The
list also scrolls by itself to the line of a page you have just selected. When a chapter goes
away (the filter leaves none of its spells), the list stays where it is. A chapter scrolled
partly out at the top slides under the boxes; at the bottom edge its card, name and numbers
show once each is wholly in view.

**Collapsing it.** The arrow at the right end of the title bar collapses the panel to its
title bar, and expands it again. Collapsed, it is as wide as it was.

**Hiding the filter box and the boxes.** The button left of that arrow (three short lines)
hides the filter box and the four boxes, and shows them again. The panel gets shorter by the
room they took and taller again when they are back, so the page list stays as tall as it is.
Hidden, they still apply: the filter box's text keeps filtering. The "Filter By Name"
shortcut shows them again. It is the mod setting "Show Panel Options", so it stays as you
leave it in later runs. While the panel is collapsed the button is greyed out and does
nothing.

Collapsing and expanding the panel sound as the inventory closing and opening. The options
button, a click on a page in the page list, and the filter box (clicked into or cleared) click
as the game's buttons do, and the mouse coming onto a page in the page list makes the game's
sound for a button the cursor moves onto. Starring a spell and taking its star off each have a
sound of their own. Nothing else of the panel has a sound.

"Reset panel position and size" in the mod settings puts the panel back in its usual place at
its usual size.

## Filter By Name

Click the filter box under the panel's title bar ("Filter By Name...") and type part of a
spell's name. While the box has text, every chapter holds only the spells whose names contain
it, including ones you don't have (while "Show Unowned" is ticked), and a chapter with no such
spell isn't listed. With "Merge Chapters" ticked they are all on the pages of All spells.

- Typing only filters the pages: you stay on the page you are on while there is such a page.
  If it is filtered away you are on the chapter's last page, or on the first page there is if
  the chapter has none left. If nothing matches, the line beside SPELLS reads "Page: All
  pages hidden".
- A page that was filtered away isn't gone back to when you clear the box: you stay on the
  page you are on.
- The box only takes typing after you click it. While it has the keyboard its border is white
  and the game's own keys are switched off, so typing doesn't also switch wands. A key held
  down repeats after a moment, as on a keyboard: the key you pressed last, until you let it go.
- Click again, or press Enter or Escape, to give the keyboard back. Closing the inventory does
  too. The text stays until you clear it.
- While the box has text it has an "x" at its right end: click it to clear the box. A
  right-click anywhere on the box clears it too. Neither changes whether the box has the
  keyboard.
- A text too long for the box is shown in part: its end while you type, its start
  otherwise. All of it still filters.
- A spell stored while the text leaves it out is in the spellbook, on no page until the box is
  cleared.
- Keys are read by their position, so another keyboard layout types what a QWERTY keyboard
  would.
- The text is also in the mod's settings, as "Filter By Name": typed there, it filters the
  pages when the game goes on. It is emptied when a game starts.

## Store all

"Store All: Held Wand / All Wands" is beside the SPELLS label. "Held Wand" stores every spell
in the wand you hold; "All Wands" every spell in all the wands you carry. Always-cast spells
stay in their wands.

The buttons are grey when they can't be used, and only then have a tooltip, which says why:
wands can't be edited here, no wand is held, or there is nothing to store. A button you have
just clicked, now grey because its wands are empty, shows it once the mouse has moved off it
and back.

## Unmanaged spells

The mod's settings have a list, "Unmanaged Spells". The spellbook leaves a spell on it alone,
as it does the Sampo: picked up, it stays in the SPELLS inventory, in the slot the game put it
in, and every page leaves that slot free, so each such spell takes one slot from every page.
You can drag it to another slot or into a wand as usual, and Store all leaves it in its wand.

It is for spells from other mods that store extra data to enable special functionality, which
they would lose in the spellbook (see [Other mods](#other-mods)): the Compressed Spells and
the Red, Green and Blue Magic of Goki's Things, for example.

- **To add to the list**, unfold it, click "Add a keyword...", type part of a spell's name
  and press Enter. Every spell with that keyword in its name is then unmanaged, in any case,
  as with the [filter box](#filter-by-name). Shift types a capital.
- **For one spell alone**, left-click its entry: it then reads "(exact match)" and matches
  only the spell with exactly that name. "bomb" matches Glitter bomb and Holy bomb too;
  "bomb (exact match)" matches Bomb. Another left-click switches it back.
- **Which spells an entry matches** is in its tooltip, while a game is running (the settings
  opened from the pause screen): "Matches 6 spells", and their names. While you type a
  keyword, the line's tooltip says the same for it. At the main menu the tooltips don't have
  this: the mods' spells aren't loaded there.
- **To take an entry off**, right-click it. A spell in the SPELLS inventory that is no longer
  unmanaged is taken into the spellbook.
- The Sampo is the list's first line, greyed out: it is always unmanaged, and can't be
  taken off.
- Copies that were in the spellbook before their spell was put on the list stay there.
- "Reset All Settings" leaves the list alone.

## Keyboard shortcuts

Every button can have a key. None has one to begin with, so nothing clashes with the game's
keys or another mod's. Set them in the mod settings under "+ Keyboard Shortcuts": click a
shortcut's line, then press the key with the mouse still on the line. Right-click a line to
take its key away. The game's own keys still do what they do, so pick keys the game doesn't
use.

| Shortcut | What it does |
|---|---|
| Store All: Held Wand / All Wands | The same as the buttons. |
| Previous Page / Next Page | Selects the page before or after the selected one in its chapter, going round from the chapter's last page to its first and back. |
| Previous Chapter / Next Chapter | Selects the first page of the chapter above or below in the page list. |
| Show Unowned / Favorites Only / Merge Chapters / Group Uses | Ticks or unticks the box. |
| Show Panel Options | The same as the button left of the arrow on the title bar. |
| Collapse or expand the panel | The same as the arrow on the title bar. |
| Filter By Name | Gives the filter box the keyboard. |

Shortcuts act only while the inventory is open, and not while you are typing in the filter box
or holding a mouse button.

## Messages

The spellbook says what it has just done in the game's messages at the bottom left of the
screen, each starting "Spellbook:". There is one for a spell stored when you pick it up, for
a wand's spells stored, for a page selected, for a spell added to or removed from your
favorites, for a box ticked or unticked, and for the panel collapsed or expanded and its
options hidden or shown. A Store all shortcut that can't be used says why.

## Settings

In the game's Mods menu, under the mod's settings:

| Setting | Default | What it does |
|---|---|---|
| Panel | Expanded | Or "Collapsed": only the panel's title bar is shown. The same as the arrow on its title bar. |
| Show Panel Options | On | The panel's options section: the filter box and the four boxes. The same as the button left of the arrow on its title bar. |
| Filter By Name | (nothing) | The text of the panel's [filter box](#filter-by-name). Click the line, then type; Enter, or moving the mouse off the line, ends the typing. A right-click clears it. |
| Show Unowned Spells | On | Faded slots for spells you have no copy of. The same as the box in the panel. |
| Favorites Only | Off | Only your [favorites](#favorites) are listed. The same as the box in the panel. |
| Merge Chapters | Off | One chapter, "All spells", instead of one for each spell type. The same as the box in the panel. |
| Group Uses | On | One slot for a spell, whatever uses its copies have left. Off: a slot for each number of uses left. The same as the box in the panel. |
| Show limited-uses spells with | Most uses on top | Which copy of a limited-uses spell its slot shows, and the order of its slots with Group Uses off. |
| Show Locked Spells | Off | With Show Unowned on, also slots for spells you haven't unlocked. |
| Upon storing a spell | Switch to that spell's page | Or "Keep the currently selected page". |
| Panel Layer (Z-Index) | -400 | The layer the panel is drawn at, for when another mod's interface is in front of it or behind it. A lower number is further in front; below about -500 the panel covers the game's tooltips. Click the line, then type a number; Enter, or moving the mouse off the line, ends the typing. A right-click puts -400 back. |
| Panel Padding | 4 | The space around and between the things in the panel, from 2 to 8. |
| + Unmanaged Spells | (folded) | A list of spells the spellbook leaves alone, in the SPELLS inventory and in wands. See [Unmanaged spells](#unmanaged-spells). |
| + Keyboard Shortcuts | (folded) | A key for each button. See [Keyboard shortcuts](#keyboard-shortcuts). |
| Reset All Settings | (a button) | Puts every setting back to its default, the keyboard shortcuts too. It asks for a second click. The list of unmanaged spells is left alone, and so are the panel's position and size and your favorites: each of those has a button of its own, under this one. A right-click on a single setting resets only that one. |
| Reset panel position and size | (a button) | Puts the panel back in its usual place at its usual size. |
| Remove All Favorites | (a button) | Makes no spell a favorite. It asks for a second click. |
| Keep A Log | On | Records what the spellbook does, for [reporting a problem](#reporting-a-problem). |
| + Log | (folded) | The log's last 30 lines, for a screenshot. |
| Version | | The version of the mod you have. |

## Saving

The spellbook is saved with the run, with the selected page and the page each chapter was last
on. The filter box's text isn't saved, and your favorites are kept with the mod's settings instead (the same in every run). It survives save and quit, and a new game starts empty. Saving with the inventory open
doesn't count the cards in the SPELLS inventory twice. Polymorph, which replaces the player,
keeps the spellbook.

## Other mods

- Other inventory mods may not work alongside this one. Turn them off if something goes wrong.
- Spells added by other mods get slots in their type's chapter, after the game's own. A spell
  whose type isn't one of the game's eight goes under Other. This hasn't been tried much.
- Entangled Worlds (multiplayer): a spell another player dropped stays in the SPELLS inventory
  for a moment after you pick it up, until that mod has handed it over; then it is stored. The
  Store all buttons wait the same way for a wand another player dropped.
- A mod that changes how many uses the game gives a spell (the Workshop mod "Unlimited
  Spells" makes every spell unlimited): the spellbook goes by what the game gives, so a
  spell stays unlimited in the spellbook, and when you take it out.
- If a mod that added a spell is turned off, the spell's copies stay in the spellbook, at the
  end of Other, shown faded; they come back when the mod is turned on again.
- The spellbook remembers a spell by its name and uses, and makes a new card when you take it
  out. A spell that keeps something else on its card (for example one that absorbs other
  spells) loses that when it is stored. Make such a spell an
  [unmanaged spell](#unmanaged-spells).

## Troubleshooting

- **Clicking the panel picks up a card under it.** The game still sees clicks on what is under
  the panel, which a mod can't stop. Don't leave the panel over the SPELLS inventory or a wand.
- **The panel is in the way, or lost.** Drag it by its title bar, or use "Reset Panel Position
  And Size" in the mod settings.
- **Double-clicking or Shift-clicking a wand spell does nothing.** Both only work where wands
  can be edited. If you are in a Holy Mountain and the bookmark slot isn't empty, or a spell
  stays in it, send the log.
- **The Store all buttons stay grey in a Holy Mountain.** Send the log.
- **Counts or buttons don't line up with the SPELLS inventory.** The positions are for the game's
  normal 640 by 360 interface. Send a screenshot.

## Reporting a problem

The spellbook keeps a log all the time, so what led to a problem is already recorded.

1. Pause the game (Esc) and open the mod's settings.
2. Click "+ Log" near the bottom. The last 30 lines are listed under a line with the version.
3. Take a screenshot and post it in the Workshop comments or a GitHub issue, with what you did
   and what you expected.

The log holds its last 400 lines. For all of them, save and quit: they are in
`%USERPROFILE%/AppData/LocalLow/Nolla_Games_Noita/save00/world_state.xml`, under the key
`spellbank2_debug_log`.
