# Spellbook: development

How the code works, what it relies on about the game, and how to test and release it. What the
mod does for a player is in [DETAILS.md](DETAILS.md).

Contents: [Files](#files) · [Data model](#data-model) · [The sync](#the-sync) ·
[Drawing](#drawing) · [What the code relies on](#what-the-code-relies-on) · [Tests](#tests) ·
[Dev tools](#dev-tools) · [Versions and releases](#versions-and-releases) ·
[Not yet tried in play](#not-yet-tried-in-play) · [Ideas not built](#ideas-not-built)

## Files

Every Lua file starts with a comment saying what it holds. They share one global table, `SB`.
`init.lua` loads them in the order below; while loading, a file only uses what the files before
it define.

| File | What it holds |
|---|---|
| `init.lua` | Entry point: loads the files and hands the game's three callbacks to `files/game.lua`. Nothing else is in it. |
| `settings.lua` | The mod settings, and the menu's own drawing: the folding headings, a shortcut's line taking a key, the log's last lines. It runs in the menu's own Lua and can't see `SB`, and it stands on its own: it loads none of the mod's files (see "What the code relies on"), so the version is written in it too. |
| `files/version.lua` | The version (`SPELLBOOK_VERSION`). `settings.lua` has it too. |
| `files/core.lua` | Shared: settings (`SB.setting`, `SB.set_setting`), the log (`SB.log`), messages, the mouse buttons and wheel (`SB.buttons`). |
| `files/spells.lua` | The game's spell list (`SB.actions`, `SB.info`), locked spells, the Unlimited spells perk. |
| `files/groups.lua` | What the spellbook holds, as groups; the refresher and the perk changing them; saving and loading. No entity code. |
| `files/pages.lua` | The pages, worked out from the groups (`SB.layout`). No entity code. |
| `files/cards.lua` | Entities: the inventory, reading a card, the mark on the spellbook's own cards, removing cards, refreshing the inventory; the held item kept while the panel has the wheel, and the player's controls switched off while the search box has the keyboard. |
| `files/row.lua` | Keeping the spell row in line with the spellbook (`SB.reconcile`); emptying and refilling it; pickups. |
| `files/wands.lua` | Wands: their spells, where wands can be edited, Store all. |
| `files/view.lua` | Which page is selected and which the row shows; search and copies pages; the two boxes. |
| `files/keys.lua` | Keyboard shortcuts. |
| `files/game.lua` | A frame from the game's callbacks (`SB.run_frame`, also while the inventory pauses the game: `SB.paused_frame`); each frame's order (`SB.tick`); loading; the player entity being replaced. |
| `files/ui/widgets.lua` | Shared by the drawing: the inventory's positions, colours, layers, every widget ID (`W.ID`), helpers. |
| `files/ui/spell_row.lua` | At the spell row: the page name and Store all; counts, the next copy of a dragged card, faded slots, the bookmark. |
| `files/ui/search.lua` | The search box. |
| `files/ui/list_view.lua` | The page list's view: which part of the list is in sight, how far it is scrolled, the scroll bar. What the page list uses from it is `SB.list_view`. |
| `files/ui/page_list.lua` | The page list in the panel: each line's layout, its card, name, numbers and arrows. What the panel uses from it is `SB.page_list`. |
| `files/ui/panel.lua` | The SPELLBOOK panel itself: place and size, resizing, the title bar, the two boxes, the background. It gives the page list its area and draws the search box under it. |
| `files/ui/flights.lua` | Stored spells drawn flying to their page's button. |
| `files/ui/draw.lua` | Each frame's drawing in order (`SB.draw_ui`), the mouse position, the right-click hint. |
| `files/appends/` | Scripts added to the game's own (`ModLuaFileAppend` in `init.lua`), which run in another Lua state and can't see `SB`. `spell_refresh.lua` is added to the spell refresher's script and signals a pickup through a global value. |
| `files/gfx/` | The mod's own pictures: a transparent 18 x 18 picture drawn wherever the mouse is looked for (`hit_area.png`), the panel's background, the search and bookmark icons, the three resize markers and the move marker. `dev/make_icons.py` draws the bookmark and the markers. |
| `workshop.xml`, `workshop_preview_image.png` | For the Workshop upload: name, tags, the folders left out (`tests`, `dev`, `docs`), the preview picture. Its description is empty in the repository: the release puts the text of `dev/workshop_description.txt` there for the upload, which `luajit dev/workshop_description.lua` makes from README.md (Steam's BBCode; without the title, the preview picture, Install, the AI disclosure and the License; double quotes made single, as the text goes inside an XML attribute). |
| `workshop_id.txt`, `mod_id.txt`, `compatibility.xml` | Written by the Workshop upload. `workshop_id.txt` is the Workshop item's number, written once by the first upload: it is kept in git, because without it an upload makes a new Workshop item instead of updating this one, and nothing can make the file again. `mod_id.txt` (the folder name the game gives the Workshop copy) and `compatibility.xml` (the game version the mod was built with) are written again by every upload, so git ignores them. |
| `dev/` | Scripts: restarting the game, releasing, the dev tools mod, the title picture, the Workshop description's text, measuring the tests. |
| `tests/` | The tests, one to a file, and `run_tests.sh`, which runs them. What they share is in `tests/support/`: the stand-in for the Noita API, the helpers, the game's sizes. |

## Data model

- **Groups.** `SB.groups` maps a kind (`"ID#uses"`) to `{ kind, id, uses, count }`: every copy of
  one spell with one number of uses left (-1 for unlimited). Groups are made and removed only
  by `SB.add` and `SB.change_count`, which raise `SB.version`.
- **Pages aren't stored.** `SB.layout()` works them out from the groups and keeps the result
  until something it depends on changes (the version, the settings, which spells are unlocked,
  the row's size and reserved slots, the search text, the spell whose copies are open). It
  returns `pages`, `by_key`, `by_type` and `page_of[kind]`.
- **A page** is `{ key = "type:number", type, number, name, entries }`. Keys and `number` count
  from 1 (they are saved); the numbers shown count from 0 (`SB.page_label`). An entry is
  `{ id, group, groups }`: one per spell, `groups` all its groups by uses left, `group` the
  first (the card shown); neither for a faded spell. Entry n is always slot n: a slot no page
  uses (`SB.reserved`) holds `SB.RESERVED`.
- **Page types.** 0 to 7 are the spell types; 10 (`SB.ALL`) is the All line; 8 (`SB.SEARCH`) and
  9 (`SB.COPIES`) exist while there is search text or a spell's copies are open, and aren't in
  `pages` or `page_of` (`SB.is_special`). Copies entries are one group each. `SB.LIST_ORDER` is
  the order of the page list's lines.
- **Selection.** `SB.selected` is the selected page's key, `SB.home` the last spell type page
  (what is saved). `SB.line_page[type]` is the number of each line's page that was selected
  last (`SB.keep_line_page`), kept for every line however it is drawn; a line with the arrows
  shows it and goes back to it. `SB.resolve(key)` gives the nearest page that exists. `SB.page_sig(page)` is
  what a page holds as one string; the row is refilled when it changes.
- **Saved** in the run's global values: `spellbank2_stacks` (`ID#uses=count;...`),
  `spellbank2_selected`, `spellbank2_line_pages` (`type:number;...`), and the log,
  `spellbank2_debug_log`. The keys keep the mod's old name
  so older runs still load.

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
- **Reserved slots** (`SB.set_reserved`): the slots of items in the row (the Sampo), and the
  open slot, which is the last slot no item is in. No page puts a spell there. The open slot
  gives the game somewhere to move a double-clicked or Shift-clicked wand spell; step 3 stores
  what arrives.
- **What the row shows** (`SB.update_display`): the selected page, or the page whose button the
  mouse has rested on for 8 frames (`SB.hover_target`, set by the drawing). It only changes the
  row when `SB.row_quiet()`.
- **The inventory closed**: the row is emptied (`SB.empty_row`), and any card that appears in
  it is a pickup, stored at once (`SB.store_pickups`).
- **The game changing the player's spells**: a refresher (`SB.refresh_uses`) or the Unlimited
  spells perk (`SB.make_unlimited`) changes the groups; the row's cards get their group's uses
  back first (`SB.reset_row_uses`) and are then replaced.
- **The player entity replaced** (polymorph): the record of reps is dropped and the new row is
  taken over as at load (`SB.take_over_row`).
- **Mouse.** Buttons and the wheel are read once a frame into `SB.buttons`. A left press on a
  rep is remembered through three syncs after its release (`SB.pressed`). A press elsewhere in
  the inventory is the game's and is only logged.

## Drawing

- **Layers.** Lower z is in front. The spell row's overlays are at -300, the panel at -400,
  flying spells at -450; the game's tooltips are in front of all of them. The panel's layer is
  `W.Z_PANEL`, read each frame from the setting "Panel layer (z-index)" (`W.read_panel_z`);
  everything of the panel's, and the flying spells, is drawn relative to it.
- **The panel**'s background is `files/gfx/panel.png`, drawn with `GuiImageNinePiece`: the border
  of the game's panel around a wand, and the black, partly see-through inside of the one around
  the held wand (the user asked for that; `dev/make_icons.py` draws it). That shows behind
  the page list; the parts above and below it are solid black ("Hiding what is scrolled
  out", below). Its size
  comes from `panel_size`: the saved width and height, clamped between the least its contents
  need and the screen's size. The least width is what the name "Proj. modifiers" needs beside
  a card (the user's choice): 88 with the border at the usual padding, so that at the screen's
  right edge the panel clears a 26-slot wand. The arrows "« < 00/28 > »" fit in that with their parts 2 apart,
  and are 3 apart when there is room. The least height has room in the list for its first line
  and no more (the user's choice): that line's own height, which depends on the width. Its
  usual place and size (`PANEL_RIGHT`, `PANEL_TOP`, `PANEL_TEXT_W`, `PANEL_LINES`: its border
  ending at x 513, its top at 50, the text beside a card 96 wide, room for eight lines) are
  where the user put it in play: at the usual padding the area at 387, 50, 124 wide.
- **Spacing.** One measure, `PAD`, is the space around what each part of the panel holds
  (the title bar, the boxes, the page list, the search box) and between the things in it, as
  a web page's padding and gap would be (the user's choice). It is the mod setting "Panel
  padding" (`panel_pad`: 4 unless set, the nearest whole number from 2 to 8), read each frame
  by `set_measures`, which works out every measure that depends on it (the page list's own are
  in page_list.lua and list_view.lua, given the padding by `List.set_padding`); the usual width and
  height and the least ones follow it. It is measured to what is seen:
  a text's letters (from 2 to 7 below its top), a card's frame (16 x 16, 2 inside its
  picture), the search box's frame; and from the border's line or a divider. So at 4: the
  title bar is 14 tall and starts at the border's line (top and sides); the boxes are 10
  apart; a line of the list is 20 tall (29 with a second row of numbers) and the list has 4
  more, above its first card; the scroll bar is 4 from the list, the border and the dividers.
  The boxes are closer than the game takes a line of text to be tall (11), so a click it
  reports on the first with the mouse on the second's rows isn't taken (`box`).
- **A line's layout** (`page_rows`, in page_list.lua) is chosen for the width: the name in full or short, the
  numbers on one row 3 apart, then 2 apart, then on two rows, then the arrows.
- **Scrolling** (list_view.lua) is by pixels, and eased: `list_scroll` moves `SB.ui.list_scroll` towards
  `SB.ui.list_goal`, which the wheel changes (while the panel has focus), and which is set to
  bring the selected page's line into view when another line's page is selected, a line is
  added or one gets taller; not when a line has gone, when the list stays where it is (the
  user's rule: after a search is cleared it doesn't jump back). `scroll_bar`
  draws the bar in a gutter right of the list (the panel is that much wider while it scrolls)
  and handles dragging it.
- **Hiding what is scrolled out.** The game can't clip a drawing, so the list is drawn behind
  two covers, over the panel's top part and its bottom part; the title bar, the boxes and the
  search box are drawn in front of the covers. A cover has to be solid (a see-through one
  would hide nothing), so the two parts are solid black, out to the border's line, and only
  the list between them is see-through. They are drawn whether the list scrolls or not, and
  collapsed (behind the title bar). On each, at the list's edge, is a divider: a line of the
  border's tan from one side of the border to the other, which shows where the list's part
  ends (the user's choice, after a brown for the two parts looked bad under text). A part of a line is drawn
  only while what is out of view fits behind a cover (`shown`). The game still reports clicks on
  a button's hidden part, so a partly hidden button only acts with the mouse in the list
  (`acts`).
- **Focus.** The panel has focus (`SB.ui.panel_focus`) from a press of either mouse button on
  it until a press anywhere else, or the inventory closing; the Search shortcut gives it too.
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
  the fraction of a pixel (the user asked for centred: beside the mouse looked wrong, and so
  did a pixel off).
- **Where the mouse is** is worked out from its position (`W.mouse_in`) for everything that
  tiles: the lines and numbers of the page list, the scroll bar, the edges that resize. The
  game's own hover is used for buttons and for the transparent areas over cards, the title bar
  and the search box (`W.hit_area`).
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
- Polymorph replaces the player entity; the new one's row holds copies of the old row's cards.
- The Unlimited spells perk makes the cards the player carries unlimited
  (`GameRegenItemActionsInPlayer`), except spells marked `never_unlimited`.
- Wands can be edited while a level is above 0: a Holy Mountain (an entity tagged
  `workshop_aabb` with a `HitboxComponent`) counts 1, each `EDIT_WANDS_EVERYWHERE` effect adds 1
  and each `NO_WAND_EDITING` takes 1 away. (How the game combines them is the user's
  understanding, not seen in its data.)

**The GUI**

- Mod widgets don't block the inventory's own mouse input.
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
- The mouse position in interface pixels is `InputGetMousePosOnScreen()`, which is in units of
  a 1280 x 720 screen whatever the window's size (seen: 1279.67 at the right edge of a window
  3840 wide), scaled to `GuiGetScreenDimensions`. The mouse's world position relative to the
  camera, scaled by `VIRTUAL_RESOLUTION_X/Y`, is up to 1.5 off at the top and bottom (the view
  is 240 world pixels tall, not 242); it is only the fallback now.
- The game's cursor (a grey cross with a gap in its middle) is drawn over the mod's drawing,
  centred on the mouse position to the fraction of a pixel. Steam's screenshots show it only
  sometimes.
- Mouse buttons 4 and 5 are the wheel, up and down (`InputIsMouseButtonJustDown`).
- The game takes a turn of the wheel as "hold the next wand or item", with the inventory open
  too (the user's report). A script can set the held item: `Inventory2Component.mActiveItem`,
  with `mActualActiveItem` set to 0 and `mForceRefresh`; the game keeps it (tried with the dev
  tools).
- The game has two panel pictures, each 9 x 9 (read with the dev tools, and they match a
  screenshot). `data/ui_gfx/decorations/9piece0_gray.png` is what `GuiImageNinePiece` draws
  when given no picture, and what the inventory draws around a wand that isn't held: a tan
  border (148, 128, 100) and an inside of (14, 13, 12), 242 of 255 opaque.
  `data/ui_gfx/decorations/9piece0.png` is around the held wand: a gold border
  (201, 137, 48) and a black inside, 212 of 255 opaque.
- A mod can't change the game's cursor, so the resize and move markers are drawn at it.
- A panel picture's border line is drawn 2 outside the area given,
  on every side, with a dark line between it and the area (measured in a screenshot).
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
spells of each type.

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
| `grouping.lua` | Copies joining their group however they arrive; a copy whose uses changed moving group. |
| `row_drags.lua` | One copy into a wand or thrown, the next copy showing, a card moved within the row. |
| `drag_settle.lua` | A card dragged onto a wand left alone until it has settled. |
| `drag_view.lua` | The next copy drawn in a dragged card's slot. |
| `wand_to_spellbook.lua` | Wand spells dropped into the row; the two kinds of swap. |
| `open_slot.lua` | The open slot: 15 to a page, the bookmark, a spell the game moves there stored once. |
| `items_in_row.lua` | An item in the row (the Sampo): its slot left free, the pages following it. |
| `pickups.lua` | Pickups with the inventory closed; a spell a script adds while it is open; one picked up as it opens. |
| `entangled_worlds.lua` | A picked-up spell that Entangled Worlds still manages (tag `ew_des`): left alone until the tag is gone, then stored. The same for Store all on a wand with the tag, and `SB.remove_card` refusing such a card. |
| `store_all.lua` | Store all, and where wands can be edited. |
| `follow_stored.lua` | The "Upon storing a spell" setting. |
| `flights.lua` | A stored spell flying to its page's button, which blinks. |
| `copies.lua` | Copies pages; the arrows and counter for a line with many pages. |
| `search.lua` | The search page and the search box. |
| `merge_categories.lua` | The two boxes: Merge chapters and Hide unowned. |
| `page_list.lua` | Looking by hovering, selecting by clicking, a selected page that goes. |
| `page_numbers.lua` | The areas of a line's page numbers. |
| `row_icons.lua` | The card, name and first number of a line as one button. |
| `full_spell_list.lua` | The panel at its least width with the game's own spells: its width, numbers on two rows, the arrows fitting. |
| `panel_position.lua` | The panel's usual place, dragging it, partly off the screen, the reset button. |
| `panel_resize.lua` | The right edge: the width, and each line's layout as it changes. |
| `panel_height.lua` | The fixed height; scrolling by pixels, the covers, the gutter, focus from a click (the brighter border and title bar, the wheel, the held item kept); the list staying put when a line goes; the bottom edge, the corner, the markers. |
| `panel_padding.lua` | The setting "Panel padding": every space in the panel at each value, the usual and least sizes, the scroll bar. |
| `panel_grab.lua` | The scroll bar, an edge or the title bar dragged: nothing else lights up, shows its marker or is shown in the row, and letting go over a button isn't a click on it. |
| `panel_collapse.lua` | The title bar's arrow. |
| `shortcuts.lua` | Keyboard shortcuts: setting a key, and each shortcut. |
| `hint.lua` | The right-click hint. |
| `saves.lua` | Loading, a save with the inventory open, the refresher. |
| `refresher_script.lua` | The file appended to the game's refresher script: the game's own function still runs, the player's pickup is signalled, and the spellbook refills. |
| `inventory_pause.lua` | The game set to pause while the inventory is open: the spellbook runs from the paused frames; on the pause screen it doesn't. |
| `unlimited.lua` | The Unlimited spells perk. |
| `new_player.lua` | A replaced player entity. |
| `debug_log.lua` | The log: kept, capped, shown in the settings. |
| `version.lua` | The version agreeing with the changelog and the settings. |
| `pictures.lua` | Every picture of the mod's that the code names is in `files/gfx/`, and the file is there (the stand-in doesn't open pictures). |
| `workshop_text.lua` | The Workshop description: Markdown turned into BBCode, and the file being what the README gives. |
| `edge_*.lua` | Edge cases found in review: the perk with the inventory closed, polymorph while typing, moves without a press seen, storing with copies open, the panel during a closed drag. |

## Dev tools

- `dev/restart_game.ps1` closes the game the way its window's X does (which saves the run) and
  starts it straight into the run, so it loads the mod's latest files.
- `dev/spellbook_dev` is a second mod, "Spellbook dev tools", linked into the game's mods folder
  by `dev/setup_dev_tools.ps1`. It needs unsafe mods. While it is on, Spellbook's log is written
  to `dev/spellbook_dev/io/log.txt` as it grows, and `dev/in_game.ps1 -File script.lua` runs Lua
  in the game and prints what it returns. It sees the game, not `SB`, and finds no wands while
  there is no player entity. Its helpers: `describe_wands()`, `spellbook()`,
  `always_cast(n, id)`, `add_to_wand(n, id, slot)`, `give(id, count)`. Put the Lua in a file:
  quotes and backslashes don't survive `-Code` (use `string.char(10)` for a newline).
- The game's own pictures are packed away, and a mod can read their pixels only while the mods
  load (`ModImageMakeEditable`). The dev tools do: list pictures in
  `dev/spellbook_dev/io/images.txt`, one name on a line, and after the next restart their
  pixels are in `io/pixels.txt`.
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

It checks the changelog, that no tag exists for the version, that everything is committed, that
the tests pass and that the game isn't running. Then it uploads to the Workshop with the note
"<version>: <notes>" and tags the commit. `-CheckOnly` runs the checks alone. Push the commit
and the tag afterwards.

The Workshop page's description goes up with it: the game's upload takes it from `workshop.xml`
when the description there isn't empty (the game's `tools_modding/READ_ME_FIRST.txt`), so the
script puts the text of `dev/workshop_description.txt` there while the upload runs and puts the
file back after. Then it reads the page's description back from Steam and says whether it is
the same (it was, with 1.2.1). `-NoDescription` leaves the page's description alone.

## Not yet tried in play

Behaviour stays on this list until it has been seen working in the game. An item is deleted
when the user confirms it.

From before 1.2.0:

- [ ] Spells added by other mods.
- [ ] Polymorph, with the inventory open or closed.
- [ ] No Wand Tinkering cancelling Tinker With Wands Everywhere for the Store all buttons.
- [ ] The Unlimited spells perk.
- [ ] The edge cases in `tests/edge_*.lua`.
- [ ] The game set to pause while the inventory is open: the spellbook working as usual.

From 1.2.0, the panel:

- [ ] Its fixed height, with the search box at its bottom.
- [ ] Smooth scrolling with lines partly in view: the covers match the panel, nothing shows
  past them, and the scroll bar is in its gutter.
- [ ] Focus from a click: the brighter border lines up with the game's, and the title bar is
  brighter.
- [ ] The wheel scrolls the list only with focus, and the held wand or item stays put then.
- [ ] The list scrolls to a page just selected, and stays where it is when a line goes (a
  search cleared).
- [ ] Resizing by the bottom edge and the corner; at its least height the list shows its first
  line and no more.
- [ ] The least width (88 with the border), with the arrows 2 apart at it.
- [ ] Collapsed while the list scrolls: the title bar is as wide as the panel was.
- [ ] The setting "Panel layer (z-index)": its text box and reset button in the mod settings,
  and the panel moving in front of or behind other things.

From 1.2.0, the page list:

- [ ] A line with the arrows keeps its page while another line's page is selected: its counter
  is grey, a click on it goes back to that page, the mouse on it shows the page; also after
  save and quit.
- [ ] The shortcuts "Previous page" and "Next page" going round within the chapter.

From 1.2.2:

- [ ] While the scroll bar is dragged: no line or number lights up under the mouse, no resize
  or move marker shows, and letting go over a page number doesn't select it. The same while an
  edge or the title bar is dragged. The names and numbers don't shift while it lasts (they
  are drawn as plain text then).
- [ ] The panel's background: see-through black behind the page list, as the held wand's
  panel is; solid black above and below the list, whether it scrolls or not, and collapsed.
- [ ] The two dividers, above and below the list: their colour (the border's tan).
- [ ] The panel's spacing, 4 everywhere: around and between the title, the boxes, the cards
  and the search box, and around the scroll bar. The title bar reaching the border at the
  top and sides (14 tall), and filling the collapsed panel with no line under it.
- [ ] The mod's pictures after their move to `files/gfx/`: the bookmark, the search chapter's
  icon, the panel's background, the resize and move markers; and the mouse still found on the
  SPELLS inventory's slots and the panel (the transparent picture, now `hit_area.png`).
- [ ] After the code was rearranged (the page list and its scrolling in files of their own, the
  refresher's script in `files/appends/`): the panel and its scrolling as before, a spell
  refresher still refilling stored spells, and typing in the search box still not moving the
  player.
- [ ] The setting "Panel padding": its slider in the mod settings (from 2 to 8, showing whole
  numbers), the panel following it at once, and how the panel looks at 2 and at 8.
- [ ] The two boxes 10 apart: a click between them ticks only one, and which one lights up
  there (the game may light both on the row where their areas meet; on more rows at a
  smaller padding).
- [ ] A panel whose width or height was saved before: it keeps that size, and may show a
  little less of the list than it did.
- [ ] The bookmark's body in the middle of its slot (its picture is drawn half a pixel off the
  grid: sharp at every window size?).
- [ ] The search's line reading "Search Results", and "Search" with the panel at its least
  width.
- [ ] "Page: No pages yet" above the row with an empty spellbook and "Hide unowned" ticked.
- [ ] A search page named as its line is, "Page: Search Results 0"; a copies page still
  saying whose, "Page: Copies of Bomb 0".

From 1.2.0, the spell row and the search box:

- [ ] A wand spell double-clicked or Shift-clicked with the page otherwise full.
- [ ] The Sampo dragged onto the bookmark from the slot beside it: the bookmark moves to the
  slot it left.
- [ ] A Store all button's tooltip only while it is grey, and not straight after the click that
  greyed it, until the mouse has moved off it.
- [ ] "Search spells..." staying, where typed text is drawn, until something is typed.
- [ ] The mouse position (`InputGetMousePosOnScreen`) while the search box has the keyboard
  and the controls are off: the markers still centred, clicks landing where the mouse is.

## Ideas not built

- Favourites: a way to mark spells and keep them together.
- Keeping what a spell from another mod stores on its own card.
- Putting a saved wand layout back into a wand.
- Undoing an accidental throw.
