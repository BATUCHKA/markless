# Elemental Duels Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the three trap/stealth trials with three duels (Sand noble, Wind noble, Cassian) won by
striking a boss's points through a key-press test, with each win giving Iset that element's power.

**Architecture:** A `StrikePrompt` node (key-press test, no boss knowledge) and a `Boss` base class
(points, windows, strike, absorb, persistence) are shared; each boss script only defines its attacks.
A shared `Projectile`, `HazardLine` and `RingWave` cover all element attacks. One `Duel` trial script
(extends the existing `Trial`) is configured per scene. Powers are derived from the chapter index.

**Tech Stack:** Godot 4 (GDScript), headless test runner `tests/run.sh`, Python tool untouched.

**Spec:** `docs/superpowers/specs/2026-12-11-elemental-duels-design.md`

## Global Constraints

- Screen 320×180, 16×16 tiles, keyboard only. Move = WASD **and** arrows; dash = SPACE; dialogue = SPACE/Enter.
- Strike = **J**. Prompt keys = **J, K, L, I** only. Sand wall = **Q**. Wind push = **E** (input action stays named `interact`; the finale's hold-E reads it).
- Iset `MAX_HP = 3`. Failed strike = −1 heart + knockback.
- Window after big attack / stun: **2.0 s**. Slow motion during prompt: `Engine.time_scale = 0.3`.
- Prompt length: point 1 = 1 key, point 2 = 2 keys, point 3 = 3 keys. Time per key: sand **1.0**, wind **0.8**, fire **0.6** s.
- 3 points per boss; closing order — Sand: shot → spikes → storm; Wind: cyclone → blades → gust; Cassian: fire_line → burst → fireball.
- Sand wall: 1 tile, lasts **3.0 s**, cooldown **4.0 s**, one at a time. Wind push cooldown **2.0 s**.
- A power may only *open* a window (stun); closing a point is always the strike test.
- Closed points survive death/restart of the same trial; reset when the chapter changes or a new game starts.
- Cassian does not absorb in his duel: his defeat goes to the existing finale unchanged.
- Player-facing text is Mongolian. New lines are placeholders marked `# TODO(author)`; the author rewrites them.
- Every test file ends with `TestUtil.done(self)`; a test passes only if it prints `DONE` and no `FAIL`/`ERROR`.
- **Expected temporary failure:** from Task 2 until Task 8, `tests/test_smoke.gd` fails for the chapters whose scene does not exist yet (`trial_sand.tscn` until Task 7, `trial_wind.tscn` until Task 8). Any other smoke failure is a real bug.
- Do not touch the author's uncommitted text in `scripts/story.gd` other than the bark keys this plan names.

## Review Focus

1. **Slow motion stuck on** — prompt ends by death, pause-menu restart, scene change or the boss being freed while `time_scale` is 0.3 → time must return to 1.0. (Task 1 test `time scale restored when the prompt is freed mid-test`.)
2. **Pressing J with no open window or too far** → nothing happens, no heart lost. (Task 5 test `strike outside a window does nothing`.)
3. **Moving or dashing during the prompt** (WASD/arrows/SPACE) must not count as a wrong key. (Task 1 test `non-prompt keys are ignored`.)
4. **Pause menu during the prompt** → the timer must not run while paused. (Task 1 test `timer does not run while the tree is paused`.)
5. **Skipping chapters with the pause menu's N** (demo mode) → Iset still has the powers of the trials she skipped, and closed points do not leak into the next duel. (Task 2 tests `powers follow the chapter` and `next() clears duel points`.)

---

## File Structure

| File | Responsibility |
|---|---|
| `scripts/strike_prompt.gd` (new, `class_name StrikePrompt`) | Key sequence, timer, slow motion, on-screen keys. Signals `succeeded`, `failed`. |
| `scripts/boss.gd` (new, `class_name Boss`) | Points, window, strike start, success/fail, anger, absorb, `Game.duel_points`, attack loop calling `_perform()`. |
| `scripts/projectile.gd` (new, `class_name Projectile`; replaces `fireball.gd`) | Straight-flying shot: damage or push, blocked by walls and sand walls, reflectable, can stun its source. |
| `scripts/hazard_line.gd` (new) | A line of floor tiles: warning, then hurt; can be extinguished. Sand spikes and fire line. |
| `scripts/ring_wave.gd` (new) | A ring that closes in (sandstorm) or grows out (fire burst) with one gap. |
| `scripts/sand_wall.gd` (new) | Iset's wall: blocks bodies, projectiles and wind; lives 3 s. |
| `scripts/boss_sand.gd`, `scenes/boss_sand.tscn` (new) | Sand noble attacks. |
| `scripts/boss_wind.gd`, `scenes/boss_wind.tscn` (new) | Wind noble attacks (gust, blades, cyclone). |
| `scripts/cassian.gd` (rewrite on `Boss`), `scenes/cassian.tscn` | Cassian attacks. |
| `scripts/duel.gd` (new, extends `Trial`) | One script for all three duel scenes: map, boss, barks, objective. |
| `scenes/trial_sand.tscn`, `scenes/trial_wind.tscn` (new), `scenes/trial_ring.tscn` (rewired) | The three duels. |
| `scripts/player.gd` (modify) | Remove stones/throw/rubble/levers; add dash i-frames, strike, sand wall, wind push. |
| `scripts/game.gd` (modify) | New chapter list, `powers()`, `duel_points`. |
| `scripts/hud.gd`, `scenes/hud.tscn` (modify) | Remove stone counter. |
| `scripts/story.gd`, `scripts/cast.gd`, `docs/texts.md` (modify) | New bark keys and the two new nobles. |
| Deleted at the end | `hound`, `hunter`, `stone`, `lure`, `lever`, `gate`, `noise`, `jar`, `fireball`, `trial_pit`, `trial_maze` (scripts, scenes, tests), `tools/bot_ring.gd`. |

---

### Task 1: Strike prompt

**Files:**
- Create: `scripts/strike_prompt.gd`
- Test: `tests/test_strike.gd`

**Interfaces:**
- Produces: `class_name StrikePrompt extends Node`
  - `signal succeeded`, `signal failed`
  - `const KEYS := ["J", "K", "L", "I"]`, `const SLOW := 0.3`
  - `var sequence: Array[String]`, `var index: int`, `var time_left: float`, `var active: bool`
  - `func start(length: int, time_per_key: float, rng_seed: int = -1) -> void` — builds a random sequence (seeded when `rng_seed >= 0`), sets `Engine.time_scale = SLOW`, shows the keys.
  - `func press(key: String) -> void` — right key advances (resets `time_left` to `time_per_key`), last right key → `succeeded`; any other of `KEYS` → `failed`; anything else ignored.
  - `func tick(real_delta: float) -> void` — counts down; at 0 → `failed`.
  - Ending (either way) sets `active = false`, `Engine.time_scale = 1.0`, hides the keys.

- [ ] **Step 1: Write the failing test** `tests/test_strike.gd` (extends SceneTree, adds a `StrikePrompt` to `root`):

```gdscript
var p := StrikePrompt.new(); root.add_child(p)
var ok := 0; var bad := 0
p.succeeded.connect(func(): ok += 1); p.failed.connect(func(): bad += 1)
p.start(1, 1.0, 7)
TestUtil.check(p.sequence.size() == 1 and StrikePrompt.KEYS.has(p.sequence[0]), "1-key prompt uses J/K/L/I")
TestUtil.check(is_equal_approx(Engine.time_scale, 0.3), "slow motion while the prompt shows")
p.press(p.sequence[0])
TestUtil.check(ok == 1 and bad == 0 and not p.active, "right key -> success")
TestUtil.check(Engine.time_scale == 1.0, "time scale restored after success")
p.start(3, 1.0, 7)
p.press(p.sequence[0]); p.press(p.sequence[1])
TestUtil.check(ok == 1 and p.index == 2, "3 keys: two right presses are not yet a success")
p.press(p.sequence[2])
TestUtil.check(ok == 2, "3 right keys -> success")
p.start(2, 1.0, 7)
p.press("K" if p.sequence[0] != "K" else "J")
TestUtil.check(bad == 1 and not p.active, "wrong key -> fail")
p.start(1, 0.8, 7); p.tick(0.5)
TestUtil.check(bad == 1, "not failed before the time runs out")
p.tick(0.31)
TestUtil.check(bad == 2 and Engine.time_scale == 1.0, "too slow -> fail, time restored")
p.start(1, 1.0, 7); p.press("W"); p.press("SPACE"); p.press("UP")
TestUtil.check(p.active and bad == 2, "non-prompt keys are ignored")
paused = true; await process_frame; await process_frame; paused = false
TestUtil.check(p.time_left > 0.99, "timer does not run while the tree is paused")
p.queue_free(); await process_frame
TestUtil.check(Engine.time_scale == 1.0, "time scale restored when the prompt is freed mid-test")
```

- [ ] **Step 2: Run** `tests/run.sh tests/test_strike.gd` — Expected: FAIL / ERROR (`StrikePrompt` not found).
- [ ] **Step 3: Implement** `scripts/strike_prompt.gd`. `_process(delta)` calls `tick(delta / Engine.time_scale)` while active (real seconds). `_unhandled_input` maps physical keys J/K/L/I to `press()` and marks the event handled; other keys untouched. `_exit_tree` restores `Engine.time_scale = 1.0`. Display: a `CanvasLayer` (layer 9) with a `Label` showing the remaining keys, e.g. `[K] L I`, centred above the HUD; drawing details are the implementer's call.
- [ ] **Step 4: Run** `tests/run.sh tests/test_strike.gd` — Expected: all PASS, `DONE`.
- [ ] **Step 5: Commit** `git add scripts/strike_prompt.gd tests/test_strike.gd && git commit -m "Add StrikePrompt: random J/K/L/I key test with slow motion"`

---

### Task 2: Game progress — chapters, powers, duel points

**Files:**
- Modify: `scripts/game.gd`
- Test: `tests/test_game.gd`

**Interfaces:**
- Produces on autoload `Game`:
  - `CHAPTERS` = prologue, `res://scenes/trial_sand.tscn`, camp1, `res://scenes/trial_wind.tscn`, camp2, `res://scenes/trial_ring.tscn`, finale, finale_truth, epilogue, credits.
  - `func powers() -> Array[String]` — `"sand"` once `index` is past `trial_sand`, `"wind"` once past `trial_wind` (derived from `index`, no stored state).
  - `var duel_points := 0` — cleared by `start_new()` and `next()`, kept by `restart()`.

- [ ] **Step 1: Update the test.** Replace the Pit/Maze checks in `tests/test_game.gd` with:

```gdscript
TestUtil.check(game.current_scene_path() == "res://scenes/trial_sand.tscn", "chapter 1 is the Sand duel")
TestUtil.check(game.powers().is_empty(), "no powers in the first duel")
game.duel_points = 2; game.restart()
TestUtil.check(game.duel_points == 2, "restart keeps closed points")
game.next()
TestUtil.check(game.duel_points == 0, "next() clears duel points")
game.next()  # trial_wind
TestUtil.check(game.powers() == ["sand"], "powers follow the chapter: sand in the wind duel")
game.next(); game.next()  # trial_ring
TestUtil.check(game.powers() == ["sand", "wind"], "powers follow the chapter: sand + wind vs Cassian")
game.start_new()
TestUtil.check(game.duel_points == 0 and game.powers().is_empty(), "new game: no points, no powers")
TestUtil.check(game.CHAPTERS.has("res://scenes/trial_wind.tscn") and game.CHAPTERS.has("res://scenes/trial_ring.tscn"), "all three duels are in the game")
```

- [ ] **Step 2: Run** `tests/run.sh tests/test_game.gd` — Expected: FAIL (wrong chapter, no `powers`).
- [ ] **Step 3: Implement** the chapter list, `powers()` (compare `index` with `CHAPTERS.find(...)`), `duel_points`. The scenes `trial_sand.tscn`/`trial_wind.tscn` do not exist yet; `dry_run` tests do not load them.
- [ ] **Step 4: Run** `tests/run.sh tests/test_game.gd` — Expected: all PASS. (`test_smoke.gd` now fails on the two missing duel scenes — expected, see Global Constraints.)
- [ ] **Step 5: Commit** `git commit -am "Game: duel chapter order, powers from chapter, duel points survive restart"`

---

### Task 3: Projectile (replaces fireball)

**Files:**
- Create: `scripts/projectile.gd`
- Modify: `scripts/finale.gd` only if it references `fireball.gd` (it uses only the texture — leave it).
- Test: `tests/test_projectile.gd`

**Interfaces:**
- Produces: `class_name Projectile extends Node2D`, in group `"projectiles"`.
  - Vars: `arena: Arena`, `dir: Vector2`, `speed := 110.0`, `damage := 1`, `push := 0.0` (px knockback on hit; push-only shots use `damage = 0`), `texture: Texture2D` (3-frame strip), `tint := Color.WHITE`, `source: Node` (the boss), `stun_source_on_block := false`, `reflected := false`.
  - `func launch(from: Vector2, direction: Vector2) -> void`
  - `func reflect() -> void` — reverses `dir`, sets `reflected = true`.
  - Each frame: dies on an arena wall (`arena.blocks_sight`); within 10 px of a node in group `"sand_walls"` → if `stun_source_on_block` and `source` is valid → `source.stun()`; dies. If `reflected`: within 10 px of a node in group `"bosses"` → `boss.stun()`, dies (never hurts the boss). Else within 7 px of the player → `player.hurt(damage)` if `damage > 0`, `player.knock(dir * push)` if `push > 0`, dies.
- Consumes: `player.knock(offset: Vector2)` — added in Task 4; until then the test only uses `damage`.

- [ ] **Step 1: Write the failing test** (small arena like `test_ring.gd`'s `SMALL`; stub boss = a `Node2D` in group `"bosses"` with `var stunned := 0` and `func stun(): stunned += 1`):
  - `"a projectile hurts the player"` — hp 3 → 2.
  - `"a projectile dies on a wall"` — fired into a wall: `is_instance_valid(p) == false` after 60 frames.
  - `"a reflected projectile stuns the boss, does not hurt it"` — `stunned == 1`.
  - `"a sand wall stops a projectile"` — a `Node2D` in group `"sand_walls"` in the path: player hp unchanged.
  - `"a blocked gust stuns its source"` — `stun_source_on_block = true`, `source = stub`: `stunned` +1.
- [ ] **Step 2: Run** `tests/run.sh tests/test_projectile.gd` — Expected: ERROR (`Projectile` not found).
- [ ] **Step 3: Implement** `scripts/projectile.gd` from `fireball.gd` (same movement/animation), plus the rules above. Change `cassian.gd`'s `FIREBALL` preload to `projectile.gd` with `texture = preload("res://assets/dungeon/fireball.png")` so the old ring still runs until Task 9. Delete `scripts/fireball.gd` (+ `.uid`).
- [ ] **Step 4: Run** `tests/run.sh tests/test_projectile.gd` and `tests/run_all.sh` — Expected: new test PASS; no new failures elsewhere (the known `story.gd` line-length FAIL from the author's edits may remain).
- [ ] **Step 5: Commit** `git commit -am "Projectile: shared shot with reflect, sand-wall block and stun"` (add the new files).

---

### Task 4: Player rework — strike, sand wall, wind push, dash i-frames

**Files:**
- Create: `scripts/sand_wall.gd`
- Modify: `scripts/player.gd`, `scripts/hud.gd`, `scenes/hud.tscn`, `project.godot` (input map), `tests/test_player.gd`, `tests/test_setup.gd`

**Interfaces:**
- Consumes: `Game.powers()` (Task 2), `Projectile.reflect()` (Task 3).
- Produces on the player:
  - Removed: `stones`, `MAX_STONES`, `START_STONES`, `THROW_RANGE`, `can_throw`, `throw_at`, `_check_rubble`, `_interact`, `STONE_SCENE`.
  - `const STRIKE_RANGE := 20.0`, `const WALL_COOLDOWN := 4.0`, `const PUSH_COOLDOWN := 2.0`, `const PUSH_RANGE := 40.0`
  - `var powers: Array[String]` (set from `Game.powers()` in `_ready`; tests may overwrite)
  - `func strike() -> bool` — nearest node in group `"bosses"`; returns `boss.try_strike(self)`; false if none.
  - `func use_sand_wall() -> bool` — needs `"sand"` and cooldown 0; spawns a `SandWall` one tile in front (`facing`), frees the previous one; false otherwise.
  - `func use_wind_push() -> bool` — needs `"wind"` and cooldown 0; calls `reflect()` on every `"projectiles"` node within `PUSH_RANGE` in front (dot(facing, to) > 0) and `extinguish()` on every `"hazards"` node within `PUSH_RANGE` that has it.
  - `func knock(offset: Vector2) -> void` — moves the player by `offset` with `move_and_collide` (never into walls).
  - `dash()` also sets `invulnerable_time = maxf(invulnerable_time, DASH_TIME)`.
  - Input: `strike` → `strike()`, `sand_wall` → `use_sand_wall()`, `interact` → `use_wind_push()`.
- `class_name SandWall extends StaticBody2D`, group `"sand_walls"`, `const LIFETIME := 3.0`, 16×16 collision, frees itself after `LIFETIME`. Placeholder look: `wall_mid.png` tinted `Color(1, 0.85, 0.55)`.
- Input map: remove `throw`; add `strike` = J, `sand_wall` = Q; keep `interact` = E.
- HUD: remove `Bar/RockIcon`, `Bar/Stones`, `show_stones()`.

- [ ] **Step 1: Update tests.**
  - `test_setup.gd`: action list becomes `move_up, move_down, move_left, move_right, dash, strike, sand_wall, interact, advance, pause`; add `TestUtil.check(not InputMap.has_action("throw"), "no throw action any more")`.
  - `test_player.gd`: drop all stone/rubble/throw checks and the HUD stone check; add:

```gdscript
TestUtil.check(player.hp == 3, "player starts with 3 HP")
player.powers = []
TestUtil.check(not player.use_sand_wall(), "no sand wall before absorbing sand")
player.powers = ["sand"]
TestUtil.check(player.use_sand_wall(), "sand wall after absorbing sand")
await process_frame
TestUtil.check(get_nodes_in_group("sand_walls").size() == 1, "one sand wall stands")
TestUtil.check(not player.use_sand_wall(), "sand wall has a cooldown")
await TestUtil.frames(self, 200)   # > 3 s at 60 fps
TestUtil.check(get_nodes_in_group("sand_walls").is_empty(), "sand wall crumbles after 3 s")
player.dash(Vector2.RIGHT); player.hurt(1)
TestUtil.check(player.hp == 3, "dashing makes her briefly untouchable")
TestUtil.check(not player.strike(), "strike with no boss around does nothing")
player.powers = ["sand", "wind"]
var shot := Projectile.new(); shot.arena = arena; world.add_child(shot)
shot.launch(player.global_position + player.facing * 30.0, -player.facing)
TestUtil.check(player.use_wind_push() and shot.reflected, "wind push sends a shot back")
```
- [ ] **Step 2: Run** `tests/run.sh tests/test_player.gd` and `tests/run.sh tests/test_setup.gd` — Expected: FAIL.
- [ ] **Step 3: Implement** the player, `SandWall`, HUD and input-map changes above. Old trial scripts that call `throw_at`/`show_stones`/`can_throw` (`trial_pit.gd`, `trial_maze.gd`, `trial_ring.gd`) and their tests break here — delete `trial_pit`/`trial_maze` scripts, scenes and tests now (`test_pit.gd`, `test_maze.gd`), and in `trial_ring.gd` just remove the two lines `hud.show_stones(false)` and `player.can_throw = false` and the `throw_at` check in `test_ring.gd` (Cassian's duel is replaced in Task 9). Also delete `stone`, `lure`, `noise`, `lever`, `gate`, `hound`, `hunter` scripts/scenes that are now unused.
- [ ] **Step 4: Run** `tests/run_all.sh` — Expected: all PASS except the known `story.gd` line-length FAIL (if the author's lines are still long). `test_smoke.gd` fails only on the missing `trial_sand`/`trial_wind` chapters.
- [ ] **Step 5: Commit** `git add -A scripts scenes tests project.godot && git commit -m "Player: strike, sand wall, wind push, dash i-frames; remove stones and trap trials"`

---

### Task 5: Boss base

**Files:**
- Create: `scripts/boss.gd`
- Test: `tests/test_boss.gd`

**Interfaces:**
- Consumes: `StrikePrompt` (Task 1), `Game.duel_points` (Task 2), `player.hurt/knock` (Task 4).
- Produces: `class_name Boss extends CharacterBody2D`, group `"bosses"`.
  - `signal point_closed(points: int)`, `signal strike_failed`, `signal window_opened`, `signal defeated`
  - `const POINTS := 3`, `const WINDOW_TIME := 2.0`, `const KNOCKBACK := 40.0`, `const ABSORB_TIME := 1.5`, `const ANGER_PER_POINT := 0.25`
  - Per-boss vars (subclasses set in `_init`/`_ready`): `key_time: float`, `absorbs := true`, `colour: Color` (absorb flow), `attack_order: Array[String]` (closing order), `strength: Array[String]` (strongest first).
  - State: `points_closed: int` (starts at `Game.duel_points`), `window_left: float`, `prompt: StrikePrompt` (child), `arena: Arena`.
  - `func is_blocked(attack: String) -> bool` — `attack_order.find(attack) < points_closed`.
  - `func big_attack() -> String` — first of `strength` not blocked; `""` if all blocked.
  - `func cooldown_scale() -> float` — `1.0 / (1.0 + ANGER_PER_POINT * points_closed)`.
  - `func open_window() -> void` / `func stun() -> void` (same thing) — `window_left = WINDOW_TIME`, point glow on, `window_opened`. Ignored while beaten.
  - `func try_strike(player) -> bool` — only if `window_left > 0`, not prompting, not beaten, and distance ≤ `player.STRIKE_RANGE`; starts `prompt.start(points_closed + 1, key_time)`; true if started.
  - Prompt success → `points_closed += 1`, `Game.duel_points = points_closed`, `point_closed`, window ends. On the 3rd point: beaten; if `absorbs` → colour flows to the player for `ABSORB_TIME` then `defeated`; else `defeated` at once.
  - Prompt fail → `player.hurt(1)`, `player.knock((player.global_position - global_position).normalized() * KNOCKBACK)`, window ends, `strike_failed`.
  - Attack loop in `_physics_process`: no attacks while window open, prompting or beaten; otherwise counts down a cooldown and calls the virtual `func _perform(attack: String) -> float` (returns the attack's duration) for the next unblocked attack in its own rotation; when the attack just performed was `big_attack()`, call `open_window()` after its duration. Subclasses override `_perform` and `_move(delta)`.

- [ ] **Step 1: Write the failing test** `tests/test_boss.gd`: a tiny subclass in the test file (`extends Boss`, `attack_order = ["a","b","c"]`, `strength = ["c","b","a"]`, `key_time = 1.0`, `_perform` records names and returns 0.1), player from `player.tscn`, both physics off. Checks:
  - `"strike outside a window does nothing"` — `try_strike` false, hp 3.
  - `"strike too far away does nothing"` — window open, player 60 px away: false.
  - `"first point needs 1 key"` — `boss.prompt.sequence.size() == 1`; press it → `points_closed == 1`, `Game.duel_points == 1`, `is_blocked("a")`.
  - `"second point needs 2 keys"`.
  - `"a failed strike costs a heart and pushes her away"` — press a wrong key: hp 2, distance grew, `window_left == 0`, `points_closed` unchanged.
  - `"big attack is the strongest still unblocked"` — `big_attack() == "c"`; after closing "a","b" still `"c"`.
  - `"angrier after each point"` — `cooldown_scale()` < 1.0 after one point.
  - `"stun opens a window"` — `stun()` → `window_left == 2.0`.
  - `"closed points survive a restart"` — `Game.duel_points = 2`, new boss instance → `points_closed == 2`.
  - `"third point -> defeated (after absorb)"` — `defeated` fires once; with `absorbs = false` it fires without waiting.
- [ ] **Step 2: Run** `tests/run.sh tests/test_boss.gd` — Expected: ERROR.
- [ ] **Step 3: Implement** `scripts/boss.gd` as above. Glow: modulate the sprite brighter in `colour` while the window is open; absorb: a few tinted `Sprite2D` dots tweened from boss to player. Visual details are the implementer's call.
- [ ] **Step 4: Run** `tests/run.sh tests/test_boss.gd` — Expected: all PASS.
- [ ] **Step 5: Commit** `git add scripts/boss.gd tests/test_boss.gd && git commit -m "Boss base: points, windows, strike test, anger, absorb, persistence"`

---

### Task 6: Area hazards — line and ring

**Files:**
- Create: `scripts/hazard_line.gd`, `scripts/ring_wave.gd`
- Test: `tests/test_hazards.gd`

**Interfaces:**
- `class_name HazardLine extends Node2D`, group `"hazards"`.
  - `func setup(arena: Arena, cells: Array[Vector2i], tint: Color, warn := 0.6, active := 0.6, can_extinguish := false) -> void`
  - Warning phase: tiles drawn faint (no damage). Active phase: player on any of the cells → `hurt(1)` (once per line). Then frees itself.
  - `func extinguish() -> void` — if `can_extinguish`, frees immediately.
  - `static func cells_toward(arena: Arena, from: Vector2, to: Vector2, length: int) -> Array[Vector2i]` — floor cells on the straight line from `from` toward `to`, stopping at walls.
- `class_name RingWave extends Node2D`
  - `func setup(centre: Vector2, start_radius: float, end_radius: float, duration: float, gap_angle: float, gap_width := 0.6, tint := Color.WHITE) -> void` (closing when `end < start`).
  - Each frame: if the ring passes the player's distance from `centre` (within 6 px) and the player's angle is outside the gap → `hurt(1)` once. Dash i-frames make it passable.

- [ ] **Step 1: Write the failing test:**
  - `"a hazard line only hurts after its warning"` — player on a cell: hp 3 during warn, 2 after.
  - `"a hazard line hurts once"` — still 2 at the end.
  - `"a fire line can be blown out"` — `can_extinguish = true`, `extinguish()` → freed; with false → still there.
  - `"cells_toward stops at walls"`.
  - `"a closing ring hurts outside the gap"`, `"standing in the gap is safe"`, `"dashing through the ring is safe"`.
- [ ] **Step 2: Run** — Expected: ERROR.
- [ ] **Step 3: Implement** both scripts (draw with `_draw()`: tinted rects / arc segments; implementer's call on looks).
- [ ] **Step 4: Run** `tests/run.sh tests/test_hazards.gd` — Expected: all PASS.
- [ ] **Step 5: Commit** `git add scripts/hazard_line.gd scripts/ring_wave.gd tests/test_hazards.gd && git commit -m "Hazards: warning line and closing/opening ring"`

---

### Task 7: Sand noble duel — first playable slice

**Files:**
- Create: `scripts/boss_sand.gd`, `scenes/boss_sand.tscn`, `scripts/duel.gd`, `scenes/trial_sand.tscn`, `tests/test_duel_sand.gd`
- Modify: `scripts/story.gd` (bark keys), `scripts/cast.gd`, `tests/test_dialogue.gd` (bark list)

**Interfaces:**
- Consumes: Boss (5), Projectile (3), HazardLine/RingWave (6), Trial base.
- `boss_sand.gd`: `extends Boss`; `key_time = 1.0`, `colour = Color(0.89, 0.72, 0.29)`, `attack_order = ["shot", "spikes", "storm"]`, `strength = ["storm", "spikes", "shot"]`, base cooldown ~1.6 s × `cooldown_scale()`. Slow walk around the arena centre (≤ 25 px/s).
  - `shot`: `Projectile` with sand tint toward the player (speed 100, damage 1).
  - `spikes`: `HazardLine` along `cells_toward(boss → player, 8)`, sand tint, warn 0.6.
  - `storm`: `RingWave` closing from 150 to 0 px around the boss over 2.5 s, gap facing a random direction.
- `scenes/boss_sand.tscn`: same node layout as `cassian.tscn` (Shadow, Sprite with `hframes = 8`, 12×8 collision); placeholder sprite `darius.png` modulated `Color(1, 0.85, 0.5)`.
- `duel.gd`: `extends Trial`; exports `map: PackedStringArray`, `boss_scene: PackedScene`, `bark: String` (`"sand"`, `"wind"`, `"ring"`), `music: String`. `_ready`: music, `build_arena(map)`, `spawn_player()`, spawn boss at the `B` cell, objective `"Цэг: %d/3" % points_closed`, `_say(bark + "_start")`. `point_closed` → update objective. `defeated` → `win(bark + "_win")`.
- Story: delete `pit_start`, `pit_wave`, `pit_win`, `maze_start`, `maze_sabotage`, `maze_win`; add `sand_start`, `sand_win`, `wind_start`, `wind_win` with 2–3 placeholder lines each (speakers `Хөтлөгч`, `Исет`, the new noble), each marked `# TODO(author)`. Keep `ring_start`, `ring_win`; drop `ring_phase2`, `ring_phase3` in Task 9.
- Cast: add `"Элсний язгууртан"` and `"Салхины язгууртан"` (placeholder portraits `portrait_darius.png` / `portrait_seren.png`, bodies `darius.png` / `seren.png`). Names are placeholders for the author.
- Map: an open 20×11 arena (walls `#`, a few `c` columns, `P` bottom centre, `B` top centre).

- [ ] **Step 1: Write the failing test** `tests/test_duel_sand.gd` — instantiate `trial_sand.tscn` with `skip_dialogue = true` (like the old `test_pit.gd` did), `Game.dry_run = true`, `Game.duel_points = 0`. Checks:
  - `"the sand duel spawns Iset and the sand noble"`.
  - `"the sand noble's first attack is a sand shot"` — call `boss._perform("shot")`: one `"projectiles"` node exists.
  - `"spikes make a hazard line toward Iset"`.
  - `"the storm opens a window when it ends"` — `_perform("storm")`, wait its duration: `window_left > 0`.
  - `"three strikes win the duel"` — for each point: `open_window()`, put player 10 px away, `player.strike()`, press the shown keys → after the 3rd and `ABSORB_TIME`: trial `finished == true`.
  - `"dying keeps closed points"` — close 1 point, `trial._on_player_died()`: `Game.duel_points == 1`.
- [ ] **Step 2: Run** `tests/run.sh tests/test_duel_sand.gd` — Expected: ERROR (scene missing).
- [ ] **Step 3: Implement** the files above; update `tests/test_dialogue.gd`'s bark list to the new keys.
- [ ] **Step 4: Run** `tests/run_all.sh` — Expected: PASS (except the known line-length FAIL if the author's lines are still long, and the smoke check for `trial_wind`). **Then play it:** `tools/shot.sh res://scenes/trial_sand.tscn <scratch>/sand.png 400` and look at the screenshot; also run the game and fight once by hand to tune numbers.
- [ ] **Step 5: Commit** `git add -A scripts scenes tests && git commit -m "Trial 1: duel against the Sand noble"`

---

### Task 8: Wind noble duel

**Files:**
- Create: `scripts/boss_wind.gd`, `scenes/boss_wind.tscn`, `scenes/trial_wind.tscn`, `tests/test_duel_wind.gd`

**Interfaces:**
- Consumes: everything above; player's `"sand"` power.
- `boss_wind.gd`: `key_time = 0.8`, `colour = Color(0.25, 0.65, 0.63)`, `attack_order = ["cyclone", "blades", "gust"]`, `strength = ["cyclone", "gust", "blades"]`, fast (~55 px/s), keeps to the arena edges (≥ 80 px from Iset when possible).
  - `gust`: one wide `Projectile` (damage 0, `push = 48`, speed 90, `stun_source_on_block = true`, `source = self`, pale teal tint, drawn 3× wider).
  - `blades`: fan of 5 `Projectile`s (speed 150, damage 1) over ±0.5 rad.
  - `cyclone`: for 2.5 s pull the player toward the arena centre at 45 px/s (`player.knock(...)` per frame) **unless a `"sand_walls"` node is within 14 px of her**, while firing `blades` every 0.6 s.
- `scenes/boss_wind.tscn`: placeholder sprite `seren.png` modulated `Color(0.7, 1, 0.95)`.
- `scenes/trial_wind.tscn`: `duel.gd`, `bark = "wind"`, its own map (more columns), music `"tension"`.

- [ ] **Step 1: Write the failing test** `tests/test_duel_wind.gd`:
  - `"a gust pushes Iset without hurting her"`.
  - `"a gust into Iset's sand wall stuns the wind noble"` — `player.powers = ["sand"]`, wall between: `window_left > 0`.
  - `"the cyclone pulls Iset to the centre"` and `"a sand wall next to her holds her against the cyclone"`.
  - `"wind points use 0.8 s keys"` — `boss.prompt` started with `time_left == 0.8`.
  - `"three strikes win the wind duel"`.
- [ ] **Step 2: Run** — Expected: ERROR.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `tests/run_all.sh` — the smoke test now passes for every chapter; screenshot `trial_wind.tscn`; one hand-played fight.
- [ ] **Step 5: Commit** `git add -A scripts scenes tests && git commit -m "Trial 2: duel against the Wind noble"`

---

### Task 9: Cassian duel (fire) into the finale

**Files:**
- Modify: `scripts/cassian.gd` (rewrite), `scenes/cassian.tscn`, `scenes/trial_ring.tscn` (use `duel.gd`), `scripts/story.gd` (drop `ring_phase2/3`), `tests/test_ring.gd` (rewrite)
- Delete: `scripts/trial_ring.gd`, `scripts/jar.gd`, `tools/bot_ring.gd`

**Interfaces:**
- `cassian.gd`: `extends Boss`; `absorbs = false`; `key_time = 0.6`; `colour = Color(0.88, 0.3, 0.2)`; `attack_order = ["fire_line", "burst", "fireball"]`; `strength = ["burst", "fire_line", "fireball"]`; keeps the old keep-distance/strafe movement (`KEEP_DISTANCE = 70`).
  - `fireball`: `Projectile` with `fireball.png`, speed 110, damage 1 (3 in a fan once 2 points are closed).
  - `fire_line`: `HazardLine` toward Iset, red tint, `can_extinguish = true`.
  - `burst`: `RingWave` growing from 0 to 160 px around Cassian over 1.5 s, gap toward a random side.
- `trial_ring.tscn`: `duel.gd`, `bark = "ring"`, the old ring map without `J` flasks, music `"fight"`. `defeated` → `win("ring_win")` → `Game.next()` → existing finale.

- [ ] **Step 1: Rewrite `tests/test_ring.gd`:**
  - `"a fireball blown back stuns Cassian"` — `player.powers = ["sand","wind"]`, fireball between them, `use_wind_push()`, wait: `cassian.window_left > 0`.
  - `"wind blows out a fire line"`.
  - `"Cassian's points use 0.6 s keys and the last needs 3"`.
  - `"Cassian does not absorb: defeated right after the 3rd point"`.
  - `"beating Cassian leads to the finale"` — `Game.index` points at `finale.tscn` after the win (dry run).
- [ ] **Step 2: Run** `tests/run.sh tests/test_ring.gd` — Expected: FAIL.
- [ ] **Step 3: Implement**; delete the flask/bot files; remove `ring_phase2`/`ring_phase3` from `story.gd` and `test_dialogue.gd`.
- [ ] **Step 4: Run** `tests/run_all.sh` (incl. `test_finale.gd` unchanged); screenshot; one hand-played fight.
- [ ] **Step 5: Commit** `git add -A scripts scenes tests tools && git commit -m "Trial 3: Cassian duel on the Boss base; overload leads to the finale"`

---

### Task 10: Clean-up and docs

**Files:**
- Modify: `scripts/arena.gd` (legend: drop `S R p G L H O E` if no map uses them — keep the code paths only if a map still uses them), `scenes/title.tscn`/`README.md` controls text, `docs/texts.md` (new bark keys, controls), `docs/devlog.md` (one entry: why the trials changed), `scripts/player.gd` doc comment ("Iset. She strikes points…").
- Delete any asset `.png` no longer referenced only if the author agrees — **leave assets in place** by default.

- [ ] **Step 1:** `grep -rn "stone\|lever\|hound\|hunter\|pit_\|maze_\|throw" scripts scenes tests` — Expected: no hits except comments that are updated in this task.
- [ ] **Step 2:** Update the docs/controls text listed above (controls: WASD/arrows move, SPACE dash, J strike, J/K/L/I key test, Q sand wall, E wind push).
- [ ] **Step 3: Run** `tests/run_all.sh` — Expected: `failing files: 0`, or only the known author line-length FAIL; report it if it remains.
- [ ] **Step 4:** Screenshots of the three duels with `tools/shot.sh`; look at each.
- [ ] **Step 5: Commit** `git add -A && git commit -m "Clean up after the duel redesign: docs, controls, legend"`
