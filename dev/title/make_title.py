"""Draws the title, "Spellbook" with "Inventory" under it, in the style of the Noita logo and puts
it on the preview image.

    python dev/title/make_title.py                       # remakes workshop_preview_image.png
    python dev/title/make_title.py --text "Spellbook" --scale 4 --out somewhere.png
    python dev/title/make_title.py --text "Noita|Spellbook" --indent 40   # two lines
    python dev/title/make_title.py --title-out title.png # also the title alone, 1 pixel per pixel
    python dev/title/make_title.py --check               # compares "Noita" with the logo
    python dev/title/make_title.py --new-screenshot shot.jpg   # a new picture under the title

Needs Python 3 with Pillow and numpy (pip install pillow numpy).

Where the letters come from:
- N, o, i, t and a are copied from the Noita logo (noita_logo.png, 1 pixel per pixel), with its
  hand-drawn shading and shadow, and spaced as in the logo. So "Noita" comes out as the logo
  itself, pixel for pixel (--check tests this).
- Every other letter comes from the Noita Blackletter font by u/Viowlet
  (https://www.reddit.com/r/noita/comments/jp56ub/a_while_ago_i_made_noita_blackletter_this_is_now/),
  which was traced from the logo. The font isn't in the repository (it has no licence); the
  first run downloads it into dev/title/font/ (left out of git), and keeps it only if it is the
  file this script was written for (by its SHA-256). Or pass --font with your own copy.

How the font's letters are drawn:
- At 77.5 px per em the font's letters land on the logo's pixel grid (its "o" matches the logo's
  exactly). Each letter is drawn at the sub-pixel offset where its edges are sharpest, moved up
  or down to stand on the same row as the others, and stray pixels left by the tracing are
  removed (only ones the font barely covers and that aren't the end of a point, so real tips
  and corners stay).
- Letters are placed 3 pixels apart at their closest point, as in the logo.
- The shading follows the logo's rules: its 7 colours, a gradient from the top of each letter
  down to the baseline, left edges two steps lighter, the palest colour on top edges near the
  top, checkerboard dithering between two colours, and a 2-pixel navy shadow down and to the
  right. The gradient's numbers were fitted to the logo (--check shows how close the rules come
  on the logo's own letter shapes; the logo's dithering was placed by hand, so not exactly).

A "|" in the text starts a new line. Each line is drawn by itself, then put under the one
before, --indent pixels further right and as high as it goes with --line-gap clear pixels
between the two: so "Inventory" sits under "Spellbook", right of its p's tail.

The title is scaled up by a whole number (--scale), so its pixels stay sharp, and put in the
bottom-left corner with a faint dark glow behind it for legibility.

The picture under it, screenshot.png, is a screenshot of the whole game at 1920x1080: each of
the interface's pixels is 3 wide there, as the title's are. --new-screenshot takes one made at
3840x2160 (a Steam screenshot) and keeps it at half size. The preview is its top-left part
(--size): without the column of health bars at the right, and without most of the empty rows
under the panel. The picture has to leave its bottom left free for the title.
"""
import argparse
import hashlib
import io
import os
import urllib.request
import zipfile

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
LOGO_FILE = os.path.join(HERE, "noita_logo.png")
FONT_URL = ("https://www.dropbox.com/scl/fi/yi5ezvmny6zkeehhr43ib/Noita-Blackletter-Regular-new.zip"
            "?rlkey=vz6pracyaqhq2l1zpapyqznq3&dl=1")
FONT_FILE = os.path.join(HERE, "font", "NoitaBlackletter-Regular.ttf")
FONT_SHA256 = "e66a04003911c70abaf3c72e4718fe28fc1fe13224130bf216a85e3cf40599c3"   # of the .ttf in that zip

# the Noita logo's colours, lightest to darkest, and its shadow
PALETTE = [(255, 241, 144), (255, 212, 103), (255, 181, 98), (255, 139, 94),
           (255, 110, 89), (230, 88, 86), (185, 74, 81)]
