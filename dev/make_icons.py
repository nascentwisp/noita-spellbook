# Draws the mod's own small pictures: the bookmark, the resize and move markers, the star for a
# favourite spell, the lock for a spell not unlocked yet and the panel's background (below).
# files/gfx/bookmark_icon.png: the bookmark shown, faint, in the spell row's open slot.
# 16 x 16, drawn by hand (by Claude) after a larger picture generated with Nano Banana (a tall
# crimson tag, too tall and too fine to scale down): a dark outline, a gold ring near the top
# with a brown string through it that leaves up and to the right, a lighter left side, darker
# cracks, a dark lower right, and a notch at the bottom whose right point is the longer one.
# Usage: python dev/make_icons.py
import os

from PIL import Image

GFX = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "files", "gfx")


def save(image, name, note=""):
    image.save(os.path.join(GFX, name))
    print("files/gfx/" + name + " written" + note)


def picture(rows, colours, name):
    """A picture written out as rows of letters, each letter a colour."""
    image = Image.new("RGBA", (len(rows[0]), len(rows)))
    for y, row in enumerate(rows):
        assert len(row) == len(rows[0]), (name, y, len(row))
        for x, ch in enumerate(row):
            image.putpixel((x, y), colours[ch])
    save(image, name)


COLOURS = {
    ".": (0, 0, 0, 0),
    "#": (16, 10, 14, 255),      # outline, and the ring's hole
    "l": (172, 58, 66, 255),     # the lighter left side
    "r": (140, 40, 52, 255),     # crimson
    "d": (98, 26, 40, 255),      # cracks and shade
    "k": (68, 22, 32, 255),      # the dark lower right
    "g": (232, 176, 90, 255),    # the ring
    "o": (152, 104, 40, 255),    # the ring's shaded corners
    "t": (124, 70, 60, 255),     # the string
    "u": (156, 96, 78, 255),     # the string's lighter twist
}
ROWS = [
    ".........#t#....",
    "........#u#.....",
    ".......#t#......",
    "...#####u###....",
    "...#lrotord#....",
    "...#lrg#grd#....",
    "...#lrogord#....",
    "...#lrrrrrd#....",
    "...#ldrrrdd#....",
    "...#lrdrrrd#....",
    "...#llrrdrd#....",
    "...#lrrrrdd#....",
    "...#lrr#dkk#....",
    "...#lr#.#kk#....",
    "...###...#k#....",
    "..........##....",
]
assert len(ROWS) == 16 and len(ROWS[0]) == 16
picture(ROWS, COLOURS, "bookmark_icon.png")

# The markers drawn at the mouse while it is on an edge of the SPELLBOOK panel that resizes it
# (the game's own cursor can't be changed): a white double arrow with a dark outline, across for
# the right edge, up and down for the bottom edge, slanted for the corner; and arrows all four
# ways for the title bar, which moves the panel. Their sizes are in files/kit/panel.lua (MARKS).
WHITE, DARK = (255, 255, 255, 255), (34, 30, 38, 255)
ACROSS = [
    "..w.....w..",
    ".ww.....ww.",
    "wwwwwwwwwww",
    ".ww.....ww.",
    "..w.....w..",
]
SLANTED = [
    "wwww.....",
    "ww.......",
    "w.w......",
    "w..w.....",
    "....w....",
    ".....w..w",
    "......w.w",
    ".......ww",
    ".....wwww",
]
MOVE = [
    "......w......",
    ".....www.....",
    "....wwwww....",
    "......w......",
    "..w...w...w..",
    ".ww...w...ww.",
    "wwwwwwwwwwwww",
    ".ww...w...ww.",
    "..w...w...w..",
    "......w......",
    "....wwwww....",
    ".....www.....",
    "......w......",
]


def marker(rows, name):
    w, h = len(rows[0]), len(rows)
    on = {(x + 1, y + 1) for y, row in enumerate(rows) for x, ch in enumerate(row) if ch == "w"}
    out = Image.new("RGBA", (w + 2, h + 2))
    for y in range(h + 2):
        for x in range(w + 2):
            if (x, y) in on:
                out.putpixel((x, y), WHITE)
            elif any((x + dx, y + dy) in on for dx in (-1, 0, 1) for dy in (-1, 0, 1)):
                out.putpixel((x, y), DARK)
    save(out, name, " (" + str(w + 2) + " x " + str(h + 2) + ")")


marker(ACROSS, "resize_across.png")
marker(["".join(row[i] for row in ACROSS) for i in range(len(ACROSS[0]))], "resize_down.png")
marker(SLANTED, "resize_both.png")
marker(MOVE, "move.png")

# files/gfx/star.png: the star at the top-right corner of a spell's slot in the spell row, which
# marks the spell as a favourite (files/ui/spell_row.lua): white with the same dark outline, so
# it shows on any spell's picture; the mod tints it amber for a favourite. Its top point is 1
# wide and 2 tall (chosen in play, over a point 3 wide in its second row and one 2 wide).
STAR = [
    "...w...",
    "...w...",
    "wwwwwww",
    ".wwwww.",
    "..www..",
    ".ww.ww.",
    ".w...w.",
]
marker(STAR, "star.png")

# files/gfx/lock.png: the lock at the bottom-left corner of the faded slot of a spell that isn't
# unlocked yet (files/ui/spell_row.lua): as the star is, 7 x 7 and white with the same dark
# outline. A shackle 5 wide over a body 7 wide and 4 tall, with a keyhole.
LOCK = [
    "..www..",
    ".w...w.",
    ".w...w.",
    "wwwwwww",
    "www.www",
    "www.www",
    "wwwwwww",
]
marker(LOCK, "lock.png")

# files/gfx/panel.png: the SPELLBOOK panel's background, for GuiImageNinePiece. The game has two such
# pictures, each 9 x 9 (read from the game by the dev tools, dev/spellbook_dev):
#   data/ui_gfx/decorations/9piece0_gray.png, around a wand that isn't held: a tan border and an
#     inside of (14, 13, 12), 242 of 255 opaque;
#   data/ui_gfx/decorations/9piece0.png, around the held wand: a gold border and a black inside,
#     212 of 255 opaque.
# This one has the first one's border, pixel for pixel, and the second one's inside (the wand
# panels' see-through background, chosen in play).
PANEL = {
    ".": (255, 255, 255, 0),
    "o": (0, 0, 0, 0),
    "c": (180, 159, 129, 255),   # the border's corners
    "b": (148, 128, 100, 255),   # the border
    "i": (0, 0, 0, 212),         # the inside
}
PANEL_ROWS = [
    ".........",
    ".cbbbbco.",
    ".biiiiic.",
    ".biiiiib.",
    ".biiiiib.",
    ".biiiiib.",
    ".ciiiiib.",
    ".ocbbbbc.",
    ".........",
]
assert len(PANEL_ROWS) == 9 and len(PANEL_ROWS[0]) == 9
picture(PANEL_ROWS, PANEL, "panel.png")
