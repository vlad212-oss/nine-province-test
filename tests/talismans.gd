extends SceneTree
## Making talismans at the desk with the mouse, paying for them, and using them.
const Signs:=preload("res://scripts/talismans/signs.gd")
const Talismans:=preload("res://scripts/talismans/talismans.gd")
const FILE:="user://talisman_test_only.cfg"
var failed:=false
var g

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

func mouse(p:Vector2,button:=0,down:=false):
	var at:Vector2=p*Vector2(g.desk.size)/Vector2(1200,720)
	if button==0:
		var move:=InputEventMouseMotion.new()
		move.position=at
		root.push_input(move,true)
		return
	var click:=InputEventMouseButton.new()
	click.position=at
	click.button_index=button
	click.pressed=down
	root.push_input(click,true)

func click(p:Vector2,button:=MOUSE_BUTTON_LEFT):
	mouse(p,button,true)
	mouse(p,button,false)

func draw(name:String,middle:Vector2,size:float):
	for stroke in Signs.strokes(name):
		var first:=true
		for q in stroke:
			var p:Vector2=middle+(q-Vector2(.5,.5))*size
			if first: mouse(p,MOUSE_BUTTON_LEFT,true)
			else: mouse(p)
			first=false
		mouse(middle+(stroke[-1]-Vector2(.5,.5))*size,MOUSE_BUTTON_LEFT,false)
	g.desk._process(1.1)

func make(signs:Array) -> Dictionary:
	if not g.desk.visible: press(KEY_T)
	var i:=0
	for name in signs:
		draw(name,Vector2(600,230+i*130) if name!="Longer" else Vector2(600,600),200 if i==0 else (240 if name=="Longer" else 100))
		i+=1
	check(g.desk.reading().map(func(r): return r[0])==signs,"Read %s, drawn %s"%[g.desk.reading(),signs])
	press(KEY_ENTER)
	g.desk._process(1.2)
	press(KEY_ESCAPE)
	return g.magic.paper.book.ready()

