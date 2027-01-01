extends Control
## Spells in the open world. Uses the same spells, costs and quick keys as the
## spirit arena. Spirits and training dummies are targets;
## townspeople are never hurt.
const Book=preload("res://scripts/spells/catalog.gd")
const Fx=preload("res://scripts/spells/spell_fx.gd")
const Canvas=preload("res://scripts/spells/fx_canvas.gd")
const Dummy=preload("res://scripts/spells/training_dummy.gd")
const Props=preload("res://scripts/spells/spell_props.gd")
## Qi gathered from a beaten beast, by realm.
const BEAST_QI:=[5,15,40,120,350,900,2500,6000]
const NOVA_RANGE:=12.0
var g                 # the map
var book:Book
var canvas:=Canvas.new()   # spell effects, standing in the world
var props:=Props.new()     # spell sprites, standing in the world
var paper:=preload("res://scripts/talismans/talisman_magic.gd").new()
var picture_id:=0          # a spell shown large on the screen for a moment
var picture_time:=0.0
var rebirth_id:=0
var mirror_id:=0
var qi:=100.0
var health:=5.0
var charge:=0.0       # qi in the palm you are holding, 0 when you are not
var meditating:=false
var seat:=Vector3.ZERO
var thickness:=2.0    # qi gathered per second where you sit
var unsaved:=0.0
var timers:=PackedFloat32Array()
var shots:Array=[]
var bursts:Array=[]   # [position, age, colour, size, detail]
var dummies:Dictionary={}   # town index -> Array of Dummy
var near:Array=[]
var scan:=0.0
var time:=0.0
var guard:=0.0
var mirror:=0.0
var rebirth:=0.0
var boost:=0.0
var slow:=0.0
var haste:=0.0
var decoy_time:=0.0
var decoy:=Vector3.ZERO
var pulse_id:=Book.PALM
var pulse_q:=0.0
var decoy_id:=Book.PALM
var pulse:=0.0
var pulse_colour:=Fx.CYAN
var feedback:=""
var feedback_time:=0.0
var hurt_flash:=0.0

const Beast=preload("res://assets/beasts/spirit_beast.gd")
const Zones=preload("res://scripts/spells/spawn_zones.gd")
var zones:Array=[]
var beasts:Array=[]     # every beast in the zones around you
var awake:Array=[]      # those close enough to see
var wild_scan:=0.0
var wild_time:=0.0
var wild_rng:=RandomNumberGenerator.new()

func wildlife(dt:float):
	wild_scan-=dt
	wild_time+=dt
	if wild_scan<=0:
		wild_scan=.45
		beasts.clear()
		awake.clear()
		var eye:=Vector2(g.camera.position.x,g.camera.position.z)
		for zone in zones:
			zone.update(g,wild_time,eye,wild_rng)
			beasts.append_array(zone.beasts)
		for beast in beasts.duplicate():
			if beast.spot.distance_squared_to(g.camera.position)<240*240:
				if beast.node==null: beast.show_in(g.world)
				awake.append(beast)
			elif beast.down>0: _lose(beast)
			elif beast.node!=null: beast.hide_node()
		near=near.filter(func(target): return not target is Beast or target in awake)
	for beast in awake.duplicate():
		beast.tick(dt)
		beast.roam(g,dt*(.45 if slow>0 else 1.0))
		if beast.beaten:
			beast.beaten=false
			g.loot.spill(g,beast)
			g.cultivation.gathered+=BEAST_QI[beast.realm]
			g.cultivation.store()
			say("+%d qi"%BEAST_QI[beast.realm],1.2)
		if beast.down>0 and beast.down<33.8: _lose(beast)

## The body has faded. Its zone sends another beast later, somewhere else.
func _lose(beast):
	for zone in zones:
		if beast in zone.beasts: zone.lose(beast,wild_time)
	awake.erase(beast)
	beasts.erase(beast)
	near.erase(beast)

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	hide()

func setup(map,new_book:Book):
	g=map
	book=new_book
	g.world.add_child(canvas)
	props.g=g
	g.world.add_child(props)
	paper.g=g
	paper.m=self
	timers.resize(Book.DATA.size())
	zones=Zones.build(g)
	qi=max_qi()
	health=max_health()
	for gate in g.gate_sites:
		if not dummies.has(gate[0]): _place(gate[0],gate[1])

