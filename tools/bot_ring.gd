extends SceneTree
## Playtest bot for Trial 3: walks behind a flask and kicks it at Cassian, again and again.
## Nara can't be hurt here — we only check that the flask trick can beat him.
## Run: godot --headless --path . -s tools/bot_ring.gd

func _initialize() -> void:
	root.get_node("Game").dry_run = true
	var trial = load("res://scenes/trial_ring.tscn").instantiate()
	trial.skip_dialogue = true
	root.add_child(trial)
	await process_frame
	var p = trial.player
	var c = trial.cassian
	p.set_physics_process(false)
	var t := 0.0
	var kicks := 0
	while t < 120.0 and not trial.finished:
		await physics_frame
		t += 1.0 / 60.0
		p.hp = 3
		var best = null
		for j in trial.get_tree().get_nodes_in_group("jars"):
			if not j.exploded and j.roll_dir == Vector2.ZERO and (best == null or j.global_position.distance_to(p.global_position) < best.global_position.distance_to(p.global_position)):
				best = j
		if best == null:
			continue
		var to_c: Vector2 = (c.global_position - best.global_position).normalized()
		var spot: Vector2 = best.global_position - to_c * 12.0
		var step: Vector2 = spot - p.global_position
		if step.length() < 3.0:
			best.kick(to_c)
			kicks += 1
		else:
			p.global_position += step.normalized() * minf(80.0 / 60.0, step.length())
	print("BOT: time %.1fs kicks %d hits %d finished %s" % [t, kicks, c.hits_taken, trial.finished])
	quit()
