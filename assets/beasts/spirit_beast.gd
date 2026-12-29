extends "res://scripts/spells/training_dummy.gd"
## Shares damage, binding, venom and burning with the training targets.
const NAMES:=["Jade-Hoof Deer","Moon Fox","Reef Turtle","Jade Python","Ironback Panda","Mirage Fox","Steppe Wolf","White Tiger","Ironhide Boar"]
const RANK:=[1,2,2,3,2,2,2,3,1]
const FUR:=["ae724b","bddaf1","386559","277b5d","d7d4be","df9451","626476","efe4d4","634639"]
const AURA:=["6fffc9","b2efff","5cffda","beff6d","e8c077","ffb94b","92bdff","6bfbff","ff7936"]
const DARK:=Color("24212a")
const WHITE:=Color("f7ead0")
var species:int
var home:Vector2
var target:Vector2
var rng:=RandomNumberGenerator.new()
var wait:=0.0
var gait:=0.0
var limbs:Array=[]
var anger:=0.0
var cooldown:=0.0
var max_hp:float
var title:Label3D

func _init(kind:int,at:Vector3,seed_value:int):
	species=kind
	spot=at
	home=Vector2(at.x,at.z)
	target=home
	rng.seed=seed_value
	max_hp=float([0,72,134,210][RANK[kind]])
	hp=max_hp
	facing=rng.randf_range(-PI,PI)

func centre() -> Vector3:
	return spot+Vector3.UP*(.42 if species in [2,3] else .84)

func oval(p:Vector3,extent:Vector3,col:Color,light:=false) -> MeshInstance3D:
	var mesh:=SphereMesh.new()
	mesh.radial_segments=8
	mesh.rings=4
	var piece:=_part(mesh,p,col)
	piece.scale=extent
	if light: skin.back().shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	return piece

func horn(a:Vector3,b:Vector3,width:float,col:Color):
	var piece:=_part(_drum(.012,width,a.distance_to(b)),(a+b)*.5,col)
	piece.quaternion=Quaternion(Vector3.UP,a.direction_to(b))

func show_in(parent:Node3D):
	node=Node3D.new()
	parent.add_child(node)
	node.position=spot
	node.rotation.y=facing
	limbs.clear()
	var fur:=Color(FUR[species])
	var glow:=Color(AURA[species])
	var low:=species in [2,3]
	var y:=.52 if low else .96
	var h:=y+(.72 if species==0 else .19)
	var head:=Vector3(0,h,.92)
	if species==3:
		for i in 12:
			var scale_factor:=1.0-i*.052
			limbs.append(oval(Vector3(0,.27,.68-i*.29),Vector3(.63,.28,.84)*scale_factor,fur if i%3 else glow))
		oval(Vector3(0,.48,.74),Vector3(.45,.4,.51),fur)
	else:
		var thick:=species in [2,4,8]
		oval(Vector3(0,y,0),Vector3(1.22 if thick else .77,.52 if thick else .39,1.94),fur)
		if species==0: oval(Vector3(0,1.32,.68),Vector3(.43,.58,.49),fur).rotation.x=.35
		for side in [-1,1]:
			for end in [-1,1]:
				var leg:=Node3D.new()
				node.add_child(leg)
				leg.position=Vector3(side*(.4 if thick else .24),y*.84,end*.53)
				var limb:=oval(Vector3.ZERO,Vector3(.27,y*.44,.33),DARK if species in [4,8] else fur.darkened(.21))
				limb.reparent(leg,false)
				limb.position.y=-y*.4
				var paw:=oval(Vector3.ZERO,Vector3(.28,.11,.39),glow if species==0 else DARK)
				paw.reparent(leg,false)
				paw.position=Vector3(0,-y*.84+.1,.055)
				limbs.append(leg)
		if species==2:
			oval(Vector3(0,.69,-.07),Vector3(1.58,.57,1.92),fur.darkened(.4))
			for j in 6:
				oval(Vector3(.5*sin(j*TAU/6),1,.58*cos(j*TAU/6)-.07),Vector3(.4,.1,.49),fur.lightened(.18))
		elif species in [1,5,6,7]:
			var bushy:=species in [1,5]
			oval(Vector3(0,y+.15,-1.24),Vector3(.54 if bushy else .21,.26 if bushy else .11,1.44),fur).rotation.x=.52
			oval(Vector3(0,y+.43,-1.75),Vector3(.35,.17,.56),glow,true).rotation.x=.52
		elif species==8:
			for j in 6: horn(Vector3(0,1.3,.52-j*.2),Vector3(0,1.76,.22-j*.2),.135,DARK)
		if species==7:
			for j in 5:
				oval(Vector3(0,y+.095,.54-j*.26),Vector3(.8,.33,.11),DARK)
	oval(head,Vector3(.75,.35,.76) if species in [4,7,8] else Vector3(.56,.27,.65),fur)
	oval(head+Vector3(0,-.08,.32),Vector3(.42,.14,.42),DARK if species==8 else WHITE)
	oval(head+Vector3(0,0,.51),Vector3(.16,.065,.09),DARK)
	for side in [-1,1]:
		if species in [4,7]:
			oval(head+Vector3(.25*side,.29,0),Vector3(.29,.155,.19),DARK)
			oval(head+Vector3(.19*side,.045,.276),Vector3(.25,.135,.12),DARK)
		elif not low:
			horn(head+Vector3(.16*side,.17,0),head+Vector3(.29*side,.51,-.08),.14,fur)
		oval(head+Vector3(.19*side,.056,.335),Vector3(.109,.052,.09),glow,true)
		if species==0:
			var root:=head+Vector3(.14*side,.2,-.07)
			horn(root,root+Vector3(side*.43,.78,-.23),.065,glow)
			horn(root+Vector3(side*.18,.32,-.1),root+Vector3(side*.15,.74,.1),.05,glow)
		if species==8: horn(head+Vector3(.21*side,-.17,.32),head+Vector3(.44*side,.21,.56),.078,WHITE)
	title=Label3D.new()
	title.text=NAMES[species]+"  ·  Rank "+str(RANK[species])
	title.position.y=h+1.15
	title.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	title.font_size=32
	title.pixel_size=.007
	title.modulate=glow
	title.visibility_range_end=32
	node.add_child(title)