## Finds dry, flat, open ground beside the road just outside a gate.
func _place(ti:int,gate:Vector2):
	var t:Array=g.Towns.TOWNS[ti]
	var out:=Vector2(t[4],t[5]).direction_to(gate)
	for away in [14,20,27,35,44]:
		for side in [1,-1]:
			var spots:=[]
			for i in 3:
				var p:Vector2=gate+out*(away+i*3.4)+out.orthogonal()*side*(9+(i%2)*1.6)
				if g.road_distance(p)<6 or g._river_distance(p.x,p.y)<30 or g.overlap(p)>0: break
				if absf(g.height_at(p.x,p.y)-g.height_at(p.x-out.x*7,p.y-out.y*7))>1.6: break
				spots.append(p)
			if spots.size()<3: continue
			dummies[ti]=[]
			for p in spots:
				var dummy:=Dummy.new()
				dummy.spot=Vector3(p.x,g.height_at(p.x,p.y),p.y)
				# Face the road, where the player will stand.
				var look:Vector2=-out.orthogonal()*side
				dummy.facing=atan2(look.x,look.y)
				dummies[ti].append(dummy)
				g._block(p,Vector2.RIGHT,Vector2.ONE*.25,dummy.spot.y+2.1)
			return

## Your realm and stage decide how strong you are outside the trials.
func might() -> float: return g.cultivation.share(g.cultivation.POWER)
func max_qi() -> float: return g.cultivation.share(g.cultivation.POOL)
func max_health() -> float: return float(g.cultivation.SPIRIT[g.cultivation.realm])

## Sit still and gather qi. It is thicker where strong beasts live.
func meditate():
	if meditating:
		_rise()
		return
	if not g.on_ground:
		say("Stand on the ground first")
		return
	meditating=true
	seat=g.player_pos
	thickness=thickness_at(seat)

func thickness_at(spot:Vector3) -> float:
	var best:=2.0
	for zone in zones:
		if zone.holds(spot): best=maxf(best,2+2*zone.high)
	return best

func _rise():
	if not meditating: return
	meditating=false
	unsaved=0
	g.cultivation.store()

func reset():
	_rise()
	let_go()
	shots.clear()
	bursts.clear()
	props.clear()
	paper.clear()
	picture_time=0
	pulse=0
	decoy_time=0
	canvas.begin(g.camera)
	canvas.finish()

func _gather(from:Vector3):
	near.clear()
	near.append_array(awake)
	for ti in dummies:
		var close:bool=dummies[ti][0].spot.distance_to(from)<190
		for dummy in dummies[ti]:
			if close:
				if dummy.node==null: dummy.show_in(g.world)
				near.append(dummy)
			elif dummy.node!=null: dummy.hide_node()

func handle(event:InputEvent) -> bool:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			let_go()
			paper.book.armed=-1
			book.cycle(-1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1)
			return true
	if event is InputEventKey and not event.pressed and event.physical_keycode==KEY_F and charge>0:
		release()
		return true
	if event is InputEventKey and event.pressed and not event.echo:
		var key:int=event.physical_keycode
		if key==KEY_F:
			if paper.book.armed>=0:
				_rise()
				paper.use()
			elif book.ready==Book.PALM: gather()
			else: cast()
			return true
		if key==KEY_M:
			let_go()
			meditate()
			return true
		if key>=KEY_1 and key<=KEY_9:
			let_go()
			paper.book.armed=-1
			book.select(key-KEY_1)
			return true
	return false

## A beast landed a hit: red frame and a message, so it is never silent.
func hurt_by(attacker:String):
	hurt_flash=.35
	_rise()
	say(attacker+" hits you",.9)

func say(message:String,seconds:=.7):
	feedback=message
	feedback_time=seconds

## Holding F: qi flows into the palm until you release it.
func gather():
	_rise()
	if charge>0: return
	var least:=Book.cost(Book.PALM,max_qi())
	if timers[Book.PALM]>0: say("Recovering")
	elif qi<least: say("Gather more qi")
	else:
		charge=least
		qi-=least

