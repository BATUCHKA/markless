# ТАМГАГҮЙ (Markless) — full art-swap prompt pack

Paste **Part A** (world + style) at the top of every request, then one sheet from **Part B**.
Image AIs do far better making one sheet at a time than all 40 assets in one image.
The sizes in Part B match the current code (`hframes = 8`, frames 0–3 = idle, 4–7 = run, facing right),
so new files can replace the `assets/dungeon/*.png` files with almost no code changes.

---

## Part A — Master prompt (paste first, every time)

```
You are the pixel artist for "Markless" (Mongolian title: ТАМГАГҮЙ), a short top-down 2D stealth/puzzle
game. Every asset must look like it belongs to one game.

STORY / WORLD
The Sahrim Empire is a desert empire of sandstone cities, bronze, silk and fire. Its nobles are born with
an elemental brand ("tamga") glowing on the back of the hand: FIRE (red/orange), SAND (ochre/gold), or
WIND (pale teal/white). People born without a brand are servants for life.
On the night before the Trial of Ascension, Darius, the heir of the poor House Veil, dies falling from a
stable roof. If House Veil sends no one, the house is seized and every servant is sold. So Lady Nora
sends Iset, a 17-year-old brandless servant girl of the same height, into the trials disguised in Darius's
full closed helmet. Iset cannot fight and has no magic, so she wins by wit: throwing stones to make noise,
luring monsters onto spikes and into cages, pulling levers, kicking fire jars.
Trial 1 "THE PIT": a sand arena full of small fire imps (the king's demons).
Trial 2 "THE DARK MAZE": stone corridors patrolled by hunters with red lantern vision cones.
Final "THE RING": a duel against Cassian of House Fire, arrogant and suspicious of her.
An explosion breaks her helmet in front of the crowd. Cassian throws all his fire at her — and she draws
the fire into herself and turns it to the sky. She is the "Empty Vessel" of an old legend: someone no
brand sticks to, because she can hold every element at once. King Ozan, secretly brandless himself,
reveals the brands were never born — the ancestors stole fire stones and branded their children.
Iset asks for one thing: open the trials to everyone, branded or not.
Tone: hopeful underdog, dusty and sun-baked, warm torchlight at night, a little danger, no gore.
Inspirations for mood only: Dune, Avatar, The Hunger Games (do not copy any of their designs).

ART STYLE (apply to everything)
- 16-bit pixel art, top-down 3/4 view, 16x16 px tile grid, crisp pixels, no anti-aliasing, no blur,
  no gradients, no dithering noise, transparent background (PNG alpha), no text, no watermark.
- 1 px dark brown outline (#2a1a14), never pure black. Flat shading with one shadow tone and one highlight.
- One shared palette of max ~32 colours: sand beige #e8c99a, dune #c99a5b, terracotta #b5552f,
  burnt orange #e07b39, ember red #c4302b, deep brown #4a2b1f, night indigo #2b2a4c, dusk purple #5d3f6a,
  bronze #a8743a, gold #e2b84a, turquoise accent #3fa7a0, bone white #f2e8d5.
- Fire = red/orange glow, Sand = ochre/gold, Wind = pale teal. Brandless people have NO glow.
- Characters face RIGHT (the game flips them for left). Feet on the bottom pixel row, centred.
- Sprite sheets: frames side by side in ONE horizontal row, equal size, no gaps, no padding, no labels.
```

---

## Part B — Sheets (one request each)

### 1. Characters — animated strips (8 frames: 0–3 idle breathing, 4–7 run cycle)

| File | Frame size | Sheet size | Prompt |
|---|---|---|---|
| `nara.png` (Iset in helmet) | 16×28 | 128×28 | Slim servant girl in a borrowed noble outfit that is a bit too big: full closed bronze helmet with a narrow eye slit and a small House Veil crest (blue banner), sand-coloured hooded cloak, dark brown tunic, cloth-wrapped hands and feet, pouch of throwing stones on belt. Light, nervous, quick movement. |
| `nara_free.png` (Iset, helmet broken) | 16×28 | 128×28 | Same girl, same clothes, helmet gone: short messy dark hair, brown skin, small scar on cheek, determined eyes. Faint multicoloured glow (red, gold, teal) around her hands. |
| `cassian.png` | 16×28 | 128×28 | Tall arrogant fire noble, 18 years old, red-and-gold armour with a flame-shaped crest, black hair tied back, glowing orange fire brand on right hand, cape. Run frames: aggressive charging stride. |
| `imp.png` (Pit enemy) | 16×16 | 128×16 | Small mischievous fire imp, red-orange skin, tiny horns, ember-tipped tail, glowing yellow eyes. Bouncy hop for run frames. Cute-dangerous, not scary. |
| `hunter.png` (Maze enemy) | 16×23 | 128×23 | Hooded maze hunter in dark indigo robes and leather armour, carrying a lantern with a red glow, face hidden by a cloth mask, curved short spear. Slow patrol walk. |
| `ibra.png` | 16×28 | 128×28 | Blind old servant storyteller, long white beard, cloudy white eyes, patched brown robe, wooden walking stick. Idle: gentle sway. Run frames: slow shuffle. |
| `seren.png` (Lady Nora) | 16×28 | 128×28 | Proud but worn noblewoman of a poor house, 40s, deep blue dress with faded silver trim, House Veil blue sash, hair in a tight bun, faint pale-teal WIND brand on hand. |
| `ozan.png` (King Ozan) | 16×23 | 128×23 | Old dignified king, tall gold crown, heavy white-and-gold robes, grey beard, calm face, NO brand glow on his hands. |
| `announcer.png` | 16×23 | 128×23 | Loud arena announcer, colourful striped silk robe, turban with a feather, brass speaking-horn raised. |
| `darius.png` | 16×28 | 128×28 | (Shown only in story) Young noble of House Veil in the same bronze helmet and blue crest as nara.png, but broader shoulders, finer cloak. |

