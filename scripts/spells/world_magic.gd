extends Control
## Spells in the open world. Uses the same spells, costs and quick keys as the
## spirit arena. Spirits and training dummies are targets;
## townspeople are never hurt.
const Book=preload("res://scripts/spells/catalog.gd")
const Fx=preload("res://scripts/spells/spell_fx.gd")
const Dummy=preload("res://scripts/spells/training_dummy.gd")
const MAX_HEALTH:=5
const NOVA_RANGE:=12.0
var g                 # the map
var book:Book
var qi:=100.0
var health:=float(MAX_HEALTH)
var timers:=PackedFloat32Array()
var shots:Array=[]
var bursts:Array=[]   # [position, age, colour, size]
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
var pulse:=0.0
var pulse_colour:=Fx.CYAN
var feedback:=""
var feedback_time:=0.0
var hurt_flash:=0.0

const Beast=preload("res://assets/beasts/spirit_beast.gd")
var beasts:Array=[]
var awake:Array=[]
var wild_scan:=0.0

func _habitats():
	var rng:=RandomNumberGenerator.new()
	rng.seed=12371
	var seen:={}
	for gate in g.gate_sites:
		var ti:int=gate[0]
		if seen.has(ti): continue
		var town:Array=g.Towns.TOWNS[ti]
		var species:int=g.Towns.PROVINCES.find_custom(func(province): return province[0]==town[1])
		var out:=Vector2(town[4],town[5]).direction_to(gate[1])
		for attempt in 14:
			var p:Vector2=gate[1]+out*rng.randf_range(56,112)+out.orthogonal()*rng.randf_range(24,56)*(1 if attempt%2 else -1)
			if _spawn(species,p,rng):
				seen[ti]=true
				if species in [0,6]:
					for i in 2: _spawn(species,p+out*(i+1)*6,rng)
				break
	# Wild encounters also occur away from roads.
	for i in 700:
		var p:=Vector2(rng.randf_range(-12000,11200),rng.randf_range(-8620,8620))
		_spawn(g._province_weights(p.x,p.y)[1],p,rng)

func _spawn(species:int,p:Vector2,rng:RandomNumberGenerator) -> bool:
	var beast:=Beast.new(species,Vector3(p.x,g.height_at(p.x,p.y),p.y),rng.randi())
	if not beast.safe(g,p): return false
	for offset in [Vector2.RIGHT*4,Vector2.DOWN*4]:
		if absf(g.height_at(p.x+offset.x,p.y+offset.y)-beast.spot.y)>1.9: return false
	beasts.append(beast)
	return true

func wildlife(dt:float):
	wild_scan-=dt
	if wild_scan<=0:
		wild_scan=.45
		awake.clear()
		for beast in beasts:
			if beast.spot.distance_squared_to(g.camera.position)<240*240:
				if beast.node==null: beast.show_in(g.world)
				awake.append(beast)
			elif beast.node!=null:
				beast.hide_node()
				near.erase(beast)
	for beast in awake:
		beast.tick(dt)
		beast.roam(g,dt*(.45 if slow>0 else 1.0))
		if beast.beaten:
			beast.beaten=false
			g.loot.spill(g,beast)

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	hide()

func setup(map,new_book:Book):
	g=map
	book=new_book
	timers.resize(Book.DATA.size())
	_habitats()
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

func reset():
	shots.clear()
	bursts.clear()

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
			book.cycle(-1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1)
			return true
	if event is InputEventKey and event.pressed and not event.echo:
		var key:int=event.physical_keycode
		if key==KEY_F:
			cast()
			return true
		if key>=KEY_1 and key<=KEY_9:
			book.select(key-KEY_1)
			return true
	return false

## A beast landed a hit: red frame and a message, so it is never silent.
func hurt_by(attacker:String):
	hurt_flash=.35
	say(attacker+" hits you",.9)

func say(message:String,seconds:=.7):
	feedback=message
	feedback_time=seconds

