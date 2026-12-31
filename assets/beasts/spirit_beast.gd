extends "res://scripts/spells/training_dummy.gd"
## Shares damage, binding, venom and burning with the training targets.
const NAMES:=["Jade-Hoof Deer","Moon Fox","Reef Turtle","Jade Python","Ironback Panda","Mirage Fox","Steppe Wolf","White Tiger","Ironhide Boar"]
const REALMS=preload("res://scripts/cultivation/trials.gd").REALMS
const BASE_HP:=[144,268,268,420,268,268,268,420,144]
## Health times this, and spirit points lost per hit, for each realm.
const MIGHT:=[1.,1.3,1.7,2.3,3.,4.,5.5,8.]
const DAMAGE:=[1.,1.,1.,1.5,2.,2.5,3.,4.]
## Guardians are bosses: the same health for each of them, times MIGHT.
const GUARDIAN_HP:=2850.
const GROWTH:=[.35,0.,.85,.55,.44,0.,.26,.50,.60]
const THRESHOLDS:=[31,55,72,84,92,97,99,100]
var realm:int
var body_scale:float

static func variant(kind:int,level:int)->Texture2D:
	var base:Texture2D=SHEETS[kind]
	if level==0: return base
	var stem:=base.resource_path.get_file().get_basename()
	return load("res://assets/beasts/realms/%s/%s.png"%[stem,REALMS[level].to_snake_case()])

const AURA:=["6fffc9","b2efff","5cffda","beff6d","e8c077","ffb94b","92bdff","6bfbff","ff7936"]
const SHEETS:=[
	preload("res://assets/sprites/jade_hoof_deer.png"),
	preload("res://assets/sprites/moon_fox.png"),
	preload("res://assets/sprites/reef_turtle.png"),
	preload("res://assets/sprites/jade_python.png"),
	preload("res://assets/sprites/ironback_panda.png"),
	preload("res://assets/sprites/mirage_fox.png"),
	preload("res://assets/sprites/steppe_wolf.png"),
	preload("res://assets/sprites/white_tiger.png"),
	preload("res://assets/sprites/ironhide_boar.png"),
]
# Animation sheets live separately so realm, attack and defeat art stays intact.
const STRIDE_METRES:=[1.95,1.30,1.04,1.8,1.54,1.30,1.64,1.86,1.42]
var rest_sheet:Texture2D
var stride_sheet:Texture2D
var walking:=false
var breath:=0.0
var species:int
var home:Vector2
var target:Vector2
var rng:=RandomNumberGenerator.new()
var wait:=0.0
var gait:=0.0

var anger:=0.0
var cooldown:=0.0
var max_hp:float
const Guardians=preload("res://assets/beasts/guardians.gd")
var guardian_name:=""
var form:=""
var icon:=-1
var aura:=Color.WHITE
var lights:Array[Sprite3D]=[]
var title:Label3D
var beaten:=false       # just fell; the world spills its loot once

func _init(kind:int,at:Vector3,seed_value:int,level:=-1):
	species=kind
	spot=at
	home=Vector2(at.x,at.z)
	target=home
	rng.seed=seed_value
	realm=clampi(level,0,REALMS.size()-1)
	if level<0:
		var roll:=posmod(seed_value,100)
		while roll>=THRESHOLDS[realm]: realm+=1
	body_scale=1.0+GROWTH[kind]*float(realm)/7.0
	max_hp=roundf(BASE_HP[kind]*MIGHT[realm])
	hp=max_hp
	full=max_hp
	facing=rng.randf_range(-PI,PI)

func assign_guardian(profile:Array):
	guardian_name=profile[1]
	aura=Color(profile[2])
	icon=profile[3]
	form=profile[4]
	body_scale=1.0+.065*realm
	max_hp=roundf(GUARDIAN_HP*MIGHT[realm])
	hp=max_hp
	full=max_hp

func hide_node():
	lights.clear()
	rest_sheet=null
	stride_sheet=null
	super.hide_node()

func centre() -> Vector3:
	if icon>=0: return spot+Vector3.UP*body_scale*1.04
	return spot+Vector3.UP*body_scale*(.42 if species in [2,3] else .84)

