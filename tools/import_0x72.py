"""Copies the 0x72 DungeonTileset II frames the game uses into assets/dungeon/,
builds animation strips (idle 0-3, run 4-7), dialogue portraits, and the fire sprites
the pack doesn't have. Run: python3 tools/import_0x72.py <path to 0x72_DungeonTilesetII_v1.7>"""
import os, shutil, sys
from PIL import Image, ImageDraw

SRC = os.path.join(sys.argv[1], "frames")
DST = "assets/dungeon"
os.makedirs(DST, exist_ok=True)

TILES = ["wall_mid", "wall_top_mid", "wall_outer_mid_left", "wall_outer_mid_right",
         "wall_banner_red", "wall_banner_blue", "wall_banner_green", "wall_banner_yellow",
         "floor_1", "floor_2", "floor_3", "floor_4", "floor_5", "floor_6", "floor_7", "floor_8",
         "floor_stairs", "lever_left", "lever_right", "hole", "column", "crate", "skull",
         "flask_big_red", "ui_heart_full", "ui_heart_empty", "ui_heart_half",
         "floor_spikes_anim_f3", "wall_hole_1"]
for t in TILES:
    shutil.copy(os.path.join(SRC, t + ".png"), DST)

def frames(name, kind):
    out = []
    for i in range(4):
        for f in (f"{name}_{kind}_anim_f{i}.png", f"{name}_anim_f{i}.png"):
            if os.path.exists(os.path.join(SRC, f)):
                out.append(Image.open(os.path.join(SRC, f)).convert("RGBA"))
                break
    return out

CHARS = {"knight_f": "nara", "elf_f": "nara_free", "wizzard_f": "seren", "wizzard_m": "ibra",
         "dwarf_m": "cassian", "necromancer": "ozan", "imp": "imp", "orc_warrior": "hunter",
         "doc": "announcer", "elf_m": "darius"}
for src, dst in CHARS.items():
    idle = frames(src, "idle")
    run = frames(src, "run") or idle
    ims = idle + run
    w, h = ims[0].size
    strip = Image.new("RGBA", (w * 8, h))
    for i, im in enumerate(ims):
        strip.paste(im, (i * w, 0))
    strip.save(f"{DST}/{dst}.png")
    # portrait: the top 16x16 of the sprite's visible pixels (the head), scaled x2
    box = idle[0].getbbox()
    head = idle[0].crop((0, box[1], w, box[1] + 16)).resize((32, 32), Image.NEAREST)
    port = Image.new("RGBA", (32, 32))
    port.alpha_composite(head)
    port.save(f"{DST}/portrait_{dst}.png")

# Fire: the pack has none, so draw it in the pack's style (dark outline, 3 tones).
OUT, RED, ORANGE, YELLOW = (40, 20, 30, 255), (200, 50, 40, 255), (240, 140, 40, 255), (255, 230, 120, 255)
fb = Image.new("RGBA", (24, 8))
for i, r in enumerate([3, 4, 3]):
    d = ImageDraw.Draw(fb)
    cx = i * 8 + 4
    d.ellipse((cx - r, 4 - r, cx + r - 1, 4 + r - 1), fill=OUT)
    d.ellipse((cx - r + 1, 4 - r + 1, cx + r - 2, 4 + r - 2), fill=RED)
    d.ellipse((cx - r + 2, 4 - r + 2, cx + r - 3, 4 + r - 3), fill=ORANGE)
    d.point((cx - 1, 3), fill=YELLOW)
fb.save(f"{DST}/fireball.png")
ex = Image.new("RGBA", (32 * 4, 32))
d = ImageDraw.Draw(ex)
for i, r in enumerate([6, 11, 14, 15]):
    cx = i * 32 + 16
    cols = [OUT, RED, ORANGE, YELLOW] if i < 3 else [(60, 40, 40, 160), (90, 70, 60, 120)]
    for j, c in enumerate(cols):
        rr = r - j * 3
        if rr > 0:
            d.ellipse((cx - rr, 16 - rr, cx + rr, 16 + rr), fill=c)
ex.save(f"{DST}/explosion.png")
print("0x72 assets ready in", DST)
