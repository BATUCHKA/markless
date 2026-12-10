"""Cut the AI "duel" art sheets (nobles, effects, key caps, power icons) into small game-ready strips.

The sheets are paintings that only look like pixel art: soft glow halos, noisy alpha, no real pixel
grid. For every sheet we
  1) build a foreground mask (alpha threshold; the marble sheet also gets a background flood fill),
  2) find the rows (bands) and the frames in each row with runs() over the mask,
  3) shrink: characters with ONE scale per character sheet, stood on the bottom row and centred;
     effects with one scale per row so the row fills its frame, centred,
  4) make alpha binary, cut colours to a small palette, and give characters the 1 px #2a1a14 outline.

Usage:
    python3 -I tools/slice_fx.py <art_in_dir> [out_dir=assets/dungeon] [--contact <contact.png>] [--ref <dir>]
                                 [--scale N]

--scale N (default 1): cut the CHARACTER strips at N times the resolution (frames N times as wide
and tall, the source shrunk N times less, about 32 colours instead of 24); the game draws them at
scale 1/N. With N > 1 effects (fx_*) and UI (ui_*) are skipped (not written at all), so they
stay as they are. N=1 gives exactly the old output, effects and UI included.

--ref: where nara.png / cassian.png are read from to match scales (default: out_dir).

<art_in_dir> must hold b01_1.png, b01_2.png, b01_4.png, b01_5.png, b01_6.png, b02_1.png,
b02_2.png, b02_3.png, b02_4.png, b03_1.png and b03_2.png. NOTE: files are used by their content:
the lightning effects are in b02_2.png, the helmeted girl blinking in b02_3.png, Iset in the bronze
helmet (strike/hurt/dash/cast) in b03_1.png and Cassian (attack/tired/hit) in b03_2.png.
Existing nara.png and cassian.png in out_dir are READ (never written) to match their scale.
The script writes ONLY the file names listed in this file; it never deletes or touches other assets.
Re-running it regenerates every output. --contact also writes a 4x labelled contact sheet.
Needs: pip install pillow numpy scipy
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

OUTLINE = (42, 26, 20)  # #2a1a14, the style guide's outline colour
ALPHA_CUT = 110         # after shrinking: coverage above this becomes opaque, the rest transparent

# ---------------------------------------------------------------- masks, bands, frames


def load(path: Path, alpha_min: int = 160):
    """RGBA array and a foreground mask: alpha above alpha_min, tiny specks removed."""
    rgba = np.array(Image.open(path).convert("RGBA"))
    fg = rgba[..., 3] >= alpha_min
    return rgba, clean(fg, 40)


def load_glow(path: Path, alpha_min: int = 160):
    """Sheets on black with a pale glow: the glow is opaque-ish light grey/lavender. Flood it away
    from the outside; pure-white cores (max channel >= 238) and coloured pixels stop the flood."""
    rgba = np.array(Image.open(path).convert("RGBA"))
    rgb = rgba[..., :3].astype(int)
    lo, hi = rgb.min(2), rgb.max(2)
    mask = rgba[..., 3] >= alpha_min
    glow = (rgba[..., 3] < 200) | ((hi - lo < 45) & (hi < 238) & (rgb.sum(2) > 360))
    labels, _ = ndimage.label(~mask | glow)
    outside = np.unique(labels[~mask])
    fg = mask & ~np.isin(labels, outside[outside > 0])
    return rgba, clean(fg, 40)


def load_marble(path: Path):
    """b01_1: the alpha there is junk. Sprites are near-opaque; the marble and the brown drop
    shadow around each sprite are partly transparent or light grey, so cut those away."""
    rgba = np.array(Image.open(path).convert("RGBA"))
    rgb = rgba[..., :3].astype(int)
    lo, hi = rgb.min(2), rgb.max(2)
    grey_bg = (lo > 150) & (hi - lo < 30)
    fg = (rgba[..., 3] >= 225) & ~grey_bg
    fg = ndimage.binary_fill_holes(clean(fg, 60))  # keep the light grey bits *inside* sprites
    rgba[..., 3] = np.where(fg, 255, 0)
    return rgba, fg


def clean(fg: np.ndarray, min_area: int) -> np.ndarray:
    labels, n = ndimage.label(fg)
    if n == 0:
        return fg
    sizes = ndimage.sum(fg, labels, range(1, n + 1))
    return np.isin(labels, 1 + np.nonzero(sizes >= min_area)[0])


def runs(flags: np.ndarray, min_len: int = 1) -> list:
    """[start, end) spans where flags is True, at least min_len long."""
    out, i = [], 0
    while i < len(flags):
        if flags[i]:
            j = i
            while j < len(flags) and flags[j]:
                j += 1
            if j - i >= min_len:
                out.append([i, j])
            i = j
        else:
            i += 1
    return out


def to_count(spans: list, n: int, profile: np.ndarray, what: str) -> list:
    """Merge the closest neighbours (sparks, detached bits) until n spans are left; if there are
    too few, split the widest span at its thinnest column."""
    spans = [list(s) for s in spans]
    while len(spans) > n:
        k = min(range(len(spans) - 1), key=lambda i: spans[i + 1][0] - spans[i][1])
        spans[k:k + 2] = [[spans[k][0], spans[k + 1][1]]]
    while len(spans) < n:
        k = max(range(len(spans)), key=lambda i: spans[i][1] - spans[i][0])
        a, b = spans[k]
        q = (b - a) // 4
        mid = a + q + int(np.argmin(profile[a + q: b - q]))
        spans[k:k + 1] = [[a, mid], [mid, b]]
    if len(spans) != n:
        raise SystemExit(f"{what}: expected {n}, found {len(spans)}")
    return spans


def bands(fg: np.ndarray, n: int, what: str) -> list:
    prof = fg.sum(1)
    return to_count(runs(prof > 0, 3), n, prof, what + " rows")


def frames(fg: np.ndarray, n: int, what: str) -> list:
    prof = fg.sum(0)
    return to_count(runs(prof > 0, 2), n, prof, what + " frames")


def body_frames(fg: np.ndarray, n: int, what: str) -> list:
    """Frames of a character row, found from the big parts (bodies) so loose sparks or wisps
    between figures cannot shift the cuts. Cuts go half-way between neighbouring bodies."""
    labels, k = ndimage.label(fg, np.ones((3, 3)))
    sizes = ndimage.sum(fg, labels, range(1, k + 1))
    boxes = ndimage.find_objects(labels)
    xs = sorted([b[1].start, b[1].stop] for b, a in zip(boxes, sizes) if a >= 0.2 * sizes.max())
    merged = []
    for a, b in xs:
        if merged and a < merged[-1][1]:
            merged[-1][1] = max(merged[-1][1], b)
        else:
            merged.append([a, b])
    merged = to_count(merged, n, fg.sum(0), what)
    cuts = [0] + [(merged[i][1] + merged[i + 1][0]) // 2 for i in range(n - 1)] + [fg.shape[1]]
    return [[cuts[i], cuts[i + 1]] for i in range(n)]


def main_parts(fg: np.ndarray) -> np.ndarray:
    """Characters: keep the body (largest part) plus big pieces touching its box; drop sparks."""
    labels, n = ndimage.label(fg, np.ones((3, 3)))
    if n <= 1:
        return fg
    sizes = ndimage.sum(fg, labels, range(1, n + 1))
    big = int(np.argmax(sizes)) + 1
    boxes = ndimage.find_objects(labels)
    by, bx = boxes[big - 1]
    keep = fg & (labels == big)
    for i, (sy, sx) in enumerate(boxes, 1):
        if i == big or sizes[i - 1] < 0.06 * sizes[big - 1]:
            continue
        if sx.start < bx.stop and sx.stop > bx.start and sy.start < by.stop and sy.stop > by.start:
            keep |= labels == i
    return keep


# ---------------------------------------------------------------- shrinking & finishing


def shrink(rgba: np.ndarray, mask: np.ndarray, w: int, h: int) -> np.ndarray:
    """Box-shrink to w x h with premultiplied alpha (no halo colour), then binary alpha."""
    img = rgba.astype(np.float32)
    img[..., 3] = np.where(mask, 255.0, 0.0)
    img[..., :3] *= img[..., 3:4] / 255.0
    chans = [np.array(Image.fromarray(img[..., c]).resize((w, h), Image.BOX)) for c in range(4)]
    out = np.stack(chans, 2)
    a = out[..., 3:4]
    out[..., :3] = np.where(a > 0, out[..., :3] * 255.0 / np.maximum(a, 1e-6), 0)
    out[..., 3] = np.where(out[..., 3] > ALPHA_CUT, 255, 0)
    out[out[..., 3] == 0] = 0
    return np.clip(out + 0.5, 0, 255).astype(np.uint8)


def outline(a: np.ndarray) -> np.ndarray:
    """Paint the outermost opaque pixels dark brown (1 px outline)."""
    a = a.copy()
    solid = a[..., 3] > 0
    pad = np.pad(solid, 1)
    inner = pad[:-2, 1:-1] & pad[2:, 1:-1] & pad[1:-1, :-2] & pad[1:-1, 2:]
    a[solid & ~inner, :3] = OUTLINE
    return a


def finish(a: np.ndarray, colours: int, add_outline: bool) -> Image.Image:
    """Palette reduction built from the opaque pixels only, alpha stays binary."""
    if add_outline:
        a = outline(a)
    solid = a[..., 3] > 0
    px = a[solid][:, :3]
    if len(px) == 0:
        return Image.fromarray(a)
    sample = Image.fromarray(px.reshape(1, -1, 3))
    pal = sample.quantize(min(colours, len(np.unique(px, axis=0))),
                          method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    q = np.array(Image.fromarray(a[..., :3]).quantize(palette=pal, dither=Image.Dither.NONE)
                 .convert("RGB"))
    out = np.dstack([q, np.where(solid, 255, 0)]).astype(np.uint8)
    out[~solid] = 0
    return Image.fromarray(out)


def place(strip: np.ndarray, small: np.ndarray, i: int, fw: int, fh: int, x: int, y: int):
    """Copy small into frame i at (x, y) inside the frame, clipping to the frame."""
    sh, sw = small.shape[:2]
    x0, y0 = max(x, 0), max(y, 0)
    x1, y1 = min(x + sw, fw), min(y + sh, fh)
    if x1 <= x0 or y1 <= y0:
        return
    part = small[y0 - y: y1 - y, x0 - x: x1 - x]
    dst = strip[y0:y1, i * fw + x0: i * fw + x1]
    m = part[..., 3] > 0
    dst[m] = part[m]


# ---------------------------------------------------------------- characters


class Sheet:
    def __init__(self, rgba, fg, n_rows, name):
        self.rgba, self.fg, self.name = rgba, fg, name
        self.rows = bands(fg, n_rows, name)

    def row_frames(self, r: int, n: int, part=None):
        """[(rgba crop, mask crop)] tight boxes of the n frames of row r."""
        y0, y1 = self.rows[r]
        fg = self.fg[y0:y1]
        out = []
        find = body_frames if part else frames
        for x0, x1 in find(fg, n, f"{self.name} row {r + 1}"):
            m = fg[:, x0:x1]
            if part:
                m = part(m)
            ys, xs = np.nonzero(m)
            box = (slice(y0 + ys.min(), y0 + ys.max() + 1), slice(x0 + xs.min(), x0 + xs.max() + 1))
            out.append((self.rgba[box], m[ys.min():ys.max() + 1, xs.min():xs.max() + 1]))
        return out


def char_strip(crops, scale: float, fw=24, fh=28, flip=False) -> np.ndarray:
    strip = np.zeros((fh, fw * len(crops), 4), np.uint8)
    for i, (rgba, m) in enumerate(crops):
        h, w = m.shape
        sw, sh = max(1, round(w * scale)), max(1, round(h * scale))
        small = shrink(rgba, m, sw, sh)
        if flip:
            small = small[:, ::-1]
        # drop empty bottom rows the threshold left, so the feet sit on the last row
        rows = np.nonzero(small[..., 3].any(1))[0]
        small = small[: rows.max() + 1]
        cols = np.nonzero(small[..., 3].any(0))[0]
        small = small[:, cols.min(): cols.max() + 1]
        if small.shape[1] > fw or small.shape[0] > fh:
            print(f"    note: frame {i} is {small.shape[1]}x{small.shape[0]}, cropped to {fw}x{fh}")
        place(strip, small, i, fw, fh, (fw - small.shape[1]) // 2, fh - small.shape[0])
    return strip


def height_of(crops) -> float:
    return float(np.median([m.shape[0] for _, m in crops]))


# ---------------------------------------------------------------- effects


def fx_strip(sheet: Sheet, r: int, n: int, fw: int, fh: int, squash=False, fill=1.0,
             keep=None) -> np.ndarray:
    """One effect row: every frame shares one scale (the row fills its frame), vertical layout of
    the row is kept (frames share the row's top/bottom), each frame is centred horizontally."""
    y0, y1 = sheet.rows[r]
    fg = sheet.fg[y0:y1]
    spans = frames(fg, n, f"{sheet.name} row {r + 1}")
    crops = []
    for x0, x1 in spans:
        m = fg[:, x0:x1]
        if keep is not None:
            m = keep(m)
        xs = np.nonzero(m.any(0))[0]
        crops.append((x0 + xs.min(), x0 + xs.max() + 1))
    ys = np.nonzero(fg.any(1))[0]
    ty, by = ys.min(), ys.max() + 1
    mw = max(b - a for a, b in crops)
    mh = by - ty
    sx, sy = fw * fill / mw, fh * fill / mh
    if not squash:
        sx = sy = min(sx, sy)
    strip = np.zeros((fh, fw * n, 4), np.uint8)
    for i, ((a, b), (x0, x1)) in enumerate(zip(crops, spans)):
        m = fg[ty:by, a:b]
        if keep is not None:
            m = keep(fg[:, x0:x1])[ty:by, a - x0:b - x0]
        rgba = sheet.rgba[y0 + ty: y0 + by, a:b]
        sw, sh = max(1, round((b - a) * sx)), max(1, round(mh * sy))
        small = shrink(rgba, m, sw, sh)
        place(strip, small, i, fw, fh, (fw - sw) // 2, (fh - sh) // 2)
    return strip


# ---------------------------------------------------------------- UI


FONT = {  # crisp 5x7 capitals for the key caps
    "J": ["..###", "....#", "....#", "....#", "#...#", "#...#", ".###."],
    "K": ["#...#", "#..#.", "#.#..", "##...", "#.#..", "#..#.", "#...#"],
    "L": ["#....", "#....", "#....", "#....", "#....", "#....", "#####"],
    "I": ["###", ".#.", ".#.", ".#.", ".#.", ".#.", "###"],
}


def redraw_letter(key: np.ndarray, letter: str) -> np.ndarray:
    """Replace the mushy shrunk letter with a crisp glyph at the same spot on the key face."""
    k = key.copy()
    rgb = k[..., :3].astype(int)
    lum = rgb.sum(2)
    h, w = lum.shape
    face = np.zeros_like(lum, bool)
    face[3:h - 5, 3:w - 3] = True
    dark = face & (lum < 330) & (k[..., 3] > 0)
    if dark.any():
        ys, xs = np.nonzero(dark)
        cy, cx = (ys.min() + ys.max() + 1) / 2, (xs.min() + xs.max() + 1) / 2
    else:
        cy, cx = h * 0.42, w / 2
    light = face & ~dark & (k[..., 3] > 0)
    face_col = np.median(rgb[light], axis=0).astype(np.uint8)
    # paint the old letter over with the face colour of its row (keeps the face shading)
    for y in range(h):
        row = light[y]
        col = np.median(rgb[y][row], axis=0).astype(np.uint8) if row.any() else face_col
        k[y, dark[y], :3] = col
    glyph = FONT[letter]
    gh, gw = len(glyph), len(glyph[0])
    gy, gx = int(round(cy - gh / 2)), int(round(cx - gw / 2))
    for y, line in enumerate(glyph):
        for x, c in enumerate(line):
            if c == "#":
                k[gy + y, gx + x] = (*OUTLINE, 255)
    return k


ICONS = {  # 10x9 symbols redrawn by hand: the shrunk AI symbols were unreadable mush at 16 px
    "lightning": (["....oooooo", "...obbbbo.", "..obbaao..", ".obaaaoooo", "obaaaaaabo",
                   "oooooaaao.", "....oaao..", "...oaao...", "...ooo...."],
                  {"a": (250, 200, 40), "b": (255, 245, 170)}),
    "sand": (["....ooo...", "...obbao..", "...obaao..", ".ooobaaoo.", "obbobaaobo",
              "obaobaaoao", "obaobaaoao", "occcccccco", "oooooooooo"],
             {"a": (214, 150, 75), "b": (245, 205, 140), "c": (170, 110, 55)}),
    "wind": (["......oo..", "ooooooobbo", "obbbbbbbbo", "ooooooooo.", "..........",
              "oooooooo..", "obbbbbbbbo", "ooooooobbo", "......oo.."],
             {"b": (220, 235, 232)}),
    "fire": ([".....o....", "....oao...", "...oaao.o.", "..oaabaoao", ".oaabbbaao",
              ".oabbcbbao", "oaabcccbao", "oabccccbao", ".oooooooo."],
             {"a": (220, 70, 35), "b": (250, 150, 40), "c": (255, 230, 120)}),
}


def power_icon(rgba: np.ndarray, m: np.ndarray, side: int, name: str) -> np.ndarray:
    """16x16 icon: the cap is shrunk from the sheet, its face is cleared and the element
    symbol is redrawn crisply (colours follow the sheet's symbols)."""
    h, w = m.shape
    sw, sh = max(1, round(w * 16 / side)), max(1, round(h * 16 / side))
    out = np.zeros((16, 16, 4), np.uint8)
    place(out, shrink(rgba, m, sw, sh), 0, 16, 16, (16 - sw) // 2, (16 - sh) // 2)
    glyph, colours = ICONS[name]
    gy, gx = 2, (16 - len(glyph[0])) // 2
    for y in range(gy, gy + len(glyph)):
        edge = out[y, [gx - 1, gx + len(glyph[0])], :3].astype(int)
        edge = edge[edge.sum(1) > 300]
        if len(edge):
            out[y, gx:gx + len(glyph[0]), :3] = np.median(edge, axis=0)
    for y, line in enumerate(glyph):
        for x, c in enumerate(line):
            if c != ".":
                out[gy + y, gx + x] = (*(OUTLINE if c == "o" else colours[c]), 255)
    return out


def outline_out(a: np.ndarray) -> np.ndarray:
    """Add a 1 px #2a1a14 outline around the opaque pixels (outside them)."""
    a = a.copy()
    solid = a[..., 3] > 0
    ring = ndimage.binary_dilation(solid, np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]])) & ~solid
    a[ring] = (*OUTLINE, 255)
    return a


