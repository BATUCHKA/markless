extends SceneTree
## Run: tests/run.sh tests/test_boss.gd
## The shared boss: points, open windows, the strike test, anger, absorbing, persistence.

const SMALL := [
	"####################",
	"#..................#",
	"#..................#",
	"#..................#",
	"####################",
]

class TestBoss extends Boss:
	var performed: Array[String] = []
	func _init() -> void:
		attack_order = ["a", "b", "c"]
		strength = ["c", "b", "a"]
		attack_cooldown = 0.2
	func _perform(attack: String) -> float:
		performed.append(attack)
		return 0.1

var arena
var world: Node2D
var player
var defeated := 0

func _initialize() -> void:
	var game = root.get_node("Game")
	game.dry_run = true
	game.duel_points = 0
	world = Node2D.new()
	root.add_child(world)
	arena = load("res://scripts/arena.gd").new()
	world.add_child(arena)
	arena.build(PackedStringArray(SMALL))
	player = load("res://scenes/player.tscn").instantiate()
	player.arena = arena
	world.add_child(player)
	var boss := _boss()
	await process_frame
	player.set_physics_process(false)
	boss.set_physics_process(false)
	player.global_position = arena.cell_center(Vector2i(5, 2))
	boss.global_position = arena.cell_center(Vector2i(6, 2))

	boss.prompt.cancel()   # both stood at (0, 0) for the first frame: the auto strike fired
	boss.daze_left = 1.0
	TestUtil.check(not boss.try_strike(player) and player.hp == 3, "no strike while he is already dazed")
	boss.daze_left = 0.0
	TestUtil.check(boss.try_strike(player), "close enough: a strike works any time (no tired window needed)")
	boss.prompt.cancel()
	player.global_position = arena.cell_center(Vector2i(2, 2))
	TestUtil.check(not boss.try_strike(player), "strike too far away does nothing")
	player.global_position = arena.cell_center(Vector2i(5, 2))

	boss._cooldown_left = 0.0   # about to attack when she strikes
	TestUtil.check(boss.try_strike(player) and boss.prompt.needed == Boss.MASH_BASE, "first point: %d presses" % Boss.MASH_BASE)
	for k in boss.prompt.needed:
		boss.prompt.press()
	TestUtil.check(boss.points_closed == 1 and game.duel_points == 1 and boss.is_blocked("a"), "a right key closes point 1 and blocks attack a")
	TestUtil.check(is_equal_approx(boss.daze_left, Boss.DAZE_TIME) and is_equal_approx(Boss.DAZE_TIME, 0.6), "a struck point stuns him briefly (no free hits for long)")
	TestUtil.check(boss._cooldown_left >= boss.current_cooldown() - 0.01, "after the stun he waits a full pause before attacking again (no instant blink / attack)")
	boss.daze_left = 0.0
	TestUtil.check(boss.cooldown_scale() < 1.0, "angrier after each point")

	boss.open_window()
	boss.try_strike(player)
	TestUtil.check(boss.prompt.needed == Boss.MASH_BASE + Boss.MASH_PER_POINT, "second point needs more presses")
	var dist_before: float = player.global_position.distance_to(boss.global_position)
	boss.prompt.tick(99.0)   # too slow: fails
	TestUtil.check(player.hp == 2, "a failed strike costs a heart (hp %d)" % player.hp)
	TestUtil.check(player.global_position.distance_to(boss.global_position) > dist_before, "a failed strike pushes her away")
	TestUtil.check(boss.points_closed == 1 and boss.daze_left == 0.0, "a failed strike closes nothing and does not stun him")
	player.global_position = boss.global_position + Vector2(10, 0)
	TestUtil.check(not boss.try_strike(player), "right after a failed strike she must wait a moment")
	boss.strike_cooldown_left = 0.0

	TestUtil.check(boss.big_attack() == "c", "big attack is the strongest still unblocked")
	boss.stun()
	TestUtil.check(boss.window_left > 0.0 and boss.window_left <= Boss.FLINCH_TIME, "a skill / reflected hit only makes him flinch briefly")
	boss.window_left = 0.0

	# Closed points survive a restart of the same duel.
	game.duel_points = 2
	var again := _boss()
	await process_frame
	TestUtil.check(again.points_closed == 2 and again.is_blocked("b"), "closed points survive a restart")
	TestUtil.check(again.big_attack() == "c", "big attack skips blocked ones")
	again.queue_free()

	# The boss attacks on its own, one attack after another: no tired pause.
	boss.points_closed = 0
	boss.daze_left = 0.0
	boss.set_physics_process(true)
	player.global_position = arena.cell_center(Vector2i(15, 2))
	var saw_window := false
	for i in 240:
		await physics_frame
		saw_window = saw_window or boss.window_left > 0.0
		if boss.performed.size() >= 2:
			break
	TestUtil.check(boss.performed.size() >= 2, "the boss attacks again and again on its own (%s)" % [boss.performed])
	TestUtil.check(not saw_window, "his attacks do not leave him standing tired")
	# Walking up to the mage starts the key test by itself.
	player.global_position = boss.global_position + Vector2(player.STRIKE_RANGE - 4.0, 0)
	await physics_frame
	await physics_frame
	TestUtil.check(boss.prompt.active, "coming close to an open mage starts the key test (no J needed)")
	boss.prompt.cancel()
	boss.window_left = 0.0
	player.global_position = arena.cell_center(Vector2i(15, 2))
	boss.set_physics_process(false)
	TestUtil.check(boss.performed.size() >= 1 and not boss.performed.has("") , "never performs an empty attack")

	# Last strike (HP 2 left) -> absorb -> defeated.
	boss.points_closed = 2
	boss.hp = Boss.POINT_DAMAGE
	boss.defeated.connect(func(): defeated += 1)
	boss.open_window()
	player.global_position = arena.cell_center(Vector2i(5, 2))
	boss.try_strike(player)
	TestUtil.check(boss.prompt.needed == Boss.MASH_BASE + 2 * Boss.MASH_PER_POINT, "third point needs even more presses")
	for k in boss.prompt.needed:
		boss.prompt.press()
	TestUtil.check(boss.beaten and defeated == 0, "the absorb plays before defeated")
	await create_timer(Boss.ABSORB_TIME + 0.2).timeout
	TestUtil.check(defeated == 1, "third point -> defeated after the absorb")
	boss.open_window()
	TestUtil.check(boss.window_left == 0.0 and not boss.try_strike(player), "a beaten boss opens no windows")

	# A boss that does not absorb (Cassian) is defeated at once.
	game.duel_points = 2
	var c := _boss()
	c.absorbs = false
	var c_def := [0]
	c.defeated.connect(func(): c_def[0] += 1)
	await process_frame
	c.set_physics_process(false)
	c.hp = Boss.POINT_DAMAGE
	c.global_position = arena.cell_center(Vector2i(6, 3))
	player.global_position = arena.cell_center(Vector2i(5, 3))
	c.open_window()
	c.try_strike(player)
	for k in c.prompt.needed:
		c.prompt.press()
	TestUtil.check(c_def[0] == 1, "a boss that does not absorb is defeated at once")
	TestUtil.check(Engine.time_scale == 1.0, "time runs normally after the duel")

	# Final review fixes.
	game.duel_points = 3   # restarted (pause R / died) after the last hit, before Game.next()
	game.duel_damage = 99
	var done_boss := _boss()
	var done_def := [0]
	done_boss.defeated.connect(func(): done_def[0] += 1)
	await TestUtil.frames(self, 3)
	TestUtil.check(done_def[0] == 1 and done_boss.beaten, "a duel restarted with all points closed ends at once (I1)")
	done_boss.queue_free()

	game.duel_points = 0
	game.duel_damage = 0
	var b2 := _boss()
	await process_frame
	b2.set_physics_process(false)
	b2.global_position = arena.cell_center(Vector2i(10, 1))
	player.hp = 3
	player.invulnerable_time = 0.0
	player.global_position = arena.cell_center(Vector2i(9, 1))
	b2.open_window()
	b2.try_strike(player)
	player.invulnerable_time = 0.5   # e.g. she dashed during the prompt
	b2.prompt.tick(99.0)   # too slow: fails
	TestUtil.check(player.hp == 2, "a failed strike costs a heart even right after a dash (M1, hp %d)" % player.hp)

	b2.open_window()
	player.global_position = arena.cell_center(Vector2i(9, 1))
	b2.try_strike(player)
	player.invulnerable_time = 0.0
	player.hurt(5)
	TestUtil.check(not b2.prompt.active and Engine.time_scale == 1.0, "dying mid-prompt ends the prompt and the slow motion (I2)")

	game.duel_points = 0
	var b3 := _boss()
	await process_frame
	b3.set_physics_process(false)
	player.hp = 3
	b3.global_position = arena.cell_center(Vector2i(10, 3))
	player.global_position = arena.cell_center(Vector2i(9, 3))
	b3._current_attack = "a"
	b3._busy_left = 5.0
	b3.stun()
	b3.try_strike(player)
	for k in b3.prompt.needed:
		b3.prompt.press()
	TestUtil.check(b3.is_blocked("a") and b3._busy_left <= 0.0 and b3._current_attack == "", "closing a point cuts off that attack if it is still running (M3)")
	TestUtil.check(b3.daze_left > 0.0, "a struck point leaves the boss dazed")
	TestUtil.check(player.strips.current == "strike", "Iset plays her strike when the point is hit")
	b3.set_physics_process(true)
	b3._cooldown_left = 0.0
	var n_before: int = b3.performed.size()
	await TestUtil.frames(self, 20)
	TestUtil.check(b3.performed.size() == n_before, "a dazed boss does not attack")
	await create_timer(Boss.DAZE_TIME + 0.3).timeout
	TestUtil.check(b3.daze_left <= 0.0 and b3.performed.size() > n_before, "the daze wears off and he fights again")
	b3.set_physics_process(false)
	# Later mages are stronger: the further the chapter, the shorter their cooldowns.
	game.duel_points = 0
	var base_cd: float = _boss().attack_cooldown
	game.index = game.CHAPTERS.find("res://scenes/trial_ring.tscn")
	var late := _boss()
	await process_frame
	TestUtil.check(late.attack_cooldown < base_cd * 0.85, "later mages attack faster (%.2f vs %.2f)" % [late.attack_cooldown, base_cd])
	game.index = 0
	# HP: 6 at the first mage, +3 per mage beaten; strikes take 2, her skills 1.
	game.index = 0
	game.duel_points = 0
	game.duel_damage = 0
	var h := _boss()
	await process_frame
	h.set_physics_process(false)
	TestUtil.check(h.max_hp == 6 and h.hp == 6, "the first mage has 6 HP")
	h.take_hit(1)
	TestUtil.check(h.hp == 5 and h.window_left > 0.0 and game.duel_damage == 1, "a skill hit takes 1 HP and dazes him")
	h.window_left = 0.0
	player.hp = 3
	player.invulnerable_time = 0.0
	h.global_position = arena.cell_center(Vector2i(10, 3))
	player.global_position = arena.cell_center(Vector2i(9, 3))
	h.open_window()
	h.try_strike(player)
	for k in h.prompt.needed:
		h.prompt.press()
	TestUtil.check(Boss.POINT_DAMAGE == 1 and h.hp == 4, "a strike takes 1 HP, like a skill hit")
	h.points_closed = 5
	TestUtil.check(not h.is_blocked(h.attack_order[-1]), "his last attack is never blocked (he can always fight on)")
	h.daze_left = 0.0
	h.open_window()
	h.try_strike(player)
	TestUtil.check(h.prompt.needed == Boss.MASH_BASE + 2 * Boss.MASH_PER_POINT, "the press count stops growing after the third point")
	h.prompt.cancel()
	h.window_left = 0.0
	var h_def := [0]
	h.defeated.connect(func(): h_def[0] += 1)
	h.take_hit(h.hp)
	TestUtil.check(h.beaten and h.hp == 0, "HP 0 beats him")
	h.queue_free()
	game.index = game.CHAPTERS.find("res://scenes/trial_ring.tscn")
	game.duel_damage = 0
	var late_hp := _boss()
	await process_frame
	TestUtil.check(late_hp.max_hp == 6 + 3 * 3, "each mage beaten adds 3 HP (Cassian: 15)")
	late_hp.queue_free()
	game.index = 0
	TestUtil.done(self)

func _boss() -> TestBoss:
	var b := TestBoss.new()
	b.arena = arena
	world.add_child(b)
	return b
