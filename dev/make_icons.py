# Draws the mod's own small pictures: the bookmark, and the resize and move markers (below).
# files/bookmark_icon.png: the bookmark shown, faint, in the spell row's open slot.
# 16 x 16: a red ribbon with a dark outline (as files/search_icon.png has), a fold along its top,
# a highlight down its left side, a shade down its right, and a small gold diamond.
# Usage (from the mod folder): python dev/make_icons.py
from PIL import Image

COLOURS = {
    ".": (0, 0, 0, 0),
    "#": (34, 30, 38, 255),      # outline
    "d": (112, 22, 32, 255),     # the fold along the top
    "h": (232, 96, 88, 255),     # highlight
    "r": (192, 42, 48, 255),     # red
    "s": (142, 28, 38, 255),     # shade
    "g": (238, 196, 92, 255),    # the diamond
}
ROWS = [
    "................",
    "...##########...",
    "...#dddddddd#...",
    "...#hrrrrrrs#...",
    "...#hrrrrrrs#...",
    "...#hrrggrrs#...",
    "...#hrggggrs#...",
    "...#hrrggrrs#...",
    "...#hrrrrrrs#...",
    "...#hrrrrrrs#...",
    "...#hrrrrrrs#...",
    "...#hrr##rrs#...",
    "...#hr#..#rs#...",
    "...#h#....#s#...",
    "...##......##...",
    "................",
]

image = Image.new("RGBA", (16, 16))
for y, row in enumerate(ROWS):
    assert len(row) == 16, (y, len(row))
    for x, ch in enumerate(row):
        image.putpixel((x, y), COLOURS[ch])
image.save("files/bookmark_icon.png")
print("files/bookmark_icon.png written")

# The markers drawn at the mouse while it is on an edge of the SPELLBOOK panel that resizes it
# (the game's own cursor can't be changed): a white double arrow with a dark outline, across for
# the right edge, up and down for the bottom edge, slanted for the corner; and arrows all four
# ways for the title bar, which moves the panel. Their sizes are in files/ui/panel.lua (MARKS).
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
    out.save("files/" + name)
    print("files/" + name + " written (" + str(w + 2) + " x " + str(h + 2) + ")")


marker(ACROSS, "resize_across.png")
marker(["".join(row[i] for row in ACROSS) for i in range(len(ACROSS[0]))], "resize_down.png")
marker(SLANTED, "resize_both.png")
marker(MOVE, "move.png")