def is_orange(rgb: np.ndarray) -> np.ndarray:
    r, g, b = rgb[..., 0].astype(int), rgb[..., 1].astype(int), rgb[..., 2].astype(int)
    return (r > 190) & (g > 60) & (g < 170) & (b < 90) & (r - g > 60)


def timer_bar(rgba: np.ndarray, m: np.ndarray, w=40, h=6):
    """Under bar (fill area shows the empty colour) and progress (full-length orange fill only)."""
    small = shrink(rgba, m, w, h)
    rgb = small[..., :3]
    org = is_orange(rgb) & (small[..., 3] > 0)
    # the track: the rows that carry orange fill; its x-range = the light+orange inner run
    track_rows = np.nonzero(org.any(1))[0]
    under = small.copy()
    progress = np.zeros_like(small)
    for y in track_rows:
        xs = np.nonzero(org[y])[0]
        fill_col = np.median(rgb[y, xs], axis=0).astype(np.uint8)
        # empty colour: light pixels to the right of the fill in the same row
        lum = rgb[y].astype(int).sum(1)
        right = [x for x in range(xs.max() + 1, w) if lum[x] > 450 and small[y, x, 3]]
        empty_col = np.median(rgb[y, right], axis=0).astype(np.uint8) if right else np.array([226, 190, 140], np.uint8)
        x_end = (right[-1] + 1) if right else xs.max() + 1
        x_start = xs.min()
        under[y, x_start:x_end, :3] = empty_col
        progress[y, x_start:x_end] = (*fill_col, 255)
    return under, progress


