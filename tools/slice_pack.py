"""Cut the second art pack (transparent ChatGPT sheets) into game strips.

Every source frame is a box on a sheet with real transparency. A group of frames (one animation,
or one character) shares ONE scale so the frames do not wobble; each frame is shrunk with a box
filter, stood on the bottom row (characters) or centred (effects, icons), its alpha made hard
(pixel art has no half-transparent pixels) and its colours cut down to a small palette.

Usage: python3 tools/slice_pack.py <dir with the 5 sheets, sorted by name> assets/dungeon
Needs: pip install pillow numpy scipy
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

CHAR_SCALE = 0.24    # one scale for every character (relative sizes stay right)


def find_boxes(im: Image.Image, area: tuple, thr=60, min_area=600):
    """Bounding boxes (x, y, w, h) of the opaque blobs inside `area` (x0, y0, x1, y1), left to right."""
    a = np.array(im)[..., 3] > thr
    x0, y0, x1, y1 = area
    sub = ndimage.binary_closing(a[y0:y1, x0:x1], iterations=4)
    lab, _ = ndimage.label(sub)
    out = []
    for sl in ndimage.find_objects(lab):
        w, h = sl[1].stop - sl[1].start, sl[0].stop - sl[0].start
        if w * h >= min_area:
            out.append((x0 + sl[1].start, y0 + sl[0].start, w, h))
    return sorted(out)


def shrink(img: Image.Image, scale: float) -> Image.Image:
    w, h = max(1, round(img.width * scale)), max(1, round(img.height * scale))
    arr = np.array(img).astype(np.float32)
    arr[..., :3] *= arr[..., 3:4] / 255.0                     # premultiply so edges do not go dark
    pre = Image.fromarray(arr.clip(0, 255).astype(np.uint8))
    small = np.array(pre.resize((w, h), Image.BOX)).astype(np.float32)
    al = small[..., 3:4]
    small[..., :3] = np.where(al > 0, small[..., :3] * 255.0 / np.maximum(al, 1), 0)
    return Image.fromarray(small.clip(0, 255).astype(np.uint8))


def clean(img: Image.Image, colours: int, alpha_cut=128) -> Image.Image:
    arr = np.array(img)
    solid = arr[..., 3] >= alpha_cut
    rgb = Image.fromarray(arr[..., :3]).quantize(colours, method=Image.Quantize.MEDIANCUT).convert("RGB")
    out = np.zeros_like(arr)
    out[..., :3] = np.array(rgb)
    out[..., 3] = np.where(solid, 255, 0)
    out[~solid, :3] = 0
    return Image.fromarray(out)


def strip(sheet, boxes, fw, fh, scale, colours=32, anchor="bottom", alpha_cut=128, fringe=False):
    frames = []
    for x, y, w, h in boxes:
        src = sheet.crop((x, y, x + w, y + h))
        if fringe:
            src = drop_fringe(src)
        s = shrink(src, scale)
        frame = Image.new("RGBA", (fw, fh))
        px = (fw - s.width) // 2
        py = fh - s.height if anchor == "bottom" else (fh - s.height) // 2
        frame.alpha_composite(s, (max(px, 0), max(py, 0)))
        frames.append(frame)
    out = Image.new("RGBA", (fw * len(frames), fh))
    for i, f in enumerate(frames):
        out.alpha_composite(f, (i * fw, 0))
    return clean(out, colours, alpha_cut)


def drop_fringe(img: Image.Image) -> Image.Image:
    """The effects sheet has a bad cut-out: glowing red / magenta / white halos at low alpha.
    Keep only pixels that are nearly opaque."""
    arr = np.array(img)
    arr[..., 3] = np.where(arr[..., 3] > 200, 255, 0)
    return Image.fromarray(arr)


def fit_scale(boxes, fw, fh, margin=0):
    return min((fw - margin) / max(b[2] for b in boxes), (fh - margin) / max(b[3] for b in boxes))


def main(src_dir: str, out_dir: str) -> None:
    sheets = sorted(Path(src_dir).glob("*.png"))
    chars, npcs, tiles, props, fx = (Image.open(p).convert("RGBA") for p in sheets)
    out = Path(out_dir)

    def save(img, name):
        img.save(out / f"{name}.png")
        print(name, img.size)

    # --- characters: idle 4 + run 4, 48 px wide frames (drawn at half size in the game) ---
    def char(sheet, area, name, fh, n=8, scale=CHAR_SCALE):
        b = find_boxes(sheet, area)
        b = [x for x in b if x[3] > 100][:n]            # drop small loose bits (sparks, hair tips)
        assert len(b) == n, (name, b)
        save(strip(sheet, b, 48, fh, scale), name)
        return b

    char(chars, (0, 30, 1448, 270), "nara", 56)
    char(chars, (0, 295, 1448, 530), "nara_free", 56)
    char(chars, (0, 550, 1448, 800), "cassian", 60)
    char(chars, (0, 820, 1448, 1070), "cassian_drained", 60, n=4)
    char(npcs, (0, 60, 1448, 320), "ibra", 56)
    ozan = find_boxes(npcs, (0, 400, 1448, 680))
    save(strip(npcs, ozan + ozan, 48, 62, CHAR_SCALE), "ozan")          # idle 4, twice (no run)
    ann = find_boxes(npcs, (0, 760, 1448, 1030))
    save(strip(npcs, ann + ann, 48, 58, CHAR_SCALE), "announcer")

    # --- skill icons: one strip on the sheet, nine equal cells, cut to 32x32 each ---
    x, y, w, h = find_boxes(fx, (0, 20, 1448, 230))[0]
    names = ["wall", "shot", "cloak", "push", "blade", "stride", "blink", "bolt", "shield"]
    cell = w / 9.0
    for i, n in enumerate(names):
        box = (round(x + i * cell), y, round(cell), h)
        img = strip(fx, [box], 32, 32, fit_scale([box], 32, 32), colours=24, anchor="centre")
        save(img, f"ui_skill_{n}")

    # --- effects (the cut-out halos are dropped) ---
    stars = [b for b in find_boxes(fx, (0, 740, 830, 840), min_area=1500)]
    stars = sorted(stars)[:4] if len(stars) >= 4 else [(10 + i * 205, 744, 195, 90) for i in range(4)]
    stars = [(10 + i * 205, 744, 200, 92) for i in range(4)]              # four evenly spaced cells
    save(strip(fx, stars, 32, 16, fit_scale(stars, 32, 16), 16, "centre", fringe=True), "fx_daze_stars")
    sparks = [(20 + i * 180, 870, 180, 175) for i in range(4)]
    save(strip(fx, sparks, 32, 32, fit_scale(sparks, 32, 32), 16, "centre", fringe=True), "fx_hit_spark")

    # --- colosseum props (32 px per 16 px tile: drawn at half size) ---
    gx, gy, gw, gh = find_boxes(props, (0, 30, 1086, 310))[0]
    half = gw // 2
    save(strip(props, [(gx, gy, half, gh)], 64, 52, fit_scale([(0, 0, half, gh)], 64, 52), 32, "centre"), "colo_gate_closed")
    save(strip(props, [(gx + half, gy, gw - half, gh)], 64, 52, fit_scale([(0, 0, gw - half, gh)], 64, 52), 32, "centre"), "colo_gate_open")
    box = find_boxes(props, (0, 330, 1086, 650))[0]
    save(strip(props, [box], 96, 60, fit_scale([box], 96, 60), 32, "centre"), "colo_emperor_box")
    bx, by, bw, bh = 51, 669, 1000, 247                                    # 8 banners in equal cells
    cellw = (924 + 111 - bx) / 8.0
    for i, el in enumerate(["sand", "wind", "lightning", "fire"]):
        two = [(round(bx + (2 * i + k) * cellw), by, round(cellw), bh) for k in range(2)]
        save(strip(props, two, 16, 32, fit_scale(two, 16, 32), 20, "bottom"), f"colo_banner_{el}")
    st = find_boxes(props, (0, 940, 1086, 1180))[0]
    save(strip(props, [st], 32, 48, fit_scale([st], 32, 48), 24, "bottom"), "colo_statue")
    br = find_boxes(props, (0, 1180, 1086, 1440))[0]
    save(strip(props, [br], 32, 52, fit_scale([br], 32, 52), 24, "bottom"), "colo_brazier")

    # --- colosseum tiles: 32x32 (one 16 px game tile, drawn at half size) ---
    fx0, fy0, fw0, fh0 = find_boxes(tiles, (0, 30, 1448, 355))[0]
    tw = fw0 / 4.0
    for i in range(4):
        pad = 16                                                            # skip the dark grid lines and the darker rim
        box = (round(fx0 + i * tw + pad), fy0 + pad, round(tw - 2 * pad), fh0 - 2 * pad)
        save(strip(tiles, [box], 32, 32, 32 / box[2], 24, "centre"), f"colo_sand_{i + 1}")
    wx, wy, ww, wh = find_boxes(tiles, (0, 360, 1448, 715))[0]
    side = round(wh * 0.56)                                                 # a square around the wall band
    straight = (round(wx + 40), round(wy + wh * 0.2), side, side)
    save(strip(tiles, [straight], 32, 32, 32 / side, 24, "centre"), "colo_wall")
    sx, sy, sw, sh = find_boxes(tiles, (0, 720, 1448, 1075))[0]
    q = sw / 4.0
    for i in range(4):
        box = (round(sx + i * q + 6), sy + 6, round(q - 12), round(q - 12))   # square: the seats, top part
        save(strip(tiles, [box], 64, 64, 64 / box[2], 32, "centre"), f"colo_stands_{i + 1}")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