func release():
	var palm:=Book.palm(charge,max_qi())
	charge=0
	timers[Book.PALM]=palm.wait
	pulse_colour=Book.SCHOOLS[0][3]
	pulse_id=Book.PALM
	pulse_q=palm.size
	pulse=lerpf(.12,.36,palm.size)
	var dir:=Vector3.FORWARD.rotated(Vector3.RIGHT,g.pitch).rotated(Vector3.UP,g.yaw)
	var from:Vector3=g.player_pos+Vector3.UP*preload("res://scripts/player_scale.gd").PALM
	shots.append({"pos":_ahead(from,dir),"vel":dir*palm.speed,"skill":Book.PALM,"life":palm.life,"trail":[],"size":palm.size,"power":palm.power,"reach":palm.reach})

## Something else came up: the qi flows back.
func let_go():
	qi=minf(max_qi(),qi+charge)
	charge=0

func _notification(what:int):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and charge>0: let_go()

func cast():
	_rise()
	var id:int=book.ready
	if id==Book.PALM:
		gather()
		if charge>0: release()
		return
	var row:Array=Book.DATA[id]
	var effect:String=row[2]
	var power:int=row[5]
	if not book.allowed(id):
		say("Needs "+Book.realm_name(id),1.2)
		return
	if timers[id]>0:
		say("Recovering")
		return
	if qi<row[3]:
		say("Gather more qi")
		return
	if effect in ["fury","sacrifice"] and health<2:
		say("Requires two spirit points")
		return
	qi-=row[3]
	timers[id]=row[4]
	say(row[0],.8)
	pulse_colour=Book.SCHOOLS[row[1]][3]
	pulse_id=id
	pulse_q=Fx.Art.level(row[3])
	pulse=.36
	if effect in ["fury","sacrifice"]: health-=1
	var dir:=Vector3.FORWARD.rotated(Vector3.RIGHT,g.pitch).rotated(Vector3.UP,g.yaw)
	var flat:=Vector2(-sin(g.yaw),-cos(g.yaw))
	props.cast(id,g.player_pos,flat,NOVA_RANGE)
	picture_id=id
	picture_time=1.1
	match effect:
		"ward": guard=maxf(guard,1.1+power*.035)
		"reflect":
			mirror=4
			mirror_id=id
		"focus": qi=minf(max_qi(),qi+35)
		"rebirth":
			rebirth=15
			rebirth_id=id
		"slow": slow=5
		"haste": haste=6
		"fury": boost=8
		"sight": boost=6
		"decoy":
			decoy_id=id
			decoy=g.player_pos+Vector3.UP*1.2
			decoy_time=4
		"heal": health=minf(max_health(),health+1+int(power/35.0))
		"cleanse": health=minf(max_health(),health+1)
		"clean": pass
		"leap":
			g.player_vel_y=8.0+power*.06
			g.on_ground=false
		"blink","phase": _blink(flat,power,effect=="phase")
		"nova","burnnova","frostnova","roots","purge","bloom","sacrifice":
			if effect=="bloom": health=minf(max_health(),health+1)
			for dummy in near:
				if dummy.spot.distance_to(g.player_pos)<=NOVA_RANGE and g.in_sight(g.player_pos+Vector3.UP*1.5,dummy.centre()):
					strike(dummy,power*2 if effect=="sacrifice" else power,effect)
					props.land(id,dummy.spot)
		_:
			var spread:=2 if effect in ["fan","burnfan"] else 0
			var from:Vector3=g.player_pos+Vector3.UP*preload("res://scripts/player_scale.gd").PALM
			for i in range(-spread,spread+1):
				var ray:=dir.rotated(Vector3.UP,i*.145)
				var pr:={"pos":_ahead(from,ray),"vel":ray*row[6],"skill":id,"life":2.6,"trail":[]}
				props.dress(pr)
				shots.append(pr)
			pulse=.12

## Walks the whole way in tiny steps, so a blink stops at walls. Void Walk
## passes through them and comes out on free ground.
func _blink(dir:Vector2,power:int,through:bool):
	var from:=Vector2(g.player_pos.x,g.player_pos.z)
	var to:=from+dir*(5+power*.35)
	var spot:Vector2=g.push_out(to) if through else g.slide(from,to)
	if through and g.overlap(spot)>.02: spot=g.slide(from,to)
	bursts.append([g.player_pos+Vector3.UP,0.0,pulse_colour,1.4,pulse_q])
	var ground:float=g.walk_height(spot.x,spot.y)
	g.player_pos=Vector3(spot.x,maxf(ground,g.player_pos.y) if not g.on_ground else ground,spot.y)

