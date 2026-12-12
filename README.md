# ТАМГАГҮЙ (Markless)

A short top-down pixel game made in Godot 4 as a final project.
Iset, a girl with no magic mark ("powerless"), enters the mages' trial in a borrowed bronze helmet —
and wins four duels against element mages **without a weapon**: she strikes the points
where their power flows, and each win lets her absorb that element.

## Run it
Open the folder in **Godot 4.7** and press **F5** (or `Godot --path .`).

## Controls / Удирдлага
| Key | Action | Үйлдэл |
|---|---|---|
| WASD / arrows | move | алхах |
| Space | dash · next line | зугтах · дараагийн мөр |
| J · left mouse | strike a point | цэг цохих |
| J · left mouse (fast) | the strike test: press it N times in 2.5 s | J-г хурдан дарах (N удаа, 2.5 сек) |
| Q | the sand skill you picked (wall / shot / cloak) | элсний ур чадвар |
| E | the wind skill you picked (push / blade / stride) | салхины ур чадвар |
| R | the lightning skill you picked (blink / bolt / shield) | аянгын ур чадвар |
| 1 2 3 | pick a skill after beating a mage | ур чадвар сонгох |
| Esc | pause (R restart, **N next chapter**, Q title) | зогсоох |

**Demo tip:** press Esc → N to jump to the next chapter.

## Chapters
Prologue → Trial 1 duel vs the **Sand mage** (absorb sand) → camp → Trial 2 duel vs the **Wind mage**
(absorb wind) → camp → Trial 3 duel vs the **Lightning mage** (absorb lightning) → camp →
Trial 4 duel vs **Cassian** (fire) → the emperor (*Truth*) → epilogue → credits.

## Process (for the teacher)
- Idea, research and originality check: `docs/research.md`
- Design: `docs/superpowers/specs/2026-12-03-markless-design.md`
- Plan: `docs/superpowers/plans/2026-12-03-markless.md`
- Redesign (elemental duels): `docs/superpowers/specs/2026-12-11-elemental-duels-design.md`,
  `docs/superpowers/plans/2026-12-11-elemental-duels.md`
- Devlog (every step, every bug): `docs/devlog.md`
- Tests: `tests/run_all.sh`
- Git history: one commit per step.

## Credits
Art: 0x72 — DungeonTileset II (CC0) · Audio: Egyptian-style CC0 pack from OpenGameArt / Kenney, plus "Arabesque" (brainiac256, CC BY 3.0) and a crowd cheer (Gregor Quendel, CC BY 4.0) — see `assets/AUDIO_CREDITS.txt` ·
Font: Press Start 2P by CodeMan38 (OFL) · Engine: Godot 4.
