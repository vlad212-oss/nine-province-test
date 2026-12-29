@tool
extends "res://assets/settlements/piece.gd"
## Map-only mesh factory. No physics nodes are created for distant instances.
const PLASTER = preload("res://assets/walls/plaster_wall.png")
const RED_TILE = preload("res://assets/roofs/red_roof_surface.png")

func build(kind:String, region:int, rank:int) -> ArrayMesh:
	biome = (0 if kind=="shop" else region) as Regions.Region
	tier = rank
	turn = 0.0
	bounds = []
	match kind:
		"port": preload("res://assets/ports/river_port.gd").build(self,rank>0)
		"shop": storefront(region)
		"stall": stall()
		"farhouse","farinn","farrampart","fartower": silhouette(kind.trim_prefix("far"))
		"house","inn": house(kind=="inn")
		"hall": city_pavilion()
		"pagoda": pagoda()
		"tower": tower()
		"lamp":
			part = 5
			lamp()
		"rampart": rampart()
		"gate":
			gate()
			# Lanterns hang on the outside of the piers, clear of the carriageway.
			var h:float=[3.45,4.35,6.1][tier]
			var z:=1.0+tier*.35
			for side in [-1,1]:
				var anchor:=Vector3(side*2.52,h-.86,z)
				box(anchor+Vector3(0,.64,-.22),Vector3(.09,.1,.65),BEAM)
				box(anchor+Vector3(0,.45,0),Vector3(.035,.38,.04),DARK)
				drum(anchor-Vector3.UP*.27,.17,.17,.54,Color("ff572e"),8,true)
				for dy in [-.27,.27]:
					box(anchor+Vector3.UP*dy,Vector3(.3,.06,.32),GOLD)
	var result := ArrayMesh.new()
	for st in batches.values():
		st.generate_normals()
		st.commit(result)
	batches.clear()
	return result

func house(inn:bool):
	var h := 6.0 if inn else 3.5
	solid(Vector3(0,h/2,0),Vector3(6.15,h,5.1))
	box(Vector3(0,h/2-.45,0),Vector3(6,h+.9,4.8),Color.WHITE,PLASTER)
	box(Vector3(0,-.28,0),Vector3(6.15,1.42,4.95),Color.WHITE,STONE)
	for j in 2:
		turn = j*PI
		for x in [-2.91,2.91]:
			box(Vector3(x,h*.5,2.42),Vector3(.19,h,.19),DARK)
		for level in (2 if inn else 1):
			var y := 1.83+level*2.52
			for x in [-1.76,1.76]:
				box(Vector3(x,y,2.425),Vector3(1.38,1.36,.1),DARK)
				box(Vector3(x,y,2.49),Vector3(1.15,1.13,.05),Color("ffbc61"),null,true)
				box(Vector3(x,y,2.53),Vector3(.10,1.2,.04),BEAM)
				box(Vector3(x,y,2.53),Vector3(1.21,.09,.04),BEAM)
		if inn and j==0: box(Vector3(0,3.06,0),Vector3(6.5,.20,5.26),BEAM)
		box(Vector3(0,1.35,2.47),Vector3(1.34,2.7,.14),Color.WHITE,WOOD)
		box(Vector3(0,2.71,2.48),Vector3(1.76,.18,.35),BEAM)
		var tile := RED_TILE if inn else TILE
		var a := Vector3(-3.65,h,3.14)
		var b := Vector3(3.65,h,3.14)
		var c := Vector3(3.65,h+1.86,0)
		var d := Vector3(-3.65,h+1.86,0)
		face(a,b,c,d,Color.WHITE,tile)
		box(Vector3(0,h-.06,3.12),Vector3(7.4,.15,.18),DARK)
		face(Vector3(3,h,3.14),Vector3(3,h,-3.14),Vector3(3,h+1.86,0),Vector3(3,h+1.85,.017),BEAM)
	turn = 0
	box(Vector3(0,h+1.87,0),Vector3(7.56,.21,.23),SLATE)

# Simplified 12 m curtain for continent-wide instancing.
func rampart():
	var h:float = [2.8,4.4,7.8][tier]
	var tex := timber() if tier==0 else STONE
	var w:float = [.48,1.4,2.4][tier]
	solid(Vector3(0,h/2,0),Vector3(12,h,w+.2))
	box(Vector3(0,h/2-1,0),Vector3(12,h+2,w),Color.WHITE,tex)
	if tier == 0:
		for y in [.65,2.14]:
			box(Vector3(0,y,0),Vector3(12,.19,.59),Regions.pigment(Regions.RAIL[biome]))
		for i in 16:
			drum(Vector3(-5.625+i*.75,h,0),.38,.01,.46,Regions.pigment(Regions.TRIM[biome]),4)
	else:
		box(Vector3(0,h,0),Vector3(12,.28,w+.34),SLATE)
		for i in 6:
			box(Vector3(i*2-5,h+.52,0),Vector3(1.24,1,w),Color.WHITE,STONE)

