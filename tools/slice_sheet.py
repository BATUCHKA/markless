"""Cut the character strips out of the AI art sheet ("Markless Desert Pixel Art Asset Pack.png").

The sheet is a 1536x1024 painting on a fake checkerboard (no real transparency, no real pixel grid),
so we: 1) flood-fill the light checkerboard from the edges -> transparent,
        2) find the 10 character rows (left part of the sheet) and the 8 frames in each row,
        3) shrink every frame by the SAME scale, stand it on the bottom row, centre it,
        4) cut colours down to a small palette so it looks like crisp pixel art again.

Usage: python3 tools/slice_sheet.py "<sheet.png>" assets/dungeon [--scale N]

--scale N (default 1): cut every strip at N times the resolution (frames N times as wide and tall,
the source shrunk N times less, about 32 colours instead of 24 when N > 1). The game then draws
the sprites at scale 1/N so they keep their on-screen size. N=1 gives exactly the old output.
Needs: pip install pillow numpy scipy
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

SCALE = 0.27          # one scale for every character, so they keep their sizes relative to each other
FRAME_W = 24          # wider than the old 16 so capes are not cut off
CHAR_AREA_RIGHT = 625 # characters live in x < 625 of the sheet
COLOURS = 24          # colours per character strip (at --scale 1)
COLOURS_HI = 32       # colours per character strip at --scale 2 and up (more pixels, more shades)
OUTLINE = (42, 26, 20) # #2a1a14, the style guide's outline colour

# Row order on the sheet, top to bottom: (file name, frame height)
ROWS = [
    ("nara", 28), ("nara_free", 28), ("cassian", 30), ("imp", 16), ("hunter", 23),
    ("ibra", 28), ("seren", 28), ("ozan", 23), ("announcer", 23), ("darius", 28),
]


def background_mask(rgb: np.ndarray) -> np.ndarray:
    """True where the pixel is the light checkerboard connected to the sheet's border."""
    lo, hi = rgb.min(2), rgb.max(2)
    light = (lo > 205) & (hi - lo < 18)
    labels, _ = ndimage.label(light)
    edge = np.concatenate([labels[0], labels[-1], labels[:, 0], labels[:, -1]])
    return np.isin(labels, np.unique(edge[edge > 0]))


def runs(flags: np.ndarray, min_len: int) -> list:
    """[start, end) spans where flags is True, at least min_len long."""
    out, i = [], 0
    while i < len(flags):
        if flags[i]:
            j = i
            while j < len(flags) and flags[j]:
                j += 1
            if j - i >= min_len:
                out.append((i, j))
            i = j
        else:
            i += 1
    return out


def frames_in_row(fg: np.ndarray) -> list:
    """Split one row into exactly 8 frames. Frames that touch are split at their thinnest column."""
    spans = runs(fg.sum(0) > 0, 4)
    while len(spans) < 8:
        k = max(range(len(spans)), key=lambda i: spans[i][1] - spans[i][0])
        a, b = spans[k]
        cols = fg[:, a:b].sum(0)
        mid = a + (b - a) // 4 + int(np.argmin(cols[(b - a) // 4: 3 * (b - a) // 4]))
        spans[k:k + 1] = [(a, mid), (mid, b)]
    if len(spans) != 8:
        raise SystemExit(f"expected 8 frames in a row, found {len(spans)}")
    return spans


def shrink(rgba: np.ndarray, scale: float = SCALE) -> Image.Image:
    """Box-shrink with premultiplied alpha (no light halo), then hard alpha edges."""
    img = rgba.astype(float)
    img[..., :3] *= img[..., 3:4] / 255.0
    w = max(1, round(img.shape[1] * scale))
    h = max(1, round(img.shape[0] * scale))
    chans = [np.array(Image.fromarray(img[..., c].astype(np.float32)).resize((w, h), Image.BOX))
             for c in range(4)]
    out = np.stack(chans, 2)
    a = out[..., 3:4]
    out[..., :3] = np.where(a > 0, out[..., :3] * 255.0 / np.maximum(a, 1e-6), 0)
    out[..., 3] = np.where(out[..., 3] > 110, 255, 0)
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))


def main() -> None:
    args = sys.argv[1:]
    n = 1
    if "--scale" in args:
        i = args.index("--scale")
        n = int(args[i + 1])
        del args[i:i + 2]
    sheet, out_dir = args[0], Path(args[1])
    frame_w, colours = FRAME_W * n, (COLOURS if n == 1 else COLOURS_HI)
    rgb = np.array(Image.open(sheet).convert("RGB"))
    fg = ~background_mask(rgb)
    rgba = np.dstack([rgb, np.where(fg, 255, 0).astype(np.uint8)])

    area = fg[:, :CHAR_AREA_RIGHT]
    bands = runs(area.sum(1) > 0, 9)
    if len(bands) != len(ROWS):
        raise SystemExit(f"expected {len(ROWS)} character rows, found {len(bands)}")

    strips = []
    for (y0, y1), (name, fh) in zip(bands, ROWS):
        fh *= n
        strip = Image.new("RGBA", (frame_w * 8, fh))
        for i, (x0, x1) in enumerate(frames_in_row(area[y0:y1])):
            ys, xs = np.nonzero(fg[y0:y1, x0:x1])
            crop = rgba[y0 + ys.min(): y0 + ys.max() + 1, x0 + xs.min(): x0 + xs.max() + 1]
            small = shrink(crop, SCALE * n)
            if small.width > frame_w or small.height > fh:
                print(f"  warning: {name} frame {i} is {small.size}, frame is {frame_w}x{fh} (cropped)")
            px = i * frame_w + (frame_w - small.width) // 2
            strip.alpha_composite(small, (max(px, i * frame_w), max(fh - small.height, 0)))
        strips.append((name, strip))

    out_dir.mkdir(parents=True, exist_ok=True)
    for name, s in strips:
        s = outline(s)
        # Few colours per character -> crisp pixel colours (each keeps its own blues/reds/golds).
        q = s.convert("RGB").quantize(colours, method=Image.Quantize.FASTOCTREE,
                                      dither=Image.Dither.NONE).convert("RGBA")
        q.putalpha(s.getchannel("A"))
        q.save(out_dir / f"{name}.png")
        print(f"{name}.png  {q.width}x{q.height}")


def outline(img: Image.Image) -> Image.Image:
    """Paint the outermost opaque pixels dark brown: the 1 px outline every sprite in the style guide has."""
    a = np.array(img)
    solid = a[..., 3] > 0
    pad = np.pad(solid, 1)
    inner = pad[:-2, 1:-1] & pad[2:, 1:-1] & pad[1:-1, :-2] & pad[1:-1, 2:]
    edge = solid & ~inner
    a[edge, :3] = OUTLINE
    return Image.fromarray(a)


if __name__ == "__main__":
    main()