func strike(dummy,amount:int,effect:String):
	if dummy.down>0: return
	dummy.potency=might()
	dummy.hit(roundi(amount*might()*(1.4 if boost>0 else 1.0)*(1.4 if dummy.mark>0 else 1.0)),effect)
	if effect=="drain": health=minf(max_health(),health+1)

func tick(dt:float):
	time+=dt
	scan-=dt
	if scan<=0:
		scan=.5
		_gather(g.player_pos)
	qi=minf(max_qi()-charge,qi+max_qi()*.11*dt)
	if charge>0:
		var more:=minf(minf(max_qi()/Book.CHARGE_TIME*dt,qi),max_qi()-charge)
		qi-=more
		charge+=more
	health=minf(max_health(),health+max_health()*.01*dt)
	if book.debug:
		timers.fill(0)
		qi=max_qi()-charge
		health=maxf(health,2)   # enough for the spells that cost health
	if meditating:
		g.cultivation.gathered+=thickness*dt
		unsaved+=dt
		if unsaved>10:
			unsaved=0
			g.cultivation.store()
		if seat.distance_to(g.player_pos)>.2: _rise()
	guard=maxf(0,guard-dt)
	mirror=maxf(0,mirror-dt)
	rebirth=maxf(0,rebirth-dt)
	boost=maxf(0,boost-dt)
	slow=maxf(0,slow-dt)
	haste=maxf(0,haste-dt)
	decoy_time=maxf(0,decoy_time-dt)
	pulse=maxf(0,pulse-dt)
	feedback_time=maxf(0,feedback_time-dt)
	hurt_flash=maxf(0,hurt_flash-dt)
	for i in range(1,timers.size()): timers[i]=maxf(0,timers[i]-dt)
	for dummy in near:
		if not dummy is Beast: dummy.tick(dt)
	for i in range(bursts.size()-1,-1,-1):
		bursts[i][1]+=dt
		if bursts[i][1]>.45: bursts.remove_at(i)
	for i in range(shots.size()-1,-1,-1):
		if _fly(shots[i],dt):
			props.drop(shots[i])
			shots.remove_at(i)
		elif shots[i].has("art"): props.follow(shots[i],time)
	paper.tick(dt)
	picture_time=maxf(0,picture_time-dt)
	props.tick(dt)
	paint()
	queue_redraw()

## Draws the effects into the world, where walls and hills can hide them.
func paint():
	canvas.begin(g.camera)
	Fx.mantle(canvas,pulse,pulse_id,pulse_q)
	for pr in shots: Fx.shot(canvas,time,pr)
	for b in bursts: Fx.burst(canvas,b[0],b[1]/.45,b[2],b[3],b[4])
	if decoy_time>0: Fx.decoy(canvas,decoy,decoy_id,time)
	canvas.finish()

## Shots start just ahead of you, unless a wall is that close.
func _ahead(from:Vector3,dir:Vector3) -> Vector3:
	return from+dir*.6 if g.wall_between(from,from+dir*.6)==null else from

## Moves one shot. Returns true once it is spent.
func _fly(pr:Dictionary,dt:float) -> bool:
	var row:Array=Book.DATA[pr.skill]
	var effect:String=row[2]
	pr.trail.push_front(pr.pos)
	if pr.trail.size()>8: pr.trail.pop_back()
	if effect=="hunt":
		var target=_nearest(pr.pos,60)
		if target!=null: pr.vel=pr.pos.direction_to(target.centre())*row[6]
	pr.life-=dt
	var steps:=maxi(1,ceili(pr.vel.length()*dt/.25))
	var wall=g.wall_between(pr.pos,pr.pos+pr.vel*dt)
	var room:float=INF if wall==null else pr.pos.distance_to(wall)
	for k in steps:
		var next:Vector3=pr.pos+pr.vel*dt/steps
		room-=pr.pos.distance_to(next)
		if room<=0:
			bursts.append([wall,0.0,Book.SCHOOLS[row[1]][3],1.0,Fx.detail(pr)])
			return true
		for dummy in near:
			if dummy.down<=0 and next.distance_to(dummy.centre())<pr.get("reach",row[7]) and g.in_sight(next,dummy.centre()):
				if pr.has("tal"):   # talismans fly on through enemies
					if dummy not in pr.hurt:
						pr.hurt.append(dummy)
						paper.touch(pr.tal,dummy)
						bursts.append([next,0.0,Book.SCHOOLS[row[1]][3],1.3,.6])
					continue
				_land(dummy,row,next,pr.get("power",row[5]),Fx.detail(pr))
				props.land(pr.skill,dummy.spot)
				return true
		pr.pos=next
		if next.y<g.height_at(next.x,next.z) or g.solid_at(next):
			bursts.append([next,0.0,Book.SCHOOLS[row[1]][3],1.0,Fx.detail(pr)])
			if next.y<g.height_at(next.x,next.z)+.3: props.stick(pr.skill,props.ground(Vector2(next.x,next.z)))
			return true
	return pr.life<=0

