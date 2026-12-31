extends Node3D

const ART := [
	preload("res://assets/walk/people/blue_robed_swordsman.png"),
	preload("res://assets/walk/people/grey_robed_swordsman.png"),
	preload("res://assets/walk/people/red_robed_warrior.png"),
	preload("res://assets/walk/people/straw_hat_wanderer.png"),
	preload("res://assets/walk/people/white_robed_cultivator.png")
]
const COUNTS := {"small":10,"medium":20,"big":34,"main":54}
var active:Dictionary={}
var scan:=0.0

class Walker:
	var sprite:Sprite3D
	var p:Vector2
	var speed:float
	var phase:float
	var heading:=Vector2.ZERO
	var pause:=0.0
	var route:Array[Vector2]=[]
	var lane:int
	var inbound:bool

class Crowd:
	var center:Vector2
	var radius:float
	var lanes:Array=[]
	var walkers:Array[Walker]=[]
	var rng:=RandomNumberGenerator.new()
	var root:=Node3D.new()
	var plaza:=false

# A lane is a dry interval on one of the town's actual radial roads.
# Leave room for sideways passing, wall towers and the gate threshold.
func populate(g,ti:int) -> Crowd:
	var t:Array=g.Towns.TOWNS[ti]
	var crowd:=Crowd.new()
	crowd.center=Vector2(t[4],t[5])
	crowd.radius=g.TIER_FOOTPRINT[t[2]]*.5
	crowd.rng.seed=hash(t[0]+" pedestrians")
	crowd.root.name="Town_%d"%ti
	add_child(crowd.root)
	crowd.plaza=g._river_distance(t[4],t[5])>37
	var length:=0.0
	for dir in g.exits[ti]:
		var start:=-1
		var limit:=int(crowd.radius)-9
		for d in range(8,limit+2):
			var p:Vector2=crowd.center+dir*d
			var clear:bool=d<=limit and g._river_distance(p.x,p.y)>27
			if clear and d<=30:
				for obstacle in g.street_obstacles[ti]:
					if p.distance_to(obstacle)<6: clear=false
			if clear and start<0: start=d
			if not clear and start>=0:
				if d-start>=14:
					length+=d-1-start
					crowd.lanes.append([dir,start,d-1,length])
				start=-1
	if crowd.lanes.is_empty():
		push_error("No safe streets in "+str(t[0]))
		return crowd
	var count:=mini(COUNTS[t[2]],maxi(2,int(length/4)))
	for i in count:
		var w:=Walker.new()
		var progress:=length*(i+crowd.rng.randf_range(.18,.82))/count
		w.lane=0
		while progress>crowd.lanes[w.lane][3]: w.lane+=1
		var lane:Array=crowd.lanes[w.lane]
		var dir:Vector2=lane[0]
		w.inbound=crowd.rng.randf()<.5
		w.p=crowd.center+dir*(lane[2]-(lane[3]-progress))+side(crowd,w)
		w.speed=crowd.rng.randf_range(1.05,1.65)
		w.phase=crowd.rng.randf_range(0,TAU)
		w.sprite=Sprite3D.new()
		w.sprite.texture=ART[crowd.rng.randi_range(0,ART.size()-1)]
		w.sprite.hframes=6
		w.sprite.vframes=3
		w.sprite.pixel_size=crowd.rng.randf_range(1.57,1.87)/108.0
		w.sprite.billboard=BaseMaterial3D.BILLBOARD_FIXED_Y
		w.sprite.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
		w.sprite.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
		w.sprite.shaded=false
		crowd.root.add_child(w.sprite)
		crowd.walkers.append(w)
		destination(crowd,w)
	return crowd

func side(c:Crowd,w:Walker) -> Vector2:
	var dir:Vector2=c.lanes[w.lane][0]
	return dir.orthogonal()*c.rng.randf_range(.65,1.58)*(-1 if w.inbound else 1)

func destination(c:Crowd,w:Walker):
	var lane:Array=c.lanes[w.lane]
	var dir:Vector2=lane[0]
	var d:float=lane[1] if w.inbound else c.rng.randf_range(lerpf(lane[1],lane[2],.54),lane[2])
	w.route.append(c.center+dir*d+side(c,w))

func turn_around(c:Crowd,w:Walker):
	var lane:Array=c.lanes[w.lane]
	if w.inbound and lane[1]==8 and c.plaza:
		# Change spokes only through the open central square.
		var choices:=[]
		for i in c.lanes.size():
			if c.lanes[i][1]==8: choices.append(i)
		w.lane=choices[c.rng.randi_range(0,choices.size()-1)]
		if c.rng.randf()<.22:
			w.route.append(c.center+Vector2.from_angle(c.rng.randf()*TAU)*5)
	w.inbound=not w.inbound
	var next:Array=c.lanes[w.lane]
	var dir:Vector2=next[0]
	var d:float=clampf((w.p-c.center).length(),next[1],next[2]) if w.inbound else next[1]
	w.route.append(c.center+dir*d+side(c,w))
	destination(c,w)
	w.pause=c.rng.randf_range(.35,2.4) if c.rng.randf()<.55 else 0.0

func advance(g,c:Crowd,delta:float):
	for w in c.walkers:
		var last:=w.p
		if w.pause>0:
			w.pause-=delta
		else:
			var target:Vector2=w.route[0]
			w.p=w.p.move_toward(target,w.speed*delta)
			if w.p.is_equal_approx(target):
				w.route.pop_front()
				if w.route.is_empty(): turn_around(c,w)
		# One complete left/right stride per 1.4 metres at average height.
		var step:=w.p-last
		var moving:=step.length_squared()>.0000001
		if moving:
			w.heading=step.normalized()
			w.phase=fposmod(w.phase+TAU*step.length()/(w.sprite.pixel_size*88.0),TAU)
		var view:=Vector2(g.camera.position.x,g.camera.position.z)-w.p
		var facing:=w.heading.dot(view.normalized())
		# The sheets have no standing frame. The first one from the front or back
		# has both feet down, so people who stop are never shown from the side.
		var turned:=.70 if moving else 0.0
		var row:=0 if facing>=turned else (2 if facing<-turned else 1)
		w.sprite.flip_h=row==1 and w.heading.cross(view)<0.0
		w.sprite.frame=row*6+(int(w.phase*6.0/TAU)%6 if moving else 0)
		var feet:float=g.height_at(w.p.x,w.p.y)
		var v:Vector2=(w.p-c.center).abs()
		feet+=g.PLAZA_LIFT if maxf(v.x,v.y)<22 else g.ROAD_LIFT
		w.sprite.position=Vector3(w.p.x,feet+w.sprite.pixel_size*56.0,w.p.y)

func tick(g,delta:float):
	scan-=delta
	if scan<=0:
		scan=.45
		for ti in g.Towns.TOWNS.size():
			var t:Array=g.Towns.TOWNS[ti]
			var center:=Vector3(t[4],g.town_height[ti],t[5])
			var range_m:float=g.TIER_FOOTPRINT[t[2]]*.5+340
			var distance:=center.distance_to(g.camera.position)
			if distance<range_m and not active.has(ti):
				active[ti]=populate(g,ti)
			elif distance>range_m+85 and active.has(ti):
				active[ti].root.queue_free()
				active.erase(ti)
	for c in active.values(): advance(g,c,minf(delta,.1))
