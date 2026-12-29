extends RefCounted

const JUNGLE:=Vector2(-2129,5772)
const MARSH:=Vector2(-765,5342)
const SPA:=Vector2(48,6538)
const GARDEN:=Vector2(-705,7028)
const NAMES:=["banyan","palm","fern","cattails","sedge","snag","lotus","peach","herbs","stone"]
var groups:={}
var pools:=[]
var paths:=[]
var rng:=RandomNumberGenerator.new()
var counts:={}
var steam_count:=0

static func reserved(p:Vector2)->bool:
	return p.distance_squared_to(MARSH)<75*75 or p.distance_squared_to(SPA)<60*60 or (absf(p.x-JUNGLE.x)<74 and absf(p.y-JUNGLE.y)<5)

static func tint(p:Vector2,col:Color)->Color:
	if p.y<4900 or p.y>7400 or p.x< -2600 or p.x>350: return col
	col=col.lerp(Color("233e29"),.84*(1-smoothstep(115,370,p.distance_to(JUNGLE))))
	col=col.lerp(Color("514e30"),.9*(1-smoothstep(65,235,p.distance_to(MARSH))))
	col=col.lerp(Color("b39d72"),.76*(1-smoothstep(35,120,p.distance_to(SPA))))
	return col.lerp(Color("58833c"),.75*(1-smoothstep(40,195,p.distance_to(GARDEN))))

func plant(g,k:int,p:Vector2,h:float,water:=false):
	if not water and not g._open_ground(p): return
	for path in paths:
		if absf(p.y-path[0].y)<3.6 and absf(p.x-path[0].x)<path[1]+3: return
	var y:float=g.height_at(p.x,p.y)
	if k in [0,1,5,7]: g._block(p,Vector2.RIGHT,Vector2.ONE*h*.032,y+h*.68)
	var pos:=Vector3(p.x,y+h*.46+(.11 if water else 0.),p.y)
	if not groups.has(k): groups[k]=[]
	groups[k].append(Transform3D(Basis.from_scale(Vector3.ONE*h),pos))
	counts[NAMES[k]]=groups[k].size()

func scatter(g,c:Vector2,r:float,count:int,k:int,lo:float,hi:float):
	for i in count:
		var p:=c+Vector2.from_angle(rng.randf()*TAU)*r*pow(rng.randf(),.68)
		if k!=6 and in_pool(p): continue
		plant(g,k,p,rng.randf_range(lo,hi))

func in_pool(p:Vector2)->bool:
	for pool in pools:
		if ((p-pool[0])/pool[1]).length()<1.04: return true
	return false

func mist(g,p:Vector2,y:float):
	var fog:=CPUParticles3D.new()
	fog.position=Vector3(p.x,y+.12,p.y)
	fog.amount=26
	fog.lifetime=3.6
	fog.preprocess=3.6
	fog.direction=Vector3.UP
	fog.spread=14
	fog.gravity=Vector3(.09,.07,0)
	fog.initial_velocity_min=.38
	fog.initial_velocity_max=.9
	fog.emission_shape=CPUParticles3D.EMISSION_SHAPE_SPHERE
	fog.emission_sphere_radius=1.6
	fog.visibility_range_end=150
	var grad:=Gradient.new()
	grad.offsets=PackedFloat32Array([0,.36,1])
	grad.colors=PackedColorArray([Color(1,1,1,0),Color(.8,1,.97,.14),Color(1,1,1,0)])
	fog.color_ramp=grad
	var quad:=QuadMesh.new()
	quad.size=Vector2(2.2,2.7)
	var mat:=StandardMaterial3D.new()
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	mat.vertex_color_use_as_albedo=true
	mat.albedo_texture=preload("res://assets/sprites/light.svg")
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	quad.material=mat
	fog.mesh=quad
	g.world.add_child(fog)
	steam_count+=1

func pool_at(g,c:Vector2,r:Vector2,hot:bool):
	var y:float=g.height_at(c.x,c.y)+.085
	pools.append([c,r,y,hot])
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev:=Vector2.ZERO
	for j in 81:
		var a:=TAU*j/80
		var uv:=Vector2.from_angle(a)*(1+.075*sin(5*a)+.055*cos(3*a))
		if j>0:
			for u in [Vector2.ZERO,prev,uv]:
				st.set_normal(Vector3.UP)
				st.set_uv(u)
				st.add_vertex(Vector3(c.x+u.x*r.x,y,c.y+u.y*r.y))
		prev=uv
		var p:=c+uv*r
		if hot:
			if j%3==0 and absf(uv.x)>.23: plant(g,9,p,rng.randf_range(.55,1.55))
		else:
			plant(g,3 if j%3 else 4,p+Vector2.from_angle(a)*rng.randf_range(-.4,.8),rng.randf_range(.8,2))
			if j%9==0: plant(g,6,c+uv*r*.72,.52,true)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://assets/nanling/pools.gdshader")
	mat.set_shader_parameter("mineral",hot)
	g._multimesh(st.commit(),mat,[Transform3D.IDENTITY],[])
	if hot:
		for dx in [-.42,.42]: mist(g,c+Vector2(dx*r.x,0),y)