func cast():
	var id:int=book.ready
	var row:Array=Book.DATA[id]
	var effect:String=row[2]
	var power:int=row[5]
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
	pulse=.36
	if effect in ["fury","sacrifice"]: health-=1
	var dir:=Vector3.FORWARD.rotated(Vector3.RIGHT,g.pitch).rotated(Vector3.UP,g.yaw)
	var flat:=Vector2(-sin(g.yaw),-cos(g.yaw))
	match effect:
		"ward": guard=maxf(guard,1.1+power*.035)
		"reflect": mirror=4
		"focus": qi=minf(100,qi+35)
		"rebirth": rebirth=15
		"slow": slow=5
		"haste": haste=6
		"fury": boost=8
		"sight": boost=6
		"decoy":
			decoy=g.player_pos+Vector3.UP*1.2
			decoy_time=4
		"heal": health=minf(MAX_HEALTH,health+1+int(power/35.0))
		"cleanse": health=minf(MAX_HEALTH,health+1)
		"clean": pass
		"leap":
			g.player_vel_y=8.0+power*.06
			g.on_ground=false
		"blink","phase": _blink(flat,power,effect=="phase")
		"nova","burnnova","frostnova","roots","purge","bloom","sacrifice":
			if effect=="bloom": health=minf(MAX_HEALTH,health+1)
			for dummy in near:
				if dummy.spot.distance_to(g.player_pos)<=NOVA_RANGE:
					strike(dummy,power*2 if effect=="sacrifice" else power,effect)
		_:
			var spread:=2 if effect in ["fan","burnfan"] else 0
			var from:Vector3=g.player_pos+Vector3.UP*preload("res://scripts/player_scale.gd").PALM
			for i in range(-spread,spread+1):
				var ray:=dir.rotated(Vector3.UP,i*.145)
				shots.append({"pos":from+ray*.6,"vel":ray*row[6],"skill":id,"life":2.6,"trail":[]})
			pulse=.12

## Walks the whole way in tiny steps, so a blink stops at walls. Void Walk
## passes through them and comes out on free ground.
func _blink(dir:Vector2,power:int,through:bool):
	var from:=Vector2(g.player_pos.x,g.player_pos.z)
	var to:=from+dir*(5+power*.35)
	var spot:Vector2=g.push_out(to) if through else g.slide(from,to)
	if through and g.overlap(spot)>.02: spot=g.slide(from,to)
	bursts.append([g.player_pos+Vector3.UP,0.0,pulse_colour,1.4])
	var ground:float=g.walk_height(spot.x,spot.y)
	g.player_pos=Vector3(spot.x,maxf(ground,g.player_pos.y) if not g.on_ground else ground,spot.y)

func strike(dummy,power:int,effect:String):
	if dummy.down>0: return
	dummy.hit(roundi(power*(1.4 if boost>0 else 1.0)*(1.4 if dummy.mark>0 else 1.0)),effect)
	if effect=="drain": health=minf(MAX_HEALTH,health+1)

func tick(dt:float):
	time+=dt
	scan-=dt
	if scan<=0:
		scan=.5
		_gather(g.player_pos)
	qi=minf(100,qi+11*dt)
	health=minf(MAX_HEALTH,health+dt/20)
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
		if _fly(shots[i],dt): shots.remove_at(i)
	queue_redraw()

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
	for k in steps:
		var next:Vector3=pr.pos+pr.vel*dt/steps
		for dummy in near:
			if dummy.down<=0 and next.distance_to(dummy.centre())<row[7]:
				_land(dummy,row,next)
				return true
		pr.pos=next
		if next.y<g.height_at(next.x,next.z) or g.solid_at(next):
			bursts.append([next,0.0,Book.SCHOOLS[row[1]][3],1.0])
			return true
	return pr.life<=0

func _land(dummy,row:Array,at:Vector3):
	var effect:String=row[2]
	var power:int=row[5]
	if effect in ["fan","burnfan"]: power=ceili(power*.46)
	strike(dummy,power,effect)
	bursts.append([at,0.0,Book.SCHOOLS[row[1]][3],1.6])
	if effect not in ["burst","chain"]: return
	for other in near:
		if other!=dummy and other.spot.distance_to(dummy.spot)<(11.5 if effect=="chain" else 5.8):
			strike(other,roundi(power*.65),effect)
			bursts.append([other.centre(),0.0,Book.SCHOOLS[row[1]][3],1.2])

func _nearest(from:Vector3,reach:float):
	var found=null
	for dummy in near:
		var distance:=from.distance_to(dummy.centre())
		if dummy.down<=0 and distance<reach:
			found=dummy
			reach=distance
	return found

