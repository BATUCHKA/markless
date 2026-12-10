# ТАМГАГҮЙ (Markless)

A short top-down pixel game made in Godot 4 as a final project.
Iset, a servant with no magic mark, enters a deadly noble trial in a dead heir's armour —
and wins three duels against element-wielding nobles **without a weapon**: she strikes the points
where their power flows, and each win lets her absorb that element.

## Run it
Open the folder in **Godot 4.7** and press **F5** (or `Godot --path .`).

## Controls / Удирдлага
| Key | Action | Үйлдэл |
|---|---|---|
| WASD / arrows | move | алхах |
| Space | dash · next line | зугтах · дараагийн мөр |
| J | strike a glowing point | цэг цохих |
| J K L I | the key test that appears | гарч ирсэн товчийг дарах |
| Q | sand wall (after Trial 1) | элсэн хана |
| E | wind push (after Trial 2) · (finale) hold | салхиар түлхэх · (төгсгөл) дараад барих |
| R | lightning blink, 3 tiles (after Trial 3) | аянгын гялбаа |
| Esc | pause (R restart, **N next chapter**, Q title) | зогсоох |

**Demo tip:** press Esc → N to jump to the next chapter.

## Chapters
Prologue → Trial 1 duel vs the **Sand noble** (absorb sand) → camp → Trial 2 duel vs the **Wind noble**
(absorb wind) → camp → Trial 3 duel vs the **Lightning noble** (absorb lightning) → camp →
Trial 4 duel vs **Cassian** (fire) → Finale *Unmasked* → epilogue → credits.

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
Art: 0x72 — DungeonTileset II (CC0) · Audio: Pixel-boy & AAA — Ninja Adventure (CC0) ·
Font: Press Start 2P by CodeMan38 (OFL) · Engine: Godot 4.
