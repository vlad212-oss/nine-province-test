extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	var total:=0
	var failed:=false
	var samples:=0
	var on_road:=0
	for ti in g.Towns.TOWNS.size():
		var c=g.population.populate(g,ti)
		var name_:String=g.Towns.TOWNS[ti][0]
		total+=c.walkers.size()
		if c.walkers.is_empty(): failed=true
		var invalid:=false
		var starts:={}
		for w in c.walkers: starts[w]=w.p
		for i in 160:
			g.population.advance(g,c,1.0)
			if i%4!=0: continue
			for w in c.walkers:
				samples+=1
				if starts.has(w) and starts[w].distance_to(w.p)>3: starts.erase(w)
				var distance:float=w.p.distance_to(c.center)
				if g.road_distance(w.p)<2.5: on_road+=1
				elif distance>9: invalid=true
				if distance>c.radius-8 or g._river_distance(w.p.x,w.p.y)<24: invalid=true
				for p in g.street_obstacles[ti]:
					if p.distance_to(w.p)<3: invalid=true
		if invalid or not starts.is_empty():
			print("Invalid path in ",name_)
			failed=true
		c.root.free()
	print(total," people, ",samples," samples, street share ",float(on_road)/samples)
	g._toggle_mode()
	g._update_camera(0)
	g.population.tick(g,.1)
	if g.population.active.is_empty(): failed=true
	g.camera.position.y=9000
	g.population.tick(g,1)
	if not g.population.active.is_empty(): failed=true
	quit(1 if failed else 0)
