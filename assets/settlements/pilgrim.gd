@tool
extends "res://assets/settlements/piece.gd"
## Build once in local coordinates. The parent supplies terrain heights.
const MOON:=Color("9ceefa")

func finish()->ArrayMesh:
	var result:=ArrayMesh.new()
	for st in batches.values():
		st.generate_normals()
		st.commit(result)
	batches.clear()
	return result

func lamp_post(p:Vector3,c:Color):
	box(p,Vector3(.44,1.8,.44),Color.WHITE,MOSS)
	box(p+Vector3.UP*.94,Vector3(.66,.16,.66),SLATE)
	box(p+Vector3.UP*1.29,Vector3(.39,.55,.39),c,null,true)
	box(p+Vector3.UP*1.6,Vector3(.75,.13,.75),SLATE)
	drum(p+Vector3.UP*1.66,.3,.04,.45,GOLD)

func stairs(levels:PackedFloat32Array,run:float,moon:bool)->ArrayMesh:
	for j in levels.size():
		var p:=Vector3(0,levels[j],-j*run)
		box(p-Vector3.UP*1.2,Vector3(4.4,2.4,run+.008),Color.WHITE,STONE if moon else MOSS)
		box(p-Vector3.UP*.045,Vector3(4.44,.09,run+.01),Color("81939c") if moon else Color("78786a"))
		if j%8==0:
			for side in [-1,1]:
				lamp_post(p+Vector3.RIGHT*2.52*side,MOON if moon else Color("75e0aa"))
		if not moon and j%24==12:
			var side:=1 if j%48==12 else -1
			var base:=p+Vector3.RIGHT*side*3.5
			box(base,Vector3(1.45,3,1.15),Color.WHITE,MOSS)
			box(base+Vector3.UP*1.65,Vector3(1.8,.3,1.4),SLATE)
			drum(base+Vector3.UP*1.8,.26,.12,.7,Color("98ebbd"),8,true)
	return finish()

func shrine(moon:bool,bell:bool)->ArrayMesh:
	for side in [-1,1]:
		var p:=Vector3(3.0*side,0,0)
		box(p,Vector3(1.4,5,1.4),Color.WHITE,STONE)
		drum(p+Vector3.UP*2.5,.51,.39,4.7,BEAM)
		for y in [2.55,3.0,6.6,7.1]: drum(p+Vector3.UP*y,.56,.56,.13,GOLD)
		solid(p+Vector3.UP*2,Vector3(1.4,9,1.4))
	box(Vector3(0,7,0),Vector3(9,.65,1.3),BEAM)
	box(Vector3(0,6.6,0),Vector3(8,.12,1.35),GOLD)
	roof(7.7,4.6,2.6)
	if moon:
		roof(10.3,2.45,1.8)
		for i in 48:
			var a:=i*TAU/48
			box(Vector3(1.65*cos(a),4.56+1.65*sin(a),.25),Vector3(.23,.23,.26),MOON,null,true)
		for i in 7:
			var a:=i*TAU/7
			var p:=Vector3(.96*cos(a),4.56+.96*sin(a),.25)
			box(p,Vector3(.1,.37,.1),Color.WHITE,null,true)
			box(p,Vector3(.29,.11,.1),Color.WHITE,null,true)
	elif bell:
		drum(Vector3(0,3.45,0),1.25,.78,2.6,Color("997241"),12)
		for y in [3.4,3.7,5.6]: drum(Vector3(0,y,0),1.28 if y<4 else .95,.97,.16,GOLD,12)
		box(Vector3(0,6.26,0),Vector3(.3,1,.3),DARK)
	else:
		for side in [-1,1]:
			var p:=Vector3(side*2,5.4,0)
			drum(p,.37,.37,.88,Color("ff6633"),8,true)
			box(p+Vector3.UP,Vector3(.12,.6,.12),GOLD)
			box(p-Vector3.UP*.4,Vector3(.14,.8,.14),BEAM)
	return finish()