NAVY = (2, 33, 64)
BAYER = [[0.0, 0.5], [0.75, 0.25]]   # 2x2 ordered dithering

SIZE = 77.5    # px per em at which the font's letters land on the logo's pixel grid
SS = 8         # supersampling, for the sub-pixel offsets
GAP = 3        # pixels between letters at their closest point
SPACE = 20     # width of a space
H, W = 110, 100   # the canvas each letter is drawn on
BASELINE = 80  # the row letters stand on in that canvas (their body's last row is BASELINE - 1)
STRAY = 0.8    # see clean()

LOGO_WORD = "Noita"
LOGO_BOTTOM = 60   # the last row of the logo's letters (above its shadow)


# --- the logo's letters -----------------------------------------------------------------------

def components(pixels, diagonal=False):
    """The connected parts of a set of (x, y) pixels."""
    steps = [(1, 0), (-1, 0), (0, 1), (0, -1)]
    if diagonal:
        steps += [(1, 1), (1, -1), (-1, 1), (-1, -1)]
    seen, out = set(), []
    for p in pixels:
        if p in seen:
            continue
        stack, part = [p], []
        seen.add(p)
        while stack:
            x, y = stack.pop()
            part.append((x, y))
            for dx, dy in steps:
                q = (x + dx, y + dy)
                if q in pixels and q not in seen:
                    seen.add(q)
                    stack.append(q)
        out.append(part)
    return out


def logo_letters():
    """{letter: piece} for the letters of the logo, with their own colours and shadow."""
    im = np.asarray(Image.open(LOGO_FILE).convert("RGBA")).astype(int)
    navy = {(x, y) for y, x in zip(*np.nonzero((im[..., 3] > 0) & np.all(im[..., :3] == NAVY, axis=2)))}
    fill = {(x, y) for y, x in zip(*np.nonzero(im[..., 3] > 0))} - navy
    # the letters, left to right; small parts (the i's dot) go to the letter whose middle is nearest
    parts = sorted(components(fill, diagonal=True), key=lambda p: min(x for x, _ in p))
    middle = [sum(x for x, _ in p) / len(p) for p in parts]
    big = [i for i, p in enumerate(parts) if len(p) > 100]   # the letters' bodies
    assert len(big) == len(LOGO_WORD), "expected %d letters in the logo" % len(LOGO_WORD)
    owner = {}
    for i, p in enumerate(parts):
        j = min(big, key=lambda b: abs(middle[b] - middle[i]))
        for q in p:
            owner[q] = big.index(j)
    # each shadow pixel goes to the letter it's below and right of
    for (x, y) in navy:
        best = min(((dx * dx + dy * dy, owner[(x - dx, y - dy)])
                    for dx in range(4) for dy in range(4) if (x - dx, y - dy) in owner), default=None)
        if best:
            owner[(x, y)] = best[1]
    shift = BASELINE - 1 - LOGO_BOTTOM
    letters = {}
    for k, ch in enumerate(LOGO_WORD):
        mine = [p for p, o in owner.items() if o == k]
        x0 = min(x for (x, y) in mine if (x, y) in fill)
        piece = {"fill": np.zeros((H, W), bool), "navy": np.zeros((H, W), bool),
                 "colour": np.zeros((H, W, 3), np.uint8), "logo_x": x0}
        for (x, y) in mine:
            key = "navy" if (x, y) in navy else "fill"
            piece[key][y + shift, x - x0] = True
            piece["colour"][y + shift, x - x0] = im[y, x, :3]
        letters[ch] = piece
    return letters


# --- the font's letters -----------------------------------------------------------------------

def get_font(path):
    if path:
        return path
    if not os.path.exists(FONT_FILE):
        own = "pass --font with your own copy of the Noita Blackletter .ttf"
        print("downloading the Noita Blackletter font...")
        try:
            data = urllib.request.urlopen(FONT_URL, timeout=60).read()
            with zipfile.ZipFile(io.BytesIO(data)) as z:
                font = z.read(next(n for n in z.namelist() if n.lower().endswith(".ttf")))
        except Exception as e:
            raise SystemExit("the font couldn't be downloaded (%s): %s" % (e, own))
        # only the file this script was written for: its letters' places were measured on it
        if hashlib.sha256(font).hexdigest() != FONT_SHA256:
            raise SystemExit("the font that was downloaded isn't the one this script was written for"
                             " (it has another SHA-256), so it isn't kept: " + own)
        os.makedirs(os.path.dirname(FONT_FILE), exist_ok=True)
        with open(FONT_FILE, "wb") as f:
            f.write(font)
    return FONT_FILE


