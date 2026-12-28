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
| J · left mouse (timed) | the strike ring: press once as the ring meets the target (perfect 3× · good 1× · miss: he hits back) | цагираг байтай давхцах мөчид J дарах (төгс 3× · сайн 1× · алдвал тэр цохино) |
| Space at the last moment | perfect dodge: time slows, the mage turns gold, J counters at once (2×) | яг сүүлийн мөчид зугтах: цаг удааширна, J дарвал шууд эсрэг цохилт (2×) |
| F | Хоосон Сав: when the meter (top left) is full, hit every mage for 3 | Хоосон Сав: хэмжүүр дүүрэхэд бүх шидтэнийг 3-аар цохино |
| Q | the sand skill you picked (wall / shot / cloak) | элсний ур чадвар |
| E | the wind skill you picked (push / blade / stride) | салхины ур чадвар |
| R | the lightning skill you picked (blink / bolt / shield) | аянгын ур чадвар |
| 1 2 3 | pick a skill after beating a mage | ур чадвар сонгох |
| Tab · the button top right | skip the intro | танилцуулгыг алгасах |
| Esc | pause (R restart, **N next chapter**, C controls, Q title, X quit the game) | зогсоох (C удирдлага, X гарах) |
| Title menu | Эхлэх · Удирдлага (all keys) · Гарах (quit) — A/D + Space, or click | эхлэх · удирдлага · гарах |

**Demo tip:** press Esc → N to jump to the next chapter.

## Chapters
Prologue → Trial 1 duel vs the **Sand mage** (absorb sand) → camp → Trial 2 duel vs the **Wind mage**
(absorb wind) → camp → Trial 3 duel vs the **Lightning mage** (absorb lightning) → camp →
Trial 4 duel vs **Cassian** (fire) → the emperor (*Truth*) → epilogue → credits.

**Sand mage, "the sinking floor":** his sandstorm leaves quicksand (Iset wades at half speed).
Standing on his own sand he is armoured (gold ring of sand): strikes and skills clank off.
His spikes burst the sand under him — strike right after. A counter after a perfect dodge and
Хоосон Сав go through the armour.

**Wind mage, "the eye of the storm":** the wind blows one way and turns every 5 s (floor arrows
blink toward the new way first). Iset's dash goes twice as far with the wind at her back, half as
far into it. At half his HP a cyclone wall closes in; outside it she is blown back and hurt.

**Cassian, "the heat meter":** the arena heats up (red tint, heat bar under the vessel meter);
at full heat standing still burns. His fire lines die down into embers (walking on them heats you
faster). A dash through a dying flame cools you and gives your next strike +1. Furious, he heals
standing in his own fire — blow it out (wind push), cover it (sand wall), dash through it, or strike him.

**Every mage keeps all his attacks** (strikes stun him and speed him up, capped). **At half HP:
phase 2** — new attacks join, one at a time between the old ones, with a short pause after each.
Sand: sand prison, burrow, shatter. Wind: sudden reversal, twin tornadoes, hurricane rush.
Lightning: storm cage (one gap), thunder dash, storm. Lightning's bolts leave charged ground:
standing on it hurts, a perfect strike from it doubles Хоосон Сав and stuns him longer.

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