func stall():
	solid(Vector3(0,.52,0),Vector3(3.8,1.04,1.8))
	box(Vector3(0,.52,0),Vector3(3.8,1.04,1.8),Color.WHITE,WOOD)
	for x in [-1.76,1.76]:
		box(Vector3(x,1.45,-.72),Vector3(.14,2.9,.14),DARK)
		box(Vector3(x,1.21,.72),Vector3(.14,2.42,.14),DARK)
	for i in 9:
		var x := (i-4)*.5
		var cloth := Color("bd4331") if i%2==0 else IVORY
		var p := Vector3(x-.25,2.38,1.14)
		var q := p+Vector3(.5,0,0)
		var slope := Vector3(0,.64,-2.36)
		face(p,q,q+slope,p+slope,cloth)
		face(p-Vector3.UP*.28,q-Vector3.UP*.28,q,p,cloth)
		var goods:Color=[Color("e37c30"),Color("7c9941"),Color("982222")][i%3]
		box(Vector3(x*.8,1.17,.18),Vector3(.35,.25,.68),goods)

func silhouette(kind:String):
	if kind in ["house","inn"]:
		var h := 6.0 if kind=="inn" else 3.5
		box(Vector3(0,h*.5-.45,0),Vector3(6,h+.9,4.8),IVORY)
		for j in 2:
			turn=j*PI
			face(Vector3(-3.65,h,3.14),Vector3(3.65,h,3.14),Vector3(3.65,h+1.9,0),Vector3(-3.65,h+1.9,0),BEAM if kind=="inn" else SLATE)
	elif kind=="rampart":
		var h:float = [2.8,4.4,7.8][tier]
		box(Vector3(0,h*.5,0),Vector3(12,h+1,.65+tier),BEAM if tier==0 else SLATE)
	else:
		var h:float = [5.9,8.4,14.5][tier]
		box(Vector3(0,h*.5,0),Vector3(3+tier,h,3+tier),BEAM)
		box(Vector3(0,h,0),Vector3(4+tier,.65,4+tier),SLATE)

func storefront(id:int):
	house(false)
	var cloth:=Color(preload("res://scripts/market.gd").TRADES[id][1])
	box(Vector3(0,3.83,3.11),Vector3(3.35,.67,.16),DARK)
	for y in [3.51,4.14]: box(Vector3(0,y,3.20),Vector3(3.34,.04,.05),GOLD)
	for side in [-1,1]:
		box(Vector3(side*2.88,1.51,4.03),Vector3(.14,3.02,.14),BEAM)
		box(Vector3(side*1.86,.47,3.55),Vector3(1.7,.94,.75),Color.WHITE,WOOD)
		solid(Vector3(side*1.86,.47,3.6),Vector3(1.8,.94,.95))
	for i in 10:
		var x:float=-3+i*.6
		var tint:=cloth if i%2==0 else cloth.lightened(.19)
		face(Vector3(x,3.29,2.6),Vector3(x+.6,3.29,2.6),Vector3(x+.6,2.98,4.2),Vector3(x,2.98,4.2),tint)
		box(Vector3(x+.3,2.85,4.18),Vector3(.6,.27,.055),tint)
		box(Vector3(x+.3,2.73,4.21),Vector3(.59,.04,.02),GOLD)
	match id:
		0:
			box(Vector3(-2,3.6,.6),Vector3(.87,5.6,.87),Color.WHITE,STONE)
			box(Vector3(-1.85,1.15,3.55),Vector3(1.48,.46,.74),SLATE)
			box(Vector3(-1.85,1.41,3.55),Vector3(1.26,.09,.63),Color("ff6824"),null,true)
			box(Vector3(1.82,1.12,3.54),Vector3(.55,.41,.42),SLATE)
			box(Vector3(1.82,1.38,3.54),Vector3(1.22,.19,.45),DARK)
		1,6:
			box(Vector3(1.85,2.4,3.51),Vector3(1.96,.07,.07),BEAM)
			for i in 4:
				var x:=1.22+i*.42
				if id==1:
					box(Vector3(x,1.81,3.52),Vector3(.38,1.17,.11),[cloth,IVORY,BEAM,SLATE][i])
				else:
					box(Vector3(x,1.68,3.52),Vector3(.044,1.47,.05),GOLD)
					box(Vector3(x,2.32,3.52),Vector3(.12,.25,.06),IVORY)
		2,9:
			for side in [-1,1]:
				box(Vector3(side*1.84,1.2,3.56),Vector3(1.24,.49,.59),BEAM)
				for k in [-1,0,1]:
					box(Vector3(side*1.84+k*.42,1.21,3.57),Vector3(.09,.53,.62),GOLD if id==2 else Color("69e2af"))
		5,11:
			for i in 5:
				box(Vector3(-1.82,1+i*.12,3.51),Vector3(1.1,.11,.5),IVORY if i%2 else cloth)
				drum(Vector3(1.29+i*.28,.95,3.56),.12,.12,.58,IVORY if id==5 else BEAM,6)
		10:
			for x in [-2,-1.25,1.25,2]:
				drum(Vector3(x,1.95,3.79),.23,.23,.54,Color("ff6131"),8,true)
				box(Vector3(x,2.69,3.79),Vector3(.03,.44,.03),DARK)
		_:
			for side in [-1,1]:
				for i in 3:
					var p:=Vector3(side*1.86+(i-1)*.49,.95,3.52)
					var h:float={3:.46,4:.26,7:.64,8:.15}[id]
					drum(p,.15,.23,h*.6,cloth,8)
					drum(p+Vector3.UP*h*.6,.23,.11,h*.4,IVORY if id==8 else cloth,8)
