extends RefCounted
## A straw figure outside a town gate. It takes every kind of spell, falls
## over when beaten and stands up again.
const FULL:=200.0
const HALF_HEIGHT:=1.15
var spot:Vector3        # on the ground
var facing:float
var node:Node3D
var hp:=FULL
var idle:=0.0
var down:=0.0
var tilt:=0.0
var sway:=0.0
var flash:=0.0
var bound:=0.0
var mark:=0.0
var burn:=0.0
var poison:=0.0
var next_tick:=0.0
var number:=""
var number_time:=0.0
var skin:Array[StandardMaterial3D]=[]

func centre() -> Vector3:
	return spot+Vector3.UP*HALF_HEIGHT

func show_in(parent:Node3D):
	node=Node3D.new()
	node.position=spot
	node.rotation.y=facing
	parent.add_child(node)
	var straw:=Color("d8b265")
	var wood:=Color("7a4a30")
	_part(_drum(.09,.09,2.1),Vector3(0,1.05,0),wood)
	_part(_drum(.31,.26,.85),Vector3(0,1.15,0),straw)
	_part(_drum(.19,.21,.38),Vector3(0,1.82,0),straw)
	var arms:=_part(_drum(.075,.075,1.5),Vector3(0,1.42,0),wood)
	arms.rotation.z=PI/2
	for y in [.84,1.44]: _part(_drum(.33,.33,.07),Vector3(0,y,0),Color("9b3b2c"))
	var target:=_part(_drum(.17,.17,.04),Vector3(0,1.15,.3),Color("c8402f"))
	target.rotation.x=PI/2

func hide_node():
	if is_instance_valid(node): node.queue_free()
	node=null
	skin.clear()

func _drum(top:float,bottom:float,height:float) -> CylinderMesh:
	var mesh:=CylinderMesh.new()
	mesh.top_radius=top
	mesh.bottom_radius=bottom
	mesh.height=height
	mesh.radial_segments=8
	mesh.rings=1
	return mesh

func _part(mesh:Mesh,at:Vector3,tint:Color) -> MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.mesh=mesh
	part.position=at
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=tint
	mat.emission_enabled=true
	mat.emission=Color.BLACK
	part.material_override=mat
	skin.append(mat)
	node.add_child(part)
	return part

func hit(amount:int,effect:String):
	hp-=amount
	idle=0
	flash=.2
	sway=1
	number="−%d"%amount
	number_time=.9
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

func tick(dt:float):
	flash=maxf(0,flash-dt)
	number_time=maxf(0,number_time-dt)
	bound=maxf(0,bound-dt)
	mark=maxf(0,mark-dt)
	sway=maxf(0,sway-dt*1.6)
	if down>0:
		down-=dt
		if down<=0: hp=FULL
	elif burn>0 or poison>0:
		next_tick-=dt
		if next_tick<=0:
			next_tick+=.5
			var amount:=(4 if burn>0 else 0)+(3 if poison>0 else 0)
			hp-=amount
			idle=0
			number="−%d"%amount
			number_time=.45
			if hp<=0: fall()
		burn=maxf(0,burn-dt)
		poison=maxf(0,poison-dt)
	else:
		idle+=dt
		if idle>5: hp=minf(FULL,hp+60*dt)
	tilt=move_toward(tilt,1.45 if down>0 else 0.0,dt*5)
	if not is_instance_valid(node): return
	node.rotation=Vector3(-tilt-sin(sway*22)*.13*sway,facing,0)
	var glow:=Color(.8,.2,.1) if flash>0 else (Color(.1,.5,.6) if bound>0 else (Color(.5,.2,.02) if burn>0 else (Color(.1,.35,.05) if poison>0 else Color.BLACK)))
	for mat in skin: mat.emission=glow

func status() -> String:
	if bound>0: return "Bound"
	if mark>0: return "Marked"
	if burn>0: return "Burning"
	return "Poisoned" if poison>0 else ""