### 2. Dialogue portraits — 32×32 each (generate at 256×256, then downscale with nearest-neighbour)

One image, 9 portraits in a row, head-and-shoulders, front 3/4 view, simple dark indigo background:
`portrait_nara` (Iset in helmet, only eyes visible in slit) · `portrait_nara_free` (Iset unhelmeted,
holding a cracked helmet) · `portrait_seren` (Lady Nora) · `portrait_ibra` · `portrait_cassian` (smirk,
fire in palm) · `portrait_ozan` · `portrait_announcer` · `portrait_imp` · `portrait_hunter` · `portrait_darius`.

### 3. Tiles — 16×16 each, must tile seamlessly

```
Tileset sheet on a 16x16 grid:
- 8 floor variants for the arena: packed sand with pebbles, cracks, faint footprints (floor_1..floor_8).
- Sandstone wall set: wall_top_mid, wall_mid (carved blocks), wall_edge_mid_left/right,
  wall_outer_mid_left/right, wall_hole_1 (crumbling hole).
- floor_stairs (exit stairs going down into the sand, maze exit).
- hole (dark pit in the sand), floor_spikes (bronze spikes up).
- 4 wall banners 16x16: blue (House Veil), red (House Fire), yellow (House Sand), green (wind/teal house).
Variant for the maze: same shapes but darker night palette (indigo stone, torchlight).
```

### 4. Props & effects

| File | Size | Description |
|---|---|---|
| `lever_left.png` / `lever_right.png` | 16×16 each | Bronze floor lever on a stone base, handle tilted left / right. |
| `crate.png` | 16×24 | Wooden supply crate with rope. |
| `column.png` | 16×48 | Tall sandstone pillar with carved flame/sand/wind symbols. |
| `skull.png` | 16×16 | Bleached animal skull half-buried in sand. |
| `flask_big_red.png` | 16×16 | Clay fire jar, sealed with cloth, red glow inside (Iset kicks these at Cassian). |
| `fireball.png` | 24×8 (3 frames of 8×8) | Small fireball, flicker cycle. |
| `explosion.png` | 128×32 (4 frames of 32×32) | Fire explosion: spark → burst → smoke ring → fade. |
| `Rock.png` | 8×8 | Single throwing stone. |
| `Shadow.png` | 12×7 | Soft oval ground shadow, dark brown, 50% alpha. |
| Gate (new) | 16×16 | Vertical iron bars with rivets, closed (to replace the brick-wall stand-in). |

### 5. UI

```
- ui_heart_full / ui_heart_half / ui_heart_empty, 16x16: heart shapes made of ember (full red glow,
  half, empty dark outline).
- Dialogue box frame 9-slice, 48x48: sandstone border with bronze corners, dark indigo semi-transparent inside.
- Stone counter icon 8x8 (same as Rock.png).
```

### 6. Big images (Higgsfield / any image AI, 1920×1080, pixel-art style, no text)

**Title screen** — A huge sandstone colosseum at sunset in the Sahrim desert, crowds on the walls, banners
of the fire, sand and wind houses, one small helmeted figure standing alone in the centre of the arena
floor, long dramatic shadows, orange-to-purple sky, empty space at the top for the title.

**Story stills (optional, one per chapter):**
1. Prologue — night in House Veil's poor palace, Lady Nora handing a bronze helmet to a servant girl by candlelight.
2. Servants' room — blind old Ibra telling a legend by a small fire, Iset listening, shadows of elemental symbols on the wall.
3. Pit — Iset throwing a stone while red imps chase the sound toward bronze spikes.
4. Maze — dark corridors, red lantern cones of hunters, Iset hiding behind a pillar.
5. Ring — Cassian surrounded by fire, Iset kicking a clay fire jar at him.
6. Reveal — helmet shattered, crowd gasping, Iset holding a pillar of fire spiralling into the sky.
7. Epilogue — fire stones returned to the elemental temple, children with and without brands entering the arena together.

---

## Part C — Checks before putting files in the game

1. Open each sheet in Aseprite/Piskel: right size? frames equal width? transparent background?
2. If the AI made it bigger, downscale with **nearest neighbour** only, then clean stray pixels.
3. Keep the same file names as above and drop them into `assets/dungeon/` — the code picks them up.
4. New sizes (e.g. 32×32 characters) = tell Claude, it updates `hframes`, collision and offsets.
5. Update the credits line "Зураг — 0x72 DungeonTileset II" in `scripts/credits.gd` to the new source.
