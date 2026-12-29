@tool
extends MeshInstance3D
## Six-metre modules. Each design shares one batched mesh across all instances.
@export_enum("Palisade", "Town", "Citadel") var tier := 0
@export_enum("Wall", "Corner", "Gate", "Tower", "Pagoda", "Scarlet", "Amber", "StoneLamp", "CityPavilion") var part := 0
const WOOD = preload("res://assets/walls/dark_wood.png")
const STONE = preload("res://assets/walls/stone_bricks.png")
const TILE = preload("res://assets/roofs/blue_roof_surface.png")
const MOSS = preload("res://assets/walls/mossy_stone.png")

const BEAM := Color("73362a")
const GOLD := Color("ffa947")
const SLATE := Color("435167")
const DARK := Color("39242a")
const IVORY := Color("efce9d")
static var cache := {}
var batches := {}
var bounds: Array[AABB] = []
var turn := 0.0

func _ready():
	var key := part * 3 + tier
	if not cache.has(key):
		match part:
			0: wall(6.0, 0.0)
			1:
				wall(3.0, 1.5)
				turn = -PI/2
				wall(3.0, 1.5)
				turn = 0
				tower()
			2: gate()
			3: tower()
			4: pagoda()
			8: city_pavilion()
			_: lamp()
		var result := ArrayMesh.new()
		for st in batches.values():
			st.generate_normals()
			st.commit(result)
		batches.clear()
		cache[key] = [result,bounds]
	mesh = cache[key][0]
	bounds = cache[key][1]
	if not Engine.is_editor_hint():
		var body := StaticBody3D.new()
		add_child(body)
		for a in bounds:
			var shape := CollisionShape3D.new()
			var block := BoxShape3D.new()
			block.size = a.size
			shape.shape = block
			shape.position = a.get_center()
			body.add_child(shape)

func solid(center: Vector3, size: Vector3):
	var tr := Transform3D(Basis(Vector3.UP,turn),Vector3.ZERO)
	bounds.append(tr * AABB(center-size*0.5,size))

func face(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color,tex:Texture2D=null,lit:=false):
	var key = tex if tex else lit
	if not batches.has(key):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.albedo_texture = tex
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		if lit: mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tool.set_material(mat)
		batches[key] = tool
	var st:SurfaceTool = batches[key]
	var u := a.distance_to(b)/1.8
	var v := a.distance_to(d)/1.8
	var uv := [Vector2(0,v),Vector2(u,v),Vector2(u,0),Vector2.ZERO]
	var p := [a,b,c,d]
	for i in [0,2,1,0,3,2]:
		st.set_color(tint)
		st.set_uv(uv[i])
		st.add_vertex((p[i] as Vector3).rotated(Vector3.UP,turn))

func box(p:Vector3,s:Vector3,col:Color,tex:Texture2D=null,lit:=false):
	var x := Vector3(s.x/2,0,0)
	var y := Vector3(0,s.y/2,0)
	var z := Vector3(0,0,s.z/2)
	for axis in [[x,y,z],[z,x,y],[y,z,x]]:
		for side in [-1,1]:
			var o:Vector3 = p+axis[2]*side
			var h:Vector3 = axis[0]*side
			var w:Vector3 = axis[1]
			face(o-h-w,o+h-w,o+h+w,o-h+w,col,tex,lit)

func drum(p:Vector3,r:float,top:float,h:float,col:Color,n:=8,lit:=false):
	for j in n:
		var a := Vector3.FORWARD.rotated(Vector3.UP,TAU*j/n)
		var b := Vector3.FORWARD.rotated(Vector3.UP,TAU*(j+1)/n)
		var q := p+Vector3(0,h,0)
		face(p+a*r,p+b*r,q+b*top,q+a*top,col.lightened(0.055*(j%3)),null,lit)

# Four swept tile faces with raised corners and contrasting fascia.
func roof(y:float,r:float,rise:float):
	var old := turn
	for j in 4:
		turn = old+j*PI/2
		for i in 8:
			var x := (i-4)*0.25
			var b := x+0.25
			var p := Vector3(x*r,y+pow(x,4)*r*0.14,r)
			var q := Vector3(b*r,y+pow(b,4)*r*0.14,r)
			var u := Vector3(x*r*0.48,y+rise*0.25,r*0.48)
			var v := Vector3(b*r*0.48,y+rise*0.25,r*0.48)
			var a := Vector3(x*r*0.05,y+rise,r*0.05)
			var d := Vector3(b*r*0.05,y+rise,r*0.05)
			face(p,q,v,u,Color.WHITE,TILE)
			face(u,v,d,a,Color.WHITE,TILE)
			face(p-Vector3(0,.12,0),q-Vector3(0,.12,0),q,p,BEAM)
			face(p,q,q+Vector3(0,.04,0),p+Vector3(0,.04,0),GOLD)
	turn = old
	box(Vector3(0,y-.12,0),Vector3(r*1.82,.12,r*1.82),DARK)
	box(Vector3(0,y+rise,0),Vector3(r*.12,.12,r*.12),SLATE)