func run():
	for path in ["user://talisman_test_bag.cfg","user://talisman_test_path.cfg",FILE,"user://nine_provinces_talismans.cfg.test"]: preload("res://scripts/safe_save.gd").erase(path)
	g=load("res://main.tscn").instantiate()
	g.spellbook.book.file="user://talisman_test_spells.cfg"
	g.market.save_path="user://talisman_test_bag.cfg"
	g.cultivation.save_path="user://talisman_test_path.cfg"
	g.magic.paper.book.file=FILE
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g._toggle_mode()
	var m=g.magic
	var pile=m.paper.book
	check(pile.made.is_empty(),"A new game has no talismans")

	# The bookseller has everything. The apothecary has blood.
	g.market.copper=20000
	g.market.active=5
	for item in ["Talisman Primer","Talisman paper","Talisman ink"]:
		check(item in g.market.stock(5),"Bookseller sells "+item)
		for k in (1 if item=="Talisman Primer" else 12):
			g.market.cursor=g.market.wares().find(item)
			g.market.exchange(true)
	check("Beast blood ink" in g.market.stock(3),"Apothecary sells blood")
	g.market.active=-1
	check(g.market.bag.get("Talisman paper")==12 and g.market.copper==20000-500-240-720,"Bought")

	# A mortal cannot. One realm higher holds two signs.
	m.qi=100
	press(KEY_T)
	await process_frame
	check(g.desk.visible,"T opens the desk")
	draw("Wall",Vector2(600,240),200)
	draw("Fire",Vector2(600,500),120)
	press(KEY_ENTER)
	check(pile.made.is_empty() and g.market.bag["Talisman paper"]==12,"A mortal must not make one")
	g.cultivation.realm=1
	m.qi=m.max_qi()
	press(KEY_ENTER)
	check(pile.made.size()==1 and pile.made[0].name=="Fire wall" and pile.armed==0,"Fire wall made")
	check(g.market.bag["Talisman paper"]==11 and g.market.bag["Talisman ink"]==11 and is_equal_approx(m.qi,m.max_qi()*.8),"Paid paper, ink and qi")
	g.desk._process(1.2)
	for s in ["Wall","Fire"]: draw(s,Vector2(600,200 if s=="Wall" else 420),150)
	draw("Longer",Vector2(600,590),240)
	press(KEY_ENTER)
	check(pile.made.size()==1,"Three signs are too many for the first realm")

	# Wiping, picking another guess, and a scribble that burns.
	click(Vector2(700,30),MOUSE_BUTTON_RIGHT)
	check(g.desk.groups.size()==2,"Right mouse wipes the last sign")
	click(Vector2(800+34+105+40,302+34+10))
	check(g.desk.groups[0].pick==1,"Another guess can be chosen")
	click(Vector2(800+34+40,302+34+10))
	check(g.desk.groups[0].pick==0,"And the first again")
	press(KEY_BACKSPACE)
	press(KEY_BACKSPACE)
	draw("Fire",Vector2(600,300),200)
	m.qi=m.max_qi()
	press(KEY_ENTER)
	check(g.desk.burning>0 and g.market.bag["Talisman paper"]==10 and pile.made.size()==1,"Without a form the paper burns")
	g.desk._process(1)
	check(g.desk.groups.is_empty(),"Then there is a fresh sheet")
	press(KEY_ESCAPE)
	check(not g.desk.visible,"Escape leaves")
	check(m.qi>=0,"Qi")

	# Use every form with every element on the training dummies.
	g.cultivation.realm=7
	var dummies:Array=m.dummies.values()[3]
	var d=dummies[1]
	var f:=Vector2(sin(d.facing),cos(d.facing))
	var p:=Vector2(d.spot.x,d.spot.z)+f*4.5
	for form in Signs.FORMS:
		for element in Signs.ELEMENTS:
			m.qi=m.max_qi()
			for item in ["Talisman paper","Talisman ink"]: g.market.bag[item]=5
			var tal:=make([form,element])
			check(tal.get("form")==form and tal.elements==[element] and tal.strength>.95,"Made %s %s"%[form,element])
			m.reset()
			g.player_pos=Vector3(p.x,g.walk_height(p.x,p.y),p.y)
			g.yaw=atan2(f.x,f.y)
			g.pitch=-.05
			g._update_camera(0)
			for x in dummies:
				x.fall()
				x.down=0
				x.hp=9000   # strong enough to stay up
			m.scan=0
			m.tick(.01)
			var before:int=tal.count
			m.paper.wait=0
			press(KEY_F)
			check(tal.count==before-1,"One used")
			var seen:=[]
			var spread:bool=form=="Wall" and element in ["Fire","Water"]
			var frames:={}
			for i in 40:
				m.tick(.05)
				if spread:
					for part in m.props.things:
						if part.how!="spread" or not part.node.visible: continue
						check(part.node.texture.resource_path.ends_with(element.to_lower()+"_spread.png"),"Wall art")
						if i>=12: check(part.node.frame>=4,"Wall stays open")
						frames[part.node.frame]=true
				for s in d.states(): if s not in seen: seen.append(s)
			if form=="Wall":
				var planes:=[]
				for part in m.props.things:
					if part.how in ["spread","rise"]: planes.append(snappedf(Vector2(part.at.x,part.at.z).dot(f),.01))
				for k in range(1,planes.size()): check(absf(planes[k]-planes[k-1])>.05,"Neighbours in one plane flicker")
			if spread: check(frames.size()==8,"%s spread frames: %s"%[element,frames])
			check(d.hp<9000,"%s %s hurts"%[form,element])
			check({"Fire":"burning","Water":"wet","Wood":"bound","Earth":"bound"}[element] in seen,"%s %s leaves its state, got %s"%[form,element,seen])
	check(pile.made.size()==20,"Twenty kinds, got %d"%pile.made.size())
	for i in 400: m.tick(.05)
	check(m.paper.walls.is_empty() and m.shots.is_empty(),"Walls end")

	# Two elements and more of it. Steam hits hard, and leaves no state.
	m.qi=m.max_qi()
	m.book.set_debug(true)
	var big:=make(["Line","Fire","Water"])
	check(big.elements==["Fire","Water"] and big.name=="Fire and water arrow","Two elements, got %s"%big)
	var with_dots:Dictionary=Talismans.compose([["Trap",.9],["Wood",.5],["More",1.0],["More",1.0],["Longer",.2]])
	check(with_dots.more==2 and with_dots.wild and with_dots.strength<1 and not with_dots.longer,"Dots, and a sign that cannot be read")
	m.book.set_debug(false)

	# None left, copies, the menu, and everything after a restart.
	pile.armed=0
	pile.made[0].count=0
	m.paper.wait=0
	press(KEY_F)
	check(pile.made[0].count==0 and m.feedback.begins_with("None left"),"None left")
	press(KEY_T)
	press(KEY_B)
	click(Vector2(16+392-40,40+54+40))
	check(g.desk.pages==0,"The signs first")
	click(Vector2(250,60))
	check(g.desk.pages==1,"Then your talismans")
	m.qi=m.max_qi()
	g.market.bag["Talisman paper"]=1
	g.market.bag["Talisman ink"]=1
	click(Vector2(16+392-56,40+54+40))
	check(pile.made[0].count==1 and not g.market.bag.has("Talisman paper"),"A copy costs the same")
	press(KEY_ESCAPE)
	press(KEY_ESCAPE)
	press(KEY_Q)
	await process_frame
	check(g.cast_menu.visible and g.cast_menu.school==g.cast_menu.TALISMANS and g.cast_menu.ids.size()==21,"The menu lists talismans")
	press(KEY_DOWN)
	press(KEY_ENTER)
	check(pile.armed==1,"Readied from the menu")
	press(KEY_1)
	check(pile.armed==-1,"A quick key goes back to spells")
	var again:=Talismans.new()
	again.file=FILE
	again.restore()
	check(again.made.size()==21 and again.made[0].drawing.size()==pile.made[0].drawing.size() and again.found.size()>=9,"Talismans after a restart")
	g.free()
	print("Talisman checks complete, failed = ",failed)
	quit(1 if failed else 0)
