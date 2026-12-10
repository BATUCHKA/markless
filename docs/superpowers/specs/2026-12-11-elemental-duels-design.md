# Markless — Elemental Duels redesign

*2026-12-11. Replaces the three trials of `2026-12-03-markless-design.md` (§ trials). Story frame,
prologue, finale and epilogue stay.*

## 1. Intent and why

The current trials (lure imps onto spikes, sneak past hunters, kick flasks at Cassian) feel lame to
the author. The new direction, in the author's words: **like Avatar, the game is about fighting with
elemental powers. Every trial is a duel against one element-wielding noble, and after each win Iset
absorbs that noble's power.**

Iset still starts with nothing. She beats her first opponent with a learned skill instead of a
power: an acrobatic fighting dance that strikes the **points where a noble's tamga power flows**
and blocks it (the author's idea, like chi-blocking, but our own version). Each strike is a short
**key-press test**: a random key appears and she must press it in a short time, or the strike fails.

This keeps the underdog feeling of the original design: she wins by skill and nerve, not by being
born strong. What changes is that the player now *feels* the "Empty Vessel" growing during the game
instead of only hearing about it at the end.

## 2. Goals, non-goals, anti-goals

**Goals**
- Three duels, each against a different element, each feeling different to fight.
- One core verb used in every duel: dodge → wait for an opening → get close → press the shown key(s) →
  a point closes.
- Each absorbed power is a new tool that is *needed* (or very useful) in the next duel.
- The secret holds until the finale: people think "Darius" is using his own tamga.

**Non-goals**
- No regular enemies. Imps, hunters, stones, levers, pens, noise are removed.
- No combo system, no weapons, no health bar for bosses beyond their points.
- No change to the prologue, finale hold-E moment, epilogue or credits flow.

**Anti-goals (it fails if…)**
- …the three duels feel the same with a different colour.
- …the key-press test is so hard the game cannot be finished, or so easy it is ignored.
- …Iset just becomes stronger and wins by power: the strike skill must stay the way to win.

## 3. Constraints

- Godot 4, existing project. Screen 320×180, 16×16 tiles, keyboard only.
- Movement: WASD **and arrow keys** both move (already bound). Dash = SPACE. Dialogue = SPACE / Enter.
  So the strike keys must not be WASD, arrows or SPACE.
- Keep the existing pieces that work: `trial.gd` base (arena from ASCII map, player, HUD, dialogue,
  die → restart), `player.gd` movement/dash/hearts (MAX_HP 3), `arena.gd`, `dialogue_box`, `game.gd`
  chapter list, `finale.gd`.
- Tests: headless test runner in `tests/`; every new piece of logic gets a test, like today.
- Art: new character sheet style (24×28-ish frames, 8-frame strips, `tools/slice_sheet.py`).

## 4. Approaches considered

| | Approach | Trade-off |
|---|---|---|
| **A (chosen)** | One shared **Boss** base (points, openings, strike test, absorb) + one script per element for its attacks only, + a separate **strike prompt** piece. | Strike logic written once, used by all 3 duels; each element's attacks can be truly different. A little more structure up front. |
| B | One boss script, elements differ only by numbers in a config. | Least code, but sand spikes, wind gusts and fireballs move differently; forcing them into numbers makes the duels feel alike (anti-goal). |
| C | Three separate duel scripts. | Fastest start, but strike/absorb code copied 3×; every fix done 3×. |

The author picked **A**.

## 5. The design

### 5.1 Order of the game

| Chapter | Opponent | Iset has | She absorbs | New ability |
|---|---|---|---|---|
| Trial 1 | **Sand noble** (new character) | strike skill only | Sand | **Sand wall** |
| Trial 2 | **Wind noble** (new character) | strike + sand wall | Wind | **Wind push** |
| Trial 3 | **Cassian** (fire) | strike + sand wall + wind push | Fire (in the finale) | — |

The finale stays as it is: helmet breaks, Cassian's firestorm, hold E, the fire goes into Iset.
That is now the **third absorption**, so it pays off what the player has done twice already.

Who taught her: **Ibra** (blind, feels the flow of power in a body by touch). The skill needs an
in-game name; working names "Тамгын цэг" (the points) and "Зарцын бүжиг" (the dance). The author may
rename.

### 5.2 Iset's controls (new)

| Key | Action |
|---|---|
| WASD / arrows | move |
| SPACE | dash (acrobatic dodge, short invulnerability while dashing) |
| **J** | strike: starts the key-press test when she is next to an **open** point |
| **Q** | sand wall (after Trial 1): a wall placed in front of her |
| **E** | wind push (after Trial 2) — E is also the finale's hold key, which is fine: different scenes |

Mouse throwing, stones, levers and the stone counter on the HUD are removed.

**Sand wall (author's decision, 2a — placed, not held).** Q raises a 1×1-tile sand wall in front of
Iset that stands **~3 s**, then crumbles; **~4 s cooldown**. It blocks projectiles and wind (gusts,
blades, cyclone pull stop at it); she can move and strike freely while it stands. One wall at a time.

**Wind push.** E sends a short gust in her facing direction: pushes projectiles back the way they
came; a fireball pushed back into Cassian stuns him (opens a window). ~2 s cooldown.

### 5.3 The duel loop (shared by all bosses)

1. The boss attacks in a pattern (element-specific, §5.5).
2. After a **big attack** the boss is **tired** for a short window (~2 s). During that window its next
   un-blocked point **glows** on its body.
3. If Iset reaches the boss during the window and presses **J**, the **strike test** starts.
4. Success → the point closes; the attack that point fed is **disabled for the rest of the duel**.
   The boss gets angrier: the remaining attacks speed up.
5. Failure (too slow, or wrong key) → the boss throws her back, **Iset loses 1 heart**, the point
   stays open but the window ends; wait for the next one.
6. When **all 3 points** are closed the boss has no power left → absorb moment (§5.6) → win.

**Second way to open a window (author's decision, 1b):** Iset's absorbed powers can **stun** the
boss for the same ~2 s window (e.g. a fireball blown back into Cassian, a gust sent into a wall by
her sand wall). A stun only *opens* a window; **closing a point is always the strike test.** Powers
give chances, never the win. The Boss base therefore has one `open_window()` entry used by both
"tired after the big attack" and "stunned by a power".

The "big attack" is always the **strongest attack still unblocked**, so windows keep coming after
the original big attack is disabled.

Each boss has **3 points, one per attack**, closed in a fixed order per boss (listed in §5.5); the
attack Iset's newest power counters is always closed last.

### 5.4 The strike test (key-press)

- Keys are picked at random from **J, K, L, I** (right hand; the left hand stays on WASD).
- The key is shown big above the boss; the game runs in **slow motion** (~30 %) while it is shown.
- **Length grows per point**: point 1 = 1 key, point 2 = 2 keys, point 3 = 3 keys in a row.
- **Time per key shrinks per duel**: sand 1.0 s, wind 0.8 s, fire 0.6 s.
- A wrong key counts the same as running out of time.
- This lives in its own piece (`strike_prompt`) with its own tests, and does not know about bosses.

### 5.5 The three opponents

**Sand noble — Trial 1.** Slow, stays in the middle of the arena.
- Point 1 / attack 1 — *sand shot*: throws sand balls at Iset.
- Point 2 / attack 2 — *spikes*: sand spikes rise from the floor in a line toward her (warning shadow
  first).
- Point 3 / attack 3 — *sandstorm* (big attack): a ring of sand around the arena closes in; dash
  through the gap.
- Teaches: dodge, wait for the window, the first 1-key strike.

**Wind noble — Trial 2.** Fast, moves around the edges, hard to reach.
- Attack 1 — *gust*: a wide push that shoves Iset away (no damage near walls = damage).
- Attack 2 — *blades*: thin fast wind cuts in a fan.
- Attack 3 — *cyclone* (big attack): pulls Iset toward the centre while blades fly.
- Iset's **sand wall** blocks blades and holds her in place against gusts — the way to get close.
  A gust that slams into her wall bounces back and **stuns** the wind noble (opens a window).
- Point order: cyclone → blades → gust, so the gust (which the wall counters) lasts to the end.

**Cassian — Trial 3 (fire).** Uses `cassian.gd` (rewritten on the Boss base).
- Attack 1 — *fireball* (as today). Attack 2 — *fire line*: floor burns in a line. Attack 3 —
  *firestorm burst* (big attack).
- Iset's **wind push** sends his fireballs back at him (**stun → window**) and blows out fire lines;
  the **sand wall** gives cover.
- Point order: fire line → firestorm burst → fireball, so the fireball (which wind push counters)
  lasts to the end. The key test is hardest here (0.6 s, 3-key final point).
- Win → straight into the existing finale (helmet breaks). *(Builder's call, see §5.6.)*

### 5.6 Absorbing (and keeping the secret)

- After the last point closes: short freeze, the noble's colour (gold / teal / red) flows from the
  noble into Iset, 1–2 s, then the win bark.
- Nobody sees her face (helmet), so the crowd and announcer read it as "Darius beat him". Iset's
  inner line hints she *felt* something. Kassian becomes suspicious after Trial 2 (fits his current
  lines).
- From then on she has the ability (saved on `Game`, so restarting a trial keeps earlier powers).
- **Cassian is different (builder's call):** when his 3rd point closes, his fire has nowhere to go
  and bursts out of him uncontrolled. That burst is the explosion that breaks Iset's helmet
  (the existing `finale_reveal` line "Дэлбэрэлт Исетийн дуулгыг хагалав" already says this), and the
  firestorm she absorbs in the finale is this runaway fire. So Cassian skips the in-duel absorb
  step; the finale is his absorb. The Boss base makes the absorb step optional.

### 5.6b Dying mid-duel (builder's call)

Points already closed **stay closed** after a death (stored on `Game` with the powers); the boss
restarts at the next open point with full hearts for Iset. Dying costs time, not the whole fight —
this protects against the "cannot be finished" anti-goal on Cassian's 3-key, 0.6 s last point.

### 5.7 What is removed

Scripts/scenes: `hound`, `hunter`, `stone`, `lure`, `lever`, `gate`, `noise`, `jar`, the rubble pickup
in `player.gd`, `throw`/`interact` input actions, the HUD stone counter, `trial_pit`/`trial_maze`
logic and their tests (`test_pit`, `test_maze`, `test_ring` are replaced by duel tests). Unused art
can stay in `assets/` for now. **Exception:** the `interact` action (E) is *not* deleted — the
finale's hold-E (`scripts/finale.gd`) and `tests/test_setup.gd` use it. It is renamed/reused for
wind push.

## 6. Left for the author (blocks text and art, not code)

- **All dialogue for the three duels and the two camps** — current lines talk about stones and traps.
  New barks needed per duel: start, each point closed (optional), absorb/win, plus camp scenes where
  Ibra teaches the points. Written by the author (Mongolian); the builder uses placeholders.
- **Names**: the sand noble, the wind noble, their houses; new trial names (НҮХ / ХАРАНХУЙ ТӨӨРДӨГ no
  longer fit); the skill's name.
- **Art**: sprites (8-frame strip) + 32×32 portraits for the two new nobles. Until then the builder
  uses tinted existing sprites as placeholders.

## 7. Left to the builder

- Exact numbers (speeds, window lengths, damage, slow-motion amount) — the values above are starting
  points; tune by playing.
- Arena maps for the three duels (open arenas, a few pillars).
- How the point and the key are drawn (glow, key letter in a box), sounds.
- Boss state machine details, file names beyond those named here.
- Order of work; a good first slice is: strike prompt → Boss base → Sand noble → Trial 1 playable.
