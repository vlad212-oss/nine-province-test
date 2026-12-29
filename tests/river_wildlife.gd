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
	g.cultivation.save_path="user://river_wildlife_test_path.cfg"
	preload("res://scripts/safe_save.gd").erase(g.cultivation.save_path)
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
	# Water runs faster where it falls, and never slower than on level ground.
	var fastest:=0.0
	var steep:=[]
	var level:=[]
	for i in g.channels.size():
		var line:PackedVector2Array=g.channels[i]
		var flow:=1.0 if g.water_levels[i][0]>=g.water_levels[i][-1] else -1.0
		var speeds:PackedFloat32Array=g._water_speeds(line,flow)
		for j in range(2,line.size()-2):
			var a:=line[j-2]
			var b:=line[j+2]
			var drop:float=(g.height_at(a.x,a.y)-g.height_at(b.x,b.y))*flow/a.distance_to(b)
			check(speeds[j]>=.99 and speeds[j]<=g.RAPIDS_SPEED+.01,"River speed")
			if drop>.05: steep.append(speeds[j])
			elif drop<.005: level.append(speeds[j])
			fastest=maxf(fastest,speeds[j])
	var mean:=func(list:Array): return list.reduce(func(sum,v): return sum+v,0.0)/list.size()
	print("River speed on level ground ",mean.call(level),", steep ",mean.call(steep))
	check(mean.call(level)<1.1 and mean.call(steep)>2.5,"Speed does not follow the slope")
	check(fastest>4,"No rapids")
	for w in widths: check(w.y>=.99,"Water without a speed")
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
	# Fill every zone in the world once and look at each beast.
	var all:=[]
	var owner:={}
	var total:=0
	var by_realm:=[0,0,0,0,0,0,0,0]
	for zone in g.magic.zones:
		total+=zone.count
		zone.update(g,0,zone.centre,g.magic.wild_rng)
		check(not zone.beasts.is_empty(),"Empty zone "+zone.name)
		check(zone.beasts.size()+zone.returning.size()==zone.count,"Wrong number in "+zone.name)
		for b in zone.beasts:
			by_realm[b.realm]+=1
			check(b.realm>=zone.low and b.realm<=zone.high and b.species in zone.species,"Wrong beast in "+zone.name)
			check(b.spot.distance_to(Vector3(zone.centre.x,b.spot.y,zone.centre.y))<zone.radius+90,"Beast outside "+zone.name)
		all.append_array(zone.beasts)
		for b in zone.beasts: owner[b]=zone
	print("Zones ",g.magic.zones.size()," room for ",total,", placed ",all.size()," by realm ",by_realm)
	for b in all:
		check(b.safe(g,b.home),"Unsafe beast habitat")
		if kinds.has(b.species): continue
		kinds[b.species]=true
		g.camera.position=b.spot+Vector3.UP*5
		owner[b].beasts=[b]
		owner[b].awake=true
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
		g.magic.strike(b,999999,"bolt")
		check(b.down>0,"Beast did not fall")
	# An untouched beast keeps full health, and its bites are shown.
	var bitten:=false
	for b in all:
		b.hp=b.max_hp
		b.down=0
		b.bound=0
		b.idle=0
		for i in 80: b.tick(.1)
		check(b.hp==b.max_hp,"Untouched beast looks wounded")
		if bitten or b.species!=6: continue
		bitten=true
		g.camera.position=b.spot+Vector3.UP*5
		owner[b].beasts=[b]
		owner[b].awake=true
		g.magic.wild_scan=0
		g.magic.wildlife(.05)
		g.player_pos=b.spot+Vector3(1,0,0)
		g.magic.health=5
		b.anger=9
		b.cooldown=0
		b.roam(g,.02)
		check(is_equal_approx(g.magic.health,5-b.DAMAGE[b.realm]) and g.magic.hurt_flash>0,"Bite is not shown")
	print("Wildlife ",all.size()," species ",kinds.size())
	check(kinds.size()==9,"Missing species")
	# A beaten beast is replaced later by another one, away from the player.
	var m=g.magic
	var woods=m.zones.filter(func(z): return z.name=="Whispering Woods")[0]
	for zone in m.zones: zone.update(g,0,Vector2(9999999,99999),m.wild_rng)
	check(woods.beasts.is_empty() and not woods.awake,"Zone does not sleep")
	woods.returning.clear()
	var eye:Vector2=woods.centre
	g.camera.position=Vector3(eye.x,g.height_at(eye.x,eye.y)+2,eye.y)
	m.wild_scan=0
	m.wildlife(.01)
	check(woods.beasts.size()==woods.count,"Zone did not fill")
	var prey=woods.beasts[0]
	m.strike(prey,999999,"bolt")
	if prey not in m.awake: m.awake.append(prey)
	for i in 20: m.wildlife(.1)
	check(prey not in woods.beasts and woods.returning.size()==1,"Beaten beast stays")
	m.wild_time+=1000
	m.wild_scan=0
	m.wildlife(.01)
	check(woods.beasts.size()==woods.count and woods.returning.is_empty(),"No replacement")
	check(woods.beasts[-1].home.distance_to(eye)>=80,"Replacement appears next to the player")
	quit(1 if failed else 0)
