extends Node3D
## World-space spell sprites and meshes.
## Only the look is decided here. world_magic.gd decides what a spell does.
const RootMesh:=preload("res://scripts/spells/world_tree_root.gd")
const ROOT_COUNT:=24
const FOLDER:="res://assets/spells/"
## Pictures with several frames side by side.
const FRAMES:={"fire_spread":8,"water_spread":8,"slip_burning":4,"sword_crane":4,"sword_leaf":4,"flame_serpent":4,"vermilion_bird":4,"river_dragon":4,"poison_snake":4,"poison_scorpion":4,"poison_centipede":4,"poison_toad":4,"poison_spider":4,"red_crow":4,"purple_eye":4,"white_lotus":4,"black_book":4,"soul_rose":4,"sky_gate":3,"sky_shard":4,"vine":4,"flowers":4,"trigram":8,"element_stone":5,"finger_flame":4}
const SEE_THROUGH:=["sword_qi_standing","golden_bell"]
const POISONS:=["poison_snake","poison_scorpion","poison_centipede","poison_toad","poison_spider"]

## Spell -> [picture, height in metres, kind]. "blade" points where it flies,
## "beast" is seen from the side, "spin" turns, "wall" stands on the ground.
const FLY:={
	17:["sword_flying",.42,"blade"],19:["sword_flying",.36,"blade"],20:["sword_crane",1.5,"beast"],
	21:["sword_leaf",.4,"spin"],25:["sword_rusty",.45,"blade"],27:["slip_burning",.7,"spin"],
	28:["flame_serpent",1.1,"beast"],36:["river_dragon",2.4,"beast"],38:["ice_needle",.13,"blade"],
	42:["vine_seed",.25,"spin"],47:["",.7,"beast"],57:["city_wall",5.0,"wall"],
	81:["slip_yellow",.6,"spin"],82:["slip_red",.6,"spin"],83:["slip_white",.6,"spin"],113:["finger_flame",.4,"beast"]
}
## Spell -> [picture, height, seconds, how it comes]. Shown at whatever was hit.
const LAND:={
	8:["buddha_finger",4.2,2.2,"rise"],9:["golden_palm",6.0,1.1,"fall"],32:["furnace",4.0,1.6,"fall"],
	42:["vine",2.2,2.0,"grow"],43:["thorn_bush",1.3,2.5,"rise"],49:["giant_root",5.5,2.4,"root_mesh"],
	51:["rock_spear",3.4,1.6,"rise"],54:["small_mountain",4.6,1.6,"fall"],85:["element_stone",.6,2.0,"circle"],
	103:["black_palm",7.0,1.2,"fall"],110:["sky_shard",1.6,1.4,"rain"]
}
## Swords that hit the ground stay in it for a while.
const STUCK:={17:["sword_standing",1.25,5.0],19:["sword_standing",1.25,3.0],25:["sword_standing",1.25,2.0]}
var things:Array=[]
var rng:=RandomNumberGenerator.new()
var g

## Pictures are kept. A freshly loaded one would be gone again before a menu or
## the screen gets to draw it.
static var pictures:={}

static func art(file:String) -> Texture2D:
	if not pictures.has(file): pictures[file]=load(FOLDER+file+".png")
	return pictures[file]

## The sprites spells show when they are cast, see cast() and the screen pictures.
const SHOWN:={23:"sword_qi_standing",29:"vermilion_bird",31:"red_feather",40:"tortoise_plate",45:"flowers",53:"golden_bell",64:"purple_eye",69:"step_cloud",76:"white_lotus",78:"golden_needle",84:"trigram",88:"karma_wheel",99:"red_crow",102:"black_book",105:"soul_rose",108:"sky_gate",109:"sky_scroll"}

## One sprite that stands for a spell in the menus, or "" if it has none.
static func picture(id:int) -> String:
	if SHOWN.has(id): return SHOWN[id]
	if FLY.has(id) and FLY[id][0]!="": return FLY[id][0]
	if LAND.has(id): return LAND[id][0]
	return POISONS[0] if FLY.has(id) else ""

func make(file:String,height:float) -> Sprite3D:
	var s:=Sprite3D.new()
	s.texture=art(file)
	s.hframes=FRAMES.get(file,1)
	s.pixel_size=height/s.texture.get_height()
	s.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.alpha_cut=SpriteBase3D.ALPHA_CUT_DISABLED if file in SEE_THROUGH else SpriteBase3D.ALPHA_CUT_DISCARD
	s.double_sided=true
	add_child(s)
	return s

func clear():
	for thing in things: thing.node.queue_free()
	things.clear()
	for child in get_children(): child.queue_free()

