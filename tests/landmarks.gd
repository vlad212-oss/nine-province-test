extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	var g=load("res://main.tscn").instantiate()
	g.market.save_path="user://world_test_bag.cfg"
	preload("res://scripts/safe_save.gd").erase(g.market.save_path)
	root.add_child(g)
	await process_frame
	print("Trees ",g.tree_count," rocks ",g.rock_count," landmarks ",g.shrines)
	var failed:bool=g.tree_count<41000 or g.tree_count>42000 or g.rock_count<5000 or g.pilgrim_paths.size()!=2
	for path in g.pilgrim_paths:
		var start:Vector2=path[0]
		var finish:Vector2=start+path[1]*path[2]*96
		var climb:=0.0
		for i in 97:
			var p:=start.lerp(finish,i/96.0)
			var floor_y:float=g.walk_height(p.x,p.y)
			if absf(floor_y-path[3][i])>.02 or g.overlap(p)>0:
				print("Obstructed tread ",i," ",p)
				failed=true
			if i>0: climb=maxf(climb,absf(path[3][i]-path[3][i-1]))
		print("Stairs ",start," to ",finish," rise ",path[3][96]-path[3][0]," max step ",climb)
		if g.slide(start,finish).distance_to(finish)>.1: failed=true
	quit(1 if failed else 0)