def coverage(font, ch, ox, oy):
    """How much of each pixel the letter covers (0..1), drawn at offset (ox, oy) / SS pixels."""
    im = Image.new("L", (W * SS, H * SS), 0)
    ImageDraw.Draw(im).text((4 * SS + ox, 4 * SS + oy), ch, font=font, fill=255)
    a = np.asarray(im, dtype=np.float32) / 255
    return a.reshape(H, SS, W, SS).mean(axis=(1, 3))


def sharpest(font, ch):
    """The letter's coverage at the offset where its edges are sharpest, and that offset's y."""
    best = None
    for ox in range(SS):
        for oy in range(SS):
            c = coverage(font, ch, ox, oy)
            fuzz = np.minimum(c, 1 - c).sum()
            if best is None or fuzz < best[0]:
                best = (fuzz, c, oy)
    return best[1], best[2]


def body_bottom(c, near, by_font):
    """The last row of the letter's body. `near` is the o's last row; `by_font` is where the font
    puts the letter's baseline (as the o's last row, give or take a row, since the traced letters
    don't all sit exactly on it).
    - Without a descender (nothing more than 3 rows below `near`): its last row.
    - With one: the last row near `near` with pixels outside the descender (the columns filled
      just below the body), such as the tip of a p's bowl or an N's left foot.
    - If there's no such row (j, f, or a foot as low as the descender), or it's more than a row
      from `by_font` (a Y's swash): `by_font`."""
    filled = c > 0.5
    bottom = int(np.nonzero(filled.any(axis=1))[0].max())
    if bottom <= near + 3:
        return bottom
    below = filled[near + 1:near + 3].any(axis=0)
    below = below | np.roll(below, 1) | np.roll(below, -1)
    rows = [r for r in range(near - 2, near + 3) if (filled[r] & ~below).any()]
    if rows and abs(max(rows) - by_font) <= 1:
        return max(rows)
    return by_font


class FontLetters:
    """The font's letters, each standing on row BASELINE like the others."""
    def __init__(self, path):
        self.font = ImageFont.truetype(get_font(path), int(round(SIZE * SS)))
        self.ascent = self.font.getmetrics()[0]
        o, oy = sharpest(self.font, "o")
        self.near = int(np.nonzero((o > 0.5).any(axis=1))[0].max())
        self.offset = self.near - self.font_baseline(oy)
        self.cache = {}

    def font_baseline(self, oy):
        return (4 * SS + oy + self.ascent) / SS

    def get(self, ch):
        if ch not in self.cache:
            c, oy = sharpest(self.font, ch)
            by_font = int(round(self.font_baseline(oy) + self.offset))
            c = np.roll(c, BASELINE - 1 - body_bottom(c, self.near, by_font), axis=0)
            xs = np.nonzero((c > 0.5).any(axis=0))[0]
            c = np.roll(c, -int(xs.min()), axis=1)
            self.cache[ch] = {"cov": c, "fill": c > 0.5}
        return self.cache[ch]


# --- putting the letters together -------------------------------------------------------------