## A picture that stands somewhere for a while. `at` is the ground under it.
func put(file:String,height:float,at:Vector3,seconds:float,how:="stand",wait:=0.0,frame:=-1) -> Dictionary:
	var node:=make(file,height)
	node.hide()
	if frame>=0: node.frame=frame%node.hframes
	var thing:={"node":node,"at":at,"height":height,"age":-wait,"life":seconds,"how":how,"frame":frame,"drift":Vector3.ZERO}
	things.append(thing)
	return thing

func ground(at:Vector2) -> Vector3:
	return Vector3(at.x,g.walk_height(at.x,at.y),at.y)

## Dress a shot. Returns false if the spell has no picture that flies.
func dress(pr:Dictionary) -> bool:
	if not FLY.has(pr.skill): return false
	var row:Array=FLY[pr.skill]
	pr.art=make(POISONS[rng.randi()%5] if row[0]=="" else row[0],row[1])
	pr.kind=row[2]
	follow(pr,0)
	return true

func follow(pr:Dictionary,time:float):
	var node:Sprite3D=pr.art
	var eye:Transform3D=g.camera.global_transform
	node.global_position=pr.pos
	match pr.kind:
		"blade":
			# Tip forward and a little up, so you see the blade from behind.
			var tip:Vector3=(pr.vel.normalized()+eye.basis.y*.55).normalized()
			var flat:Vector3=(eye.origin-pr.pos).cross(tip)
			if flat.length()<.01: flat=eye.basis.y
			flat=flat.normalized()
			node.global_basis=Basis(tip,flat,tip.cross(flat))
		"wall":
			node.global_basis=_upright(pr.pos)
			node.global_position.y=g.walk_height(pr.pos.x,pr.pos.z)+node.pixel_size*node.texture.get_height()*.5
		_:
			node.global_basis=eye.basis
			if pr.kind=="spin" and node.hframes==1: node.rotate_object_local(Vector3.BACK,sin(time*9+pr.vel.x)*.5)
			if pr.kind=="beast": node.flip_h=pr.vel.dot(eye.basis.x)<-1
	if node.hframes>1: node.frame=int(time*10)%node.hframes

func _upright(at:Vector3) -> Basis:
	var eye:Vector3=g.camera.global_position
	return Basis(Vector3.UP,atan2(eye.x-at.x,eye.z-at.z))

func drop(pr:Dictionary):
	if pr.has("art"): pr.art.queue_free()

## A spell hit this target.
func land(id:int,at:Vector3):
	if not LAND.has(id): return
	var row:Array=LAND[id]
	match row[3]:
		"root_mesh":
			# Wrap the target immediately, leaving its centre visible.
			for i in 2:
				var offset:=Vector3.RIGHT.rotated(Vector3.UP,i*PI+.4)
				_root(at+offset*1.25,i*PI+.4+PI,row[1],i,0.0)
		"circle":
			for i in 5:
				var thing:=put(row[0],row[1],at+Vector3.UP*1.1,row[2],"circle",0,i)
				thing.turn=i*TAU/5
		"rain":
			for i in 7: put(row[0],row[1],ground(Vector2(at.x,at.z)+Vector2.from_angle(i*2.4)*i*.55),row[2],"fall",i*.07,i)
		_: put(row[0],row[1],at,row[2],row[3])

## A shot hit the ground here.
func stick(id:int,at:Vector3):
	if STUCK.has(id): put(STUCK[id][0],STUCK[id][1],at,STUCK[id][2])
	elif id in [8,9,43,51,103,110,42]: land(id,at)

func _root(at:Vector3,yaw:float,height:float,index:int,delay:float):
	var mesh:=RootMesh.new()
	add_child(mesh)
	mesh.global_position=at
	mesh.rotation.y=yaw
	mesh.build(height,index)
	things.append({"node":mesh,"how":"root_mesh","age":-delay,"life":LAND[49][2]-delay})