func _draw():
	if g==null or not g.player_mode: return
	draw_set_transform(Vector2.ZERO,0,size/Vector2(1200,720))
	var camera:Camera3D=g.camera
	for pr in shots: Fx.shot(self,camera,1,time,pr)
	for b in bursts:
		if camera.is_position_behind(b[0]): continue
		var reach:=clampf(420*b[3]/maxf(1,camera.position.distance_to(b[0])),8,150)
		var age:float=b[1]/.45
		var p:=camera.unproject_position(b[0])
		draw_arc(p,reach*(.3+age),0,TAU,40,Color(b[2],1-age),4,true)
		draw_circle(p,reach*.45*(1-age),Color(b[2],.4*(1-age)))
	if decoy_time>0 and not camera.is_position_behind(decoy):
		Fx.spark(self,camera.unproject_position(decoy),clampf(160/maxf(1,camera.position.distance_to(decoy)),5,40),Fx.CYAN)
	for dummy in near: _draw_dummy(dummy,camera)
	if pulse>0: draw_arc(Vector2(600,360),20+(.36-pulse)*620,0,TAU,96,Color(pulse_colour,pulse*2),4,true)
	draw_arc(Vector2(600,360),7,0,TAU,24,Color(Fx.PALE,.8),1.5,true)
	draw_circle(Vector2(600,360),1.6,Fx.CYAN)
	if hurt_flash>0: draw_rect(Rect2(5,5,1190,710),Color("ff684f",hurt_flash*2.2),false,10)
	if feedback_time>0: Fx.text(self,feedback,Vector2(300,412),600,18,Fx.GOLD,HORIZONTAL_ALIGNMENT_CENTER)
	_draw_hud()

func _draw_dummy(dummy,camera:Camera3D):
	var head:Vector3=dummy.spot+Vector3.UP*2.4
	if camera.position.distance_to(head)>45 or camera.is_position_behind(head): return
	var full:float=dummy.max_hp if dummy is Beast else dummy.FULL
	if dummy.hp>=full and dummy.number_time<=0 and dummy.status()=="": return
	var p:=camera.unproject_position(head)
	draw_rect(Rect2(p-Vector2(35,0),Vector2(70,5)),Color("2b1720"))
	draw_rect(Rect2(p-Vector2(35,0),Vector2(70*dummy.hp/full,5)),Color("ff684f"))
	var word:String="Beaten" if dummy.down>0 else dummy.status()
	if word!="": Fx.text(self,word,p+Vector2(-60,-8),120,15,Fx.CYAN,HORIZONTAL_ALIGNMENT_CENTER)
	if dummy.number_time>0: Fx.text(self,dummy.number,p+Vector2(-60,-26-26*(1-dummy.number_time)),120,20,Fx.GOLD,HORIZONTAL_ALIGNMENT_CENTER)

func _draw_hud():
	var row:Array=Book.DATA[book.ready]
	var wait:float=timers[book.ready]
	Fx.text(self,"%s   ·   %s"%[row[0],"%.1f s"%wait if wait>0 else "%d qi"%row[3]],Vector2(300,594),600,20,Fx.GOLD,HORIZONTAL_ALIGNMENT_CENTER)
	draw_rect(Rect2(66,582,180,9),Color("0b1a25cc"))
	draw_rect(Rect2(66,582,1.8*qi,9),Color("5fd3e8"))
	Fx.text(self,"Qi %d"%int(qi),Vector2(66,576),100,14,Fx.PALE)
	for i in MAX_HEALTH:
		draw_circle(Vector2(1132-i*18,586),6,Color("ff8368") if MAX_HEALTH-i<=int(health) else Color("3a2a30"))
	Fx.quick_bar(self,book,self,604)
	var effects:=PackedStringArray()
	var left:=[guard,mirror,rebirth,boost,slow,haste,decoy_time]
	for i in left.size():
		if left[i]>0: effects.append("%s %.1f"%[["Guard","Reflect","Rebirth","Power","Slow","Haste","Decoy"][i],left[i]])
	if not effects.is_empty(): Fx.text(self,"     ".join(effects),Vector2(200,566),800,17,Fx.CYAN,HORIZONTAL_ALIGNMENT_CENTER)
