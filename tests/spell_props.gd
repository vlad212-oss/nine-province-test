extends SceneTree
## The painted sprites of spells: every file is there, and nothing is left behind.
const Props:=preload("res://scripts/spells/spell_props.gd")
var failed:=false

func _initialize():
	run.call_deferred()

func check(ok:bool,what:String):
	if ok: return
	failed=true
	print("FAILED: ",what)

func run():
	for file in Props.FRAMES:
		check(ResourceLoader.exists(Props.FOLDER+file+".png"),"Missing "+file)
		check(Props.art(file).get_width()%Props.FRAMES[file]==0,"Frames do not fit "+file)
	for table in [Props.FLY,Props.LAND,Props.STUCK]:
		for id in table:
			if table[id][0]!="": check(ResourceLoader.exists(Props.FOLDER+table[id][0]+".png"),"Missing "+table[id][0])
	var g=load("res://main.tscn").instantiate()
	g.spellbook.book.file="user://props_test_only.cfg"
	g.market.save_path="user://props_test_bag.cfg"
	g.cultivation.save_path="user://props_test_path.cfg"
	for path in [g.market.save_path,g.cultivation.save_path]: preload("res://scripts/safe_save.gd").erase(path)
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g._toggle_mode()
	var m=g.magic
	m.book.set_debug(true)
	var dummies:Array=m.dummies.values()[3]
	var d=dummies[1]
	var f:=Vector2(sin(d.facing),cos(d.facing))
	var p:=Vector2(d.spot.x,d.spot.z)+f*9
	g.yaw=atan2(f.x,f.y)
	g.pitch=-.05
	var shown:={}
	for id in m.book.all():
		if id==m.Book.PALM: continue
		m.reset()
		await process_frame
		g.player_pos=Vector3(p.x,g.walk_height(p.x,p.y),p.y)
		g._update_camera(0)
		m.scan=0
		m.tick(.01)
		m.book.ready=id
		m.cast()
		for i in 240:
			m.tick(.05)
			if m.props.get_child_count()>0: shown[id]=true
		await process_frame
		check(m.shots.is_empty() and m.props.things.is_empty() and m.props.get_child_count()==0,"Left behind by spell %d"%id)
	print("Spells with sprites in the world ",shown.size())
	check(shown.size()>=34,"Too few spells show a sprite")
	for id in m.Props.FLY: check(shown.has(id),"Nothing flies for %d"%id)
	# The right pictures above a target.
	d.down=0
	d.hp=200
	d.hit(1,"freeze")
	d.hit(1,"venom")
	check(d.states()==["frozen","poisoned"],"Frozen and poisoned, got %s"%[d.states()])
	d.hit(1,"root")
	d.hit(1,"mark")
	check(d.states()==["bound","marked","poisoned"],"Bound and marked")
	g.free()
	print("Spell sprite checks complete, failed = ",failed)
	quit(1 if failed else 0)
