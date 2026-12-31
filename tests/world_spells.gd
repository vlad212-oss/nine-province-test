extends SceneTree
## Casting in the open world, the time-stop menu and the training dummies.
const PATH:="user://world_spells_test_only.cfg"
var failed:=false
var g

func enter() -> InputEventKey:
	var event:=InputEventKey.new()
	event.physical_keycode=KEY_ENTER
	event.pressed=true
	return event

func _initialize():
	run.call_deferred()

func check(ok:bool,what:String):
	if ok: return
	failed=true
	print("FAILED: ",what)

func press(code:int):
	for down in [true,false]:
		var key:=InputEventKey.new()
		key.physical_keycode=code
		key.pressed=down
		root.push_input(key,true)

func fresh(m,at:Vector3):
	m.reset()
	m.qi=100
	m.health=3
	m.timers.fill(0)
	for value in ["guard","mirror","rebirth","boost","slow","haste","decoy_time"]: m.set(value,0.0)
	g.player_pos=at
	g.on_ground=true

func run():
	g=load("res://main.tscn").instantiate()
	if FileAccess.file_exists(PATH): DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	g.spellbook.book.file=PATH
	g.cultivation.save_path="user://world_spells_test_path.cfg"
	preload("res://scripts/safe_save.gd").erase(g.cultivation.save_path)
	root.add_child(g)
	await process_frame
	var m=g.magic
	print("Towns with training dummies ",m.dummies.size())
	check(m.dummies.size()>=170,"Training dummies missing")
	for ti in m.dummies:
		for dummy in m.dummies[ti]:
			check(g._river_distance(dummy.spot.x,dummy.spot.z)>=30,"Dummy in water")
	g.cultivation.realm=7
	press(KEY_TAB)
	await process_frame
	check(g.player_mode and m.visible,"Spell bar in player mode")

	# Q stops time. Picking a row readies that spell.
	for id in g.spellbook.book.all(): g.spellbook.book.known[id]=true
	press(KEY_Q)
	await process_frame
	check(g.cast_menu.visible and g.cast_menu.ids.size()==118,"Menu lists every learned spell")
	# Every spell is in exactly one category, and mixed ones are apart.
	var sorted_ids:Array=[]
	for i in m.Book.CATEGORIES.size():
		g.cast_menu.school=i
		g.cast_menu.fill()
		check(g.cast_menu.ids==m.Book.CATEGORIES[i][2],"Menu shows "+m.Book.CATEGORIES[i][0])
		sorted_ids+=g.cast_menu.ids
	sorted_ids.sort()
	check(sorted_ids==m.Book.all(),"Every spell in one category")
	check(m.Book.category_of(42)!=m.Book.category_of(46),"Wood and poison are apart")
	# The arrow keys go through all of them in the order you see.
	g.cast_menu.school=-1
	var walked:=[]
	for i in m.Book.CATEGORIES.size()+1:
		press(KEY_RIGHT)
		walked.append(g.cast_menu.school)
	check(walked==range(m.Book.CATEGORIES.size())+[-1],"Arrow keys walk the categories, got %s"%[walked])
	var clock:float=g.time
	for i in 5: await process_frame
	check(g.time==clock,"Time stops")
	press(KEY_DOWN)
	press(KEY_DOWN)
	press(KEY_7)
	press(KEY_ENTER)
	await process_frame
	await process_frame
	check(not g.cast_menu.visible and m.book.ready==5 and m.book.slots[6]==5,"Ready and quick key from the menu")
	check(g.time>clock,"Time runs again")
	press(KEY_1)
	check(m.book.ready==1,"Quick key")
	g.mouse_captured=true
	var click:=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	root.push_input(click,true)
	check(m.shots.is_empty() and m.timers[1]==0,"A click must not cast")
	press(KEY_F)
	check(m.timers[1]>0,"F casts")
	g.set_process(false)

	# Every spell, cast at a dummy with a second one close by.
	var ti:int=m.dummies.keys()[0]
	var dummy=m.dummies[ti][0]
	var toward:=Vector3(sin(dummy.facing),0,cos(dummy.facing))
	var stand:Vector3=dummy.spot+toward*6
	stand.y=g.walk_height(stand.x,stand.z)
	var attacks:=0
	for id in m.Book.all():
		var row:Array=m.Book.DATA[id]
		fresh(m,stand)
		m._gather(stand)
		for d in m.near:
			d.hp=d.FULL
			for value in ["down","bound","mark","burn","poison"]: d.set(value,0.0)
		g.yaw=atan2(toward.x,toward.z)
		g.pitch=-.06
		m.book.ready=id
		if row[2]=="focus": m.qi=40
		m.cast()
		check(m.timers[id]>0,row[0]+" cooldown")
		var flying:bool=not m.shots.is_empty()
		var nova:bool=row[2] in ["nova","burnnova","frostnova","roots","purge","bloom","sacrifice"]
		if row[2]=="focus": check(m.qi>=75,row[0]+" qi")
		if row[2]=="heal": check(m.health>=4,row[0]+" heal")
		if row[2]=="leap": check(not g.on_ground and g.player_vel_y>8,row[0]+" leap")
		if row[2] in ["blink","phase"]: check(g.player_pos.distance_to(stand)>3,row[0]+" moved")
		if row[2]=="haste": check(m.haste>0,row[0]+" haste")
		var hurt:bool=nova and dummy.hp<dummy.FULL
		for i in 90:
			m.tick(.02)
			if dummy.hp<dummy.FULL or dummy.down>0: hurt=true
		if flying or nova:
			attacks+=1
			check(hurt,row[0]+" hits the dummy")
		check(m.shots.is_empty() or row[2]=="hunt",row[0]+" shot ends")
		check(g.overlap(Vector2(g.player_pos.x,g.player_pos.z))<=.02,row[0]+" leaves the player free")
	print("Cast 118 spells, attacks ",attacks)

	# Meditating gathers qi, more of it where strong beasts live, and stops when you move.
	fresh(m,stand)
	var path=g.cultivation
	path.realm=0
	m.meditate()
	for i in 100: m.tick(.05)
	check(m.meditating and path.gathered>=9.9,"Meditation gathers nothing")
	g.player_pos.x+=1
	m.tick(.05)
	check(not m.meditating,"Walking does not end meditation")
	var peak=m.zones.filter(func(z): return z.name=="Celestial Peak")[0]
	fresh(m,Vector3(peak.centre.x,g.walk_height(peak.centre.x,peak.centre.y),peak.centre.y))
	m.meditate()
	check(m.thickness==16,"Qi on Celestial Peak")
	m._rise()
	var copy=path.get_script().new()
	copy.save_path=path.save_path
	copy.load_progress()
	check(is_equal_approx(copy.gathered,path.gathered),"Qi is not saved")
	copy.free()
	# Low realms cannot learn or cast strong spells.
	var book=g.spellbook.book
	path.realm=0
	book.ready=1
	fresh(m,stand)
	m.cast()
	check(m.timers[1]>0,"Starting palm at Mortal")
	for id in [25,111]:
		path.realm=m.Book.realm_of(id)-1
		book.ready=id
		fresh(m,stand)
		m.cast()
		check(m.timers[id]==0 and m.qi==100,"Cast above your realm")
		check(not book.learn(id),"Learned above your realm")
		path.realm+=1
		m.cast()
		check(m.timers[id]>0 and book.learn(id),"Cast at the right realm")
	for school in m.Book.SCHOOLS:
		var ids:Array=m.Book.all(m.Book.SCHOOLS.find(school))
		for i in range(1,ids.size()): check(m.Book.realm_of(ids[i])>=m.Book.realm_of(ids[i-1]),"Realms within a school "+str(ids[i]))
	# The Qi Palm grows while F is held, takes the qi it shows, and grows with your realm.
	book.ready=1
	var full:=[]
	for realm in [0,7]:
		path.realm=realm
		for hold in [0,20,60]:
			fresh(m,stand)
			m.qi=m.max_qi()
			m.gather()
			for i in hold: m.tick(.05)
			check(is_equal_approx(m.qi+m.charge,m.max_qi()),"Qi goes into the palm")
			full.append([m.charge/m.max_qi(),roundi(m.Book.palm(m.charge,m.max_qi()).power*m.might())])
			var spent:float=m.charge
			m.let_go()
			check(m.charge==0 and spent>0 and is_equal_approx(m.qi,m.max_qi()),"Qi flows back")
	# More qi: wider and farther. Measured on a real shot in the open air.
	var last:=[0.0,0.0]
	for spent in [8.0,40.0,100.0,300.0,600.0]:
		var palm:Dictionary=m.Book.palm(spent,600 if spent>100 else 100)
		check(palm.reach>last[0] and palm.range>last[1],"Palm does not grow with qi")
		last=[palm.reach,palm.range]
		fresh(m,stand+Vector3.UP*300)
		g.pitch=.3
		m.charge=spent
		path.realm=7 if spent>100 else 0
		m.release()
		var from:Vector3=m.shots[0].pos
		var at:=from
		for i in 200:
			m.tick(.02)
			if m.shots.is_empty(): break
			at=m.shots[0].pos
		check(absf(at.distance_to(from)-palm.range)<1.5,"Palm range %.1f instead of %.1f"%[at.distance_to(from),palm.range])
	g.pitch=-.06
	print("Palm at 600 qi: ",last)
	check(full[0][1]==18 and full[1][1]>60 and full[2][1]==200 and full[5][1]==1600,"Palm strength "+str(full))
	path.realm=0
	# Debug: every spell casts at once without learning, realm, qi or waiting,
	# and nothing of it reaches your own spells or the save.
	path.realm=0
	fresh(m,stand)
	book.known={1:true,16:true}
	book.slots=[1,16,0,0,0,0,0,0,0]
	book.ready=1
	book.save()
	press(KEY_F3)
	check(book.debug,"F3 does not start debugging")
	var tried:={}
	for i in m.Book.all().size():
		book.cycle(1)
		var id:int=book.ready
		tried[id]=true
		for twice in 2:
			m.pulse=0
			m.cast()
			check(m.pulse>0,"Debug cannot cast "+str(id))
			m.tick(.01)
			check(m.timers[id]==0 and is_equal_approx(m.qi,m.max_qi()),"Debug cast is not free "+str(id))
	check(tried.size()==118,"The wheel misses spells")
	check(book.choices().size()==118 and book.equip(111,4) and book.learn(120),"Debug menu")
	press(KEY_F3)
	check(not book.debug and book.known=={1:true,16:true} and book.slots==[1,16,0,0,0,0,0,0,0] and book.ready==1,"Own spells after debugging")
	var saved=m.Book.new()
	saved.file=book.file
	saved.restore()
	check(saved.known=={1:true,16:true} and saved.slots[4]==0,"Debugging was saved")
	# A real breakthrough ends it.
	press(KEY_F3)
	path.prepare()
	path.gathered=60000
	path.show()
	path.handle(enter())
	check(path.attempting() and not book.debug,"Debug in a real breakthrough")
	press(KEY_F3)
	check(not book.debug,"F3 in a real breakthrough")
	path.hide()
	path.prepare()
	fresh(m,stand)

	# The same spell hits harder, and you hold more, at a higher realm.
	var dealt:=[]
	var pools:=[]
	for realm in 8:
		path.realm=realm
		path.stage=0
		dummy.hp=dummy.FULL
		dummy.down=0
		dummy.mark=0
		m.boost=0
		m.strike(dummy,10,"bolt")
		dealt.append(roundi(dummy.FULL-dummy.hp))
		pools.append([m.max_qi(),m.max_health()])
	check(dealt==[10,13,17,23,30,40,55,80],"Spell strength "+str(dealt))
	check(pools[0]==[100.0,5.0] and pools[7]==[600.0,12.0],"Qi and spirit points "+str(pools))
	path.realm=0

	# Blinks never end inside anything, in towns full of houses.
	var rng:=RandomNumberGenerator.new()
	rng.seed=4
	var clipped:=0
	for i in 1500:
		var t:Array=g.Towns.TOWNS[i%180]
		var p:Vector2=g.push_out(Vector2(t[4],t[5])+Vector2.from_angle(rng.randf()*TAU)*rng.randf()*g.TIER_FOOTPRINT[t[2]]*.5)
		if g.overlap(p)>.02: continue
		g.player_pos=Vector3(p.x,g.walk_height(p.x,p.y),p.y)
		m._blink(Vector2.from_angle(rng.randf()*TAU),67,i%2==0)
		if g.overlap(Vector2(g.player_pos.x,g.player_pos.z))>.02: clipped+=1
	print("Blinks ending inside something ",clipped)
	check(clipped==0,"Blink into a wall")

	# A wall stops a shot.
	var site:Transform3D=g.market.sites[0][1]
	var front:Vector3=g.market.sites[0][2]
	fresh(m,Vector3(front.x,g.walk_height(front.x,front.z),front.z))
	var into:=site.origin-front
	g.yaw=atan2(-into.x,-into.z)
	g.pitch=0
	m.book.ready=1
	m.cast()
	for i in 20: m.tick(.02)
	check(m.shots.is_empty(),"Shot passes through a shop")
	for file in [PATH]: DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("Open-world spells ","FAILED" if failed else "passed")
	quit(1 if failed else 0)