## Things that appear around you as you cast. `ahead` is where you look, flat.
func cast(id:int,feet:Vector3,ahead:Vector2,nova_range:float):
	var here:=Vector2(feet.x,feet.z)
	match id:
		23:
			for i in 34:
				var p:=here+Vector2.from_angle(i*2.4)*(2.5+9.0*sqrt(float(i)/34))
				put("sword_qi_standing",1.3,ground(p),2.6,"rise",i*.012)
		29:
			var bird:=put("vermilion_bird",3.2,feet+Vector3(ahead.x,0,ahead.y)*5+Vector3.UP*1.2,1.3)
			bird.drift=Vector3(ahead.x,.35,ahead.y)*13
		40:
			for i in 6:
				var plate:=put("tortoise_plate",1.2,feet+Vector3.UP*1.45,2.4,"circle")
				plate.turn=i*TAU/6
				plate.wide=1.9
		45:
			for i in 46: put("flowers",.5+.25*rng.randf(),ground(here+Vector2.from_angle(i*2.4)*(1.6+7.0*sqrt(i/46.0))),3.2,"rise",.012*i,i)
		49:
			# Sweep from the viewing direction. All roots recede together.
			for i in ROOT_COUNT:
				var phase:=float(i)/ROOT_COUNT
				var angle:=ahead.angle()+phase*TAU
				var foot:=ground(here+Vector2.from_angle(angle)*nova_range)
				_root(foot,PI-angle,LAND[49][1]*(.87+.13*cos(i*2.4)),i,phase*.72)
		69: put("step_cloud",.7,feet-Vector3.UP*.35,2.0)
		76: put("white_lotus",1.1,ground(here+ahead*2.8),1.8,"grow")
		78:
			for i in 9:
				var needle:=put("golden_needle",.75,feet+Vector3.UP*1.4,4.0,"circle")
				needle.turn=i*TAU/9
				needle.wide=1.7
		84:
			for i in 8:
				var turn:=ahead.angle()+i*TAU/8
				var sign:=put("trigram",.9,ground(here+Vector2.from_angle(turn)*3.4)+Vector3.UP*.06,3.0,"flat",i*.05,i)
				sign.turn=turn
				sign.node.modulate=Color("ffd98a")
		88: put("karma_wheel",3.4,feet+Vector3(ahead.x,0,ahead.y)*9+Vector3.UP*2.4,3.2,"wheel")
		99:
			for i in 26:
				var crow:=put("red_crow",.7,feet+Vector3.UP*(.6+rng.randf()*1.4),1.1,"stand",0)
				crow.drift=Vector3(cos(i*2.4),.05+.2*rng.randf(),sin(i*2.4))*11
		105: put("soul_rose",5.0,ground(here+ahead*6),4.0,"grow")
		108: put("sky_gate",22.0,feet+Vector3(ahead.x,0,ahead.y)*42+Vector3.UP*13,3.6,"grow")
		109: put("sky_scroll",7.0,feet+Vector3(ahead.x,0,ahead.y)*46+Vector3.UP*20,3.4)

func tick(dt:float):
	for i in range(things.size()-1,-1,-1):
		var thing:Dictionary=things[i]
		thing.age+=dt
		var node:Node3D=thing.node
		if thing.age>=thing.life:
			node.queue_free()
			things.remove_at(i)
			continue
		if thing.age<0: continue
		if thing.how=="root_mesh":
			thing.node.pose(thing.age,thing.life-thing.age)
		else: _pose(thing)

func _pose(thing:Dictionary):
	var node:Sprite3D=thing.node
	var age:float=thing.age
	var full:float=thing.height
	var foot:Vector3=thing.at+thing.drift*age
	var rise:=0.0   # how far it is lifted from standing on the ground
	node.show()
	match thing.how:
		"rise": rise=-full*pow(1-minf(age/.22,1),2)
		"fall": rise=16*pow(1-minf(age/.24,1),2)
	if thing.how=="circle":
		var a:float=thing.turn+age*1.7
		foot+=Vector3(cos(a),0,sin(a))*thing.get("wide",1.3)+Vector3.DOWN*full*.5
	node.global_position=foot+Vector3.UP*(full*.5+rise)
	node.global_basis=_upright(node.global_position)
	if thing.how=="flat":
		node.global_position=foot
		node.global_basis=Basis(Vector3.UP,-thing.turn-PI*.5)*Basis(Vector3.RIGHT,-PI*.5)
	elif thing.how=="wheel": node.rotate_object_local(Vector3.BACK,-age*2.2)
	if thing.how=="spread":
		# First four frames open once. Keep the four moving crests alive.
		var step:=int(age*thing.rate)
		node.frame=step if step<4 else 4+(step+int(thing.phase))%4
		if thing.has("side"):
			var side:Vector2=thing.side
			node.global_basis=Basis(Vector3.UP,atan2(-side.y,side.x))
		var fade_out:=clampf((thing.life-age)/.32,0.01,1.0)
		node.scale=Vector3(thing.width/(2.0*full),fade_out,1.0)
		node.global_position=foot+Vector3.UP*(full*.5*fade_out-.025)
		return
	if node.hframes>1 and thing.frame<0:
		# Growing things open once. Everything else moves all the time.
		node.frame=mini(node.hframes-1,int(age/thing.life*2.2*node.hframes)) if thing.how=="grow" else int(age*10)%node.hframes
	var left:float=thing.life-age
	var fade:=clampf(left/.3,0,1)
	if node.alpha_cut==SpriteBase3D.ALPHA_CUT_DISABLED: node.modulate.a=fade
	elif fade<1 and thing.how in ["rise","grow"]: node.global_position.y-=full*pow(1-fade,2)
	else: node.scale=Vector3.ONE*maxf(.01,fade)*1.0
