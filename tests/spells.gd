extends SceneTree
const Menu=preload("res://scripts/spells/spellbook.gd")
const PlaneFight=preload("res://scripts/cultivation/spirit_plane.gd")
const PATH="user://spell_debug_test_only.cfg"
var failed:=false

func _initialize():
	run.call_deferred()

func check(ok:bool,what:String):
	if not ok:
		failed=true
		push_error(what)

func key(menu,code:int):
	var e:=InputEventKey.new()
	e.physical_keycode=code
	e.pressed=true
	menu.handle(e)

func run():
	var menu:=Menu.new()
	menu.book.file=PATH
	if FileAccess.file_exists(PATH): DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	root.add_child(menu)
	menu.open()
	key(menu,KEY_RIGHT)
	check(not menu.book.equip(16,0),"Locked item")
	key(menu,KEY_ENTER)
	key(menu,KEY_1)
	var copy:=Menu.Book.new()
	copy.file=PATH
	copy.restore()
	check(copy.slots==[16,0,0,0,0,0,0,0,0] and copy.ready==16 and copy.known.size()==2,"Single learn and reload")
	key(menu,KEY_L)
	for i in 14:
		key(menu,KEY_RIGHT)
		await process_frame
	key(menu,KEY_ESCAPE)
	var f:=PlaneFight.new(6,true)
	f.enter(menu)
	f.book=menu.book
	var count:=0
	var effects:={}
	for id in Menu.Book.all():
		var row:Array=Menu.Book.DATA[id]
		effects[row[2]]=true
		check(Menu.Book.EFFECTS.has(row[2]),row[0]+" description")
		check(f.book.equip(id,0),row[0]+" equip")
		f.health=3
		f.qi=56 if row[2]=="focus" else 100
		f.shots.clear()
		f.player=Vector2.ZERO
		f.foes[0].pos=Vector2(130,0)
		f.foes[0].hp=1000
		f.foes[0].dot=0
		f.foes[0].bound=0
		f.height=0
		f.vy=0
		f.cast()
		check(f.timers[id]>0,row[0]+" started cooldown")
		var qi:=f.qi
		f.cast()
		check(f.qi==qi,row[0]+" double cast")
		var projectile:=not f.shots.is_empty()
		for j in 35: f.travel(.02)
		if projectile: check(f.foes[0].hp<1000,row[0]+" hit")
		if row[2] in ["ward","phase"]: check(f.invulnerable>0,row[0]+" ward")
		if row[2]=="heal": check(f.health>3,row[0]+" heal")
		if row[2]=="focus": check(f.qi>91,row[0]+" recharge")
		if row[2]=="blink": check(f.player.x>0,row[0]+" teleport")
		count+=1
	# Holding F makes the palm stronger, and a menu gives the qi back.
	var hurt:=[]
	for hold in [0,1,2,5]:
		f.book.ready=1
		f.timers.fill(0)
		f.qi=100
		f.shots.clear()
		f.player=Vector2.ZERO
		f.foes[0].pos=Vector2(130,0)
		f.foes[0].hp=1000
		f.foes[0].mark=0
		f.foes[0].dot=0
		f.boost=0
		f.key(KEY_F,true)
		for j in hold*25: f.travel(.02)
		var held:float=f.charge
		check(held<=100 and is_equal_approx(f.qi+held,100),"Qi goes into the palm")
		f.key(KEY_F,false)
		for j in 35: f.travel(.02)
		hurt.append(1000-f.foes[0].hp)
	check(hurt[0]==18 and hurt[1]>hurt[0] and hurt[2]>hurt[1] and hurt[3]==200,"Palm strength "+str(hurt))
	f.timers.fill(0)
	f.qi=50
	f.key(KEY_F,true)
	f.keys.clear()
	f.travel(.02)
	check(f.charge==0 and f.shots.is_empty() and f.qi>=50,"Interrupted palm")
	# The red frame means a real hit, and hit tints fade on bound enemies.
	f.hurt_flash=0
	f.book.ready=5   # not saved, so the reload check below still holds
	f.timers[5]=0
	f.qi=100
	f.foes[0].hp=1000
	f.cast()
	for i in 90:
		for s in f.foes: s.wait=99
		f.tick(.02)
		check(f.hurt_flash==0,"Ward shows the hurt frame")
	f.damage(f.foes[0],1,"root")
	for i in 20: f.tick(.02)
	check(f.foes[0].flash==0,"Hit tint stuck on a bound enemy")
	f.invulnerable=0
	f.health=3
	f.hurt()
	check(f.hurt_flash>0 and f.health==2,"Real hit shows the hurt frame")
	f.leave()
	copy.restore()
	check(copy.known.size()==118 and copy.slots[0]==120,"Full book reload")
	key(menu,KEY_R)
	check(menu.book.slots==[1,0,0,0,0,0,0,0,0] and menu.book.ready==1,"Reset")
	# A save from before the nine quick keys keeps its three spells.
	var old:=ConfigFile.new()
	old.set_value("spells","known",[1,2,3,16,70])
	old.set_value("spells","slots",[70,16,3])
	old.save(PATH)
	var migrated:=Menu.Book.new()
	migrated.file=PATH
	migrated.restore()
	check(migrated.slots==[70,16,1,0,0,0,0,0,0] and migrated.ready==70 and not migrated.known.has(3),"Old save")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	print(count," casts and ",effects.size()," effects")
	quit(1 if failed else 0)
