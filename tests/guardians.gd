extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	var g=load("res://main.tscn").instantiate()
	g.market.save_path="user://world_test_bag.cfg"
	preload("res://scripts/safe_save.gd").erase(g.market.save_path)
	root.add_child(g)
	await process_frame
	var names:={}
	var icons:={}
	var rng:=RandomNumberGenerator.new()
	rng.seed=425
	var failed:=false
	var totals:={}
	var guards:=func(z): return z.beasts.filter(func(b): return b.guardian_name!="")
	for z in g.magic.zones:
		var key:String="landmark" if z.kind!="" else ("wild" if z.name=="Wilderness" else "town")
		if not totals.has(key): totals[key]=Vector2i.ZERO
		totals[key]+=Vector2i(1,z.count)
		if z.kind=="":
			if not z.guardian.is_empty(): failed=true
			continue
		z.update(g,0,Vector2.INF,rng)
		z.update(g,1,z.centre,rng)
		var present:Array=guards.call(z)
		if present.size()!=1:
			print("Guard count ",present.size()," at ",z.name)
			failed=true
			continue
		var b=present[0]
		if names.has(b.guardian_name) or b.realm!=z.high or not b.safe(g,b.home): failed=true
		names[b.guardian_name]=z.name
		if b.hp!=b.max_hp or b.max_hp!=roundf(b.GUARDIAN_HP*b.MIGHT[b.realm]) or b.max_hp<10*b.BASE_HP[b.species]*b.MIGHT[b.realm]*1.35:
			print("Weak guardian ",b.guardian_name," ",b.max_hp)
			failed=true
		b.show_in(g.world)
		b.tick(.1)
		var frame:=Vector2i(b.sprite.frame_coords)
		var image:Image=b.sprite.texture.get_image().get_region(Rect2i(frame*96,Vector2i(96,96)))
		if image.get_used_rect().get_area()<800 or icons.has(b.icon) or not b.title.text.contains(b.form): failed=true
		icons[b.icon]=true
		if g.loot.contents(b)!=[g.loot.Items.CORES[b.realm]]: failed=true
		if b.lights.size()!=5 or not b.title.text.contains(b.guardian_name): failed=true
		b.hit(99999,"bolt")
		z.lose(b,2)
		z.update(g,3,Vector2.INF,rng)
		z.update(g,4,z.centre,rng)
		if not guards.call(z).is_empty(): failed=true
		z.update(g,1000,z.centre,rng)
		var back:Array=guards.call(z)
		if back.size()!=1 or back[0].guardian_name!=b.guardian_name or back[0].home.distance_to(z.centre)<80:
			print("Respawn failure at ",z.name)
			failed=true
	print("Unique guardians ",names.size()," zones and capacity ",totals)
	quit(1 if failed or names.size()!=54 else 0)
