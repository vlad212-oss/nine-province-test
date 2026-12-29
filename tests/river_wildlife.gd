extends SceneTree

var failed:=false

func _initialize():
	run.call_deferred()

func check(ok:bool,what:String):
	if not ok:
		failed=true
		push_error(what)

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	var river=g.world.get_node("RiverSurface")
	var surface:Array=river.mesh.surface_get_arrays(0)
	var vertices:PackedVector3Array=surface[Mesh.ARRAY_VERTEX]
	var widths:PackedVector2Array=surface[Mesh.ARRAY_TEX_UV2]
	check(vertices.size()>10000 and widths.size()==vertices.size(),"River strip missing")
	for i in range(0,vertices.size(),17):
		var p:=vertices[i]
		var dy:float=p.y-g.height_at(p.x,p.z)
		check(is_finite(dy) and dy>.018 and dy<.04,"Water is detached from bed")
		check(widths[i].x>10 and widths[i].x<26,"Invalid width")
	g._toggle_mode()
	g._update_camera(0)
	check(absf(g.camera.position.y-g.player_pos.y-1.48)<.001,"Eye height")
	var largest:=0.0
	var samples:=0
	for j in range(0,g.roads.size(),13):
		var edge:Array=g.roads[j]
		var middle:Vector2=(edge[0]+edge[1])*.5
		var normal:Vector2=edge[0].direction_to(edge[1]).orthogonal()
		if g._river_distance(middle.x,middle.y)<56: continue
		var last:=0.0
		for k in range(-60,61):
			var p:=middle+normal*k*.1
			var lift:float=g.walk_height(p.x,p.y)-g.height_at(p.x,p.y)
			if k> -60: largest=maxf(largest,absf(last-lift))
			last=lift
		samples+=1
	print("Road sections ",samples," maximum lift change per 10 cm ",largest)
	check(samples>10 and largest<.008,"Abrupt road edge")
	var kinds:={}
	for b in g.magic.beasts:
		check(b.safe(g,b.home),"Unsafe beast habitat")
		if kinds.has(b.species): continue
		kinds[b.species]=true
		g.camera.position=b.spot+Vector3.UP*5
		g.magic.wild_scan=0
		g.magic.wildlife(.05)
		check(b.node!=null,"Missing beast")
		var moved:=false
		for i in 100:
			b.tick(.1)
			b.roam(g,.1)
			var pos:=Vector2(b.spot.x,b.spot.z)
			if pos.distance_to(b.home)>1: moved=true
			check(b.safe(g,pos),"Left safe territory")
		check(moved,"No movement "+str(b.species))
		g.magic.strike(b,18,"freeze")
		check(b.bound>0 and b.hp<b.max_hp,"Beast hit failed")
		g.magic.strike(b,999,"bolt")
		check(b.down>0,"Beast did not fall")
	# An untouched beast keeps full health, and its bites are shown.
	var bitten:=false
	for b in g.magic.beasts:
		b.hp=b.max_hp
		b.down=0
		b.bound=0
		b.idle=0
		for i in 80: b.tick(.1)
		check(b.hp==b.max_hp,"Untouched beast looks wounded")
		if bitten or b.species!=6: continue
		bitten=true
		g.camera.position=b.spot+Vector3.UP*5
		g.magic.wild_scan=0
		g.magic.wildlife(.05)
		g.player_pos=b.spot+Vector3(1,0,0)
		g.magic.health=5
		b.anger=9
		b.cooldown=0
		b.roam(g,.02)
		check(g.magic.health==4 and g.magic.hurt_flash>0,"Bite is not shown")
	print("Wildlife ",g.magic.beasts.size()," species ",kinds.size())
	check(kinds.size()==9,"Missing species")
	quit(1 if failed else 0)