def layout(text, font_path, use_logo=True):
    """Places the letters. Returns [(x, piece)] and the canvas width."""
    logo = logo_letters() if use_logo else {}
    font = None
    pieces = []
    for ch in text:
        if ch == " ":
            pieces.append(None)
        elif ch in logo:
            pieces.append((ch, logo[ch]))
        else:
            font = font or FontLetters(font_path)
            pieces.append((ch, font.get(ch)))
    right = np.full(H, -10 ** 6)   # rightmost filled pixel in each row so far
    placed, pen, prev = [], 0, None
    for item in pieces:
        if item is None:
            pen = max(pen, right.max()) + SPACE
            right[:] = -10 ** 6
            prev = None
            continue
        ch, piece = item
        m = piece["fill"]
        if prev and "logo_x" in piece and "logo_x" in prev[1] and (prev[0] + ch) in LOGO_WORD:
            x = prev[2] + piece["logo_x"] - prev[1]["logo_x"]   # as far apart as in the logo
        else:
            x = pen
            for y in range(H):
                xs = np.nonzero(m[y])[0]
                if len(xs) and right[y] > -10 ** 6:
                    x = max(x, right[y] + GAP + 1 - xs.min())
        placed.append((x, piece))
        for y in range(H):
            xs = np.nonzero(m[y])[0]
            if len(xs):
                right[y] = max(right[y], x + xs.max())
        prev = (ch, piece, x)
    width = max(x + W for x, _ in placed) + 4
    return placed, width


def clean(cov):
    """The filled pixels of a coverage map, without the traced outline's noise: a pixel sticking
    out on its own (at most one neighbour) is dropped and a one-pixel notch (three neighbours)
    filled, but only where the font covers it by less than STRAY. A pixel whose one neighbour is
    above or below it stays whatever its cover: it is the end of a point (the top of an n or a
    y, the bottom of a v, the top of an l), which the logo's letters end in too. Without it a
    v stood a row above the others and a y's top was a row under them."""
    h, w = cov.shape
    mask = {(x, y) for y, x in zip(*np.nonzero(cov > 0.5))}
    def n4(p):
        x, y = p
        return ((x + 1, y) in mask) + ((x - 1, y) in mask) + ((x, y + 1) in mask) + ((x, y - 1) in mask)
    def c(p):
        x, y = p
        return cov[y, x] if 0 <= x < w and 0 <= y < h else 0.0
    def point(p):
        x, y = p
        return n4(p) == 1 and ((x, y + 1) in mask or (x, y - 1) in mask)
    for _ in range(3):
        drop = {p for p in mask if n4(p) <= 1 and c(p) < STRAY and not point(p)}
        near = {(x + dx, y + dy) for (x, y) in mask for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))} - mask
        add = {p for p in near if n4(p) >= 3 and c(p) > 1 - STRAY}
        if not drop and not add:
            break
        mask = (mask - drop) | add
    return mask


def shade(mask, line_top, baseline, local_mix=0.5, right_dark=0.08, edge_light=2.0,
          base=1.0, scale=5.2, power=1.5):
    """Colours the pixels in `mask` by the logo's rules. Returns ({pixel: colour}, shadow pixels)."""
    shadow = {(x + d, y + d) for (x, y) in mask for d in (1, 2)} - mask
    span = {}
    for part in components(mask):            # each part's own top and bottom
        top = min(p[1] for p in part)
        bottom = min(max(p[1] for p in part), baseline + 2)
        for p in part:
            span[p] = (top, bottom)
    colours = {}
    for (x, y) in mask:
        top, bottom = span[(x, y)]
        in_line = (y - line_top) / max(1, baseline - line_top)
        in_part = (y - top) / max(1, bottom - top)
        t = base + scale * max(0.0, (1 - local_mix) * in_line + local_mix * in_part) ** power
        dl = 0                               # distance from the stroke's left edge
        while (x - dl - 1, y) in mask:
            dl += 1
        t += right_dark * min(dl, 9)
        t0 = t
        if (x - 1, y) not in mask:
            t -= edge_light
        if (x, y - 1) not in mask and t0 < 2.6:
            level = 0
        else:
            level = max(1, min(6, int(t + BAYER[y % 2][x % 2])))
        colours[(x, y)] = PALETTE[level]
    return colours, shadow


# the gradient runs from the top of the logo's N (5 rows from the top of the logo image)
LINE_TOP = BASELINE - 1 - (LOGO_BOTTOM - 5)