func _land(dummy,row:Array,at:Vector3,power:int,q:float):
	var effect:String=row[2]
	if effect in ["fan","burnfan"]: power=ceili(power*.46)
	strike(dummy,power,effect)
	bursts.append([at,0.0,Book.SCHOOLS[row[1]][3],1.6,q])
	if effect not in ["burst","chain"]: return
	for other in near:
		if other!=dummy and other.spot.distance_to(dummy.spot)<(11.5 if effect=="chain" else 5.8) and g.in_sight(dummy.centre(),other.centre()):
			strike(other,roundi(power*.65),effect)
			bursts.append([other.centre(),0.0,Book.SCHOOLS[row[1]][3],1.2,q])

func _nearest(from:Vector3,reach:float):
	var found=null
	for dummy in near:
		var distance:=from.distance_to(dummy.centre())
		if dummy.down<=0 and distance<reach and g.in_sight(from,dummy.centre()):
			found=dummy
			reach=distance
	return found

func _draw():
	if g==null or not g.player_mode: return
	draw_set_transform(Vector2.ZERO,0,size/Vector2(1200,720))
	var camera:Camera3D=g.camera
	for dummy in near: _draw_dummy(dummy,camera)
	_draw_pictures()
	if pulse>0: Fx.release_flash(self,pulse,pulse_id,pulse_q)
	draw_arc(Vector2(600,360),7,0,TAU,24,Color(Fx.PALE,.8),1.5,true)
	draw_circle(Vector2(600,360),1.6,Fx.CYAN)
	if charge>0: Fx.charge(self,charge,max_qi(),time)
	if hurt_flash>0: draw_rect(Rect2(5,5,1190,710),Color("ff684f",hurt_flash*2.2),false,10)
	if feedback_time>0: Fx.text(self,feedback,Vector2(300,412),600,18,Fx.GOLD,HORIZONTAL_ALIGNMENT_CENTER)
	_draw_hud()

## Spells that show something on yourself: a feather, an eye, a book, a bell.
func _draw_pictures():
	if mirror>0 and mirror_id==53:
		var bell:=Props.art("golden_bell")
		draw_texture_rect(bell,Rect2(-60,-330,1320,1540),false,Color(1,1,1,.3*minf(1,mirror*2)))
	if rebirth>0 and rebirth_id==31:
		draw_texture_rect(Props.art("red_feather"),Rect2(1060,430+sin(time*2)*6,64,96),false,Color(1,1,1,minf(1,rebirth)))
	if picture_time<=0: return
	var age:=1.1-picture_time
	var fade:=Color(1,1,1,minf(1,picture_time*4))
	match picture_id:
		64: _frame("purple_eye",mini(3,int(age*7)),Rect2(440,120,320,160),fade)
		102: _frame("black_book",mini(3,int(age*6)),Rect2(456,380,288,192),fade)

func _frame(file:String,n:int,box:Rect2,tint:Color):
	var pic:=Props.art(file)
	var wide:float=float(pic.get_width())/Props.FRAMES[file]
	draw_texture_rect_region(pic,box,Rect2(n*wide,0,wide,pic.get_height()),tint)

