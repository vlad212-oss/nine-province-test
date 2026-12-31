extends RefCounted
## What finished talismans do in the world.
const Talismans:=preload("res://scripts/talismans/talismans.gd")
## Keep projectile art separate from the spreading ground effects.
const SPREAD:={"Fire":"fire_spread","Water":"water_spread"}
const PIECES:={"Fire":["finger_flame",1.5],"Water":["river_dragon",1.7],"Wood":["thorn_bush",1.5],"Earth":["rock_spear",2.1]}
const LOOK:={"Fire":26,"Water":34,"Wood":42,"Earth":51}   # a spell with the same colour
const WALL_HALF:=3.6
var g
var m                 # world_magic.gd
var book:=Talismans.new()
var wait:=0.0
var walls:Array=[]    # {tal, middle, side, left, touched}
var traps:Array=[]    # {tal, at, left, node}
var rng:=RandomNumberGenerator.new()

func clear():
	walls.clear()
	traps.clear()

func use():
	var tal:=book.ready()
	if tal.is_empty(): return
	if wait>0:
		m.say("Recovering")
		return
	if tal.count<=0:
		m.say("None left. Make a copy at the desk (T)",1.4)
		return
	if not m.book.debug:
		tal.count-=1
		book.store()
	wait=.6
	m.say(tal.name,.8)
	m.pulse_colour=Talismans.colour(tal)
	m.pulse_id=LOOK[tal.elements[0]]
	m.pulse_q=.6
	m.pulse=.2
	var yaw:float=g.yaw
	var pitch:float=g.pitch
	if tal.wild: yaw+=rng.randf_range(-.45,.45)
	var dir:=Vector3.FORWARD.rotated(Vector3.RIGHT,pitch).rotated(Vector3.UP,yaw)
	var flat:=Vector2(-sin(yaw),-cos(yaw))
	var here:=Vector2(g.player_pos.x,g.player_pos.z)
	match tal.form:
		"Line": _shoot(tal,dir,1+tal.more,.1,34.0,3.0 if tal.longer else 1.6)
		"Fan": _shoot(tal,dir,7+tal.more*2,.13,20.0,1.0 if tal.longer else .5)
		"Circle":
			var reach:float=9.0+tal.more*1.5
			for target in m.near.duplicate():
				if target.spot.distance_to(g.player_pos)<=reach and g.in_sight(g.player_pos+Vector3.UP*1.5,target.centre()): touch(tal,target)
			for ring in 2:
				for i in 9+ring*7:
					var a:float=i*TAU/(9+ring*7)
					_piece(tal,i,here+Vector2.from_angle(a)*reach*(.42+.5*ring),2.6 if tal.longer else 1.3,.1*ring)
		"Wall":
			for k in 1+tal.more:
				var middle:Vector2=here+flat*(4.5+k*2.4)
				walls.append({"tal":tal,"middle":middle,"side":flat.orthogonal(),"left":16.0 if tal.longer else 8.0,"touched":{}})
				var side:=flat.orthogonal()
				var life:=16.0 if tal.longer else 8.0
				if tal.elements.size()==1 and SPREAD.has(tal.elements[0]):
					# Three overlapping panels follow the terrain. Ignite the middle first.
					for j in [-1,0,1]:
						_piece(tal,j+1,middle+side*j*WALL_HALF*2.0/3.0,life,absf(j)*.11,side)
				else:
					for i in 7:
						_piece(tal,i,middle+side*(i-3)*WALL_HALF/3,life,absf(i-3)*.035,side)
		"Trap":
			for k in 1+tal.more:
				var at:Vector2=here+flat*4.5+flat.orthogonal()*(k-tal.more*.5)*2.6
				var life:float=120.0 if tal.longer else 60.0
				var slip:Dictionary=m.props.put("slip_yellow",1.1,m.props.ground(at)+Vector3.UP*.07,life,"flat")
				slip.turn=flat.angle()
				traps.append({"tal":tal,"at":m.props.ground(at),"left":life,"slip":slip})