def title_image(text, font_path=None, use_logo=True):
    """The title, 1 pixel per pixel, transparent around it."""
    placed, width = layout(text, font_path, use_logo)
    cov = np.zeros((H, width), np.float32)
    fill = np.zeros((H, width), bool)            # every letter's pixels
    img = np.zeros((H, width, 4), np.uint8)
    for x, p in placed:
        if "cov" in p:
            cov[:, x:x + W] = np.maximum(cov[:, x:x + W], p["cov"])
        else:
            fill[:, x:x + W] |= p["fill"]
    mask = clean(cov)
    for (x, y) in mask:
        fill[y, x] = True
    colours, shadow = shade(mask, LINE_TOP, BASELINE)
    # shadows first, then the letters over them
    for (x, y) in shadow:
        if 0 <= x < width and 0 <= y < H and not fill[y, x]:
            img[y, x] = NAVY + (255,)
    for x, p in placed:
        if "navy" in p:
            for y, xx in zip(*np.nonzero(p["navy"])):
                if not fill[y, xx + x]:
                    img[y, xx + x] = NAVY + (255,)
    for (x, y), c in colours.items():
        img[y, x] = c + (255,)
    for x, p in placed:
        if "colour" in p:
            for y, xx in zip(*np.nonzero(p["fill"])):
                img[y, xx + x] = tuple(p["colour"][y, xx]) + (255,)
    out = Image.fromarray(img, "RGBA")
    return out.crop(out.getchannel("A").getbbox())


# --- putting it on the screenshot -------------------------------------------------------------

def stack(upper, lower, indent, gap):
    """lower under upper, indent pixels further right, as high as it goes with gap clear pixels between them."""
    w = max(upper.width, indent + lower.width)
    grown = upper.getchannel("A").filter(ImageFilter.MaxFilter(2 * gap + 1))
    for dy in range(upper.height + gap + 1):
        h = max(upper.height, dy + lower.height)
        above, below = Image.new("L", (w, h), 0), Image.new("L", (w, h), 0)
        above.paste(grown, (0, 0))
        below.paste(lower.getchannel("A"), (indent, dy))
        if not (np.array(above) > 0)[np.array(below) > 0].any():
            both = Image.new("RGBA", (w, h), (0, 0, 0, 0))
            both.alpha_composite(upper, (0, 0))
            both.alpha_composite(lower, (indent, dy))
            return both
    raise ValueError("no place under the line above")


def place(background, title, scale, margin, glow):
    bg = background.convert("RGBA")
    t = title.resize((title.width * scale, title.height * scale), Image.NEAREST)
    x, y = margin, bg.height - margin - t.height         # bottom-left corner
    pad = 60
    halo = Image.new("L", (t.width + 2 * pad, t.height + 2 * pad), 0)
    halo.paste(t.getchannel("A"), (pad, pad))
    halo = halo.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(20)).point(lambda v: int(v * glow))
    dark = Image.new("RGBA", halo.size, (0, 0, 0, 255))
    dark.putalpha(halo)
    bg.alpha_composite(dark, (x - pad, y - pad))
    bg.alpha_composite(t, (x, y))
    return bg.convert("RGB")


# --- the check ----------------------------------------------------------------------------------

