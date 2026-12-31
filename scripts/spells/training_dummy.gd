extends RefCounted
## A straw figure outside a town gate. It takes every kind of spell, falls
## over when beaten and stands up again.
const FULL:=200.0
const HALF_HEIGHT:=1.15
var spot:Vector3        # on the ground
var facing:float
var node:Node3D
var hp:=FULL
var full:=FULL   # beasts have their own maximum
var idle:=0.0
var down:=0.0
var tilt:=0.0
var sway:=0.0
var flash:=0.0
var bound:=0.0
var frozen:=false  # bound by ice, for the picture above its head
var mark:=0.0
var burn:=0.0
var poison:=0.0
var next_tick:=0.0
var wet:=0.0
var potency:=1.0   # strength of the one who set the burn or poison
var number:=""
var number_time:=0.0
var sprite:Sprite3D

func centre() -> Vector3:
	return spot+Vector3.UP*HALF_HEIGHT

func show_in(parent:Node3D):
	mount(parent,preload("res://assets/sprites/straw.png"),1,1)
	sprite.billboard=BaseMaterial3D.BILLBOARD_DISABLED
	pose()

func mount(parent:Node3D,texture:Texture2D,cols:int,rows:int):
	node=Node3D.new()
	parent.add_child(node)
	node.position=spot
	sprite=Sprite3D.new()
	sprite.texture=texture
	sprite.hframes=cols
	sprite.vframes=rows
	sprite.billboard=BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.pixel_size=1.0/23
	sprite.offset.y=31
	node.add_child(sprite)

func hide_node():
	if is_instance_valid(node): node.queue_free()
	node=null
	sprite=null

func pose():
	var camera:=node.get_viewport().get_camera_3d()
	if camera:
		var v:=camera.global_position-node.global_position
		node.rotation.y=atan2(v.x,v.z)
	sprite.rotation.z=tilt+sin(sway*22)*.13*sway

func hit(amount:int,effect:String):
	hp-=amount
	idle=0
	flash=.2
	sway=1
	number="−%d"%amount
	number_time=.9
	if effect in ["freeze","frostnova"]: frozen=true
	elif effect in ["root","roots","stun"]: frozen=false
	match effect:
		"freeze","root","roots","frostnova": bound=2
		"stun": bound=1.35
		"burn","burnfan","burnnova": burn=3
		"venom": poison=6
		"mark": mark=7
	if effect in ["burn","burnfan","burnnova","venom"]: next_tick=.5
	if hp<=0: fall()

func fall():
	hp=0
	down=4
	burn=0
	poison=0
	bound=0
	mark=0
	wet=0

## A state from a talisman, for this many seconds.
func gain(state:String,seconds:float):
	if state=="burn":
		if burn<=0 and poison<=0: next_tick=.5
		wet=0
	elif state=="wet": burn=0
	elif state=="bound": frozen=false
	set(state,maxf(get(state),seconds))

func tick(dt:float):
	flash=maxf(0,flash-dt)
	number_time=maxf(0,number_time-dt)
	bound=maxf(0,bound-dt)
	mark=maxf(0,mark-dt)
	wet=maxf(0,wet-dt)
	sway=maxf(0,sway-dt*1.6)
	if down>0:
		down-=dt
		if down<=0: hp=full
	elif burn>0 or poison>0:
		next_tick-=dt
		if next_tick<=0:
			next_tick+=.5
			var amount:=roundi(((4 if burn>0 else 0)+(3 if poison>0 else 0))*potency)
			hp-=amount
			idle=0
			number="−%d"%amount
			number_time=.45
			if hp<=0: fall()
		burn=maxf(0,burn-dt)
		poison=maxf(0,poison-dt)
	else:
		idle+=dt
		if idle>5: hp=minf(full,hp+60*dt)
	tilt=move_toward(tilt,1.45 if down>0 else 0.0,dt*5)
	if not is_instance_valid(node): return
	node.position=spot
	pose()
	var glow:=Color(.8,.2,.1) if flash>0 else (Color(.1,.5,.6) if bound>0 else (Color(.5,.2,.02) if burn>0 else (Color(.1,.35,.05) if poison>0 else Color.BLACK)))
	sprite.modulate=Color.WHITE if glow==Color.BLACK else Color.WHITE.lerp(glow,.58)

func status() -> String:
	if bound>0: return "Bound"
	if mark>0: return "Marked"
	if burn>0: return "Burning"
	return "Poisoned" if poison>0 else ""

## Pictures to show above its head: assets/spells/state_<name>.png
func states() -> Array:
	var list:=[]
	if bound>0: list.append("frozen" if frozen else "bound")
	if mark>0: list.append("marked")
	if burn>0: list.append("burning")
	if poison>0: list.append("poisoned")
	if wet>0: list.append("wet")
	return list
