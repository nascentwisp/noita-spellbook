"""Draws the "Spellbook" title in the style of the Noita logo and puts it on the preview image.

    python dev/title/make_title.py                      # remakes workshop_preview_image.png
    python dev/title/make_title.py --text "Spellbook" --scale 4 --out somewhere.png

Needs Python 3 with Pillow and numpy (pip install pillow numpy).

The letters come from the Noita Blackletter font by u/Viowlet
(https://www.reddit.com/r/noita/comments/jp56ub/a_while_ago_i_made_noita_blackletter_this_is_now/).
The font isn't in the repository (it has no licence); the first run downloads it into
dev/title/font/ (left out of git), or pass --font with your own copy.

How it works:
- The font was traced from the logo's pixels, so at 77.5 px per em each letter lands on the
  logo's pixel grid (its "o" matches the logo exactly). Each letter is drawn at the sub-pixel
  offset where its edges are sharpest, then single stray pixels left by the tracing are removed.
- Letters are placed 3 pixels apart at their closest point, as in the logo.
- The shading copies the logo: its 7 colours, a gradient from the top of each letter down to
  the baseline, left edges two steps lighter, the palest colour on top edges near the top,
  checkerboard dithering between two colours, and a 2-pixel navy shadow down and to the right.
  The gradient's numbers were fitted to the logo by comparing the shading of the logo's own
  letter shapes with the original.
- The title is scaled up by a whole number (--scale), so its pixels stay sharp, and a faint
  dark glow is put behind it for legibility.
"""
import argparse
import io
import os
import urllib.request
import zipfile

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
FONT_URL = ("https://www.dropbox.com/scl/fi/yi5ezvmny6zkeehhr43ib/Noita-Blackletter-Regular-new.zip"
            "?rlkey=vz6pracyaqhq2l1zpapyqznq3&dl=1")
FONT_FILE = os.path.join(HERE, "font", "NoitaBlackletter-Regular.ttf")

# the Noita logo's colours, lightest to darkest, and its shadow
PALETTE = [(255, 241, 144), (255, 212, 103), (255, 181, 98), (255, 139, 94),
           (255, 110, 89), (230, 88, 86), (185, 74, 81)]
NAVY = (2, 33, 64)
BAYER = [[0.0, 0.5], [0.75, 0.25]]   # 2x2 ordered dithering

SIZE = 77.5   # px per em at which the font's letters land on the logo's pixel grid
SS = 8        # supersampling, for the sub-pixel offsets
GAP = 3       # pixels between letters at their closest point


# --- the font ---------------------------------------------------------------------------------

def get_font(path):
    if path:
        return path
    if not os.path.exists(FONT_FILE):
        print("downloading the Noita Blackletter font...")
        data = urllib.request.urlopen(FONT_URL).read()
        with zipfile.ZipFile(io.BytesIO(data)) as z:
            name = next(n for n in z.namelist() if n.lower().endswith(".ttf"))
            os.makedirs(os.path.dirname(FONT_FILE), exist_ok=True)
            with open(FONT_FILE, "wb") as f:
                f.write(z.read(name))
    return FONT_FILE


# --- letter shapes ----------------------------------------------------------------------------

def coverage(font, ch, ox, oy, h=110, w=90):
    """How much of each pixel the letter covers (0..1), drawn at offset (ox, oy) / SS pixels."""
    im = Image.new("L", (w * SS, h * SS), 0)
    ImageDraw.Draw(im).text((4 * SS + ox, 4 * SS + oy), ch, font=font, fill=255)
    a = np.asarray(im, dtype=np.float32) / 255
    return a.reshape(h, SS, w, SS).mean(axis=(1, 3))


_glyphs = {}
def glyph(font, ch):
    """The letter as pixels (True = filled), at the offset where its edges are sharpest."""
    if ch not in _glyphs:
        best = None
        for ox in range(SS):
            for oy in range(SS):
                c = coverage(font, ch, ox, oy)
                fuzz = np.minimum(c, 1 - c).sum()
                if best is None or fuzz < best[0]:
                    best = (fuzz, c)
        _glyphs[ch] = best[1] > 0.5
    return _glyphs[ch]