def check(font_path):
    """Compares the script's "Noita" with the logo, and the rules' shading with the logo's."""
    logo = Image.open(LOGO_FILE).convert("RGBA")
    logo = logo.crop(logo.getchannel("A").getbbox())
    a = np.asarray(logo).astype(int)
    b = np.asarray(title_image(LOGO_WORD, font_path)).astype(int)
    if a.shape != b.shape:
        print("\"Noita\" is %dx%d, the logo %dx%d" % (b.shape[1], b.shape[0], a.shape[1], a.shape[0]))
        ok = False
    else:
        differ = int(np.any(a != b, axis=2).sum())
        print("\"Noita\" against the logo: %d of %d pixels differ" % (differ, a.shape[0] * a.shape[1]))
        ok = differ == 0

    # how close the rules come: shade the logo's own letter shapes with them
    navy = np.all(a[..., :3] == NAVY, axis=2) & (a[..., 3] > 0)
    fill = (a[..., 3] > 0) & ~navy
    rows = np.nonzero(fill.any(axis=1))[0]
    mask = {(x, y) for y, x in zip(*np.nonzero(fill))}
    colours, shadow = shade(mask, int(rows.min()), int(rows.max()) + 1)
    level = {c: i for i, c in enumerate(PALETTE)}
    level[(255, 182, 98)] = 2                 # the logo uses two nearly equal oranges
    same = sum(tuple(a[y, x, :3]) == c for (x, y), c in colours.items())
    off = [abs(level.get(tuple(a[y, x, :3]), 0) - level[c]) for (x, y), c in colours.items()]
    shadow_in = {(x, y) for (x, y) in shadow if 0 <= y < a.shape[0] and 0 <= x < a.shape[1]}
    navy_set = {(x, y) for y, x in zip(*np.nonzero(navy))}
    print("the rules on the logo's letter shapes: %.0f%% of pixels the same colour, %.0f%% within one"
          " step, %.2f steps off on average; shadow: %d of %d pixels the same"
          % (100 * same / len(colours), 100 * sum(d <= 1 for d in off) / len(off), sum(off) / len(off),
             len(shadow_in & navy_set), len(shadow_in | navy_set)))
    print("OK" if ok else "FAIL")
    return ok


def main():
    ap = argparse.ArgumentParser(description="Draw a title in the Noita logo's style onto the preview image.")
    ap.add_argument("--text", default="Spellbook|Inventory", help="the title; a | starts a new line")
    ap.add_argument("--indent", type=int, default=70, help="how much further right each new line starts, in title pixels")
    ap.add_argument("--line-gap", type=int, default=4, help="clear title pixels between a line and the one above")
    ap.add_argument("--font", help="the Noita Blackletter .ttf (downloaded if left out)")
    ap.add_argument("--screenshot", default=os.path.join(HERE, "screenshot.png"), help="the picture without a title")
    ap.add_argument("--out", default=os.path.join(REPO, "workshop_preview_image.png"))
    ap.add_argument("--title-out", help="also write the title alone here, 1 pixel per pixel, transparent")
    ap.add_argument("--scale", type=int, default=3, help="screen pixels per title pixel")
    ap.add_argument("--size", default="1590x1000", help="the part of the screenshot used, from its top-left corner")
    ap.add_argument("--margin", type=int, default=40, help="distance from the left and bottom edges")
    ap.add_argument("--glow", type=float, default=0.55, help="strength of the dark glow behind the title (0 = none)")
    ap.add_argument("--font-only", action="store_true", help="draw every letter from the font, none from the logo")
    ap.add_argument("--check", action="store_true", help="compare \"Noita\" with the logo, and write nothing")
    ap.add_argument("--new-screenshot", help="a 3840x2160 screenshot to keep, at half size, as the picture without a title")
    a = ap.parse_args()

    if a.check:
        raise SystemExit(0 if check(a.font) else 1)
    if a.new_screenshot:
        shot = Image.open(a.new_screenshot).convert("RGB")
        if shot.size != (3840, 2160):
            raise SystemExit("the screenshot is %dx%d, not 3840x2160" % shot.size)
        shot.resize((1920, 1080), Image.BOX).save(a.screenshot, optimize=True)
        print("wrote", a.screenshot)
    lines = [title_image(line, a.font, use_logo=not a.font_only) for line in a.text.split("|")]
    title = lines[0]
    for line in lines[1:]:
        title = stack(title, line, a.indent, a.line_gap)
    if a.title_out:
        title.save(a.title_out)
        print("wrote", a.title_out)
    width, height = (int(n) for n in a.size.split("x"))
    shot = Image.open(a.screenshot)
    if width > shot.width or height > shot.height:
        raise SystemExit("--size %s is more than the screenshot has (%dx%d)" % (a.size, shot.width, shot.height))
    place(shot.crop((0, 0, width, height)), title, a.scale, a.margin, a.glow).save(a.out, optimize=True)
    print("wrote", a.out)


if __name__ == "__main__":
    main()