func wall(length:float,x:float):
	var h:float = [2.65,4.2,7.8][tier]
	var depth:float = [.42,1.35,2.6][tier]
	solid(Vector3(x,h/2,0),Vector3(length,h,depth))
	if tier == 0:
		for i in int(length*4):
			var px := x-length/2+.125+i*.25
			var tall := h+.07*sin(i*3.7)
			box(Vector3(px,tall/2,0),Vector3(.245,tall,.27),Color.WHITE,WOOD)
			drum(Vector3(px,tall,0),.165,.008,.38,Color("be8553"),4)
		for y in [.52,2.1]:
			box(Vector3(x,y,0),Vector3(length,.18,.4),BEAM)
		return
	box(Vector3(x,h*.5,0),Vector3(length,h,depth),Color.WHITE if tier==1 else Color("98a7be"),STONE)
	box(Vector3(x,.34,0),Vector3(length,.68,depth+.22),Color.WHITE,MOSS)
	box(Vector3(x,h,0),Vector3(length,.26,depth+.32),SLATE)
	for j in int(length):
		var px := x-length/2+j+.5
		box(Vector3(px,h+.49,0),Vector3(.65,.84,depth*.76),Color.WHITE,STONE)
		box(Vector3(px,h+.94,0),Vector3(.74,.12,depth*.86),SLATE)
	if tier==2:
		box(Vector3(x,h-.46,0),Vector3(length,.22,depth+.16),BEAM)
		for d in [-1,1]:
			box(Vector3(x+length*.32*d,h/2,0),Vector3(.5,h,depth+.4),Color("9192a0"),STONE)

func pavilion(y:float,r:float,h:float):
	box(Vector3(0,y+h/2,0),Vector3(r*1.4,h,r*1.4),BEAM)
	var old := turn
	for j in 4:
		turn = old+j*PI/2
		for side in [-1,1]:
			box(Vector3(r*.72*side,y+h/2,r*.72),Vector3(.15,h,.15),DARK)
			for k in 3:
				box(Vector3(side*(k+.6)*r*.18,y+h*.54,r*.705),Vector3(r*.14,h*.43,.05),GOLD,null,true)
		box(Vector3(0,y+h*.56,r*.74),Vector3(r*1.2,.055,.05),BEAM)
		box(Vector3(0,y+h*.88,r*.74),Vector3(r*1.68,.14,.18),IVORY)
	turn = old
	box(Vector3(0,y,0),Vector3(r*1.8,.22,r*1.8),DARK)
	roof(y+h,r*1.18,r*.56)

func tower():
	var h:float = [3.2,5.3,9.0][tier]
	var w:float = [2.0,3.0,4.3][tier]
	box(Vector3(0,h/2,0),Vector3(w,h,w),Color.WHITE,WOOD if tier==0 else STONE)
	solid(Vector3(0,h/2,0),Vector3(w,h,w))
	pavilion(h,w*.71,1.9)
	if tier==2: pavilion(h+2.55,w*.53,1.65)

func gate():
	var h:float = [3.45,4.35,6.1][tier]
	for d in [-1,1]:
		var p := Vector3(d*2.52,h/2,0)
		var s := Vector3(.96,h,1.1+tier*.65)
		box(p,s,Color.WHITE,WOOD if tier==0 else STONE)
		solid(p,s)
		box(Vector3(d*2.08,h/2,0),Vector3(.22,h,s.z+.16),BEAM)
	box(Vector3(0,h,0),Vector3(6,.48,1.4+tier*.7),BEAM)
	box(Vector3(0,h-.23,0),Vector3(6,.07,1.5+tier*.7),GOLD)
	if tier==0:
		box(Vector3(0,h+.34,0),Vector3(6.35,.24,1.9),Color.WHITE,TILE)
	else:
		pavilion(h+.3,2.6,1.65)
		if tier==2: pavilion(h+2.7,1.92,1.4)

