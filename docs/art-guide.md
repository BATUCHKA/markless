# Markless — Art Guide (where to get / generate new assets)

Our game draws everything at **16×16 px per tile** (screen 320×180, scaled ×4).
Every new asset must keep that size, or the code in `scripts/arena.gd` needs new numbers.

## 1. Where to do it

| What | Where | Cost | Why |
|---|---|---|---|
| **Characters (Nara, hounds, Cassian, crowd)** | **PixelLab** — https://pixellab.ai | free trial, then ~$12/mo | Made for game sprites: real pixel grid, 4-direction views, walk animations, transparent background. |
| **Floor + walls tileset** | **Download** GrayCatGames "PixelWorlds Desert tileset" — https://graycatgames.itch.io/desert-tileset | free (name your price) | 16×16, top-down, hand-drawn, license allows free/commercial use. AI tilesets rarely tile cleanly — a human-made one is safer. |
| Alternative tileset | LudicArts "Desert – Free Top Down Tileset" — https://ludicarts.itch.io/desert-free-top-down-tileset | free | License **CC-BY 4.0** → must credit "LudicArts" in the game/credits. |
| **Title art, Nara unmasked portrait** | Higgsfield (Claude can run it for you) or PixelLab | credits | Big single images — AI is good at these. |
| Alternative AI tool | Retro Diffusion — https://astropulse.itch.io/retrodiffusion (Aseprite plugin, $65) or its web version | credits | Good grid-aligned pixel art; more expensive. |

**Tip for every AI tool:** generate at the final size (16×16 or 32×32), with a
**transparent background**, and reuse the **same style words** in every prompt so all
assets look like one game.

## 2. Style line (paste at the end of EVERY prompt)

```
16-bit top-down pixel art, 3/4 view like classic Zelda / Stardew Valley, clean 1px dark outline,
limited warm desert palette (sand beige, terracotta, burnt orange, deep brown, teal accents),
flat shading with one highlight, transparent background, no text, no anti-aliasing
```

## 3. Prompts

### Characters (PixelLab → "Create character", size 32×32 canvas → character ~16×24, 4 directions, walk animation)

**Nara (player, masked)**
```
A slim 17-year-old girl servant disguised as a noble fighter. She wears a plain white ceremonial
mask with thin red ember lines, a hooded sand-coloured cloak over a dark brown tunic, cloth wraps
on hands and feet, a small pouch of throwing stones on her belt. Quick, light, nervous pose.
[STYLE LINE]
```

**Sand hound (enemy)**
```
A lean desert hyena-dog creature, sandy yellow fur with dark brown stripes on the back, long legs,
big ears, glowing orange eyes, open snarling mouth. Low hunting pose. Side and front views.
[STYLE LINE]
```

**Cassian (rival, fire noble)**
```
An arrogant young noble warrior, tall, red and gold armour with a flame-shaped crest, black hair
tied back, a glowing orange ember mark on the back of his right hand, confident smirk.
[STYLE LINE]
```

**Spectators (crowd, front view only, idle)**
```
A set of 6 different desert city spectators seen from the front, waist-up behind a wall:
a turbaned merchant, a veiled woman, an old man with a beard, a rich noble with gold jewellery,
a soldier with a helmet, a child. Cheering pose.
[STYLE LINE]
```

### Tiles (only if you don't use the downloaded tileset; PixelLab → "Create tileset", 16×16)

**Arena floor**
```
Seamless tileable 16x16 arena sand floor tile, packed sand with tiny pebbles and faint footprints,
must tile with no visible seams. Plus 3 variations of the same tile.
[STYLE LINE]
```

**Arena wall**
```
16x16 sandstone arena wall tileset, top-down, large carved stone blocks, top edge with small
battlements, darker shadow at the bottom where the wall meets the sand. Include: straight wall,
inner corner, outer corner.
[STYLE LINE]
```

**Objects (16×16 each)**
```
Spike pit trap: dark square hole in sand with sharp bronze spikes.
Iron gate: vertical dark iron bars with rivets, closed.
Lever: wooden floor lever with brass handle, two states (up / down).
Rubble pile: small heap of grey throwing stones.
[STYLE LINE]
```

### Big images (Higgsfield / any image AI, 1920×1080 or 1024×1024)

**Title screen**
```
Pixel art title screen background, a huge sandstone colosseum in a desert at sunset, crowds on
the walls, banners of noble houses (fire, sand, wind symbols), a small lone masked figure standing
in the centre of the arena floor, dramatic long shadows, orange and purple sky. Empty space at the
top for the game title. 16-bit style, no text.
```

**Nara unmasked portrait (dialogue faceset, 38×38 → generate 256×256 then downscale)**
```
Pixel art portrait of a 17-year-old desert girl servant, short messy dark hair, brown skin,
determined eyes, small scar on cheek, holding a cracked white mask in one hand, plain brown
servant clothes, warm sunset light. Head and shoulders, front view, 16-bit RPG dialogue portrait
style, simple dark background.
```

## 4. Reference images (what "good" looks like)

| Image | Source | License |
|---|---|---|
| `art_refs/graycat_desert_1.png`, `art_refs/graycat_desert_2.png` | GrayCatGames, *PixelWorlds Desert tileset* — https://graycatgames.itch.io/desert-tileset | free / commercial use allowed |
| `art_refs/ludicarts_desert_frame.png` | LudicArts, *Desert – Free Top Down Tileset* — https://ludicarts.itch.io/desert-free-top-down-tileset | CC-BY 4.0 (credit needed) |
| `pit_before_after.png` | our own screenshot (Ninja Adventure pack, CC0) | — |

These are **references for the look**, saved only for the process write-up — not used in the game
unless we download the pack itself.

## 5. After you have the files

1. Put them in `assets/` (e.g. `assets/tiles/ArenaDesert.png`, `assets/chars/Nara/SpriteSheet.png`).
2. Tell Claude the file names — it updates the atlas coordinates in `scripts/arena.gd` and the
   `hframes`/`vframes` in `scenes/player.tscn` / `scenes/hound.tscn`.
3. Take a new screenshot (`tools/shot.sh`) and add it to the devlog.
