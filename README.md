# Spellbook Inventory

**Use the SPELLS inventory as usual. Spellbook handles the rest.**

![The spellbook in the inventory](workshop_preview_image.png)

Spellbook Inventory is a mod for Noita. It manages the spells you store. It sorts them into chapters by spell type and shows one page at a time in the game's SPELLS inventory. New spells go to the correct page automatically, and pages are added and removed as required. It can store multiple copies of every spell in the base game while occupying minimal space on the screen.

This is the sister mod of [Potion Cellar Inventory](https://github.com/nascentwisp/noita-potion-cellar). What Spellbook does for SPELLS, Potion Cellar does for ITEMS.

## How it works

<!-- shared: features -->

### A table of contents

Each spell type has its own chapter, split into pages of up to 15 spells. Every spell in the game has a slot in some page, shown faded while you have no copy of it. The SPELLBOOK panel lists all chapters and their pages. Rest the cursor on a page to view it, and click to stay on it.

![Flicking through the pages](docs/media/contents.gif)

### Spell grouping

Copies of the same spell are grouped in a single slot. The number at its bottom right shows how many you have. Remove one, and the next copy takes its place.

![Taking copies from a stack](docs/media/stacks.gif)

### Favorite spells

Each spell has a star in the top-right corner. Click it to mark the spell as a favorite. Tick "Favorites Only" in the SPELLBOOK panel's options to show only your favorite spells.

![Marking favorites](docs/media/favorites.gif)

### Filter spells by name

Type in the filter box at the top of the SPELLBOOK panel to filter all chapters by spell name.

![Filtering by name](docs/media/search.gif)

### Spellbook options

* Untick "Show Unowned" to show only the spells you have.
* Tick "Merge Chapters" to browse every spell in a single chapter.
* Untick "Group Uses" to give limited-uses spells a separate slot for each number of uses left.
* Combine them: with "Show Unowned" unticked and "Merge Chapters" ticked, the SPELLS inventory behaves much like the base game's, with automatic sorting and unlimited capacity.

![Show Unowned and Merge Chapters](docs/media/options.gif)

### Moving and resizing the panel

Drag the SPELLBOOK panel by its title bar to move it, or by its right or bottom edge to resize it. Click the arrow to collapse or expand it, and the bars icon to show or hide the options. When there are more chapters than fit, the list scrolls.

![Moving and collapsing the panel](docs/media/panel.gif)

### Store all wand spells

Click the "Store All" buttons, above the SPELLS inventory, to store every spell in your held wand or all your wands.

![Storing a whole wand](docs/media/store_all.gif)

### Keyboard shortcuts

Every Spellbook Inventory action can be given a keybinding in the mod settings. For example:

* Store every spell in your held wand, or in all your wands.
* Go to the previous or next page, or the previous or next chapter.
* Tick or untick any of the panel's options.
* Collapse or expand the panel.
* Put the cursor in the filter box.

<!-- /shared -->

## Install

- **Steam Workshop:** [subscribe here](https://steamcommunity.com/sharedfiles/filedetails/?id=3840348207).
- **By hand:** download [spellbook.zip](https://github.com/nascentwisp/noita-spellbook/releases/latest/download/spellbook.zip) (the latest version) and unzip it. Put the folder named **`spellbook`** that it holds (the one with `init.lua` in it) in Noita's `mods` folder. To find that folder, click "Open mod folder" in the game's Mods menu; on Windows it is usually `C:\Program Files (x86)\Steam\steamapps\common\Noita\mods`. Then enable "Spellbook Inventory" in the Mods menu.

## Other mods

Other inventory mods aren't guaranteed to work alongside this one.

Spells added by other mods get slots in the chapter for their spell type (or under Other, if the type isn't one of the game's own), though this hasn't been tested much. Some mod spells need extra data on their cards, which is lost when the spellbook stores them. To have the spellbook leave such spells alone, add them to "Unmanaged Spells" in the mod settings.

Entangled Worlds is the only mod explicitly supported, since [this issue](https://github.com/nascentwisp/noita-spellbook/issues/1) was fixed.

## Reporting a problem

Open an [issue on GitHub](https://github.com/nascentwisp/noita-spellbook/issues) or leave a comment on the [Workshop page](https://steamcommunity.com/sharedfiles/filedetails/?id=3840348207). 

Say what you did, what happened, and which version of the mod you have (it's at the bottom of the mod settings).

## More

- [docs/DETAILS.md](docs/DETAILS.md): what the mod does in each situation, the settings, and
  troubleshooting.
- [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md): how the code works, and how to test it.
- [docs/CHANGELOG.md](docs/CHANGELOG.md): what changed in each version.
- [Potion Cellar Inventory](https://github.com/nascentwisp/noita-potion-cellar): the sister mod, which does the same for potions and powders.

## Credits

The title text uses the awesome [Noita Blackletter](https://www.reddit.com/r/noita/comments/jp56ub/a_while_ago_i_made_noita_blackletter_this_is_now/)
font by u/Viowlet.

## AI disclosure

All design and testing done by me. All code written by Claude Opus 5.5 and Claude Fable 5.2.

## License

[MIT](LICENSE).
