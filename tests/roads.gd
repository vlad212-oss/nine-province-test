extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	var g=load("res://main.tscn").instantiate()
	g.market.save_path="user://world_test_bag.cfg"
	preload("res://scripts/safe_save.gd").erase(g.market.save_path)
	root.add_child(g)
	await process_frame
	var worst:=0.0
	var walking:=0.0
	var bend:=0.0
	var steep:=0
	var sharp:=0
	for entry in g.road_lines:
		var line:PackedVector2Array=entry[1]
		var grade:=0.0
		var turn:=0.0
		for i in line.size()-1:
			var a:=line[i]
			var b:=line[i+1]
			var steps:=maxi(1,ceili(a.distance_to(b)/4))
			var prev:float=g.height_at(a.x,a.y)
			var feet:float=g.walk_height(a.x,a.y)
			for j in range(1,steps+1):
				var p:=a.lerp(b,float(j)/steps)
				var h:float=g.height_at(p.x,p.y)
				var y:float=g.walk_height(p.x,p.y)
				walking=maxf(walking,absf(y-feet)*steps/a.distance_to(b))
				feet=y
				grade=maxf(grade,absf(h-prev)*steps/a.distance_to(b))
				prev=h
			if i>0: turn=maxf(turn,absf(rad_to_deg((a-line[i-1]).angle_to(b-a))))
		if turn>15: sharp+=1
		if grade>.18: steep+=1
		if grade>.18 or turn>15: print(g.Towns.TOWNS[entry[0][0]][0]," / ",g.Towns.TOWNS[entry[0][1]][0]," ",grade," ",turn)
		worst=maxf(worst,grade)
		bend=maxf(bend,turn)
	print(g.road_lines.size()," roads, worst grade ",worst," walking grade ",walking," worst bend ",bend," steep ",steep," sharp ",sharp)
	quit(1 if steep+sharp>0 or walking>.18 or g.road_lines.size()!=235 else 0)
