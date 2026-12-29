extends SubViewport
## A self-contained, low resolution 3D world behind the full resolution qi layer.
const JADE=Color("69eddc")
const GOLD=Color("ffc56b")
const INK=Color("242340")
const RED=Color("ff543b")
var camera:=Camera3D.new()
var actors:Dictionary={}
var warnings:Array=[]
var wisps:Array=[]
var sparks:Array=[]

func _init():
	size=Vector2i(400,240)
	own_world_3d=true
	render_target_update_mode=SubViewport.UPDATE_ALWAYS
	handle_input_locally=false

func mesh_node(mesh:Mesh,pos:Vector3,tint:Color,glow:=false) -> MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=tint
	if glow: mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	if tint.a<1: mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	node.material_override=mat
	node.position=pos
	add_child(node)
	return node

func box(pos:Vector3,extent:Vector3,tint:Color,glow:=false) -> MeshInstance3D:
	var mesh:=BoxMesh.new()
	mesh.size=extent
	return mesh_node(mesh,pos,tint,glow)

func orb(pos:Vector3,r:float,tint:Color) -> Sprite3D:
	var light:=Sprite3D.new()
	light.texture=preload("res://assets/sprites/light.svg")
	light.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	light.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	light.modulate=tint
	light.pixel_size=r/11
	light.position=pos
	add_child(light)
	return light

func _ready():
	add_child(camera)
	camera.current=true
	camera.fov=78
	var env:=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	var sky:=ProceduralSkyMaterial.new()
	sky.sky_top_color=Color("100d34")
	sky.sky_horizon_color=Color("659aa9")
	sky.ground_horizon_color=sky.sky_horizon_color
	sky.ground_bottom_color=Color("11112d")
	env.sky.sky_material=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("b1b8df")
	env.ambient_light_energy=.95
	env.fog_enabled=true
	env.fog_light_color=Color("50558b")
	env.fog_density=.009
	camera.environment=env
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-53,-32,0)
	sun.light_color=Color("ffddb4")
	add_child(sun)
	orb(Vector3(89,22,-18),10,Color("fff2cc"))
	var floor_tile:=box(Vector3(0,-.52,0),Vector3(38,1,30),Color("819cae"))
	var material:StandardMaterial3D=floor_tile.material_override
	material.albedo_texture=preload("res://assets/ground/stone.png")
	material.uv1_scale=Vector3(16,12,1)
	material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	for r in [2.4,6.6,7.0,12.7]:
		var ring:=TorusMesh.new()
		ring.inner_radius=r-.04
		ring.outer_radius=r+.04
		mesh_node(ring,Vector3.ZERO,JADE if r<7 else GOLD,true)
	for i in 12:
		var theta:=i*TAU/12
		box(Vector3(0,0,6.65).rotated(Vector3.UP,theta),Vector3(.34,.04,.65),GOLD,true).rotation.y=theta
	for side in [-1,1]:
		box(Vector3(0,0,side*14),Vector3(37,.08,.14),JADE,true)
		box(Vector3(side*18.25,0,0),Vector3(.14,.08,28),JADE,true)
		for z in [-12,-6,6,12]:
			var p:=Vector3(side*18.9,0,z)
			box(p+Vector3.UP*2.7,Vector3(.72,5.4,.72),INK)
			for y in [.35,4.9,5.4]: box(p+Vector3.UP*y,Vector3(.94,.15,.94),GOLD,true)
			orb(p+Vector3.UP*6,.36,JADE)
		# Swept gateway at each end of the floating causeway.
		for z in [-3,3]:
			box(Vector3(side*20,3.8,z),Vector3(.8,8,.8),Color("9d3640"))
			orb(Vector3(side*20,5.45,z*.72),.42,GOLD)
		for y in [6.3,7.6]:
			box(Vector3(side*20,y,0),Vector3(1,.4,10),INK)
		for k in range(-6,7):
			box(Vector3(side*20,8.2+.034*k*k,k),Vector3(3.5,.42,1.08),Color("253952"))
			box(Vector3(side*20,8.44+.034*k*k,k),Vector3(3.6,.06,1.08),GOLD,true)
	var rng:=RandomNumberGenerator.new()
	rng.seed=751
	for i in 48:
		var peak:=CylinderMesh.new()
		peak.bottom_radius=rng.randf_range(6,14)
		peak.top_radius=1.2
		peak.height=rng.randf_range(26,67)
		peak.radial_segments=6
		var point:=Vector3(0,-18,rng.randf_range(44,110)).rotated(Vector3.UP,i*TAU/48)
		mesh_node(peak,point,Color("3a426a"))
	for i in 54:
		wisps.append(orb(Vector3(rng.randf_range(-18,18),0,rng.randf_range(-14,14)),.035,GOLD if i%2 else JADE))

func point(v:Vector2,h:=0.0) -> Vector3:
	return Vector3(v.x/24,h,v.y/24)

func sync(f):
	camera.position=point(f.player,preload("res://scripts/player_scale.gd").EYES+f.height)
	camera.rotation=Vector3(f.pitch,f.yaw,0)
	for i in wisps.size(): wisps[i].position.y=fmod(i*.71+f.time*.47,5.5)
	for s in actors.keys():
		if s not in f.foes:
			actors[s].queue_free()
			actors.erase(s)
	for obj in warnings: obj.queue_free()
	warnings.clear()
	for s in f.foes:
		if not actors.has(s):
			var sprite:=Sprite3D.new()
			sprite.billboard=BaseMaterial3D.BILLBOARD_FIXED_Y
			sprite.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
			sprite.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
			add_child(sprite)
			actors[s]=sprite
		var body:Sprite3D=actors[s]
		body.texture=f.FOES[s.style]
		var h:=2.45 if s.leader else 1.94
		body.pixel_size=h/body.texture.get_height()
		body.position=point(s.pos,h*.5+.09+.07*sin(f.time*4))
		body.modulate=RED if s.flash>0 else (GOLD if s.charge>0 else Color.WHITE)
		if s.charge<=0: continue
		if s.style==2:
			var disc:=CylinderMesh.new()
			disc.top_radius=125.0/24
			disc.bottom_radius=disc.top_radius
			disc.height=.04
			warnings.append(mesh_node(disc,point(s.pos,.05),Color(RED,.55),true))
		else:
			var aim:Vector2=s.aim-s.pos
			var n:=0 if s.style==0 else (2 if f.tier>=4 else 1)
			for j in range(-n,n+1):
				var v:=aim if n==0 else aim.normalized().rotated(j*.27)*470
				var bar:=box(point(s.pos+v*.5,.07),Vector3(2.42 if n==0 else .13,.04,maxf(.01,v.length()/24)),Color(RED,.56) if n==0 else GOLD,true)
				bar.rotation.y=atan2(v.x,v.y)
				warnings.append(bar)
	while sparks.size()<f.bolts.size(): sparks.append(orb(Vector3.ZERO,.29,RED))
	for i in sparks.size():
		sparks[i].visible=i<f.bolts.size()
		if sparks[i].visible: sparks[i].position=point(f.bolts[i][0],.85)