# ---------------------------------------------------------------- the job


def ref_height(path: Path, fw: int) -> float:
    """Median standing height (first 4 frames) of an existing strip; read only, never written."""
    a = np.array(Image.open(path).convert("RGBA"))[..., 3] > 0
    hs = []
    for i in range(4):
        ys = np.nonzero(a[:, i * fw:(i + 1) * fw].any(1))[0]
        hs.append(ys.max() - ys.min() + 1)
    return float(np.median(hs))


def ref_height_scaled(path: Path, frame_h: int, n: int) -> float:
    """ref_height() of an 8-frame strip whatever resolution it was cut at, given for --scale n.
    The ref's own scale is read from its height (frame_h at scale 1)."""
    img = Image.open(path)
    ref_n = img.height / frame_h
    return ref_height(path, img.width // 8) * n / ref_n


def build(src: Path, ref_dir: Path, n: int = 1):
    out = {}  # name -> (strip array, colours, outline?, frame width, frame count)
    char_colours = 24 if n == 1 else 32

    def char(name, strip):
        out[name] = (strip, char_colours, True)

    def fx(name, strip, colours=20, ol=False):
        out[name] = (strip, colours, ol)

    # ---- sand & wind nobles, b01_1 (marble) rows 5-6, and b01_2 (8 rows of extra animations)
    rgba, fg = load_marble(src / "b01_1.png")
    s1 = Sheet(rgba, fg, 6, "b01_1")
    rgba, fg = load(src / "b01_2.png")
    s2 = Sheet(rgba, fg, 8, "b01_2")
    for r, name, attack_row in ((4, "noble_sand", 0), (5, "noble_wind", 1)):
        base = s1.row_frames(r, 8, main_parts)
        target = 26.5 * n
        scale1 = target / height_of(base[:4])
        char(name, char_strip(base, scale1, fw=24 * n, fh=28 * n))
        # b01_2 draws the same body bigger: match on the standing first attack frame
        att = s2.row_frames(attack_row, 4, main_parts)
        scale2 = target / att[0][1].shape[0]
        print(f"  {name}: scale b01_1 {scale1:.4f}, b01_2 {scale2:.4f}")
        extra = {"attack": (attack_row, 4), "tired": (attack_row + 2, 4),
                 "hit": (attack_row + 4, 2), "drained": (attack_row + 6, 4)}
        for kind, (rr, k) in extra.items():
            crops = att if kind == "attack" else s2.row_frames(rr, k, main_parts)
            char(f"{name}_{kind}", char_strip(crops, scale2, fw=24 * n, fh=28 * n))
        out[f"_{name}_scales"] = (scale1, scale2)

    # ---- lightning noble, b02_1
    rgba, fg = load(src / "b02_1.png")
    s = Sheet(rgba, fg, 6, "b02_1")
    idle = s.row_frames(0, 8, main_parts)
    scale = 26.5 * n / height_of(idle[:4])
    print(f"  noble_lightning: scale {scale:.4f}")
    char("noble_lightning", char_strip(idle, scale, fw=24 * n, fh=28 * n))
    for r, kind, k in ((1, "attack", 4), (2, "tired", 4), (3, "hit", 2), (4, "drained", 4),
                       (5, "blink", 4)):
        part = None if kind == "blink" else main_parts  # blink frames are mostly bolt
        char(f"noble_lightning_{kind}", char_strip(s.row_frames(r, k, part), scale, fw=24 * n, fh=28 * n))

    # ---- helmeted girl blinking + absorb sparks (delivered as b02_3.png); scale matched to nara.png
    nara_h = ref_height_scaled(ref_dir / "nara.png", 28, n)
    rgba, fg = load(src / "b02_3.png")
    s = Sheet(rgba, fg, 2, "b02_3")
    girl = s.row_frames(0, 4)
    scale = nara_h / girl[0][1].shape[0]
    print(f"  nara_blink: nara.png idle height {nara_h}, scale {scale:.4f}")
    char("nara_blink", char_strip(girl, scale, fw=24 * n, fh=28 * n))
    if n == 1:
        fx("fx_absorb_spark", fx_strip(s, 1, 4, 8, 8), 12, False)

    # ---- Iset in the bronze helmet (delivered as b03_1.png): strike 6, hurt 2, dash 3, cast 4
    rgba, fg = load(src / "b03_1.png")
    s = Sheet(rgba, fg, 4, "b03_1")
    strike = s.row_frames(0, 6, main_parts)
    scale = nara_h / strike[0][1].shape[0]
    print(f"  nara_*: scale {scale:.4f}")
    char("nara_strike", char_strip(strike, scale, fw=24 * n, fh=28 * n))
    for r, kind, k in ((1, "hurt", 2), (2, "dash", 3), (3, "cast", 4)):
        char(f"nara_{kind}", char_strip(s.row_frames(r, k, main_parts), scale, fw=24 * n, fh=28 * n))

    # ---- Cassian (delivered as b03_2.png): attack 4, tired 4, hit 2; scale matched to cassian.png
    cas_h = ref_height_scaled(ref_dir / "cassian.png", 30, n)
    rgba, fg = load(src / "b03_2.png")
    s = Sheet(rgba, fg, 3, "b03_2")
    att = s.row_frames(0, 4, main_parts)
    scale = cas_h / att[0][1].shape[0]
    print(f"  cassian_*: cassian.png idle height {cas_h}, scale {scale:.4f}")
    char("cassian_attack", char_strip(att, scale, fw=24 * n, fh=30 * n))
    for r, kind, k in ((1, "tired", 4), (2, "hit", 2)):
        char(f"cassian_{kind}", char_strip(s.row_frames(r, k, main_parts), scale, fw=24 * n, fh=30 * n))

    if n != 1:  # effects and UI are only cut at scale 1
        return out

    # ---- effects b01_4 (9 rows)
    rgba, fg = load(src / "b01_4.png")
    s = Sheet(rgba, fg, 9, "b01_4")
    fx("fx_point_glow", fx_strip(s, 0, 4, 8, 8), 12)
    fx("fx_strike_hit", fx_strip(s, 1, 4, 24, 24))
    fx("fx_sand_shot", fx_strip(s, 2, 3, 8, 8), 12)
    fx("fx_wind_blade", fx_strip(s, 3, 3, 8, 8), 12)
    fx("fx_gust", fx_strip(s, 4, 3, 16, 32, squash=True))
    fx("fx_sand_spikes", fx_strip(s, 5, 4, 16, 16))
    fx("fx_fire_line", fx_strip(s, 6, 4, 16, 16))
    fx("fx_sandstorm", fx_strip(s, 7, 4, 16, 16))
    fx("fx_fire_burst", fx_strip(s, 8, 4, 16, 16))

    # ---- effects b01_5 (4 rows)
    rgba, fg = load(src / "b01_5.png")
    s = Sheet(rgba, fg, 4, "b01_5")
    fx("fx_cyclone", fx_strip(s, 0, 4, 48, 48))
    fx("fx_sand_wall", fx_strip(s, 1, 4, 16, 24))
    fx("fx_wind_push", fx_strip(s, 2, 3, 32, 16))
    fx("fx_absorb", fx_strip(s, 3, 4, 8, 8), 4)

    # ---- lightning effects (delivered as b02_2.png, 8 rows)
    rgba, fg = load_glow(src / "b02_2.png")
    s = Sheet(rgba, fg, 8, "b02_2")
    fx("fx_strike_warn", fx_strip(s, 0, 4, 16, 16))
    fx("fx_bolt", fx_strip(s, 1, 4, 16, 48))
    fx("fx_scorch", fx_strip(s, 2, 3, 16, 16))
    fx("fx_chain", fx_strip(s, 3, 3, 32, 8, squash=True))
    fx("fx_blink_trail", fx_strip(s, 4, 3, 24, 16))
    fx("fx_spark", fx_strip(s, 5, 4, 16, 16))
    fx("fx_glass_wall", fx_strip(s, 6, 4, 16, 24))
    fx("fx_electric_line", fx_strip(s, 7, 4, 16, 16))

    # ---- key caps + timer bar, b01_6
    rgba, fg = load(src / "b01_6.png")
    s = Sheet(rgba, fg, 5, "b01_6")
    keys = [s.row_frames(r, 2) for r in range(4)]
    side = max(max(m.shape) for row in keys for _, m in row)
    for row, letter in zip(keys, "JKLI"):
        strip = np.zeros((16, 32, 4), np.uint8)
        for i, (k_rgba, m) in enumerate(row):
            h, w = m.shape
            sw, sh = max(1, round(w * 16 / side)), max(1, round(h * 16 / side))
            small = redraw_letter(shrink(k_rgba, m, sw, sh), letter)
            place(strip, small, i, 16, 16, (16 - sw) // 2, 16 - sh)
        fx(f"ui_key_{letter}", strip, 20, True)
    (b_rgba, b_m), = s.row_frames(4, 1)
    under, progress = timer_bar(b_rgba, b_m)
    fx("ui_timer_under", under, 16, False)
    fx("ui_timer_progress", progress, 4, False)

    # ---- power icons, b02_4
    rgba, fg = load(src / "b02_4.png")
    s = Sheet(rgba, fg, 1, "b02_4")
    icons = s.row_frames(0, 4)
    side = max(max(m.shape) for _, m in icons)
    for (i_rgba, m), name in zip(icons, ("lightning", "sand", "wind", "fire")):
        fx(f"ui_power_{name}", power_icon(i_rgba, m, side, name), 20, True)
    return out


SIZES = {  # name: (frame w, frame h, frames) -- checked before saving
    "noble_sand": (24, 28, 8), "noble_wind": (24, 28, 8),
    **{f"noble_{e}_{k}": (24, 28, n) for e in ("sand", "wind")
       for k, n in (("attack", 4), ("tired", 4), ("hit", 2), ("drained", 4))},
    "noble_lightning": (24, 28, 8),
    **{f"noble_lightning_{k}": (24, 28, n)
       for k, n in (("attack", 4), ("tired", 4), ("hit", 2), ("drained", 4), ("blink", 4))},
    "nara_blink": (24, 28, 4), "nara_strike": (24, 28, 6), "nara_hurt": (24, 28, 2),
    "nara_dash": (24, 28, 3), "nara_cast": (24, 28, 4),
    "cassian_attack": (24, 30, 4), "cassian_tired": (24, 30, 4), "cassian_hit": (24, 30, 2), "fx_absorb_spark": (8, 8, 4),
    "fx_point_glow": (8, 8, 4), "fx_strike_hit": (24, 24, 4), "fx_sand_shot": (8, 8, 3),
    "fx_wind_blade": (8, 8, 3), "fx_gust": (16, 32, 3), "fx_sand_spikes": (16, 16, 4),
    "fx_fire_line": (16, 16, 4), "fx_sandstorm": (16, 16, 4), "fx_fire_burst": (16, 16, 4),
    "fx_cyclone": (48, 48, 4), "fx_sand_wall": (16, 24, 4), "fx_wind_push": (32, 16, 3),
    "fx_absorb": (8, 8, 4),
    "fx_strike_warn": (16, 16, 4), "fx_bolt": (16, 48, 4), "fx_scorch": (16, 16, 3),
    "fx_chain": (32, 8, 3), "fx_blink_trail": (24, 16, 3), "fx_spark": (16, 16, 4),
    "fx_glass_wall": (16, 24, 4), "fx_electric_line": (16, 16, 4),
    **{f"ui_key_{k}": (16, 16, 2) for k in "JKLI"},
    "ui_timer_under": (40, 6, 1), "ui_timer_progress": (40, 6, 1),
    **{f"ui_power_{k}": (16, 16, 1) for k in ("lightning", "sand", "wind", "fire")},
}


def contact_sheet(images: dict, path: Path, zoom=4, scale=1):
    pad, label_h = 6, 12
    rows = []
    for name, img in images.items():
        fw, _, _ = SIZES[name]
        rows.append((name, img, fw * scale))
    width = max(img.width * zoom for _, img, _ in rows) + 2 * pad
    height = sum(img.height * zoom + label_h + pad for _, img, _ in rows) + pad
    sheet = Image.new("RGBA", (width, height), (110, 80, 58, 255))
    draw = ImageDraw.Draw(sheet)
    y = pad
    for name, img, fw in rows:
        draw.text((pad, y), f"{name}  {img.width}x{img.height}", fill=(255, 240, 200, 255))
        y += label_h
        big = img.resize((img.width * zoom, img.height * zoom), Image.NEAREST)
        # faint frame boundaries
        for i in range(img.width // fw + 1):
            x = pad + i * fw * zoom
            draw.line([(x - 1, y), (x - 1, y + big.height - 1)], fill=(90, 62, 44, 255))
        sheet.alpha_composite(big, (pad, y))
        y += big.height + pad
    sheet.save(path)


def main() -> None:
    args = sys.argv[1:]
    contact = None
    if "--contact" in args:
        i = args.index("--contact")
        contact = Path(args[i + 1])
        del args[i:i + 2]
    ref = None
    if "--ref" in args:
        i = args.index("--ref")
        ref = Path(args[i + 1])
        del args[i:i + 2]
    n = 1
    if "--scale" in args:
        i = args.index("--scale")
        n = int(args[i + 1])
        del args[i:i + 2]
    src = Path(args[0])
    out_dir = Path(args[1]) if len(args) > 1 else Path("assets/dungeon")
    result = build(src, ref or out_dir, n)
    out_dir.mkdir(parents=True, exist_ok=True)
    saved = {}
    for name, (fw, fh, count) in SIZES.items():
        if n != 1 and name.startswith(("fx_", "ui_")):
            continue  # effects and UI keep their scale-1 files
        fw, fh = fw * n, fh * n
        strip, colours, ol = result[name]
        if strip.shape[:2] != (fh, fw * count):
            raise SystemExit(f"{name}: got {strip.shape[1]}x{strip.shape[0]}, want {fw * count}x{fh}")
        img = finish(strip, colours, ol)
        img.save(out_dir / f"{name}.png")
        saved[name] = img
        print(f"{name}.png  {img.width}x{img.height}")
    if contact:
        contact_sheet(saved, contact, scale=n)
        print(f"contact sheet: {contact}")


if __name__ == "__main__":
    main()
