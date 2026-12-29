extends SceneTree
## Run after import: godot --headless --script res://tests/settlements.gd

var failures := 0

func _initialize():
	run.call_deferred()

func check(ok: bool, message: String):
	if not ok:
		push_error(message)
		failures += 1

func run():
	for combination in 36:
		var rank := combination % 4
		var game = load("res://main.tscn").instantiate()
		game.settlement_rank = rank
		game.biome = floori(combination / 4.0)
		root.add_child(game)
		await process_frame
		game._dismiss_title()
		await physics_frame
		check(game.lantern_lights.size() == 17, "Unexpected number of lamps")
		for c in game.circle_colliders:
			for b in game.colliders:
				var p := Vector2(c.x, c.y)
				var closest := p.clamp(Vector2(b.position.x,b.position.z), Vector2(b.end.x,b.end.z))
				check(p.distance_to(closest) >= c.z - 0.01, "Prop overlaps building at %s" % p)
		# Sample a corridor over the central 2.8 m of each gateway.
		for gate in [Vector3(0,0,24),Vector3(0,0,-30),Vector3(30,0,2),Vector3(-30,0,2)]:
			var axis := Vector3.RIGHT if gate.x != 0 else Vector3.BACK
			for offset in range(-14,15):
				var center: Vector3 = gate + axis.cross(Vector3.UP) * offset * 0.1
				for d in [-1,1]:
					var to: Vector3 = center + axis * 3 * d
					var end: Vector3 = game._slide(center - axis * 3 * d, to, game.PLAYER_RADIUS)
					check(end.distance_to(to) < 0.02, "Gate blocked at %s" % center)
		if rank == 3:
			for axis in [Vector3.RIGHT,Vector3.BACK]:
				var goal: Vector3 = game.HALL + axis * 4
				check(game._slide(game.HALL - axis * 4,goal,game.PLAYER_RADIUS).distance_to(goal)<0.02,"Pavilion aisle blocked")
		game.free()
	print("Settlement checks finished. Failures: ",failures)
	quit(1 if failures else 0)