func _draw_dummy(dummy,camera:Camera3D):
	var head:Vector3=dummy.spot+Vector3.UP*2.4
	if camera.position.distance_to(head)>45 or camera.is_position_behind(head): return
	var full:float=dummy.max_hp if dummy is Beast else dummy.FULL
	if dummy.hp>=full and dummy.number_time<=0 and dummy.status()=="": return
	if not g.in_sight(camera.position,head): return
	var p:=camera.unproject_position(head)
	draw_rect(Rect2(p-Vector2(35,0),Vector2(70,5)),Color("2b1720"))
	draw_rect(Rect2(p-Vector2(35,0),Vector2(70*dummy.hp/full,5)),Color("ff684f"))
	if dummy.down>0: Fx.text(self,"Beaten",p+Vector2(-60,-8),120,15,Fx.CYAN,HORIZONTAL_ALIGNMENT_CENTER)
	else:
		var icons:Array=dummy.states()
		for i in icons.size(): draw_texture_rect(Props.art("state_"+icons[i]),Rect2(p+Vector2((i-icons.size()*.5)*28+2,-30),Vector2(24,24)),false)
	if dummy.number_time>0: Fx.text(self,dummy.number,p+Vector2(-60,-38-26*(1-dummy.number_time)),120,20,Fx.GOLD,HORIZONTAL_ALIGNMENT_CENTER)

func _draw_hud():
	if book.debug:
		var every:=Book.all()
		var about:Array=Book.DATA[book.ready]
		Fx.text(self,"DEBUG  ·  F3 ends it  ·  mouse wheel: next spell  ·  %d / %d  ·  %s"%[every.find(book.ready)+1,every.size(),Book.SCHOOLS[about[1]][0]],Vector2(200,100),800,16,Fx.GOLD,HORIZONTAL_ALIGNMENT_CENTER)
		Fx.text(self,Book.EFFECTS[about[2]],Vector2(200,124),800,16,Fx.PALE,HORIZONTAL_ALIGNMENT_CENTER)
	var row:Array=Book.DATA[book.ready]
	var wait:float=timers[book.ready]
	var price:="%d qi"%row[3]
	if book.ready==Book.PALM: price="%d qi   ·   release F"%int(charge) if charge>0 else "hold F to charge"
	var held:Dictionary=paper.book.ready()
	if not held.is_empty(): Fx.text(self,"%s   ·   %s"%[held.name,"none left" if held.count<=0 else "%d left"%held.count],Vector2(300,594),600,20,paper.book.colour(held),HORIZONTAL_ALIGNMENT_CENTER)
	else: Fx.text(self,"%s   ·   %s"%[row[0],"%.1f s"%wait if wait>0 else price],Vector2(300,594),600,20,Fx.GOLD,HORIZONTAL_ALIGNMENT_CENTER)
	draw_rect(Rect2(66,582,180,9),Color("0b1a25cc"))
	draw_rect(Rect2(66,582,180*qi/max_qi(),9),Color("5fd3e8"))
	Fx.text(self,"Qi %d / %d"%[int(qi),int(max_qi())],Vector2(66,576),160,14,Fx.PALE)
	var path=g.cultivation
	var goal:="" if path.realm==7 else ("ready to advance (C)" if path.ready_to_advance() else "needs more than qi (C)" if path.gathered>=path.needed() else "Gathered %d / %d"%[floori(path.gathered),int(path.needed())])
	Fx.text(self,path.Trial.stage_name(path.realm,path.stage).replace("   "," "),Vector2(66,534),300,15,Fx.GOLD)
	Fx.text(self,goal,Vector2(66,554),300,14,Fx.PALE)
	if meditating: Fx.text(self,"Meditating   ·   +%d qi per second"%int(thickness),Vector2(300,440),600,20,Fx.CYAN,HORIZONTAL_ALIGNMENT_CENTER)
	var most:=int(max_health())
	for i in most:
		draw_circle(Vector2(1132-i*18,586),6,Color("ff8368") if most-i<=int(health) else Color("3a2a30"))
	Fx.quick_bar(self,book,self,604)
	var effects:=PackedStringArray()
	var left:=[guard,mirror,rebirth,boost,slow,haste,decoy_time]
	for i in left.size():
		if left[i]>0: effects.append("%s %.1f"%[["Guard","Reflect","Rebirth","Power","Slow","Haste","Decoy"][i],left[i]])
	if not effects.is_empty(): Fx.text(self,"     ".join(effects),Vector2(200,566),800,17,Fx.CYAN,HORIZONTAL_ALIGNMENT_CENTER)
