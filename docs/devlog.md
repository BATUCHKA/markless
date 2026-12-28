# Devlog — Markless

## 2026-12-03 — Idea, research, design
- Brainstormed from favourite anime/movies → underdog theme → desert trial story.
- Checked originality on the web (see research.md). Renamed from "Ashborn" to "Markless".
- Wrote design doc and plan. Scope cut to Stage 1 (prologue + Trial 1) because the grade is about process.

## 2026-12-03 — Task 1: project setup
- Built: Godot 4.7 project (320×180 pixel viewport, scaled ×4), input actions, asset import script, test runner.
- Problem: the pack's pixel font has no Mongolian letters (Ө, Ү) → decided to make the game English.

## 2026-12-03 — Task 2: game flow
- Built: `Game` autoload with the chapter list (prologue → Pit → to be continued), next/restart.
- Problem: a test hung forever when a script failed to load (quit() never ran) → added `tests/run.sh` with `--quit-after` and FAIL/ERROR detection.

## 2026-12-03 — Task 3: dialogue + prologue
- Built: dialogue box (portrait, name, typewriter text), all story text in `story.gd`, story scene that plays the prologue then continues.
- Problem: the asset pack's font rendered with 1-pixel spaces and an `i` that looked like `:` → switched to Press Start 2P (OFL pixel font).
- Problem: first press of Space skipped lines unseen → now first press finishes the text, second press goes on (tested).

## 2026-12-03 — Task 4: Nara, stones, arena builder
- Built: levels are drawn from ASCII maps (`arena.gd`), Nara walks/dashes/throws stones, stones make a "lure" noise, rubble refills stones, HUD.
- Problem: naming my class `Noise` broke the stone script — Godot already has a built-in class called Noise → renamed to `Lure`.

## 2026-12-03 — Task 5: Trial 1, The Pit (in progress)
- Built: hyenas that run straight at their target and fall into spike traps, pen gate + lever, 3 waves (2/3/4 hounds), win → "To be continued", death → restart trial, title screen.
- Problem: HUD text came out twice too big — the project setting for font size didn't apply → made a Theme resource (`assets/ui/theme.tres`) with font size 8.
- Left for me to write: `choose_target()` in `scripts/hound.gd` — how a hound decides where to run.

## Visual pass — "this looks lame"
Looked at the Pit screenshot and it honestly looked bad. The problem was how I used the pack, not the pack:
- Floor used an **edge** tile (the border of a sand patch) repeated everywhere → stripes. Switched to the plain sand tile with a few scratch marks.
- Walls came from the cliff tileset and looked like wood planks. Now sandstone from `TilesetDesert`, darkened, with a shadow strip under each wall.
- Added a **crowd** of spectators on the top wall (bobbing), shadows under characters, a warm `CanvasModulate`.
- HUD: text "HP 3/3 STONES 3/5" → hearts + rock icon in a dark bottom bar (test changed first, watched it fail, then made it pass).
- Bug found while doing this: rubble piles and the pebble decoration were the **same tile**, so the player couldn't see where to refill stones. Rubble is now a grey rock.
Before/after: `docs/pit_before_after.png`.

## Art switch — 0x72 DungeonTileset II
Even after the polish pass the desert look didn't feel good. I tried a free desert tileset
(GrayCatGames) — also rejected. The pack that finally looked right was **0x72 DungeonTileset II**
(CC0, hand-drawn, no AI). It's a dungeon set, so the story moved **underground**: the trials
happen in the catacombs under the colosseum. Nothing in the plot had to change.
- `tools/import_0x72.py` copies the tiles, builds 8-frame animation strips (idle + run), cuts
  **dialogue portraits** from each character's head, and draws the **fireball/explosion**
  sprites the pack doesn't have (same dark outline + 3 tones so they match).
