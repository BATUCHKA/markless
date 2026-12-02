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
