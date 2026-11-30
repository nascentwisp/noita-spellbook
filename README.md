# Spellbook Inventory Manager

**A simple and effective inventory manager for Noita's SPELLS bar.**

![The spellbook in the inventory](workshop_preview_image.png)

Store/collect/hoard spells as usual, Spellbook does the organizing for you.

## Features

**Use the SPELLS bar as usual.** Drag spells in and out, double-click, shift-click. All spells
have a dedicated slot in some page of the Spellbook so you'll never run out of storage.

![Storing and taking spells](docs/media/storage.gif)

**A table of contents.** The SPELLBOOK panel lists every page by spell type. Sweep the mouse down
it to flick through the pages, and click one to stay there.

![Flicking through the pages](docs/media/contents.gif)

**Copies stack.** Each spell takes one slot, with a count. Take one and the next copy steps into
its place.

![Taking copies from a stack](docs/media/stacks.gif)

**Pick the exact copy.** Right-click a limited-use spell to see every copy, sorted by uses left.

![Every copy of a spell](docs/media/copies.gif)

**Search.** Type part of a name to find any spell.

![Searching](docs/media/search.gif)

**See it your way.** Tick "Hide unowned" to see only the spells you have, or "Merge types"
to put every spell on one list. Ticking both in the early game gives you a basic inventory
experience back + infinite storage.

![Hide unowned and Merge types](docs/media/options.gif)

**Put the panel anywhere.** Drag the SPELLBOOK panel by its title bar (partly off the screen if
you like), drag its right edge to make it wider, and collapse it with the arrow when you want it
out of the way.

![Moving and collapsing the panel](docs/media/panel.gif)

**Empty a wand in one click.** In a Holy Mountain, "Store all" stores every spell in your held
wand, or in all your wands.

![Storing a whole wand](docs/media/store_all.gif)

**Keyboard shortcuts.** Give any of the Spellbook's buttons a key in the mod settings: store a
wand's spells (with the inventory closed too), turn the pages, and the rest. No key is set to
begin with.

## Install

- **Steam Workshop:** [subscribe here](https://steamcommunity.com/sharedfiles/filedetails/?id=3840348207).
- **By hand:** download this repository and put it in Noita's `mods` folder as a folder named
  **`spellbook`** (the name matters). Then enable "Spellbook Inventory Manager" in the Mods menu.

May not work seamlessly with other inventory mods. Spells added by other mods should appear in
their spell type's pages (or under Other), but this hasn't been tested yet.

## Reporting a problem

Spellbook keeps a log of what it does. Pause the game, open the mod's settings, click "+ Log" near
the bottom, and post a screenshot of the lines with what went wrong (in the Workshop comments or a
GitHub issue). The mod's version is shown there too.

## More

Every detail, the settings, troubleshooting and how the code works:
[docs/DETAILS.md](docs/DETAILS.md). What changed in each version: [docs/CHANGELOG.md](docs/CHANGELOG.md).

## Credits

The title copies the Noita logo's letters, and takes the others from the [Noita Blackletter](https://www.reddit.com/r/noita/comments/jp56ub/a_while_ago_i_made_noita_blackletter_this_is_now/)
font by u/Viowlet, shaded in the logo's style.

## AI disclosure

All design and testing done by me. All code written by Claude Opus 5.5.

## License

[MIT](LICENSE)