- Casting: Nara = knight (her helmet *is* Darius's mask), unmasked Nara = elf girl, Seren and
  Ibra = wizards, Cassian = red-haired dwarf, Emperor = hooded necromancer.
- Bug: the floor cracks formed straight columns. Cause: `(x*7 + y*13) % 13` only depends on x.
  Fixed with a proper hash that mixes x and y.

## Scope change: the whole game, in Mongolian
Got permission to build the full game. All text moved to **Mongolian** (Press Start 2P has
Ө and Ү). Mongolian words are long, so a test now checks that every line fits in the box.
Title: **ТАМГАГҮЙ**.

## Trial 2 — The Dark Maze
- Orc hunters patrol the longest corridor through their start cell. Each has a **red cone of
  sight**; every ray of the cone stops at the first wall, so the cone shows exactly what he sees.
- Seen → he chases (slower than Nara, so escaping is always possible). Stones distract him.
  An **open pit** swallows him.
- Pits had to block Nara but not the hunters → a separate physics layer (`Arena.PIT_LAYER`).
- **Designing the map:** I wrote a small path-finder script to check the layout. First tries had
  no path at all once Cassian's gate closes (pits were in one-tile corridors). Final map:
  **25 steps** with the gate open, **35** after the sabotage.
- Refactor: the Pit and the Maze shared a lot of code → `scripts/trial.gd` base class.

## Trial 3 — The Ring (Cassian)
- Cassian keeps ~70 px away, circles, and throws fireballs (phase 3: three at once).
- Nara kicks **fire flasks** (E). A flask stops when it bumps him; his next fireball sets it off
  and the blast hits him. 3 phases × 2 hits. Flasks come back after 3 s so the fight can't get stuck.
- Bug found by a test: a kicked flask rolled 98 px instead of max 96 (last step overshot).
- **Playtest bot** (`tools/bot_ring.gd`): a script that just keeps kicking flasks at him beat
  Cassian in 38 s with 57 kicks → winnable, but needs aiming.

## Finale, credits, polish
- Finale: the helmet breaks, a ring of fire closes in, **hold E** to pull it in and throw it at
  the sky. Can't fail — the fire stops just before Nara and waits.
- Credits list every asset and license. Pause menu (ESC) with **N = skip chapter** for demos.
- Sound effects + a music track per chapter (Ninja Adventure audio, CC0).
- Smoke test loads all 10 chapters in order and fails on any script error.

## Code review (fresh reviewer) and fixes
A separate reviewer read the whole branch. No crashes or dead ends, but real bugs:
- **Hunters couldn't hurt a Nara who stood still.** Both bodies are 5 px circles, so they stop
  at exactly 10 px apart — and the grab check was `distance < 10`. Grab range is now 13.
- **A stone behind a wall could freeze a hunter forever** (walking into the wall toward a noise
  he can never reach). Hunters now forget a noise after 4 s.
- Space advanced dialogue under the pause menu; dead Nara could still "win" on the stairs;
  stones could still be thrown in the boss fight; Mongolian fixes (махбодын тамга,
  Кассианы эсрэг, and Cassian no longer spoils the reveal before the finale).
- Each fix got a test first that failed, then passed.
- **Bug in my own test runner:** a test that ran longer than the frame limit just stopped
  silently and counted as passed. Now every test prints DONE at the end, and `run.sh` fails if
  DONE is missing. Full suite: 125 checks, 9 files, all passing.

## 2026-12-11 — Redesign: elemental duels
- Playing the three trials, they felt lame: luring imps, sneaking past hunters and kicking flasks
  were three separate tricks with no growth. New direction (Avatar-like): **every trial is a duel
  against one element-wielding noble — sand, wind, then Cassian's fire — and each win lets Iset
  absorb that power.** That makes the "Empty Vessel" legend something the player feels, not only hears.
- She still has no weapon. She strikes the **points where a noble's tamga power flows** (Ibra
  taught her). A strike is a short **key test**: random J/K/L/I keys, slow motion, 1 → 2 → 3 keys,
  1.0 / 0.8 / 0.6 s per key. Right: the point closes and blocks one attack. Wrong: −1 heart.
- Absorbed powers give **chances, never the win**: the sand wall blocks shots and wind (a gust
  into the wall stuns the wind noble); the wind push blows fireballs back (stunning Cassian) and
  fire lines out. Closing a point is always the key test.
- Cassian does not absorb in his duel: his blocked fire bursts out of him — that is the existing
  finale's explosion and firestorm, so the finale stayed unchanged.
- Removed: imps, hunters, stones, levers, gates, flasks and both old trial maps.
- Design: `docs/superpowers/specs/2026-12-11-elemental-duels-design.md`. Plan (10 tasks, each test
  first): `docs/superpowers/plans/2026-12-11-elemental-duels.md`.
- Still to do by the author: dialogue for the duels and camps (placeholders marked
  `TODO(author)`), names and art for the two new nobles.