def word_mask(font, text):
    """The text as pixels, letters GAP apart; also the rows of the line's top and baseline."""
    letters = []
    for ch in text:
        if ch == " ":
            letters.append(None)
            continue
        m = glyph(font, ch)
        xs = np.nonzero(m.any(axis=0))[0]
        letters.append(m[:, xs.min():xs.max() + 1])
    h = next(m for m in letters if m is not None).shape[0]
    space = 20
    right = np.full(h, -10 ** 6)   # rightmost filled pixel in each row so far
    placed, pen = [], 0
    for m in letters:
        if m is None:
            pen = max(pen, right.max()) + space
            right[:] = -10 ** 6
            continue
        x = pen
        for y in range(h):
            xs = np.nonzero(m[y])[0]
            if len(xs) and right[y] > -10 ** 6:
                x = max(x, right[y] + GAP + 1 - xs.min())
        placed.append((x, m))
        for y in range(h):
            xs = np.nonzero(m[y])[0]
            if len(xs):
                right[y] = max(right[y], x + xs.max())
    width = max(x + m.shape[1] for x, m in placed)
    out = np.zeros((h, width), bool)
    for x, m in placed:
        out[:, x:x + m.shape[1]] |= m
    rows = np.nonzero(out.any(axis=1))[0]
    top = rows.min()
    line_top = np.nonzero(glyph(font, "N").any(axis=1))[0].min() - top
    baseline = np.nonzero(glyph(font, "o").any(axis=1))[0].max() - top
    return out[top:rows.max() + 1], line_top, baseline


def clean(mask):
    """Remove pixels with at most one neighbour and fill gaps with three or more (rough traced edges)."""
    mask = set(mask)
    def n4(p):
        x, y = p
        return ((x + 1, y) in mask) + ((x - 1, y) in mask) + ((x, y + 1) in mask) + ((x, y - 1) in mask)
    for _ in range(3):
        drop = {p for p in mask if n4(p) <= 1}
        near = {(x + dx, y + dy) for (x, y) in mask for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))} - mask
        add = {p for p in near if n4(p) >= 3}
        if not drop and not add:
            break
        mask = (mask - drop) | add
    return mask


def parts(mask):
    """The connected parts of the mask (each letter, and each dot), as lists of pixels."""
    seen, out = set(), []
    for p in mask:
        if p in seen:
            continue
        stack, part = [p], []
        seen.add(p)
        while stack:
            x, y = stack.pop()
            part.append((x, y))
            for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if q in mask and q not in seen:
                    seen.add(q)
                    stack.append(q)
        out.append(part)
    return out


# --- shading ----------------------------------------------------------------------------------

def shade(mask, w, h, line_top, baseline, local_mix=0.5, right_dark=0.08, edge_light=2.0,
          base=1.0, scale=5.2, power=1.5):
    """Colours the pixels in `mask` like the Noita logo. Returns an RGBA image (1 pixel per pixel)."""
    mask = clean(mask)
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for (x, y) in mask:                      # the shadow: the letters moved by (1,1) and (2,2)
        for d in (1, 2):
            q = (x + d, y + d)
            if q not in mask and 0 <= q[0] < w and 0 <= q[1] < h:
                img.putpixel(q, NAVY + (255,))
    span = {}
    for part in parts(mask):                 # each part's own top and bottom
        top = min(p[1] for p in part)
        bottom = min(max(p[1] for p in part), baseline + 2)
        for p in part:
            span[p] = (top, bottom)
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
        img.putpixel((x, y), PALETTE[level] + (255,))
    return img


def title_image(font_path, text):
    font = ImageFont.truetype(font_path, int(round(SIZE * SS)))
    m, line_top, baseline = word_mask(font, text)
    pad = 4
    h, w = m.shape
    mask = {(x + pad, y + pad) for y in range(h) for x in range(w) if m[y, x]}
    img = shade(mask, w + pad * 2 + 3, h + pad * 2 + 3, line_top + pad, baseline + pad)
    return img.crop(img.getchannel("A").getbbox())


# --- putting it on the screenshot -------------------------------------------------------------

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


def main():
    ap = argparse.ArgumentParser(description="Draw a title in the Noita logo's style onto the preview image.")
    ap.add_argument("--text", default="Spellbook")
    ap.add_argument("--font", help="the Noita Blackletter .ttf (downloaded if left out)")
    ap.add_argument("--screenshot", default=os.path.join(HERE, "screenshot.png"), help="the picture without a title")
    ap.add_argument("--out", default=os.path.join(REPO, "workshop_preview_image.png"))
    ap.add_argument("--title-out", default=os.path.join(HERE, "title_1x.png"), help="the title alone, 1 pixel per pixel, transparent")
    ap.add_argument("--scale", type=int, default=4, help="screen pixels per title pixel")
    ap.add_argument("--margin", type=int, default=40, help="distance from the left and bottom edges")
    ap.add_argument("--glow", type=float, default=0.55, help="strength of the dark glow behind the title (0 = none)")
    a = ap.parse_args()

    title = title_image(get_font(a.font), a.text)
    title.save(a.title_out)
    place(Image.open(a.screenshot), title, a.scale, a.margin, a.glow).save(a.out, optimize=True)
    print("wrote", a.title_out, "and", a.out)


if __name__ == "__main__":
    main()
