# Draws files/bookmark_icon.png: the bookmark shown, faint, in the spell row's open slot.
# 16 x 16: a red ribbon with a dark outline (as files/search_icon.png has), a fold along its top,
# a highlight down its left side, a shade down its right, and a small gold diamond.
# Usage (from the mod folder): python dev/make_bookmark_icon.py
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