func walkway(g,c:Vector2,half:int,lift:float):
	var levels:=PackedFloat32Array()
	var parts:=[]
	for i in range(-half,half+1):
		var h:float=g.height_at(c.x+i,c.y)
		var y:=h+.12+lift*smoothstep(0,half*.7,half-absi(i))
		levels.append(y)
		if i%4==0:
			for side in [-1,1]:
				var foot:float=g.height_at(c.x+i,c.y+side*1.65)-.6
				var post:=Vector3(c.x+i,(foot+y+1)*.5,c.y+side*1.65)
				parts.append(Transform3D(Basis.from_scale(Vector3(.23,y+1-foot,.23)),post))
	for i in half*2:
		var dy:=levels[i+1]-levels[i]
		var basis:=Basis(Vector3.BACK,atan(dy))
		var pos:=Vector3(c.x-half+i+.5,(levels[i+1]+levels[i])*.5,c.y)
		parts.append(Transform3D(basis.scaled_local(Vector3(sqrt(1+dy*dy)+.01,.14,3.4)),pos-basis.y*.07))
		for side in [-1,1]:
			parts.append(Transform3D(basis.scaled_local(Vector3(sqrt(1+dy*dy)+.02,.12,.13)),pos+Vector3(0,.92,side*1.65)))
	for side in [-1,1]:
		g._block(c+Vector2(0,side*1.65),Vector2.RIGHT,Vector2(half,.10))
	var mat:StandardMaterial3D=g._mat(Color("c19d75"))
	mat.albedo_texture=preload("res://assets/walls/dark_wood.png")
	g._multimesh(BoxMesh.new(),mat,parts,[])
	paths.append([c,half,levels])

func floor_at(p:Vector2,y:float)->float:
	for path in paths:
		var d:Vector2=p-path[0]
		if absf(d.y)>1.7 or absf(d.x)>path[1]: continue
		var u:float=d.x+path[1]
		var j:=mini(floori(u),path[1]*2-1)
		return maxf(y,lerpf(path[2][j],path[2][j+1],u-j))
	return y

func build(g):
	rng.seed=41752
	walkway(g,JUNGLE,68,8.5)
	walkway(g,MARSH,62,.64)
	pool_at(g,MARSH,Vector2(34,21),false)
	for s in [-1,1]:
		pool_at(g,MARSH+Vector2(12*s,37*s),Vector2(17,10),false)
		pool_at(g,MARSH+Vector2(47*s,-15*s),Vector2(9,14),false)
	pool_at(g,SPA,Vector2(13,10),true)
	for s in [-1,1]:
		pool_at(g,SPA+Vector2(s*26,8),Vector2(9,7),true)
		pool_at(g,SPA+Vector2(s*13,-22),Vector2(8,6),true)
	scatter(g,JUNGLE,290,1730,0,14,30)
	scatter(g,JUNGLE,245,960,1,7,17)
	scatter(g,JUNGLE,230,3400,2,1.1,3.6)
	scatter(g,MARSH,170,260,5,4,10)
	scatter(g,MARSH,135,2100,4,.65,1.8)
	scatter(g,MARSH,105,660,3,1,2.3)
	scatter(g,SPA,86,103,7,4,9)
	scatter(g,SPA,72,320,8,.35,.96)
	scatter(g,GARDEN,155,360,7,5,11)
	for row in range(-12,13):
		if abs(row)<2: continue
		for j in range(-30,31):
			var q:=Vector2(j*1.2,row*2.7+.9*sin(j*.12)).rotated(-.76)
			plant(g,8,GARDEN+q,rng.randf_range(.54,1.12))
	for k in groups:
		var mat:StandardMaterial3D=g._mat(Color.WHITE)
		mat.albedo_texture=load("res://assets/nanling/"+NAMES[k]+".png") if k<9 else preload("res://assets/rocks/rock0.png")
		mat.billboard_mode=BaseMaterial3D.BILLBOARD_FIXED_Y
		mat.billboard_keep_scale=true
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		var quad:=QuadMesh.new()
		quad.size=Vector2(float(mat.albedo_texture.get_width())/mat.albedo_texture.get_height(),1)
		g._multimesh(quad,mat,groups[k],[],1400 if k in [0,1,5,7] else 380)
	groups.clear()