func _piece(tal:Dictionary,i:int,at:Vector2,seconds:float,delay:float,side:=Vector2.ZERO):
	var element:String=tal.elements[i%tal.elements.size()]
	var row:Array=PIECES[element]
	if g.overlap(at)>0: return   # not inside a house
	# Neighbours in a wall overlap. In the very same plane they would flicker,
	# so they stand a hand's width in front of or behind each other.
	at+=side.orthogonal()*(i%3-1)*.12
	if SPREAD.has(element):
		var height:float=row[1]*rng.randf_range(.94,1.08)
		var piece:Dictionary=m.props.put(SPREAD[element],height,m.props.ground(at),seconds-delay,"spread",delay)
		piece.phase=i%4
		piece.rate=rng.randf_range(11.0,14.0)
		piece.width=height*2.0
		piece.node.flip_h=i%2==0
		if side!=Vector2.ZERO:
			piece.side=side
			piece.width=2.85 if tal.elements.size()==1 else 1.65
		return
	m.props.put(row[0],row[1]*(.9+.2*rng.randf()),m.props.ground(at),seconds,"rise",delay)

func _shoot(tal:Dictionary,dir:Vector3,count:int,gap:float,speed:float,life:float):
	var from:Vector3=g.player_pos+Vector3.UP*preload("res://scripts/player_scale.gd").PALM
	for i in count:
		var ray:=dir.rotated(Vector3.UP,(i-(count-1)*.5)*gap)
		var element:String=tal.elements[i%tal.elements.size()]
		var pr:={"pos":m._ahead(from,ray),"vel":ray*speed,"skill":LOOK[element],"life":life,"trail":[],"tal":tal,"reach":1.25,"hurt":[]}
		var row:Array=PIECES[element]
		pr.art=m.props.make(row[0],row[1]*.55)
		pr.kind="beast"
		m.props.follow(pr,0)
		m.shots.append(pr)

## Everything one touch of a talisman does to a target.
func touch(tal:Dictionary,target,share:=1.0):
	if target.down>0: return
	var both:=0
	for element in tal.elements: both+=Talismans.POWER[element]
	var steam:bool="Fire" in tal.elements and "Water" in tal.elements
	var power:float=both*(.65 if tal.elements.size()>1 else 1.0)*(1.4 if steam else 1.0)*tal.strength*share
	m.strike(target,roundi(power),"bolt")
	if target.down>0: return
	var longer:float=2.0 if tal.longer else 1.0
	for element in tal.elements:
		match element:
			"Fire": if not steam: target.gain("burn",3*longer)
			"Water": if not steam: target.gain("wet",8*longer)
			"Wood": target.gain("bound",2*longer)
			"Earth": target.gain("bound",1.35*longer)

func tick(dt:float):
	wait=maxf(0,wait-dt)
	for i in range(walls.size()-1,-1,-1):
		var wall:Dictionary=walls[i]
		wall.left-=dt
		if wall.left<=0:
			walls.remove_at(i)
			continue
		for target in m.near:
			wall.touched[target]=wall.touched.get(target,0.0)-dt
			var off:=Vector2(target.spot.x,target.spot.z)-Vector2(wall.middle)
			if absf(off.dot(wall.side))>WALL_HALF+.6 or absf(off.dot(wall.side.orthogonal()))>1.4: continue
			if wall.touched[target]<=0:
				wall.touched[target]=1.0
				touch(wall.tal,target,.45)
	for i in range(traps.size()-1,-1,-1):
		var trap:Dictionary=traps[i]
		trap.left-=dt
		var sprung:=false
		for target in m.near:
			if target.down<=0 and target.spot.distance_to(trap.at)<2.2: sprung=true
		if sprung:
			for target in m.near:
				if target.spot.distance_to(trap.at)<4.5: touch(trap.tal,target,1.5)
			for k in 7: _piece(trap.tal,k,Vector2(trap.at.x,trap.at.z)+Vector2.from_angle(k*2.4)*(.4+k*.3),1.2,k*.02)
			m.bursts.append([trap.at+Vector3.UP,0.0,Talismans.colour(trap.tal),2.2,.7])
			trap.slip.age=trap.slip.life
		if sprung or trap.left<=0: traps.remove_at(i)
