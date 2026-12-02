class_name Lure
## A noise at a position. Everything in the "listeners" group that is close
## enough gets hear(pos) called. Hounds use this to run toward thrown stones.

static func make(tree: SceneTree, pos: Vector2, radius: float) -> void:
	for listener in tree.get_nodes_in_group("listeners"):
		if listener.global_position.distance_to(pos) <= radius:
			listener.hear(pos)
