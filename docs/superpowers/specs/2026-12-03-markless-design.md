# Markless — Design

*Working title. Final project game, 2D, Godot 4. Built solo in ~1 day.*

## 1. Intent and why

A final-project game for a teacher: a **complete, short game with a whole story**, plus a
visible **development process** (idea → research → design → build).

The core feeling the player must get: **the underdog proving everyone wrong.** The hero
starts with nothing everyone else has, the world says so out loud, and she wins anyway —
through cleverness, not by secretly being stronger.

Inspirations (ideas only — no names, characters, places or plot copied):
- **Black Clover** — the powerless kid in a world of magic who refuses to quit.
- **Avatar: The Last Airbender** — elemental powers; one soul who can hold every element.
- **Dune** — desert empire, noble houses, politics.
- **The Hunger Games / Maze Runner / Hunter Exam** — deadly trials watched by a crowd.

## 2. Research summary (originality check)

- No game found about a powerless servant secretly entering a noble bloodline trial.
  Nearest: *Emperor's Trial* (desert crawler), *Lineage* (bloodline trial roguelike),
  *The Starving Tournament* (multiplayer Hunger Games clone).
- "Can't attack, lure enemies into traps" exists in small jam games (*Artifact Escape*,
  *Hero Turn*). Borrowing a mechanic is fine. Their reviews warn that identical enemies get
  boring → **each trial uses a different enemy type and different trap.**
- "Ashborn" is taken (2026 Steam game + several itch games) → working title **Markless**.
- Korra's successor is already canon (*Avatar: Seven Havens*, twin Avatars Pavi & Nisha) →
  we do **not** set the game in the Avatar world. Only the "one vessel for all elements"
  idea is borrowed, renamed and reshaped.