func hit(amount:int,effect:String):
	super.hit(amount,effect)
	anger=9
	wait=0

func fall():
	super.fall()
	down=35
	anger=0

func tick(dt:float):
	var old_hp:=hp
	var was_down:=down>0
	super.tick(dt)
	hp=minf(max_hp,hp)
	if not was_down and idle>5: hp=minf(old_hp+dt*1.5,hp)
	if was_down and down<=0:
		spot.x=home.x
		spot.z=home.y
	if node!=null:
		node.visible=down<.01 or down>33.8
		title.visible=down<=0

func safe(g,p:Vector2) -> bool:
	if absf(p.x)>12200 or absf(p.y)>8800: return false
	if g.road_distance(p)<6 or g._river_distance(p.x,p.y)<29 or g.overlap(p)>.01: return false
	if g.height_at(p.x,p.y)<3: return false
	for lake in g.LAKES:
		if ((p-Vector2(lake[0]))/Vector2(1370,910)).length()<1: return false
	var cell:=Vector2i((p/900).floor())
	for x in range(-1,2):
		for z in range(-1,2):
			for i in g.town_bucket.get(cell+Vector2i(x,z),[]):
				var t:Array=g.Towns.TOWNS[i]
				if p.distance_to(Vector2(t[4],t[5]))<g.TIER_FOOTPRINT[t[2]]*.5+14: return false
	return true

func roam(g,dt:float):
	if down>0 or bound>0 or node==null: return
	anger=maxf(0,anger-dt)
	wait-=dt
	cooldown-=dt
	var p:=Vector2(spot.x,spot.z)
	var focus:Vector3=g.magic.decoy if g.magic.decoy_time>0 else g.player_pos
	var visitor:=Vector2(focus.x,focus.z)
	var distance:=p.distance_to(visitor)
	var shy:=species in [0,1,5]
	var speed:=1.45 if species!=2 else .75
	if g.player_mode and shy and distance<12:
		target=p+visitor.direction_to(p)*14
		speed=5.1
	elif g.player_mode and anger>0 and not shy and distance<36:
		target=visitor
		speed=4.8
		if distance<2 and cooldown<=0:
			cooldown=1.8
			if g.magic.decoy_time<=0 and g.magic.guard<=0 and absf(spot.y-focus.y)<1.5:
				if g.magic.mirror>0: hit(26,"reflect")
				elif g.magic.health<=1 and g.magic.rebirth>0:
					g.magic.health=3
					g.magic.rebirth=0
				else:
					g.magic.health=maxf(1,g.magic.health-1)
					if g.magic.health<=1: anger=0
	else:
		if wait>0: return
		if p.distance_to(target)<.6 or p.distance_to(home)>43:
			target=home+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(3,29)
			wait=rng.randf_range(.3,2.4)
			return
	var next:=p.move_toward(target,dt*speed)
	if next.distance_to(home)>55 or not safe(g,next) or absf(g.height_at(next.x,next.y)-spot.y)>.45:
		target=home
		anger=0
		return
	var d:=p.direction_to(next)
	facing=rotate_toward(facing,atan2(d.x,d.y),dt*6)
	spot=Vector3(next.x,g.height_at(next.x,next.y),next.y)
	node.position=spot
	gait+=speed*dt*4
	for j in limbs.size():
		if species==3: limbs[j].position.x=.34*sin(gait*.5-j*.69)
		else: limbs[j].rotation.x=sin(gait)*.42*(1 if j in [0,3] else -1)
