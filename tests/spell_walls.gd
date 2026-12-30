extends SceneTree
## Spells stop at walls and roofs, do not hurt targets behind them, and are
## drawn in the 3D world, so that walls hide them.
var failed:=false
var g
var m

func check(ok:bool,what:String):
	if not ok:
		failed=true
		push_error(what)

func _initialize():
	run.call_deferred()

func run():
	g=load("res://main.tscn").instantiate()
	g.market.save_path="user://spell_walls_bag.cfg"
	g.cultivation.save_path="user://spell_walls_path.cfg"
	g.spellbook.book.file="user://spell_walls_book.cfg"
	const Save:=preload("res://scripts/safe_save.gd")
	for file in [g.market.save_path,g.cultivation.save_path,g.spellbook.book.file]: Save.erase(file)
	root.add_child(g)
	await process_frame
	g.set_process(false)
	m=g.magic
	g.cultivation.realm=7
	var event:=InputEventKey.new()
	event.physical_keycode=KEY_TAB
	event.pressed=true
	root.push_input(event)

	# Shoot at every kind of building where its walls or roof can be seen.
	var rng:=RandomNumberGenerator.new()
	rng.seed=7
	var rays:=0
	for key in g.model_cache:
		var mesh:Mesh=g.model_cache[key]
		var shape:=mesh.generate_triangle_mesh()
		var box:=mesh.get_aabb()
		var poses:Array=g.batches[key]
		for i in 40:
			var pose:Transform3D=poses[rng.randi()%poses.size()]
			var middle:=box.get_center()
			middle.y=box.position.y+box.size.y*rng.randf_range(.08,.95)
			var out:=Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)*(box.size.length()*.6+1)
			if shape.intersect_segment(middle+out,middle-out).is_empty(): continue
			rays+=1
			check(g.wall_between(pose*(middle+out),pose*(middle-out))!=null,"A spell passes through "+key)
	check(rays>1000,"Too few rays")

	# A target behind a house: hidden, and safe from every kind of spell.
	var site:Transform3D
	# The open side must be free of trees and fences as well, which also stop spells.
	var open:=func(from:Vector3,to:Vector3):
		for i in range(1,20):
			if g.solid_at(from.lerp(to,i/20.0)): return false
		return g.in_sight(from,to)
	for pose in g.batches["house_0_0"]:
		if open.call(pose*Vector3(0,1.4,-5),pose*Vector3(-9,1.4,-5)) and not g.in_sight(pose*Vector3(0,1.4,-5),pose*Vector3(0,1.4,5)):
			site=pose
			break
	check(site!=Transform3D.IDENTITY,"No house to test")
	var stand:=site*Vector3(0,0,-5)
	var behind:=site*Vector3(0,0,5)
	var beside:=site*Vector3(-9,0,-5)
	var place:=func(p:Vector3): return Vector3(p.x,g.walk_height(p.x,p.z),p.z)
	stand=place.call(stand)
	var hidden=m.Dummy.new()
	hidden.spot=place.call(behind)
	var seen=m.Dummy.new()
	seen.spot=place.call(beside)
	for target in [hidden,seen]:
		for id in m.Book.all():
			var effect:String=m.Book.DATA[id][2]
			if m.Book.DATA[id][5]==0 or effect in ["blink","phase","leap","ward","heal","reflect","slow","haste","focus","rebirth","sight","decoy","cleanse","clean","fury"]: continue
			m.reset()
			m.near=[target]
			m.scan=99
			target.hp=target.FULL
			target.down=0
			m.timers.fill(0)
			m.qi=m.max_qi()
			m.health=10
			g.player_pos=stand
			var aim:Vector3=target.centre()-(stand+Vector3.UP*preload("res://scripts/player_scale.gd").PALM)
			g.yaw=atan2(-aim.x,-aim.z)
			g.pitch=atan2(aim.y,Vector2(aim.x,aim.z).length())
			m.book.ready=id
			m.cast()
			for i in 40:
				m.scan=99
				m.tick(.05)
			if target==hidden: check(target.hp==target.FULL,"%s hits through a house"%m.Book.DATA[id][0])
			else: check(target.hp<target.FULL,"%s misses a target in the open"%m.Book.DATA[id][0])

	# Effects are triangles in the world, at the depth of the spell.
	m.reset()
	check(m.canvas.mesh.get_surface_count()==0,"Old effects stay")
	m.near=[]
	g._update_camera(0.0)
	var forward:Vector3=-g.camera.global_basis.z
	for id in m.Book.all():
		var pos:Vector3=g.camera.global_position+forward*20
		m.shots=[{"pos":pos,"vel":Vector3.ZERO,"skill":id,"life":2.0,"trail":[pos],"size":.5,"power":1,"reach":1.0}]
		m.paint()
		check(m.canvas.mesh.get_surface_count()==1,"Nothing drawn for "+str(id))
		var middle:Vector3=m.canvas.mesh.get_aabb().get_center()
		check(middle.distance_to(pos)<1.5,"Drawn in the wrong place "+str(id))
	check(not m.canvas.material_override.no_depth_test,"Effects show through walls")
	print("Spells and walls ","FAILED" if failed else "passed",", rays ",rays)
	quit(1 if failed else 0)
