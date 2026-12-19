# Spellbook: development

How the code works, what it relies on about the game, and how to test and release it. What the
mod does for a player is in [DETAILS.md](DETAILS.md).

Contents: [Files](#files) · [Data model](#data-model) · [The sync](#the-sync) ·
[Drawing](#drawing) · [What the code relies on](#what-the-code-relies-on) · [Tests](#tests) ·
[Dev tools](#dev-tools) · [Versions and releases](#versions-and-releases) ·
[Not yet tried in play](#not-yet-tried-in-play) · [Ideas not built](#ideas-not-built)

## Files

Every Lua file starts with a comment saying what it holds. They share one global table, `SB`.
`init.lua` loads them in the order written in it; while loading, a file only uses what the
files before it define.

The files in `files/kit/` are the panel kit: what another mod with such a panel would use as it
is (see "The panel kit", below). They name nothing of Spellbook's, and add what they hold to
`SB` as the other files do, so the rest of the code calls it as its own (`SB.setting`,
`SB.widgets`, `SB.draw_panel`).

| File | What it holds |
|---|---|
| `init.lua` | Entry point: makes `SB`, says which mod the panel kit is in (`SB.kit`), loads the files and hands the game's three callbacks to `files/game.lua`. Nothing else is in it. |
| `settings.lua` | The mod settings, and the menu's own drawing: the folding headings, a shortcut's line taking a key, the lines for the panel collapsed, the filter's text and the panel's layer, the list of unmanaged spells, the button that resets every setting, the log's last lines; and carrying over a setting renamed since 1.2.2. It runs in the menu's own Lua and can't see `SB`, and it stands on its own: it loads none of the mod's files (see "What the code relies on"), so the version is written in it too. |
| `files/version.lua` | The version (`SPELLBOOK_VERSION`). `settings.lua` has it too. |
| `files/text.lua` | Every piece of text a player reads (`SPELLBOOK_TEXT`, which the code knows as `SB.text`), with where each is shown. No code. See Text, below. |
| `files/core.lua` | The spellbook's own shared things: its text made ready, its settings' getters (the boxes among them), the favourites, the unmanaged spells. |
| `files/spells.lua` | The game's spell list (`SB.actions`, `SB.info`), locked spells, the Unlimited spells perk. |
| `files/groups.lua` | What the spellbook holds, as groups; giving them the uses the game gives its cards (the refresher, the perk); saving and loading. No entity code. |
| `files/pages.lua` | The pages, worked out from the groups (`SB.layout`). No entity code. |
| `files/cards.lua` | Entities: the inventory, reading a card, asking the game what uses it gives a new card, the mark on the spellbook's own cards, removing cards, refreshing the inventory. |
| `files/row.lua` | Keeping the spell row in line with the spellbook (`SB.reconcile`); emptying and refilling it; pickups. |
| `files/wands.lua` | Wands: their spells, where wands can be edited, Store all. |
| `files/view.lua` | Which page is selected and which the row shows; the search box's text and what it does to the selection; the four boxes; marking a favourite. |
| `files/keys.lua` | Keyboard shortcuts. |
| `files/game.lua` | A frame from the game's callbacks (`SB.run_frame`, also while the inventory pauses the game: `SB.paused_frame`); each frame's order (`SB.tick`); loading; the player entity being replaced. |
| `files/ui/widgets.lua` | What the spellbook's drawing adds to the kit's helpers: the inventory's positions, a card's look, and its own widget IDs, added to the one table (`W.ID`). |
| `files/ui/spell_row.lua` | At the spell row: the page name and Store all; counts, the next copy of a dragged card, faded slots, the bookmark, the favourites' stars. |
| `files/ui/page_list.lua` | The page list in the panel: each line's layout, its card, name, numbers and arrows. What the panel uses from it is `SB.page_list`. |
| `files/ui/panel.lua` | What the SPELLBOOK panel holds, told to the kit's panel (`SB.set_panel`): its usual place and size, the search box's text, the four boxes, the page list. |
| `files/ui/flights.lua` | Stored spells drawn flying to their page's button, or to the title bar when they have no page. |
| `files/ui/draw.lua` | Each frame's drawing in order (`SB.draw_ui`): the spell row, the panel, the flights. |
| `files/kit/base.lua` | The kit: the mod settings (`SB.setting`, `SB.set_setting`), the run's values (`SB.set_run_value`), the log (`SB.log`), messages, text with `{words}`, the mouse buttons and wheel (`SB.buttons`). Its first lines say what the kit needs from the mod it is in. |
| `files/kit/player.lua` | The kit: the player entity (`SB.get_player`, `SB.inventory2`); the held item kept while the panel has the wheel, and the player's controls switched off while the search box has the keyboard. |
| `files/kit/widgets.lua` | The kit: shared by the drawing: colours, layers, the panel's widget IDs (`W.ID`), helpers (text, images, buttons, areas that tell where the mouse is, holding the mouse). |
| `files/kit/mouse.lua` | The kit: the mouse position, and what a frame of drawing begins with and forgets when the inventory closes. |
| `files/kit/search.lua` | The kit: the search box (to players, "Filter By Name"): typing, held keys, the "x", the keyboard taken and given back. |
| `files/kit/list_view.lua` | The kit: the view of the panel's list: which part of the list is in sight, how far it is scrolled, the scroll bar. What a list uses from it is `SB.list_view`. |
| `files/kit/panel.lua` | The kit: the panel itself: place and size, resizing, the title bar and its two buttons, focus, the background, and drawing the search box, the boxes and the list it was given. |
| `files/appends/` | Scripts added to the game's own (`ModLuaFileAppend` in `init.lua`), which run in another Lua state and can't see `SB`. `spell_refresh.lua` is added to the spell refresher's script and signals a pickup through a global value. |
| `files/gfx/` | The mod's own pictures: the bookmark's icon, the favourites' star, the lock of a spell not unlocked yet; and the six the kit draws: a transparent 18 x 18 picture drawn wherever the mouse is looked for (`hit_area.png`), the panel's background, the three resize markers and the move marker. `dev/make_icons.py` draws the bookmark, the star, the lock and the markers. |
| `workshop.xml`, `workshop_preview_image.png` | For the Workshop upload: name, tags, the folders left out (`tests`, `dev`, `docs`), the preview picture. Its description is empty in the repository: the release fills it in for the upload (see "Versions and releases"). |
| `workshop_id.txt`, `mod_id.txt`, `compatibility.xml` | Written by the Workshop upload. `workshop_id.txt` is the Workshop item's number, written once by the first upload: it is kept in git, because without it an upload makes a new Workshop item instead of updating this one, and nothing can make the file again. `mod_id.txt` (the folder name the game gives the Workshop copy) and `compatibility.xml` (the game version the mod was built with) are written again by every upload, so git ignores them. |
| `dev/` | Scripts: restarting the game, releasing, the dev tools mod, the title picture, the Workshop description's text, measuring the tests. |
| `tests/` | The tests, one to a file, and `run_tests.sh`, which runs them. What they share is in `tests/support/`: the stand-in for the Noita API, the helpers, the game's sizes. |

### The panel kit

`files/kit/` knows the mod it is in only by what `init.lua` gives it before loading it: the
mod's table (`KIT_HOST`, here `SB`) and `SB.kit`, with the mod's folder (its settings' ids and
its pictures' paths begin with it), its name for the log, what the names of the run's values
the kit keeps begin with, and the settings the log's first lines give. From the mod's text it
shows the panel's title, the search box's words while it is empty, and the messages for the
panel collapsed and its options hidden. What the panel holds it is told once, by
`SB.set_panel` in `files/ui/panel.lua`: the usual place and size, the search box's text and
what takes a change of it, the boxes (an ID, a label, whether it is ticked, what a click
does), and the list: an object with the functions the panel measures and draws it by
(`files/kit/panel.lua`'s first lines list them; a line of the list has a `key` and a
`height`, and the list's view scrolls to the line whose key the list calls selected).
The kit also takes what Spellbook doesn't use: boxes that share a line, with a label
before them; parts of the mod's own under the title bar and above the list; a usual place
and size given as a margin from the screen's edges; and options that stay inside the
panel's height, the list shorter by them.

The settings the kit reads (`keep_log`, `log_view`, `panel_pad`, `panel_z`, `panel_pos`,
`panel_width`, `panel_height`, `panel_collapsed`, `show_options`) are in `settings.lua` as
the others are: that file stands on its own and shares nothing with the kit.
`tests/kit.lua` loads the kit without any of Spellbook's files, for a mod of another name,
and checks that its files name nothing of Spellbook's.

## Text

Every piece of text a player reads is in `files/text.lua`, so the wording can be changed there
without touching the code: the settings' names and tooltips, the panel's labels, the chapters'
names, the tooltips in the game, the messages. Above each piece is where it is shown. The code
writes none itself: it asks for a piece by its name (`SB.text.box.group_uses`), and fills in
the `{words}` of one that has them with `SB.fill`. A piece with several lines is a list of them,
which `SB.prepare_text` (the kit's `base.lua`, called in `files/core.lua`) makes one text. A
name used in several places (a box of the panel that is also a setting and a shortcut, and is
named in tooltips) is written once, in the file's list `T.name`, and stands in the other pieces
in braces, `{merge_chapters}`: `SB.prepare_text` puts the names in when the file is loaded, and
`settings.lua` does the same for its copy. Not there: the names of keys (settings.lua), the
log's lines, mod.xml and the docs.

The settings menu can't load the mod's files for a Workshop subscriber, so the menu's part of
the file, between the lines `-- [menu text: start]` and `-- [menu text: end]`, is in
`settings.lua` too, between the same two lines. `luajit dev/copy_text.lua` copies it there
(`--check` only says whether it is up to date), and `dev/restart_game.ps1` runs that first. The
copy in `settings.lua` is never edited by hand.

The tests of the mod don't run on that file. They get `tests/support/text.lua`, the wording as
it was on the day the file was made, in its place (and in place of the menu's text in
`settings.lua`), so they can say which words they expect and a change of wording fails none of
them. `tests/text.lua` is the one that reads the file itself: the copy in `settings.lua` is up
to date; the file has the same pieces as the tests' copy, with the same `{words}` (a name in
braces that isn't in the list of names is told of); and each
piece fits where it is shown (a settings tooltip's line up to 74 characters, 46 on the "Filter
by name" line; a tooltip's line in the game up to 260 wide; the panel's least width, at every
padding, what it was). Widths there are the game's: `tests/support/font.lua` has its font's
letter widths, which add up to what `GuiGetTextDimensions` gives in the game.

A new piece goes in both files, `files/text.lua` and `tests/support/text.lua`; a piece that is
only reworded goes in the first alone.

## Data model

- **Groups.** `SB.groups` maps a kind (`"ID#uses"`) to `{ kind, id, uses, count }`: every copy of
  one spell with one number of uses left (-1 for unlimited). Groups are made and removed only
  by `SB.add` and `SB.change_count`, which raise `SB.version`.
- **Pages aren't stored.** `SB.layout()` works them out from the groups and keeps the result
  until something it depends on changes (the version, the settings, which spells are unlocked,
  the row's size and reserved slots, the search box's text). It
  returns `pages`, `by_key`, `by_type` and `page_of[kind]`.
- **A page** is `{ key = "type:number", type, number, name, entries }`. Keys and `number` count
  from 1 (they are saved); the numbers shown count from 0 (`SB.page_label`). An entry is
  `{ id, group, groups }`: one per spell, `groups` all its groups by uses left, `group` the
  first (the card shown); neither for a faded spell. With "Group Uses" unticked an entry is
  one group (`one_group`). Entry n is always slot n: a slot no page uses (`SB.reserved`) holds
  `SB.RESERVED`.
- **Page types.** 0 to 7 are the spell types; 10 (`SB.ALL`) is the line "All spells". `SB.LIST_ORDER` is
  the order of the page list's lines. (8 and 9 were the search results and copies pages of
  versions before 1.3.0; a run saved on one loads on the first page.)
- **What is on the pages** comes from five things in the panel, all applied in `SB.layout()`
  to every line. Which spells are listed: the search box's text (`SB.search_text`: only spells
  whose name holds it), "Show Unowned" and "Favorites Only" (only the favourites, owned or
  not). How they are laid out: "Merge Chapters" (one line,
  All) and "Group Uses" (one slot per spell, or one per group). A line with nothing to show
  has no pages and isn't listed.
- **Favourites** are the hidden mod setting `faves`: the spells' IDs in order, with commas
  between them. A mod setting and not a value of the run, so they are the same in every run;
  the settings menu's "Remove All Favorites" empties it, and "Reset All Settings" leaves it
  alone, as it does the panel's place and size (chosen in play: each has a button of its own). `SB.faves()` gives them as a set, `SB.set_fave` (view.lua)
  changes them.
- **Unmanaged spells** are the hidden mod setting `unmanaged`: the entries of the
  settings menu's list, one on each line. An entry is a keyword, part of a spell's name,
  or, with `=` before it, an exact match: a spell's whole name. `SB.unmanaged(id)` (core.lua) says whether one of them
  names a spell, in any case. A card of such a spell that isn't one of the spellbook's own
  (not marked) is an item in `SB.row_snapshot`, as the Sampo is: left where it is and not
  counted, its slot reserved. `SB.from_wands_cards` leaves such cards out. Copies stored
  before stay in their groups. "Reset All Settings" leaves the list alone: it resets no
  hidden setting. Players read "unmanaged", never "never stored" (the spells are still
  stored, in the SPELLS inventory), "keyword", "exact match" and "Matches 6 spells": the
  author's own wording.
  The menu's tooltips say which spells each entry matches, and what is being typed. It has
  its own Lua and can't see the run's spells, so it asks in the hidden setting
  `unmanaged_ask` (a number that goes up, then the texts) and `SB.answer_names_asked`
  (core.lua), called on each frame of the pause screen, answers in `unmanaged_names`. The
  menu shows only an answer to something asked since it was loaded, so nothing at the main
  menu. The names are only in tooltips (chosen in play): the menu draws a tooltip at the
  right end of its line, so a line with a tooltip is kept short, or the tooltip runs off the
  screen (seen in play). A tooltip on a line that gets long has short lines for the same
  reason ("Filter By Name": 46 characters).
- **The filter's text** (`SB.search_text`) is also the mod setting `filter_text`, the
  menu's "Filter By Name" line: `SB.set_search` writes it, and `SB.follow_filter_setting`
  (view.lua), each frame, takes what the menu typed, without filling the row while the
  inventory is closed. Its first call of a game empties the setting, so the text isn't
  kept from game to game.
- **Selection.** `SB.selected` is the selected page's key. `SB.line_page[type]` is the number
  of each line's page that was selected last (`SB.keep_line_page`), kept for every line
  however it is drawn; a line with the arrows shows it and goes back to it. Only a page there
  is is kept (chosen in play): a line left with fewer pages keeps its last, a line left with
  none keeps none, and neither goes back when there are more pages again. `SB.resolve(key)`
  gives the nearest page that exists. `SB.page_sig(page)` is what a page holds as one string;
  the row is refilled when it changes. The search box's text only filters the pages
  (`SB.set_search`, chosen in play): the selected page stays while there is such a page, and
  one filtered away is replaced at once by the nearest there is, so nothing is gone back to
  when the box is emptied.
- **Saved** in the run's global values: `spellbank2_stacks` (`ID#uses=count;...`),
  `spellbank2_selected`, `spellbank2_line_pages` (`type:number;...`), and the log,
  `spellbank2_debug_log`. The keys keep the mod's old name
  so older runs still load. Every value is written with `SB.set_run_value`, which keeps out
  the characters the save file can't hold (see The save, below): write no run value without it.

## The sync

- **Reps** are the cards the spellbook puts in the row, each standing for one copy of a group.
  They are made with `CreateItemActionEntity` and `GamePickUpInventoryItem`, given a slot, and
  marked with a `VariableStorageComponent` named `spellbank_rep`. `SB.reps` maps card entity to
  group kind.
- **`SB.reconcile(snap)`** runs every frame while the inventory is open. It waits while a mouse
  button is held, until every card in the row has reported the same slot two frames running,
  and until each rep that has left the row has been in the same place three frames running
  (`SB.left`). Then, in order:
  1. Reps no longer in the row: one copy comes off their group (into a wand, or thrown). A rep
     in a wand that wasn't pressed, with a wand spell now in its slot, was swapped by the game
     and is taken back out.
  2. Reps still in the row: removed if their group has gone, stored again if their uses
     changed, replaced if they moved.
  3. Cards the spellbook didn't place (from a wand, or added by a script) are stored with
     `SB.store`, which also selects their page.
  4. If the page shown still holds what the row was filled with, empty slots that should show a
     card get one. Otherwise `SB.update_display` refills the whole row.
- **Reserved slots** (`SB.set_reserved`): the slots of items in the row (the Sampo, a spell
  another mod hasn't handed over, an unmanaged spell), and the
  open slot, which is the last slot no item is in. No page puts a spell there. The open slot
  gives the game somewhere to move a double-clicked or Shift-clicked wand spell; step 3 stores
  what arrives.
- **What the row shows** (`SB.update_display`): the selected page, or the page whose button the
  mouse has rested on for 8 frames (`SB.hover_target`, set by the drawing). It only changes the
  row when `SB.row_quiet()`.
- **The inventory closed**: the row is emptied (`SB.empty_row`), and any card that appears in
  it is a pickup, stored at once (`SB.store_pickups`).
- **The game changing the player's spells**: a refresher or the Unlimited spells perk changes
  the groups; the row's cards get their group's uses back first (`SB.reset_row_uses`) and are
  then replaced. Each group is given the uses the game gives its cards (`SB.settle_groups`),
  and the game is asked what those are: `SB.new_card_uses(id)` makes a card of the spell,
  reads its uses and removes it, once for each spell and each state of the perk. So, in the
  game as it comes: the perk taken, the spells it leaves limited are refilled and the others
  made unlimited, as are limited copies stored later; the perk removed, every limited-uses
  spell is at its full uses, the unlimited copies too; a refresher refills. With a mod that
  changes what the game gives, the groups follow the game ("What the code relies on" has
  the game's rules). The perk's state last acted on (`SB.perk_on`) is saved with the run.
- **The player entity replaced** (polymorph): the record of reps is dropped and the new row is
  taken over as at load (`SB.take_over_row`).
- **Mouse.** Buttons and the wheel are read once a frame into `SB.buttons`. A left press on a
  rep is remembered through three syncs after its release (`SB.pressed`). A press elsewhere in
  the inventory is the game's and is only logged.

## Drawing

- **Layers.** Lower z is in front. The spell row's overlays are at -300, the panel at -400,
  flying spells at -450; the game's tooltips are in front of all of them. Things that overlap
  each get a layer of their own: the order of two on one layer isn't relied on. The panel's layer is
  `W.Z_PANEL`, read each frame from the setting "Panel Layer (Z-Index)" (`W.read_panel_z`);
  everything of the panel's, and the flying spells, is drawn relative to it.
- **The panel**'s background is `files/gfx/panel.png`, drawn with `GuiImageNinePiece`: the border
  of the game's panel around a wand, and the black, partly see-through inside of the one around
  the held wand (`dev/make_icons.py` draws it). That shows behind
  the page list; the part above it is solid black ("Hiding what is scrolled
  out", below). Its size
  comes from `panel_size`: the saved width and height, clamped between the least its contents
  need and the screen's size. The least width is what the name "Proj. modifiers" needs beside
  a card (chosen in play): 88 with the border at the usual padding, so that at the screen's
  right edge the panel clears a 26-slot wand. The boxes' labels fit in it from that padding up
  (the widest, "[x] Merge Chapters", is 78 wide; at the paddings 2 and 3 it makes the least
  width 2 and 1 more than the name needs). The arrows "« < 00/28 > »" fit in that with their parts 2 apart,
  and are 3 apart when there is room. The least height has room in the list for its first line
  and no more (chosen in play): that line's own height, which depends on the width. Its
  usual place and size (`PANEL_RIGHT`, `PANEL_TOP`, `PANEL_TEXT_W`, `PANEL_LINES` in
  files/ui/panel.lua: its border
  ending at x 513, its top at 50, the text beside a card 96 wide, room for eight lines) are
  where it was put in play: at the usual padding the area at 387, 50, 124 wide.
- **Spacing.** One measure, `PAD`, is the space around what each part of the panel holds
  (the title bar, the boxes, the page list, the box and the search box under it) and between the things in it, as
  a web page's padding and gap would be. It is the mod setting "Panel
  padding" (`panel_pad`: 4 unless set, the nearest whole number from 2 to 8), read each frame
  by `set_measures`, which works out every measure that depends on it (the page list's own are
  in page_list.lua and list_view.lua, given the padding by `List.set_padding`); the usual width and
  height and the least ones follow it. It is measured to what is seen:
  a text's letters (from 2 to 7 below its top), a card's frame (16 x 16, 2 inside its
  picture), the search box's frame; and from the border's line or a divider. So at 4: the
  title bar is 14 tall and starts at the border's line (top and sides); the boxes are 10
  apart; a line of the list is 20 tall (29 with a second row of numbers) and the list has 4
  more, above its first card; the scroll bar is 4 from the list, the border and the divider.
- **Text buttons have rows of their own.** The panel's texts are closer together than the game
  takes a line of text to be tall (see "The GUI"), so the game can have the mouse on two of
  them at once. Each text button therefore has rows of its own, the same as its area's: a box
  to the middle between its letters and the next thing's (the other box, the search box), a line's name down to its numbers, a number to
  the next row of numbers or the line's bottom, the arrows to the line's bottom. While the
  mouse is on the panel but not on those rows, the button is plain text in the same place
  (`W.button`'s `plain`; `View.plain` for the page list, and the boxes in the kit's panel.lua), and a
  line's card isn't a button. With the mouse off the panel everything is a button.
- **A line's layout** (`page_rows`, in page_list.lua) is chosen for the width: the name in full or short, the
  numbers on one row 3 apart, then 2 apart, then on two rows, then the arrows.
- **Scrolling** (the kit's list_view.lua) is by pixels, and eased: `list_scroll` moves `SB.ui.list_scroll` towards
  `SB.ui.list_goal`, which the wheel changes (while the panel has focus), and which is set to
  bring the selected page's line into view when another line's page is selected, a line is
  added or one gets taller; not when a line has gone, when the list stays where it is (so
  that it doesn't jump as the search box's text takes lines away). `scroll_bar`
  draws the bar in a gutter right of the list (the panel is that much wider while it scrolls)
  and handles dragging it.
- **Hiding what is scrolled out.** The panel's controls are all above the list (the search
  box, then the boxes "Show Unowned", "Favorites Only", "Merge Chapters", "Group Uses": the order chosen in
  play), and the list reaches down to the border's line. The game can't clip a drawing, so the
  list is drawn behind a cover over the panel's top part; the title bar, the search box and
  the boxes are drawn in front of the cover. A cover has to be solid (a see-through one would
  hide nothing), so the top part is solid black, out to the border's line, and only the list
  is see-through. It is drawn whether the list scrolls or not, and collapsed (behind the
  title bar). In its last row, at the list's edge, is a divider: a line of the border's tan
  from one side of the border to the other, which shows where the list's part starts (a brown
  for the part looked bad under text). At the list's top a part of a line is drawn while any
  of it is in view, the rest behind the cover; at its bottom nothing can hide the rest, so a
  part is drawn once all that is seen of it (a card's frame; a text's letters and their
  tails) is above the border's line (`shown`: chosen in play, over a strip under the list
  only there to hide things). The game still reports clicks on a button's hidden part, so a
  partly hidden button only acts with the mouse in the list (`acts`).
- **The stars** (`stars` in spell_row.lua). Each slot of the page shown that has a spell, a
  card's or a faded one's, has a star at its top-right corner (`star.png`, 9 x 9 with its
  outline), drawn 3 up and 3 right of the slot box's corner (chosen in play: further from the
  middle of the spell's picture, where a card is pressed to drag it), so that over half of it
  is outside the box. A favourite's is amber and always drawn, see-through until the mouse is
  on its slot or the star (chosen in play: a full one stood out, and
  one that never brightened would look as if it couldn't be clicked); another's is
  drawn only while the mouse is on its slot or the star, white, faint until the mouse is on
  the star itself. The star is partly on a card the game drags, so a click is a press and a release both on
  the star with the mouse moved less than lifts the card (`SB.ui.star_press`); where the
  mouse is comes from its position (`W.mouse_in`), with no area of its own. No tooltip. With
  "Favorites Only" ticked the click changes the pages, so the row is laid out again once
  the pressed card has settled.
- **The lock** (`lock_mark` in spell_row.lua). The faded slot of a spell that isn't unlocked
  yet (there is one only with "Show Locked Spells") has a lock at its bottom-left corner
  (`lock.png`, 9 x 9 with its outline as the star is), as far out of the slot box's corner
  as the star is out of its own and see-through as a favourite's star is at rest. It only
  shows: no tooltip, and no change under the mouse. A locked spell you have a copy of has
  its card and no lock.
- **The options hidden.** The title bar's button left of the arrow (`options_button`: three
  lines, with an area for the mouse as tall as the title bar) changes the mod setting "Show
  panel options" (`show_options`, read by `SB.show_options`), which the settings menu
  lists and which has a shortcut; the panel reads the setting each frame, so the menu does
  what the button does. While it is unticked the search box and the boxes aren't drawn, the
  top part is the title bar and its line alone (the line is then the list's divider), and the
  panel is shorter by the options' part, so the list is as tall either way (chosen in play).
  The height kept in `panel_height` is the panel's with the options shown: `panel_size` takes
  the part off while they are hidden, and adds it to what a drag of the bottom edge gives. The
  controls still apply while hidden, and the button looks the same then (chosen in play).
  `SB.focus_search` shows them again; hiding them gives back the search box's keyboard
  (`SB.draw_panel` does that too, for the menu). While the panel is collapsed the button is
  drawn faded and does nothing, nor does its shortcut (chosen in play); its area is still
  its own, so a press there doesn't drag the panel. Faded is its grey drawn see-through, so
  it is a paler shade of the title bar behind it however strong the bar is (a fixed dark grey
  looked bad on the bar lit under the mouse). Its area and the arrow's meet in the middle of
  the space between the two (half of `PAD` from the button), and the mouse is on one of them
  only where the game's hover and the mouse's position agree (`title_button_hovered`): the
  game alone had it on both where they meet.
- **Appearing.** The panel appears as the game's wand panels do when the inventory opens
  (see "The GUI" for the game's way). All of it fades in: `SB.draw_panel` (the kit's) draws
  it inside `GuiAnimateBegin` and `GuiAnimateEnd` with `GuiAnimateAlphaFadeIn` at the game's
  own speed. Its box grows from its middle and is larger than its size for a few frames:
  the kit works its size out itself (`appear_size`), with the game's formula and pace
  (`W.APPEAR_STEP`) but larger by `W.APPEAR_MOST` at the most, 8 across and down, where the
  game's is a twentieth (too much on a large panel, in play, and `GuiAnimateScaleIn` can't
  be told another). Both start anew when the panel is drawn after not having been
  (`SB.ui.shown`, forgotten as the inventory closes); collapsing or expanding it starts
  nothing. What the spellbook draws outside the panel (the row's overlays, the flying
  spells) is not part of it. The tests give the box its size at once
  (`tests/support/helpers.lua`), as they read the panel's place right after it opens.
- **Focus.** The panel has focus (`SB.ui.panel_focus`) from a press of either mouse button on
  it until a press anywhere else, or the inventory closing; the "Filter By Name" shortcut gives it too.
  With focus a brighter line is drawn over its border (`focus_frame`), its title bar is
  stronger and its title white; the wheel scrolls the list, wherever the mouse is, and
  `SB.keep_held_item` puts back the item the player held, which the game changes on a turn of
  the wheel.
- **Holding the mouse.** A press on the title bar, an edge that resizes, or the scroll bar
  holds the mouse until the button is let go: `W.grab(kind, kept)` sets `SB.ui.grab`, the one
  record of it, `W.grabbed(kind)` reads it and `W.let_go()` ends it. While it is held nothing
  else reacts to the mouse, because the shared helpers say so, not each widget: `W.mouse_in`,
  `W.hit_area` and `W.hovered` are false, `W.button` draws plain text (so the game neither
  lights it up nor clicks it), and `W.tooltip` draws nothing. The control that holds the mouse
  draws itself from its own record. When it lets go, the click the game reports on a button
  under the mouse is ignored for two frames, as after a dragged spell. A new control that is
  dragged uses the same three functions; a new widget gets all this by using the helpers.
- **Markers at the mouse** (`cursor_mark`): a press on an edge resizes the panel and one on the
  title bar moves it, so a small picture of arrows is drawn there, centred on the mouse to
  the fraction of a pixel (beside the mouse looked wrong, and so did a
  pixel off).
- **Where the mouse is** is worked out from its position (`W.mouse_in`) for everything that
  tiles: the lines and numbers of the page list, the scroll bar, the edges that resize. The
  game's own hover is used for buttons and for the transparent areas over cards, the title bar
  and the search box (`W.hit_area`); the title bar's two buttons, whose areas touch, use both.
- **Widget IDs** are all in `W.ID`. The game keys a widget's hover highlight to its ID, so an
  ID depends only on what the widget is.

## What the code relies on

Seen in play, in the log or in screenshots unless marked otherwise.

**A Workshop copy**

- A subscriber's copy is in Steam's `workshop/content/881100/<workshop id>`, and in a run the
  game makes `mods/spellbook/...` mean that folder (`mod_id.txt` names it).
- In the settings menu it doesn't: there `mods/spellbook/...` is only the real folder of that
  name, which a subscriber doesn't have. Seen with the Workshop copy enabled here: the settings
  showed this folder's version, and "Version ?" once this folder's `files/version.lua` was set
  aside. The game's own example mod says the same (`mods/example/settings.lua`, in the game's
  folder: "This file can't access other files from this or other mods in all circumstances").
  So `settings.lua` must not load any of the mod's files; it may load the game's
  (`data/...`). `tests/version.lua` loads it with the mod's files not to be found.

**The save**

- The game writes the run's values (`GlobalsSetValue`) into the save's `world_state.xml` as
  they are, in the order of their keys, and reads the file back only up to a value with a
  double quote in it. That value and all that follows it in the file are gone from the
  loaded run: the values after it, and the run's flags, the perks picked among them. Seen
  after a log line that quoted a name: the spellbook's spells were gone, with the game's
  `visited_biomes` and the flags `PERK_PICKED_...`; the values before the log were there.
- Whether the game reads back `<`, `>` or `&` in a value isn't known: none has been in one.
  `SB.set_run_value` keeps all four out.

**Other mods' entities**

- Entangled Worlds (multiplayer) tags the spells and wands it manages `ew_des`, and takes the
  tag off once one is in this player's inventory (seen with two games: a frame after a spell's
  pickup). The tag is on the owner's copy too, and comes off the same way in either game. A
  tagged card that is removed before that is made again by that mod, so the spell is
  duplicated. (That mod's folder is `mods/quant.ew`; its entity sync is in `ewext.dll`, whose
  source is on GitHub, IntQuant/noita_entangled_worlds.) `SB.other_mod_has(entity)` (files/cards.lua, with the list of such tags) says
  which mod still manages a card: the card or the wand it is in has the tag. Three places use
  it: `SB.row_snapshot` lists such a card as an item, so it is stored only once the tag is
  gone; `SB.from_wands_cards` greys Store all out for such a wand; and `SB.remove_card`, the one
  place the mod removes a spell card, refuses and logs it. A new way of taking cards is covered
  by the last without doing anything, but should leave such cards out itself, so that nothing
  is counted for a card that stays.

**The inventory and cards**

- The interface is 640 by 360. The first spell slot's box is at (191, 21); slots are 20 apart
  and 18 wide. A wand's slots start at x 26; a 26-slot wand's last slot ends at x 544.
- The spell row is one line of 16. Changing its size runs it off the screen or hides a row.
- A dragged card stays in the row until the mouse is released. The game lifts a pressed card
  only once the mouse moves.
- A card dropped into the row from a wand reports its old slot for a frame. A card dropped on a
  wand is in the wand at once but gets its wand slot a frame later; refreshing the inventory in
  between leaves it in the wrong slot.
- The game keeps its own record of where each card in the row is: setting the slot of a card
  already there is undone. A new card takes the slot it is given.
- The game moves a double-clicked or Shift-clicked wand spell into an empty slot of the row,
  and does nothing when there is none. Right Shift doesn't do it.
- A spell on the ground is picked up with the interact key, not by walking over it. The player
  can't pick one up with the inventory open. A script can add one then; it goes into the row's
  first empty slot.
- A card dropped onto an occupied slot swaps with the card there.
- The game only shows cards a mod adds after `Inventory2Component.mForceRefresh` is set; wands
  are reloaded by also setting `mActualActiveItem` to 0.
- `EntityKill` removes an entity at the end of the frame; until then `EntityGetWithTag` still
  lists it.
- The Sampo is an item with `preferred_inventory="FULL"` and no `ItemActionComponent`, so it
  goes in the spell row and can be dragged within it. Other items like it are treated the same.
- Goki's Things' spells that change (Compressed Spells, Red, Green and Blue Magic, Divide by
  X) keep what they hold in named `VariableStorageComponent`s on the card, and change its
  `ItemComponent`'s name and picture to match. Read in that mod's code, not tried in play.
  A card with a `VariableStorageComponent` can't be taken for such a spell: Entangled Worlds
  and the spellbook itself add one, and the game's own Touch of Grass card has one.
- Polymorph replaces the player entity; the new one's row holds copies of the old row's cards.
- A card's uses, as the game sets them (read in noita.exe, and measured in the game). The
  game has each spell's max uses from `gun.lua`, which hands over the spell list's `max_uses`
  (`c.action_max_uses`; -1 when nothing is handed over), and a list of the spells marked
  `never_unlimited`. Two things change a card:
  - A card with unlimited uses (-1) gets the spell's max uses, when the game makes it
    (`CreateItemActionEntity` ends with this) and at other times.
  - `GameRegenItemActionsInPlayer` (the refresher's script calls it, and so do the Unlimited
    spells perk's `func` and `func_remove`) gives a carried card with uses left to count
    (0 or more) the spell's max uses. It does nothing for an entity without an
    `Inventory2Component`.

  After either, with the perk's flag on (`perk_infinite_spells`), the card is made unlimited
  unless its spell is on the `never_unlimited` list. So a new card has what a carried one
  ends up with: without the perk the spell's max uses; with it -1 (seen in play for Bomb), or
  the max uses for a `never_unlimited` spell.
- Without the perk, the player carries no unlimited card of a limited-uses spell (seen in
  play): when the perk is removed, an unlimited copy in a wand has its full uses at once; one
  lying on the ground stays unlimited, and has its full uses once it is picked up (the log
  had it arrive in the row with them). A card the spellbook puts in the row as unlimited
  reads its full uses a frame later, and its copy is then stored again as what the card says.
- The spell list's `max_uses` isn't always what the game goes by. The Workshop mod "Unlimited
  Spells" (read on its Workshop page and in its comments, not tried in play) comments out
  the line of `gun.lua` that hands a spell's `max_uses` to the game, so the game limits no
  card, with no perk taken, while `gun_actions.lua` still has the numbers. A player with
  that mod reported spells coming out of the spellbook limited (1.3.2, which went by the
  list). So the uses a group should have are asked of the game (`SB.new_card_uses`), and the
  list only says which groups are worth asking about: none of a spell it gives no limit,
  and with the perk no unlimited copy of a spell it doesn't mark `never_unlimited`.
- Wands can be edited while a level is above 0: a Holy Mountain (an entity tagged
  `workshop_aabb` with a `HitboxComponent`) counts 1, each `EDIT_WANDS_EVERYWHERE` effect adds 1
  and each `NO_WAND_EDITING` takes 1 away. (That is how the game is understood to combine
  them; it hasn't been seen in its data.)

**The GUI**

- Mod widgets don't block the inventory's own mouse input: a press on the panel where it
  covers an inventory slot is also a press on that slot. Read in noita.exe: every GUI, the
  inventory's and each mod's, takes the mouse from the platform itself as its frame starts
  (0x8187d0), and nothing was found that lets one GUI keep the mouse from another. The
  `ControlsComponent`'s `mButtonDownLeftClick` and `mButtonFrameLeftClick` are written by
  the game each frame (0xa8d922); a scan for the usual forms of a read found no code that
  reads the first.
- Letting go of a dragged card over a mod's button counts as a click on it, so the buttons
  ignore clicks for two frames after such a release.
- The game counts an image as under the mouse within a square as wide as it is drawn, whatever
  its height. So `W.hit_area` builds areas from squares.
- The game's hover report is unreliable for transparent areas that touch or sit behind buttons,
  which is why the page list uses the mouse's position.
- `GuiTextInput` takes typing whenever the mouse is over it, so the search box draws it
  non-interactive and reads the keys itself with `InputIsKeyDown` (SDL scancodes). Setting
  `ControlsComponent.enabled` to false stops the game's keys while typing; the game's GUI may
  then not follow the mouse, so any left click gives the keyboard back.
- The mouse position in interface pixels is `InputGetMousePosOnScreen()` scaled to
  `GuiGetScreenDimensions` (`mouse_ui` in files/kit/mouse.lua). It is in units of the game's
  internal size (config.xml's `internal_size_w` and `_h`), whatever the window's size (seen:
  1279.67 at the right edge of a window 3840 wide): 1280 x 720 unless a player changed it,
  which up to 1.3.0 the mod took it to be on every game (a player reported the mouse counted
  in two places). The internal size is what a new GUI gives as the screen's size before its
  first frame (seen: 1280 x 720, then 640 x 360; and 1707 x 720, then 960 x 405, with the
  width changed), as Penman and Wand Editor read it; the mod
  reads it each time the inventory opens and writes it in the log. Tried and measured with
  the dev tools against squares the game was asked about, and not used: the mouse's world
  position against the camera's (right at rest, up to 12 off while the screen shakes; it is
  only the fallback on a build without the first function), and finding the mouse by asking
  the game about squares (exact, but a square under the mouse takes the left click from the
  game: no wand fires).
- The game's animations for widgets (`GuiAnimateBegin`, `GuiAnimateAlphaFadeIn`,
  `GuiAnimateScaleIn`, `GuiAnimateEnd`) are what its inventory draws its wand panels inside
  (read in noita.exe, 0xb7e7bc to 0xb7e816): the fade-in with speed 0.1 and step 0, the
  scale-in with acceleration 0.07, neither told to reset (a widget ID not used the frame
  before starts anew by itself). The fade-in (0x81eb60) adds the speed to a value each frame
  up to 1 and multiplies every widget's alpha by it. The scale-in (0x81edf0) adds the
  acceleration to a value up to 1 and makes a size of it: the square root of twice the value
  up to a half, then 1 + 0.05 x sin(2 pi (value - 0.5)). Only two drawing routines read that
  size, and of a mod's widgets only `GuiImageNinePiece` reaches one (0x8221d0): it is drawn
  that much larger about its middle. `GuiImage`, text and buttons only fade.
- The game's cursor (a grey cross with a gap in its middle) is drawn over the mod's drawing,
  centred on the mouse position to the fraction of a pixel. Steam's screenshots show it only
  sometimes.
- Mouse buttons 4 and 5 are the wheel, up and down (`InputIsMouseButtonJustDown`).
- The game takes a turn of the wheel as "hold the next wand or item", with the inventory open
  too. A script can set the held item: `Inventory2Component.mActiveItem`, with
  `mForceRefresh`; the game keeps it (seen in play). `mActualActiveItem` names the item the game has taken
  in hand (its in-hand parts switched on), which it puts away when `mActiveItem` names
  another. Writing 0 there makes the game take `mActiveItem` in hand again, which is how a
  wand is reloaded, but the item it named is then never put away: so 0 is written only
  while the held item is the same. (Seen in play: written after the wheel had changed the
  item, it left that item switched on as held too, and a flask left so poured when the wand
  was fired.)
- The game has two panel pictures, each 9 x 9 (read with the dev tools, and they match a
  screenshot). `data/ui_gfx/decorations/9piece0_gray.png` is what `GuiImageNinePiece` draws
  when given no picture, and what the inventory draws around a wand that isn't held: a tan
  border (148, 128, 100) and an inside of (14, 13, 12), 242 of 255 opaque.
  `data/ui_gfx/decorations/9piece0.png` is around the held wand: a gold border
  (201, 137, 48) and a black inside, 212 of 255 opaque.
- A mod can't change the game's cursor, so the resize and move markers are drawn at it.
- A panel picture's border line is drawn 2 outside the area given,
  on every side, with a dark line between it and the area (measured in a screenshot).
- The game reports a text button as 11 tall (`GuiGetPreviousWidgetInfo`), and has the mouse on
  it a little past that. Of two text buttons closer together than that, it had the mouse on
  both where they meet: the upper one lit up, and a click there went to both (seen in play: a
  page selected and then another; the box above the list ticked from the list's top row, 11 under it).
- The game doesn't keep a tooltip on the screen, and in the mod settings a tooltip starts right
  of the setting's widget. Seen to fit: in the settings, lines of up to 74 characters (about
  280 wide, as `GuiGetTextDimensions` measures them) after a widget 200 wide; in the game, the
  bookmark's tooltip, with lines up to 260 wide. Seen to run off the edge: a line 368 wide
  after a button 178 wide.
- `ModSettingSet` with `ModSettingSetNextValue` changes a setting so the menu keeps it.
- The mod settings menu can't read the mod's values: the log's last lines reach it in a hidden
  setting, written when the game is paused.
- The game has no clipboard function, and text can't be copied out of a text box.
- `noita.exe` doesn't write a mod's `print` lines to `logger.txt`.

## Tests

The tests run the mod's own files against a stand-in for the Noita API
(`tests/support/stubs.lua`) with LuaJIT, the Lua that Noita uses:

```
sh tests/run_tests.sh
```

Every `.lua` file directly in `tests/` is a test, run on its own; what the tests share is in
`tests/support/`. A test sets up groups, acts out what the game would do (moving a card with
`set_parent` or `set_slot`), steps frames, and checks the spellbook's state. GUI calls are
recorded in `gui_log`. `helpers.lua` has the shared helpers, among them `load_settings()`,
which loads `settings.lua` as the settings menu does for a Workshop subscriber. `game_sizes.lua`
gives a test the panel as the game lays it out: the game's own text widths and its number of
spells of each type. `text.lua` is the wording the tests run on, and `font.lua` the game's
letter widths (see Text). In every test the stand-in fails a run value, or a value written
into an entity, that holds a character the save file can't (`saveable` in `stubs.lua`; see
The save).

`step()` runs a frame (`step_paused()` one while the game is paused), and checks one thing on
every frame of every test: a frame that changed what the spellbook holds has saved it.

The stand-in is a model. A passing test shows the logic agrees with what is listed above, not
that the game behaves that way. When something goes wrong in play, reproduce it as a test
first; the log usually shows what the game did.

Two scripts say how good the tests are; neither changes anything in the project:

- `luajit dev/test_coverage.lua` runs the tests and lists the mod's lines and functions that no
  test reached.
- `python dev/test_mutants.py` asks whether the tests notice breakage: in a temporary copy of
  the project it makes small changes to the mod's code, one at a time, and runs the tests on
  each. A change printed as SURVIVED went unnoticed. Some of those make no difference (log
  text, a guard against something the stand-in never does); the others are a missing check.

| Test | Covers |
|---|---|
| `layout.lua` | Pages worked out from groups: order, one slot per spell, page breaks, unowned spells, spells from a disabled mod. |
| `mod_spell_types.lua` | A spell another mod gave no type, or one the game doesn't have: on Other's pages. |
| `grouping.lua` | Copies joining their group however they arrive; a copy whose uses changed moving group. |
| `row_drags.lua` | One copy into a wand or thrown, the next copy showing, a card moved within the row. |
| `drag_settle.lua` | A card dragged onto a wand left alone until it has settled. |
| `drag_view.lua` | The next copy drawn in a dragged card's slot. |
| `wand_to_spellbook.lua` | Wand spells dropped into the row; the two kinds of swap. |
| `open_slot.lua` | The open slot: 15 to a page, the bookmark, a spell the game moves there stored once. |
| `items_in_row.lua` | An item in the row (the Sampo): its slot left free, the pages following it. |
| `pickups.lua` | Pickups with the inventory closed; a spell a script adds while it is open; one picked up as it opens. |
| `entangled_worlds.lua` | A picked-up spell that Entangled Worlds still manages (tag `ew_des`): left alone until the tag is gone, then stored. The same for Store all on a wand with the tag, and `SB.remove_card` refusing such a card. |
| `unmanaged_spells.lua` | The unmanaged spells: a spell on the list left in the row as an item is, and in its wand by Store all; an entry for part of a name and for an exact match; copies stored before; taken off the list; a game loaded. The list's lines in the settings menu: Sampo (grey, an exact match that can't be removed), an entry with its left-click and right-click, the typed "Add a keyword..." line (capitals with Shift); which spells an entry and the typed text match, asked of the mod and answered on a paused frame, in their tooltips. |
| `filter_setting.lua` | The filter's text as the mod setting "Filter By Name": the panel's box and the setting following each other, emptied when a game starts, the row left empty while the inventory is closed; the menu's typed line. |
| `store_all.lua` | Store all, and where wands can be edited. |
| `follow_stored.lua` | The "Upon Storing A Spell" setting. |
| `flights.lua` | A stored spell flying to its page's button, which blinks; one with no page flying to the title bar. |
| `group_uses.lua` | The box "Group Uses": a slot for each number of uses left, with its count; copies taken and stored there; with the search box, one spell's copies. |
| `pager.lua` | The arrows and counter for a line with many pages. |
| `search.lua` | The search box: its text leaving only the spells it names on every line's pages, the page selected as it is typed and staying when it is emptied; the box's keyboard. |
| `merge_categories.lua` | The boxes: Show Unowned and Merge Chapters, where the four boxes are and their own rows. |
| `messages.lua` | The messages at the bottom left of the screen: one for a page selected, a favourite made or unmade, a box ticked, the panel collapsed or its options hidden, by a click or a shortcut; none for a page only looked at or one that went away. |
| `favourites.lua` | The star in a spell's slot: when it is drawn, a click on it and what isn't one, the favourites kept in the mod's settings; the box "Favorites Only" with the other controls, its setting and shortcut. |
| `settings_menu.lua` | The settings menu's "Reset All Settings" and "Remove All Favorites" buttons, and the settings carried over from 1.2.2 ("Hide unowned spells" and its shortcut). |
| `own_rows.lua` | Text buttons closer together than a line of text is tall: between two rows of numbers, two lines, the boxes and the list, only what the mouse is on is a button, and a click selects one thing. |
| `widgets.lua` | The mouse helpers: the edges of an area, the squares a hit area is made of, none of them answering during a grab; no two widget IDs the same; which parts of a line the list draws. |
| `kit.lua` | The panel kit on its own: its files naming nothing of Spellbook's; loaded without Spellbook's files for a mod of another name, the panel drawn with that mod's list and boxes, its search box, collapsing and options, and what it keeps (settings, run values, the log) under that mod's name. |
| `mouse_position.lua` | Where the mouse is in interface pixels: its position on the screen scaled by the game's internal size, read from a new GUI when the inventory opens (1280 x 720, 1920 x 1080, 1707 x 720, none given); from its place in the world on a build without that function. |
| `page_list.lua` | Looking by hovering, selecting by clicking, a selected page that goes. |
| `page_numbers.lua` | The areas of a line's page numbers. |
| `row_icons.lua` | The card, name and first number of a line as one button. |
| `full_spell_list.lua` | The panel at its least width with the game's own spells: its width, numbers on two rows, the arrows fitting. |
| `panel_appear.lua` | The panel drawn inside the game's fade-in, and its box growing to its size and a little past it (8 at the most), started anew each time it appears. |
| `panel_position.lua` | The panel's usual place, dragging it, partly off the screen, the reset button; the settings menu's line for the panel's layer. |
| `panel_resize.lua` | The right edge: the width, and each line's layout as it changes. |
| `panel_height.lua` | The fixed height; scrolling by pixels, the covers, the gutter, focus from a click (the brighter border and title bar, the wheel, the held item kept); the list staying put when a line goes; the bottom edge, the corner, the markers. |
| `panel_padding.lua` | The setting "Panel Padding": every space in the panel at each value, the usual and least sizes, the scroll bar. |
| `panel_grab.lua` | The scroll bar, an edge or the title bar dragged: nothing else lights up, shows its marker or is shown in the row, and letting go over a button isn't a click on it. |
| `panel_collapse.lua` | The title bar's arrow. |
| `panel_options.lua` | The title bar's button that hides and shows the search box and the boxes: the panel shorter by their part, the height kept, the filter still applied, the setting and its shortcut, the button while the panel is collapsed, each padding; its area and the arrow's meeting, with the mouse on one only. |
| `shortcuts.lua` | Keyboard shortcuts: setting a key, and each shortcut; none with the inventory closed. |
| `saves.lua` | Loading, a save with the inventory open, the refresher. |
| `save_file.lua` | The stand-in refusing a value the save file can't hold; the mod's files writing run values only through `SB.set_run_value`; whatever is logged saved without a double quote, `<`, `>` or `&`; a spell stored off the pages, then a save and quit as the game does it: the spells are still there. |
| `refresher_script.lua` | The file appended to the game's refresher script: the game's own function still runs, the player's pickup is signalled, and the spellbook refills. |
| `inventory_pause.lua` | The game set to pause while the inventory is open: the spellbook runs from the paused frames; on the pause screen it doesn't. |
| `unlimited.lua` | The Unlimited spells perk. |
| `unlimited_by_mod.lua` | The game limiting no spell while the spell list still has the numbers (another mod): an unlimited copy stays unlimited stored, taken out, picked up, after a load; a refresher makes a limited copy unlimited; the perk taken and removed, over and over, leaves the stored copies as it leaves the carried ones, a spell the perk never makes unlimited among them; the game asked once for a spell; without the mod, the game's uses again. |
| `perk_taken_and_removed.lua` | The Unlimited spells perk taken and removed, over and over: the same uses each time, every copy counted once. |
| `new_player.lua` | A replaced player entity. |
| `debug_log.lua` | The log: kept, capped, shown in the settings. |
| `dev_test_controls.lua` | The dev tools' test controls for the uses of spells: the perk taken, and removed as the game's perk remover does, a refresher, copies given. |
| `text.lua` | The mod's text as it is in `files/text.lua`: the menu's copy in `settings.lua` up to date, the same pieces as the tests' copy, each fitting where it is shown. |
| `version.lua` | The version agreeing with the changelog and the settings. |
| `install_zip.lua` | Installing by hand: the README's link to the newest release's `spellbook.zip`, the script that makes the zip and the release that attaches it naming the same file; what the zip leaves out. |
| `pictures.lua` | Every picture of the mod's that the code names is in `files/gfx/`, and the file is there (the stand-in doesn't open pictures). |
| `workshop_text.lua` | The Workshop description: the README's shared parts put into WORKSHOP.md, Markdown turned into BBCode, and what the two files give as they are. |
| `edge_*.lua` | Edge cases found in review: the perk with the inventory closed, polymorph while typing, moves without a press seen, storing with "Group Uses" unticked, the panel during a closed drag. |

## Dev tools

- `sh dev/make_gif.sh <recording> <name> [rows] [from] [to] [half_from] [half_to]` makes
  `docs/media/<name>.gif`, one of the README's pictures, from a screen recording of the game
  at 3840x2160: its top-left part (the inventory and the panel), at a third of its size so
  the interface's pixels stay sharp. It needs ffmpeg, and python with numpy for
  `dev/gif_hold.py`, which keeps still what only flickers in the background (the file is
  less than half the size for it); the script says what the numbers are.
- `dev/make_zip.ps1` makes `dev/spellbook.zip`, the mod in a folder named `spellbook` for
  installing by hand; the release attaches it to GitHub's release (see Versions and releases).
- `python dev/title/make_title.py` remakes `workshop_preview_image.png`: a screenshot's
  top-left part with the title drawn on it in the Noita logo's style. The script says how,
  and how to give it a new screenshot.
- `luajit dev/copy_text.lua` copies the settings menu's text from `files/text.lua` into
  `settings.lua` (see Text). Run it after changing a piece of the menu's text; the restart
  below does.
- `dev/restart_game.ps1` closes the game the way its window's X does (which saves the run) and
  starts it straight into the run, so it loads the mod's latest files. The scripts that need
  the game closed share `dev/close_game.ps1`, which closes every copy that is running and
  says whether the run was saved.
- `dev/spellbook_dev` is a second mod, "Spellbook dev tools", linked into the game's mods folder
  by `dev/setup_dev_tools.ps1`. It needs unsafe mods. Its files are in `spellbook_dev_io`, in
  the game's folder beside `mods`: the game watches `mods` while it runs, and after any file in
  it is made or written, New Game restarts the game ("The game will restart due to mod
  changes."), as it does after an edit to the mod's own files. While it is on, Spellbook's log
  is written to `spellbook_dev_io/log.txt` as it grows, and `dev/in_game.ps1 -File script.lua`
  runs Lua in the game and prints what it returns. Don't make an entity with an `Inventory2Component`
  from it: the game crashed a second after one was made and killed (an access violation). It sees the game, not `SB`, and finds no wands while
  there is no player entity. Its helpers: `describe_wands()`, `spellbook()`,
  `always_cast(n, id)`, `add_to_wand(n, id, slot)`, `give(id, count)`. Put the Lua in a file:
  quotes and backslashes don't survive `-Code` (use `string.char(10)` for a newline).
- Test controls for the uses of spells: `dev/spellbook_dev/test_controls.lua`, part of the dev
  tools' mod. They are off (their buttons cover the game's messages): set `TEST_CONTROLS` to
  true in `dev/spellbook_dev/init.lua` and restart the game to have them. With the inventory
  open it draws buttons at the bottom left of the screen: take
  the Unlimited spells perk (the perk's own function, without recording the perk in the
  progress), remove it as the game's perk remover does (`IMPL_remove_all_perks`, for this one
  perk), spawn a spell refresher where the player stands, and give six copies of Bomb,
  Firebolt or Black hole (never made unlimited) with various uses left. An error in them goes
  to `spellbook_dev_io/test_controls_error.txt`. Its first comment has the details.
- The game's own pictures are packed away, and a mod can read their pixels only while the mods
  load (`ModImageMakeEditable`). The dev tools do: list pictures in
  `spellbook_dev_io/images.txt`, one name on a line, and after the next restart their
  pixels are in `pixels.txt` beside it.
- Positions in the inventory are measured from a screenshot of wands set up with a command (6
  screen pixels to one interface pixel in a window 3840 wide).
- `noita_dev.exe` has its own save, key bindings and mod list (`dev/restart_game.ps1 -Dev`
  starts it), and a mod's `print` lines don't reach `logger.txt` there either. Only the
  Workshop upload needs it.
- `dev/use_copy.ps1 -Workshop` (or `-Local`) switches the game between this folder's copy and
  the copy Steam downloads for a subscriber (stay subscribed to the mod), and restarts it;
  with neither it says which is enabled and each copy's version. The game lists the two
  separately (by the Workshop item's number), and with the Workshop copy enabled
  `mods/spellbook/...` is that copy, though this folder is at that very path (seen: the log's
  first line had the Workshop copy's version). `-Sync` first puts this folder's files into the
  Workshop copy, to try a change as a subscriber has it before a release; `-Restore` puts
  Steam's files back.
- `dev/ew_two_players.ps1` starts two Entangled Worlds proxies, so two copies of the game play
  together on one computer (its first comment has the details: the save folder is copied first,
  and Discord's overlay has to be off). With the dev tools on, a command from `dev/in_game.ps1`
  runs in both games and only the last answer is printed, so a script picks its game with
  `os.getenv("NP_NOITA_ADDR")` (`127.0.0.1:21251` in the first game, the host's, and
  `127.0.0.1:21252` in the second) and writes what it finds to a file of its own. A spell or wand made by a script in one
  game is, for the other, one that another player dropped. Entangled Worlds removes a wand-editing
  effect added directly; give the perk with the game's `perk_spawn` and `perk_pickup`.

## Versions and releases

The version is in `files/version.lua` and, the same, in `settings.lua` (which can't load that
file for a Workshop subscriber); raise both. It is shown at the bottom of the mod's settings and at
the start of each session's log. `docs/CHANGELOG.md` has a heading for each version;
`tests/version.lua` fails if its newest heading isn't the version in the file, or if
`settings.lua` has another.

To release: raise the version, add its heading to the changelog, commit, close the game, then

```
powershell -ExecutionPolicy Bypass -File dev/release.ps1 -Notes "What changed"
```

It checks the changelog, that no tag exists for the version, that everything is committed on
`main` with nothing on GitHub's `main` that isn't here, that the tests pass and that the game
isn't running. Then it uploads to the Workshop with the note
"<version>: <notes>", and tags the commit once the upload is seen to have happened: it asks
Steam's public API when the Workshop item was last updated, before and after, and tags when
that time has moved (`-NoConfirm` goes by the upload's exit code alone). Then it pushes `main`
and the tag to GitHub, so every version on the Workshop is there under its tag; if the push
fails it says so, with the command to run by hand. `-CheckOnly` runs the checks alone.

Last it makes a release on GitHub for the tag (`gh release create`), with the version's part
of the changelog as its notes and `spellbook.zip` attached: the mod in a folder named
`spellbook`, without the tests, the dev tools, the docs and the Workshop's files
(`dev/make_zip.ps1` makes it from the commit, and checks it). The README's Install section
links to `releases/latest/download/spellbook.zip`, which GitHub answers with the newest
release's zip, so every release needs one: the checks before the upload include that `gh` is
logged in, that the zip can be made, and that the changelog's part has text and no longer
says "Not released yet". If the release on GitHub fails the script says so, with the command
to run by hand. 1.2.2 has such a release, made by hand with the same steps; the versions
before it have tags there and no release.

The Workshop page's description goes up with it: the game's upload takes it from `workshop.xml`
when the description there isn't empty (the game's `tools_modding/READ_ME_FIRST.txt`), so the
script puts the text of `dev/workshop_description.txt` there while the upload runs and puts the
file back after. Then it reads the page's description back from Steam and says whether it is
the same (it was, with 1.2.1). `-NoDescription` leaves the page's description alone.

README.md is GitHub's page and WORKSHOP.md the Workshop's, each written by hand in Markdown.
What both say (each feature's text and picture) is written once, in README.md, between the
lines `<!-- shared: features -->` and `<!-- /shared -->`, which GitHub doesn't show;
WORKSHOP.md has the line `<!-- shared: features -->` where it goes. More parts can be shared
the same way, each under a name of its own.

`luajit dev/workshop_description.lua` makes `dev/workshop_description.txt` from the two, in
Steam's BBCode, with double quotes made single, as the text goes inside an XML attribute. The
release runs it, so the file is always what the two files say; git ignores the file. Run it
by hand to read what the page will say.

## Not yet tried in play

Behaviour stays on this list until it has been seen working in the game. An item is deleted
once that is confirmed.

From before 1.2.0:

- [ ] Spells added by other mods.
- [ ] Polymorph, with the inventory open or closed.
- [ ] No Wand Tinkering cancelling Tinker With Wands Everywhere for the Store all buttons.
- [ ] The edge cases in `tests/edge_*.lua`.
- [ ] The game set to pause while the inventory is open: the spellbook working as usual.

From 1.2.2:

- [ ] The release's `spellbook.zip` unzipped into `mods` and the mod running from it in the
  game.

From 1.3.0:

- [ ] With Goki's Things: its Compressed Spells and Red and Green Magic keeping what they
  hold while unmanaged, under the names they have there. (A player reported Blue Magic
  keeping its data when moved and after a reload, in 1.3.0.)

From 1.3.2:

- [ ] A spell stored while "Favorites Only" or the filter box's text leaves it off the pages,
  then a save and quit: the run loads with the spellbook's spells and its perks' records.

From 1.3.3:

- [ ] The game asked what uses it gives a new card (a card made and removed at once),
  without a mod that changes spells' uses: the Unlimited spells perk taken and removed and
  a spell refresher changing the stored spells as before; with Entangled Worlds, nothing
  of the cards made for the other player. (With the Workshop mod "Unlimited Spells" the
  perk, a refresher and a save and quit were tried: the stored spells as the carried ones.)

From 1.3.4:

- [ ] The panel appearing as the game's wand panels do when the inventory opens: its box
  growing with the small overshoot, everything in it fading in, and nothing wrong with a
  click or a drag in those first frames.
- [ ] The options' names with a capital on every word: the four boxes and the filter box in
  the panel, their lines in the settings menu, their shortcuts and their messages; the
  panel at its narrowest with nothing cut.
- [ ] The panel's sounds: the inventory's closing and opening for collapsing and expanding;
  the game's button click for the options button, every press on a page (in a gap between
  numbers too, and on a number's text only once), and the filter box clicked into and
  cleared with its "x"; the game's `button_select` once as the mouse comes onto a page in the
  page list; the gold pickup's (`event_cues/goldnugget/create`) for a spell starred and the fizzle's
  (`player_projectiles/fizzle/create`) for its star taken off.

## Ideas not built

- Keeping what a spell from another mod stores on its own card.
- Putting a saved wand layout back into a wand.
- Undoing an accidental throw.
