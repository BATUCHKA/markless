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