func show_in(parent:Node3D):
	if icon>=0:
		stride_sheet=load("res://assets/walk/beasts/guardians%d.png" % (icon/18))
		mount(parent,stride_sheet,9,18)
		sprite.frame=icon%18*9
		sprite.offset.y=48
		sprite.pixel_size=2.65/96.0
	else:
		rest_sheet=variant(species,realm)
		var stem:String=SHEETS[species].resource_path.get_file().get_basename()
		stride_sheet=load("res://assets/walk/beasts/%s_%s.png"%[stem,REALMS[realm].to_snake_case()])
		mount(parent,rest_sheet,16,8)
	sprite.pixel_size*=body_scale
	pose()
	var glow:=Color(AURA[species])
	var h:=1.68 if species==0 else (.71 if species in [2,3] else 1.15)
	title=Label3D.new()
	title.text=NAMES[species]+"\n"+REALMS[realm]+" Realm"
	title.position.y=(h+1.15)*body_scale+.3
	title.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	title.font_size=32
	title.pixel_size=.007
	title.modulate=glow
	title.visibility_range_end=32
	node.add_child(title)
	if guardian_name.is_empty(): return
	title.text=guardian_name+"  ·  Guardian\n"+form+"  ·  "+REALMS[realm]
	title.position.y=body_scale*2.7+.35
	title.modulate=aura
	title.visibility_range_end=55
	for i in 5:
		var spark:=Sprite3D.new()
		spark.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		spark.texture=preload("res://assets/sprites/light.svg")
		spark.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
		spark.pixel_size=.004*body_scale
		spark.modulate=aura
		node.add_child(spark)
		lights.append(spark)

func hit(amount:int,effect:String):
	super.hit(amount,effect)
	anger=9
	wait=0

func fall():
	super.fall()
	down=35
	beaten=true
	anger=0

func pose():
	var camera:=node.get_viewport().get_camera_3d()
	if icon>=0:
		if camera:
			var heading:=Vector3(sin(facing),0,cos(facing))
			var side:=heading.dot(camera.global_basis.x)
			if absf(side)>.08: sprite.flip_h=side>0
		var moving:=walking and bound<=0 and down<=0 and cooldown<=1.3
		sprite.frame=(icon%18)*9+(1+int(gait*8/TAU)%8 if moving else 0)
		var hop:=0.0 if moving else .024*sin(breath*3)
		var lunge:=sin(PI*clampf((1.8-cooldown)/.5,0,1))*.44
		sprite.position=Vector3(sin(facing)*lunge,hop+absf(lunge)*.3,cos(facing)*lunge)
		if down>0:
			sprite.position=-Vector3.UP*body_scale*2.7*clampf((35-down)/1.15,0,1)
		return
	var row:=0
	if camera:
		var v:=camera.global_position-node.global_position
		row=posmod(roundi((atan2(v.x,v.z)-facing)*8/TAU),8)
	var col:=int(breath*2)%2
	if down>0: col=12+clampi(int((35-down)*6),0,3)
	elif cooldown>1.3: col=8+clampi(int((1.8-cooldown)*8),0,3)
	elif walking and bound<=0: col=2+int(gait*6/TAU)%6
	var moving:=col>=2 and col<8
	var sheet:=stride_sheet if moving else rest_sheet
	if sprite.texture!=sheet:
		sprite.frame=0
		sprite.texture=sheet
		sprite.hframes=8 if moving else 16
	sprite.frame=row*sprite.hframes+col

func tick(dt:float):
	breath+=dt
	var old_hp:=hp
	var was_down:=down>0
	super.tick(dt)
	walking=false
	hp=minf(max_hp,hp)
	if not was_down and idle>5: hp=minf(old_hp+dt*1.5,hp)
	if was_down and down<=0:
		cooldown=0
		hp=max_hp
		spot.x=home.x
		spot.z=home.y
		if node:
			node.position=spot
			pose()
	if node!=null:
		node.visible=down<=0 or down>33.8
		title.visible=down<=0
		if guardian_name.is_empty(): return
		sprite.modulate*=Color.WHITE.lerp(aura,.12)
		for j in lights.size():
			var a:=j*TAU/5+breath*1.7
			lights[j].visible=down<=0
			lights[j].position=Vector3(1.13*cos(a),.78+.48*sin(2*a+breath),1.13*sin(a))*body_scale

func safe(g,p:Vector2) -> bool:
	if g.habitats.in_pool(p): return false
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
	var shy:=guardian_name.is_empty() and species in [0,1,5]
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
				if g.magic.mirror>0: hit(roundi(26*g.magic.might()),"reflect")
				elif g.magic.health<=1 and g.magic.rebirth>0:
					g.magic.health=3
					g.magic.rebirth=0
				else:
					g.magic.health=maxf(1,g.magic.health-DAMAGE[realm])
					g.magic.hurt_by(NAMES[species] if guardian_name.is_empty() else guardian_name)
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
	walking=next!=p
	# Limit a running cycle to at most one new pose per 30 Hz frame.
	var stride:float=(2.1 if icon>=0 else STRIDE_METRES[species])*body_scale
	gait=fposmod(gait+TAU*minf(p.distance_to(next)/stride,dt*3.5),TAU)
	pose()
