extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	var g=load("res://main.tscn").instantiate()
	g.market.save_path="user://world_test_bag.cfg"
	preload("res://scripts/safe_save.gd").erase(g.market.save_path)
	root.add_child(g)
	await process_frame
	var h=g.habitats
	print(h.counts," pools ",h.pools.size()," steam ",h.steam_count)
	var failed:bool=h.pools.size()!=10 or h.paths.size()!=2 or h.steam_count!=10 or h.counts.size()!=10
	for pool in h.pools:
		for i in 64:
			var p:Vector2=pool[0]+Vector2.from_angle(i*TAU/64)*pool[1]*1.13
			if absf(g.height_at(p.x,p.y)+.085-pool[2])>.01 or g.road_distance(p)<9:
				print("Bad shoreline ",p)
				failed=true
				break
	for path in h.paths:
		var start:Vector2=path[0]-Vector2.RIGHT*path[1]
		var finish:Vector2=path[0]+Vector2.RIGHT*path[1]
		if g.slide(start,finish).distance_to(finish)>.1:
			print("Blocked path ",start)
			failed=true
		for i in path[2].size():
			var p:Vector2=start+Vector2.RIGHT*i
			if absf(g.walk_height(p.x,p.y)-path[2][i])>.02:
				print("Wrong deck height ",p)
				failed=true
				break
	quit(1 if failed else 0)
