"""Converts a TrueType font into a Connect IQ bitmap font (BMFont text .fnt + .png).

Only the characters a face needs are included, so the font stays small in the
graphics pool. Digits can be made tabular (equal advance, glyph centered) so the
time doesn't shift as it changes.

    python make_font.py Font.ttf 120 out/time --chars "0123456789:" --tabular --weight 700
"""
import argparse
import os

from PIL import Image, ImageDraw, ImageFont

LABEL_CHARS = (
    "0123456789:%°-./+× "
    "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
    "ÀÁÂÃÄÅÆÇÈÉÊËÌÍÎÏÑÒÓÔÕÖØÙÚÛÜÝ"
)


CJK_FIRST = 0x2E80  # CJK radicals, ideographs, punctuation and fullwidth forms start here


def load(ttf, size, weight):
    font = ImageFont.truetype(ttf, size)
    if weight is not None:
        try:
            font.set_variation_by_axes([weight])
        except OSError:
            pass  # static font
    return font


def build(ttf, size, out, chars, tabular=False, weight=None, tracking=0, outline=0, full_line=False, cjk=None):
    """outline > 0 draws only a stroke of that width around each glyph (hollow digits).
    full_line keeps the font's whole ascender-to-descender line box instead of the cap box,
    for text with symbols that reach above capitals or below the baseline.
    cjk = (ttf, size) takes the CJK characters from that font instead, lined up on the same
    baseline; sized at twice a monospaced Latin font's advance they fill two columns."""
    font = load(ttf, size, weight)
    ascent, descent = font.getmetrics()
    cjk_font = None
    if cjk:
        cjk_font = load(cjk[0], cjk[1], weight)
        cjk_drop = ascent - cjk_font.getmetrics()[0]  # lines the CJK baseline up with the Latin one
    chars = "".join(dict.fromkeys(chars))
    if full_line:
        shift_y = 0
        line_height = ascent + descent
    else:
        # The line box hugs digits and capitals, so vertically centered text centers on them.
        cap_top = font.getbbox("0H", stroke_width=outline)[1]
        margin = round((ascent - cap_top) * 0.08)
        shift_y = cap_top - margin
        line_height = ascent - cap_top + 2 * margin

    glyphs = []
    for ch in chars:
        face, drop = (cjk_font, cjk_drop) if cjk_font and ord(ch) >= CJK_FIRST else (font, 0)
        box = face.getbbox(ch, stroke_width=outline)  # relative to the top of the line (ascender)
        glyphs.append([ch, box, face.getlength(ch), 0.0, face, drop])

    if tabular:
        digits = [g for g in glyphs if g[0].isdigit()]
        widest = max(g[2] for g in digits)
        for g in digits:
            g[3] = (widest - g[2]) / 2
            g[2] = widest

    pad = 2
    sheet_w = 1024
    x = y = pad
    row = 0
    places = []
    for ch, box, advance, shift, face, drop in glyphs:
        w = max(1, box[2] - box[0])
        h = max(1, box[3] - box[1])
        if x + w + pad > sheet_w:
            x = pad
            y += row + pad
            row = 0
        places.append((x, y, w, h))
        x += w + pad
        row = max(row, h)
    sheet_h = y + row + pad

    mask = Image.new("L", (sheet_w, sheet_h), 0)
    draw = ImageDraw.Draw(mask)
    lines = []
    for (ch, box, advance, shift, face, drop), (px, py, w, h) in zip(glyphs, places):
        if ch != " " and outline:
            draw.text((px - box[0], py - box[1]), ch, font=face, fill=0, stroke_width=outline, stroke_fill=255)
        elif ch != " ":
            draw.text((px - box[0], py - box[1]), ch, font=face, fill=255)
        lines.append(
            "char id=%d x=%d y=%d width=%d height=%d xoffset=%d yoffset=%d xadvance=%d page=0 chnl=15"
            % (ord(ch), px, py, w, h, round(box[0] + shift), box[1] + drop - shift_y, round(advance + tracking))
        )
    image = Image.new("RGBA", (sheet_w, sheet_h), (255, 255, 255, 0))
    image.putalpha(mask)

    os.makedirs(os.path.dirname(out) or ".", exist_ok=True)
    name = os.path.basename(out)
    image.save(out + ".png")
    with open(out + ".fnt", "w", encoding="utf-8") as f:
        f.write('info face="%s" size=%d bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=1 aa=1 '
                'padding=0,0,0,0 spacing=%d,%d\n' % (name, size, pad, pad))
        f.write("common lineHeight=%d base=%d scaleW=%d scaleH=%d pages=1 packed=0\n"
                % (line_height, ascent - shift_y, sheet_w, sheet_h))
        f.write('page id=0 file="%s.png"\n' % name)
        f.write("chars count=%d\n" % len(lines))
        f.write("\n".join(lines) + "\n")


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("ttf")
    p.add_argument("size", type=int)
    p.add_argument("out")
    p.add_argument("--chars", default=LABEL_CHARS)
    p.add_argument("--tabular", action="store_true")
    p.add_argument("--weight", type=float)
    p.add_argument("--tracking", type=int, default=0)
    p.add_argument("--outline", type=int, default=0)
    p.add_argument("--full-line", action="store_true")
    p.add_argument("--cjk-ttf", help="font for the CJK characters (needs --cjk-size)")
    p.add_argument("--cjk-size", type=int)
    a = p.parse_args()
    build(a.ttf, a.size, a.out, a.chars, a.tabular, a.weight, a.tracking, a.outline, a.full_line,
          (a.cjk_ttf, a.cjk_size) if a.cjk_ttf else None)