func pagoda():
	solid(Vector3(0,7,0),Vector3(5.8,14,5.8))
	for i in 3:
		var w := 5.8-i*.36
		box(Vector3(0,.14+i*.28,0),Vector3(w,.28,w),Color.WHITE,STONE)
	for j in 5:
		pavilion(.92+j*2.7,3.23-j*.31,2.06)
	box(Vector3(0,1.76,2.36),Vector3(1.47,1.9,.18),Color.WHITE,WOOD)
	box(Vector3(0,1.7,2.46),Vector3(.065,1.7,.04),GOLD)
	drum(Vector3(0,14.7,0),.26,.012,1.95,GOLD)
	for i in 5:
		drum(Vector3(0,15+i*.26,0),.38-i*.05,.10,.13,GOLD)

func lamp():
	if part==7:
		box(Vector3(0,.14,0),Vector3(.74,.28,.74),Color.WHITE,STONE)
		box(Vector3(0,.59,0),Vector3(.32,.68,.32),Color.WHITE,STONE)
		box(Vector3(0,.94,0),Vector3(.65,.12,.65),SLATE)
		box(Vector3(0,1.19,0),Vector3(.42,.42,.42),GOLD,null,true)
		for x in [-.23,.23]:
			for z in [-.23,.23]:
				box(Vector3(x,1.19,z),Vector3(.075,.46,.075),SLATE)
		roof(1.53,.52,.33)
		solid(Vector3(0,.95,0),Vector3(.65,1.9,.65))
		return
	box(Vector3(0,1.62,0),Vector3(.13,3.24,.13),Color.WHITE,WOOD)
	box(Vector3(.32,3.1,0),Vector3(1.05,.11,.14),BEAM)
	box(Vector3(.58,2.98,0),Vector3(.035,.22,.035),DARK)
	var color := Color("ff5128") if part==5 else Color("ffd16a")
	var p := Vector3(.58,2.31,0)
	drum(p,.175,.32,.13,color,10,true)
	drum(p+Vector3(0,.13,0),.32,.32,.33,color,10,true)
	drum(p+Vector3(0,.46,0),.32,.175,.13,color,10,true)
	for y in [2.30,2.90]:
		box(Vector3(.58,y,0),Vector3(.39,.07,.39),DARK)
	for y in [2.45,2.60,2.75]:
		drum(Vector3(.58,y,0),.326,.326,.018,BEAM,10)
	for d in [-1,0,1]:
		box(Vector3(.58+d*.055,2.16,0),Vector3(.034,.24,.035),GOLD if d==0 else BEAM)
	box(Vector3(0,.23,0),Vector3(.31,.46,.31),SLATE)
	solid(Vector3(0,1.6,0),Vector3(.25,3.2,.25))

# Open audience hall. Keep both axial paths clear through the central dais.
func city_pavilion():
	for i in 3:
		var w := 7.8-i*.44
		box(Vector3(0,.06+i*.12,0),Vector3(w,.12,w),IVORY,STONE)
	for j in 4:
		turn = j*PI/2
		for x in [-2.84,-1.47,1.47]:
			var center := Vector3(x,2.1,2.84)
			box(center,Vector3(.28,3.54,.28),Color("b23b27"))
			solid(center,Vector3(.44,3.54,.44))
			box(Vector3(x,.58,2.84),Vector3(.48,.44,.48),IVORY,STONE)
			for y in [.85,3.28,3.65]:
				box(Vector3(x,y,2.84),Vector3(.35,.085,.35),GOLD)
			box(Vector3(x,3.55,2.84),Vector3(.68,.16,.52),BEAM)
		for d in [-1,1]:
			box(Vector3(d*2.15,1.16,2.84),Vector3(1.33,.13,.15),BEAM)
			solid(Vector3(d*2.15,.84,2.84),Vector3(1.33,.94,.18))
			for k in 5:
				box(Vector3(d*(1.71+k*.22),.74,2.84),Vector3(.07,.76,.07),BEAM)
			var p := Vector3(d*1.12,2.93,2.84)
			drum(p,.18,.18,.43,Color("ff742b"),8,true)
			box(p+Vector3(0,.58,0),Vector3(.04,.31,.04),GOLD)
			box(p-Vector3(0,.09,0),Vector3(.045,.18,.045),GOLD)
		box(Vector3(0,3.84,2.84),Vector3(6.76,.32,.46),Color("28736d"))
		box(Vector3(0,3.9,3.08),Vector3(6.6,.065,.045),GOLD)
	turn = 0.0
	roof(4.12,3.94,1.72)
	pavilion(4.98,1.93,1.27)
	drum(Vector3(0,7.3,0),.21,.01,1.06,GOLD)
