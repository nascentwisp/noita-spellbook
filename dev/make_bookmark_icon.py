# Draws files/bookmark_icon.png: the bookmark shown, greyed out, in the spell row's open slot.
# 16 x 16, in the style of files/search_icon.png (a dark outline, a light grey fill, a shade).
# Usage (from the mod folder): python dev/make_bookmark_icon.py
from PIL import Image

OUTLINE, FILL, SHADE = (34, 30, 38, 255), (200, 205, 215, 255), (130, 135, 150, 255)
ROWS = [
    "................",
    "...##########...",
    "...#ooooooos#...",
    "...#ooooooos#...",
    "...#ooooooos#...",
    "...#ooooooos#...",
    "...#ooooooos#...",
    "...#ooooooos#...",
    "...#ooooooos#...",
    "...#ooooooos#...",
    "...#ooooooos#...",
    "...#ooo##oos#...",
    "...#oo#..#os#...",
    "...#o#....#s#...",
    "...##......##...",
    "................",
]
COLOURS = {"#": OUTLINE, "o": FILL, "s": SHADE, ".": (0, 0, 0, 0)}

image = Image.new("RGBA", (16, 16))
for y, row in enumerate(ROWS):
    assert len(row) == 16, (y, len(row))
    for x, ch in enumerate(row):
        image.putpixel((x, y), COLOURS[ch])
image.save("files/bookmark_icon.png")
print("files/bookmark_icon.png written")