- Rejected directions (kept for the process write-up): Chinggis-era Naadam story (Temüjin
  story overused), Modun Shanyu story (already in *Assassin's Creed: Jade*), comedy/sitcom
  tone (dropped by request).

## 3. Story

**World — the Sahrim Empire.** A desert empire. Nobles are born with an ember **mark** that
grants one element: **fire, sand, or wind.** The markless are servants. Every generation
noble heirs fight in the **Ascension Trial** in the great arena for a seat on the Emperor's
council. Fighters wear their house's mask.

**Legend (foreshadowed, revealed at end).** Long ago an **Empty Vessel** was born each age — a
soul that holds no single mark because it can hold *all* of them. The Vessel vanished
centuries ago.

**Truth (the twist).** Marks are not born. The founding emperors stole the **ember stones**
(the elements' source) and secretly brand noble infants with them. The current Emperor
was never branded — he is markless himself — and has quietly waited for someone to prove it.

### Characters
| Name | Role |
|---|---|
| **Nara** | Player. Markless servant of House Veyl, ~17. Quick, observant, stubborn. |
| **Matriarch Seren Veyl** | Cold head of House Veyl. Forces Nara into the Trial to save the house. |
| **Old Ibra** | Blind elderly servant, Nara's only friend. Knows the legend. Mentor between trials. |
| **Cassian of House Ardent** | Fire-marked heir, arrogant rival. Mocks Nara throughout. Final opponent. |
| **The Announcer** | Arena voice; colours each trial, reacts to the crowd. |
| **Emperor Ozan** | Silent watcher until the finale. |

### Story beats (chapters)
0. **Prologue — House Veyl.** The heir Darius dies in an accident the night before the
   Trial. Seren gives Nara his mask: win, or the house is stripped and its servants sold.
   Ibra tells Nara the Empty Vessel story ("just a tale").
1. **Trial 1 — The Pit.** Survive sand hounds. Crowd and Cassian sneer at "Veyl's weak heir".
2. **Camp scene.** Ibra notices Nara tricked the hounds rather than fought. Cassian suspects
   something under the mask.
3. **Trial 2 — The Glass Maze.** Evade sand-marked hunters. Cassian sabotages her route.
4. **Camp scene.** Nara nearly quits; Ibra: "They are strong because they were given
   strength. You are strong because you had none."
5. **Trial 3 — The Ring.** Duel vs Cassian. She wins with the arena's oil traps.
6. **Finale — Unmasked.** Her mask cracks. Arena gasps: a markless servant. Cassian, furious,
   unleashes a huge firestorm to kill her — and Nara, for the first time, **pulls the fire
   into herself and turns it aside.** The Empty Vessel awakens. Emperor Ozan stands,
   reveals the ember-stone truth and his own bare hand. Nara is named to the council.
7. **Epilogue.** Short text/slides: the stones are returned, the trial is opened to all.

**Rule:** Nara has **no power at all** until the finale. All three trials are won by wits.

## 4. Gameplay

**View:** top-down 2D, pixel art. Each trial is one arena-sized scene (one or two screens).

**Controls (keyboard + mouse):**
- Move: WASD
- Dash: Space (short burst, ~1 s cooldown, brief invulnerability)
- Throw stone: Left click toward cursor (makes noise that attracts enemies; limited stones,
  refilled from rubble piles)
- Interact: E (levers, gates, jars)
- Advance dialogue: Space / click

**Health:** 3 hearts. On death → restart current trial (checkpoint = start of trial).

### Trial 1 — The Pit (teaches: luring)
Circular pit with **spike pits** and **iron gates** worked by levers. **Sand hounds** run at
the nearest noise or at Nara on sight. Goal: trap all hounds (a hound lured over a spike pit
falls; a hound in a gate pen when the lever drops is caged). ~3 waves, 2–4 hounds each.

### Trial 2 — The Glass Maze (teaches: stealth)
Maze of glass walls. **Sand hunters** patrol with visible vision cones. Seen → they chase.
**Sinking sand** patches: lure a hunter onto one with a stone and he is stuck. Goal: reach
the exit gate. Optional: Cassian's sabotage (a gate slamming shut forces a detour).

### Trial 3 — The Ring (teaches: turn power against its owner)
Boss fight vs **Cassian**. He throws fireballs at Nara and occasionally a fire wave. **Oil
jars** stand around the ring; Nara can push/kick (E) a jar to roll it. A fireball that
hits a jar near Cassian explodes and damages him. 3 hits → phase change (faster, more
fireballs), 3 phases total → he falls. Taunts in speech bubbles during the fight.

### Finale — Unmasked (payoff)
Short scripted playable moment: Cassian's firestorm approaches; prompt "Hold E"; Nara draws
the fire in and releases it upward. No failure state. Then cutscene dialogue.

## 5. Presentation

- **Dialogue:** custom lightweight system: portrait + name + text box, typewriter text,
  scripts stored as data (JSON or GDScript dicts). Used for prologue, camp scenes, finale,
  and mid-trial barks.
- **Art:** free pixel-art packs (Kenney, itch.io CC0 desert/dungeon tilesets and characters).
  Placeholders acceptable where nothing fits; Nara must read as masked.
- **Audio:** free SFX (stone throw, dash, hound bark, explosion, crowd cheer/boo) + one
  ambient desert track if a free one is found.
- **Menus:** title screen (New Game, Quit), pause (Resume, Restart trial, Quit), end credits
  listing inspirations and asset credits.
- **Length target:** 15–20 minutes.

## 6. Goals, non-goals, anti-goals

**Goals**
- A complete game start → credits, with every story beat above present.
- Three trials that each feel different.
- Process evidence: this doc, research notes, devlog, frequent git commits.

**Non-goals**
- No save system beyond per-trial restart. No settings menu. No voice acting.
- No inventory, upgrades, skill trees, open world, or multiplayer.
- No original art requirement.

**Anti-goals (failure even if it "works")**
- Unfinished — a missing ending or broken trial is worse than a smaller game.
- Any Avatar / Black Clover names, characters or places appearing in the game.
- Nara feeling like a secret chosen one before the finale.

## 7. Constraints

- Solo, ~1 day of work. Godot 4 (installed as Godot.app). GDScript.
- **All in-game text is English** (changed from Mongolian on 2026-12-03). Pixel font:
  Ninja Adventure's `NormalFont.ttf` (Latin only — fine for English).
- **Assets:** Ninja Adventure pack (pixel-boy, CC0) at
  `~/Downloads/Ninja Adventure - Asset Pack`. Casting: Nara masked = NinjaMasked,
  Seren = OldWoman, Ibra = OldMan3, Cassian = FighterRed, Emperor Ozan = Sultan,
  Announcer = Sultan2, Darius = Noble, sand hounds = Animal/Hyena, sand hunters =
  RedGladiator. Desert tiles = `Backgrounds/Tilesets/TilesetDesert.png`. AI only for:
  unmasked Nara portrait, title art, optional finale illustration (placeholder until then).
- **Shown on the student's own Mac.** Running from the Godot editor is acceptable; a local
  macOS export is a nice-to-have. No Windows/Web export required.
- **Process evidence is part of the plan:** every plan step ends with a devlog entry
  (`docs/devlog.md`) and a git commit. Code is kept deliberately plain (no clever
  abstractions) so the student can explain it to the teacher.

## 8. Approaches considered

| Approach | Trade-off | Decision |
|---|---|---|
| **A. Godot 4 + own small dialogue system** | Fast, familiar (prior project Wick was Godot 2D), all code explainable | **Chosen** |
| B. Godot 4 + Dialogic plugin | Powerful, but learning curve/debug risk in one day | Rejected |
| C. Web (Phaser + TypeScript) | Easy link sharing, but new stack is risky in one day | Rejected (Godot web export covers sharing) |

## 9. Left to the builder

Scene/script structure, exact enemy numbers and speeds, tile sizes, asset choice,
level layouts, dialogue system internals, and build order — within the constraints above.
Priority if time runs short: finale + prologue + Trial 3 > Trial 1 > Trial 2 polish.

### Calls made during design review (designer's choices, correctable)
- **Trial 3 damage:** a fireball that hits an oil jar explodes with a radius; Cassian takes
  a hit if he is inside it. Nara rolls jars toward him; he also walks toward her.
- **Trial 2 sabotage is required** (story beat): mid-maze, Cassian's voice + a gate
  slams shut, forcing a longer route past more hunters.
- **Difficulty:** forgiving — a first-time player should clear each trial within 2–3
  attempts. The teacher must be able to see the ending.

## 10. Scope change (2026-12-03)

The teacher grades the **process**, not a finished game. Build scope is **Stage 1 only**:
title → prologue → Trial 1 (The Pit) → "To be continued". Trials 2–3, finale and credits
remain in this design as the documented next steps.

## 11. Scope change 2 (2026-12-03, later)

The student gave full permission to build the **whole game** (all chapters, finale, credits).
- **Art:** switched to **0x72 DungeonTileset II** (CC0, hand-drawn, no AI) — the Ninja Adventure
  desert look was rejected as "lame". The trials now take place in the **catacombs under the
  colosseum** (story unchanged). Casting: Nara = knight_f (Darius's armour = the mask),
  unmasked Nara = elf_f, Seren = wizzard_f, Ibra = wizzard_m, Cassian = dwarf_m,
  Emperor Ozan = necromancer, Trial 1 enemies = imps, Trial 2 hunters = orc warriors.
- **Language:** all in-game text is **Mongolian** (Cyrillic). Press Start 2P covers Ө and Ү.
- Title: **ТАМГАГҮЙ** ("Markless").
- Trial 2 "sinking sand" becomes **open pits** (hole tiles) — same rule: lure a hunter onto one.
- Trial 3 "oil jars" become **fire flasks** (flask_big_red) — same rule.
- Cassian: 3 phases × 2 hits (design said 3 hits per phase — cut to 2 for the "forgiving" goal).
