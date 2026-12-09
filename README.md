# Spellbook Inventory

**Use the SPELLS inventory as usual. Spellbook handles the rest.**

![The spellbook in the inventory](workshop_preview_image.png)

Spellbook is a mod for Noita. It keeps every spell you store, sorts them into chapters by spell
type, and shows one page at a time in the game's own SPELLS inventory. Spells you pick up or
take out of a wand go to their page, so it doesn't fill up.

## How it works

<!-- shared: features -->

**Chapters and pages.** Each spell type has a chapter of its own, 15 spells to a page, in the
game's order. Every spell has a fixed slot, shown faded while you have no copy of it. The
SPELLBOOK panel lists the pages: rest the mouse on one to look at it, and click to stay on it.

![Flicking through the pages](docs/media/contents.gif)

**Moving spells.** The cards in the SPELLS inventory are real cards. Drag one into a wand to take a copy;
drag a spell back, or double-click or Shift-click it in a wand, to store it.

**Copies.** A slot holds every copy of its spell, with a count. When you take one, the next
takes its place.

![Taking copies from a stack](docs/media/stacks.gif)

**Favorites.** Each spell's slot has a star at its top-right corner while the mouse is on
it. Click it to make the spell a favorite; tick "Favorites only" to list only those.

**Filter by name.** Type part of a name in the box at the top of the panel: every chapter
then holds only the spells that match.

![Filtering by name](docs/media/search.gif)

**Options.** Untick "Show unowned" to list only the spells you have. "Merge chapters" puts every
spell in one chapter. With both, the SPELLS inventory works much like the game's own, without
running out of room.

For a spell with limited uses, untick "Group uses" to give each number of uses left a slot of
its own, and take the copy you want.

![Show unowned and Merge chapters](docs/media/options.gif)

**The panel.** Drag it by its title bar, resize it by its right edge, bottom edge or corner, and
collapse it with the arrow. The button beside the arrow hides the filter box and the boxes.
The page list scrolls when it has more chapters than fit.

![Moving and collapsing the panel](docs/media/panel.gif)

**Store all.** Where wands can be edited, "Store all" beside the SPELLS label stores every spell
in your held wand, or in all your wands.

![Storing a whole wand](docs/media/store_all.gif)

**Keyboard shortcuts.** Every button can have a key, set in the mod settings: storing a wand's
spells (with the inventory closed too), turning the pages, and the rest. None is set to begin
with.

**The bookmark.** The SPELLS inventory's last slot is kept empty and marked with a bookmark. The game needs
an empty slot to move a spell into when you double-click or Shift-click it in a wand; Spellbook
stores it from there.

<!-- /shared -->

## Install

- **Steam Workshop:** [subscribe here](https://steamcommunity.com/sharedfiles/filedetails/?id=3840348207).
- **By hand:** download this repository and put it in Noita's `mods` folder as a folder named
  **`spellbook`** (the name matters). Then enable "Spellbook Inventory" in the Mods menu.

## Other mods

Other inventory mods may not work alongside this one. Spells added by other mods get slots in
their type's chapter (or under Other); this hasn't been tried much. A spell that keeps extra data
on its own card loses it when stored.

## Reporting a problem

Spellbook keeps a log of what it does. Pause the game, open the mod's settings, click "+ Log" near
the bottom, and post a screenshot of the lines with what went wrong (in the Workshop comments or a
GitHub issue). The mod's version is shown there too.

## More

- [docs/DETAILS.md](docs/DETAILS.md): what the mod does in each situation, the settings, and
  troubleshooting.
- [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md): how the code works, and how to test it.
- [docs/CHANGELOG.md](docs/CHANGELOG.md): what changed in each version.

## Credits

The title copies the Noita logo's letters, and takes the others from the [Noita Blackletter](https://www.reddit.com/r/noita/comments/jp56ub/a_while_ago_i_made_noita_blackletter_this_is_now/)
font by u/Viowlet, shaded in the logo's style.

The bookmark's picture was first generated with Nano Banana; Claude drew the pixel version the
mod uses.

## AI disclosure

All design and testing done by me. All code written by Claude Opus 5.5.

## License

[MIT](LICENSE)
