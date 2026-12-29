extends RefCounted
## Local +Z points into the channel. The top of the planks is at 0.48 m.
const WOOD=preload("res://assets/walls/dark_wood.png")
const DARK=Color("432c27")
const RED=Color("9b392b")
const BRASS=Color("e7ad52")

static func build(m,large:bool):
	var half:=10 if large else 7
	for i in range(-half*2,half*2):
		var tint:=Color("ad794c") if i%3 else Color("996742")
		m.box(Vector3(i*.5+.25,.32,4),Vector3(.485,.32,12),tint)
	for z in [-1,4,9]:
		m.box(Vector3(0,.08,z),Vector3(half*2,.24,.28),DARK)
		for x in [-half+.4,-half*.5,half*.5,half-.4]:
			m.box(Vector3(x,-.1,z),Vector3(.32,2.4,.32),Color.WHITE,WOOD)
			m.box(Vector3(x,.96,z),Vector3(.36,.14,.36),BRASS)
	# Entry steps and open cargo shelter.
	m.box(Vector3(0,.105,-2.5),Vector3(4,.21,1),DARK)
	var cx:=float(half)-3.4
	for x in [cx-2.25,cx+2.25]:
		for z in [1.0,5.0]:
			m.box(Vector3(x,2,z),Vector3(.22,3.2,.22),DARK)
			m.solid(Vector3(x,2,z),Vector3(.22,3.2,.22))
			m.box(Vector3(x,3.47,z),Vector3(.4,.25,.4),RED)
	for side in [-1,1]:
		var edge:float=3.0+side*2.7
		m.face(Vector3(cx-3,3.5,edge),Vector3(cx+3,3.5,edge),Vector3(cx+3,4.7,3),Vector3(cx-3,4.7,3),Color.WHITE,m.TILE)
		m.box(Vector3(cx,3.48,edge),Vector3(6,.16,.17),RED)
	m.box(Vector3(cx,4.7,3),Vector3(6.4,.18,.21),DARK)
	for i in (7 if large else 4):
		var p:=Vector3(cx-1.25+(i%3)*1.24,1.0+floorf(i/6.0),2+floorf((i%6)/3.0)*1.15)
		m.box(p,Vector3(1.05,1,1),Color("b67b45"))
		if i<6: m.solid(p,Vector3(1.05,1,1))
		for dx in [-.34,.34]:
			m.box(p+Vector3.RIGHT*dx,Vector3(.075,1.04,1.04),DARK)
	for side in [-1,1]:
		var p:=Vector3(side*2.4,.48,-1)
		m.box(p+Vector3.UP*1.72,Vector3(.15,3.44,.15),DARK)
		m.solid(p+Vector3.UP*1.72,Vector3(.15,3.44,.15))
		m.box(p+Vector3.UP*3.35,Vector3(1.42,.12,.17),RED)
		m.drum(p+Vector3(-side*.51,2.54,0),.24,.24,.66,Color("ff572b"),10,true)
	# A shallow hull with upturned ends and a woven arched canopy.
	for x in ([-5.0,5.0] if large else [0.0]):
		boat(m,x,11.85)

static func boat(m,x:float,z:float):
	var centre:=Vector3(x,.1,z)
	m.solid(centre+Vector3.UP*.5,Vector3(8.4,1.2,2.3))
	for i in range(-8,9):
		var u:=absf(i/8.0)
		var width:=2.46-1.95*pow(u,3)
		var h:=.47+.62*pow(u,4)
		var p:=centre+Vector3(i*.5,0,0)
		m.box(p+Vector3.UP*(h*.5-.08),Vector3(.51,h+.16,width),Color("7c472e"))
		for d in [-1,1]:
			m.box(p+Vector3(0,h+.09,d*width*.47),Vector3(.53,.19,.11),RED)
	for i in 8:
		var a:=PI*i/8
		var b:=PI*(i+1)/8
		var p:=centre+Vector3(0,.49+sin(a)*1.48,cos(a)*1.12)
		var q:=centre+Vector3(0,.49+sin(b)*1.48,cos(b)*1.12)
		var span:=Vector3.RIGHT*1.9
		m.face(p-span,p+span,q+span,q-span,Color("d4a25d") if i%2 else Color("ad7948"))
