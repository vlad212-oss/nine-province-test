extends RefCounted
## The signs you can draw on a talisman, and how the game reads them.
## A sign is a list of strokes in a box from 0 to 1, y pointing down. They are
## also what the Talisman Primer shows, stroke by stroke.
const POINTS:=40
enum Role { FORM, ELEMENT, CHANGE }
const FORMS:=["Line","Fan","Circle","Wall","Trap"]
const ELEMENTS:=["Fire","Water","Wood","Earth"]
const CHANGES:=["More","Longer"]
## name -> [role, what it does, how to draw it]
const ABOUT:={
	"Line":[Role.FORM,"Flies straight, through enemies","Three upright lines, the middle one longest"],
	"Fan":[Role.FORM,"Spreads out in front of you","Three lines up from one point, a curve across the tops"],
	"Circle":[Role.FORM,"Bursts out around you","Three circles, one inside the other"],
	"Wall":[Role.FORM,"Stands up as a wall","A square, a flat line across, a short line above it"],
	"Trap":[Role.FORM,"Lies on the ground and waits","A triangle, and a short line out of each corner"],
	"Fire":[Role.ELEMENT,"Burning","A flame, a small one inside, a line on each side"],
	"Water":[Role.ELEMENT,"Wet","Three wavy lines"],
	"Wood":[Role.ELEMENT,"Bound","A trunk, two branches up, two roots down"],
	"Earth":[Role.ELEMENT,"A heavy hit that stuns","Three peaks on a flat line"],
	"More":[Role.CHANGE,"One more of the spell","One small dot for each"],
	"Longer":[Role.CHANGE,"Lasts twice as long","A long flat line under everything"],
}
static var strokes_of:={}
static var clouds:={}      # name -> several clouds, wider and narrower

static func line(points:Array) -> PackedVector2Array:
	var made:=PackedVector2Array()
	for i in points.size()-1:
		for k in 8: made.append(points[i].lerp(points[i+1],k/8.0))
	made.append(points[-1])
	return made

static func arc(centre:Vector2,r:Vector2,from:float,to:float) -> PackedVector2Array:
	var made:=PackedVector2Array()
	for i in 25: made.append(centre+Vector2.from_angle(lerpf(from,to,i/24.0))*r)
	return made

static func flame(x:float,top:float,low:float,wide:float) -> PackedVector2Array:
	var made:=PackedVector2Array()
	for i in 25:
		var t:=i/24.0
		var a:=t*TAU
		# A drop with its tip on top.
		made.append(Vector2(x+wide*sin(a)*pow(sin(a*.5),1.4),lerpf(top,low,.5-.5*cos(a))))
	return made

static func wave(y:float) -> PackedVector2Array:
	var made:=PackedVector2Array()
	for i in 33: made.append(Vector2(i/32.0,y+.085*sin(i/32.0*TAU*2)))
	return made

static func strokes(name:String) -> Array:
	if strokes_of.is_empty(): _build()
	return strokes_of[name]

static func _build():
	var v:=func(x:float,y:float): return Vector2(x,y)
	strokes_of={
		"Line":[line([v.call(.2,.22),v.call(.2,.78)]),line([v.call(.5,0.0),v.call(.5,1.0)]),line([v.call(.8,.22),v.call(.8,.78)])],
		"Fan":[line([v.call(.5,1.0),v.call(.05,.22)]),line([v.call(.5,1.0),v.call(.5,.06)]),line([v.call(.5,1.0),v.call(.95,.22)]),arc(v.call(.5,.62),v.call(.6,.6),PI*1.2,PI*1.8)],
		"Circle":[arc(v.call(.5,.5),v.call(.5,.5),-PI/2,PI*1.5),arc(v.call(.5,.5),v.call(.32,.32),-PI/2,PI*1.5),arc(v.call(.5,.5),v.call(.15,.15),-PI/2,PI*1.5)],
		"Wall":[line([v.call(0.0,0.0),v.call(1.0,0.0),v.call(1.0,1.0),v.call(0.0,1.0),v.call(0.0,0.0)]),line([v.call(0.0,.5),v.call(1.0,.5)]),line([v.call(.5,0.0),v.call(.5,.5)])],
		"Trap":[line([v.call(.5,.2),v.call(.84,.8),v.call(.16,.8),v.call(.5,.2)]),line([v.call(.5,.2),v.call(.5,0.0)]),line([v.call(.84,.8),v.call(1.0,.94)]),line([v.call(.16,.8),v.call(0.0,.94)])],
		"Fire":[flame(.5,0.0,1.0,.42),flame(.5,.42,.86,.2),line([v.call(.03,.45),v.call(.03,.9)]),line([v.call(.97,.45),v.call(.97,.9)])],
		"Water":[wave(.12),wave(.5),wave(.88)],
		"Wood":[line([v.call(.5,0.0),v.call(.5,1.0)]),line([v.call(.5,.42),v.call(.1,.1)]),line([v.call(.5,.42),v.call(.9,.1)]),line([v.call(.5,.66),v.call(.14,.98)]),line([v.call(.5,.66),v.call(.86,.98)])],
		"Earth":[line([v.call(0.0,.75),v.call(.17,.3),v.call(.34,.75)]),line([v.call(.33,.75),v.call(.5,.12),v.call(.67,.75)]),line([v.call(.66,.75),v.call(.83,.3),v.call(1.0,.75)]),line([v.call(0.0,.88),v.call(1.0,.88)])],
		"More":[arc(v.call(.5,.5),v.call(.08,.08),0,TAU)],
		"Longer":[line([v.call(0.0,.5),v.call(1.0,.5)])],
	}
	for name in strokes_of:
		if name=="More": continue
		clouds[name]=[]
		for stretch in ([1.0] if name=="Longer" else [.78,1.0,1.28]):
			clouds[name].append(cloud(strokes_of[name].map(func(s): return Transform2D(0,Vector2(stretch,1),0,Vector2.ZERO)*s)))

static func length(stroke:PackedVector2Array) -> float:
	var sum:=0.0
	for i in range(1,stroke.size()): sum+=stroke[i-1].distance_to(stroke[i])
	return sum

static func box(strokes_drawn:Array) -> Rect2:
	var area:=Rect2(strokes_drawn[0][0],Vector2.ZERO)
	for stroke in strokes_drawn:
		for p in stroke: area=area.expand(p)
	return area

## Evenly spaced points with the direction of the line there: x, y, dx, dy.
static func cloud(drawn:Array) -> PackedVector4Array:
	var area:=box(drawn)
	var grow:=1.0/maxf(maxf(area.size.x,area.size.y),.0001)
	var middle:=area.get_center()
	var total:=0.0
	for stroke in drawn: total+=length(stroke)
	var step:=maxf(total/POINTS,.0001)
	var made:=PackedVector4Array()
	var walked:=step*.5
	for stroke in drawn:
		for i in range(1,stroke.size()):
			var a:Vector2=stroke[i-1]
			var b:Vector2=stroke[i]
			var part:=a.distance_to(b)
			while walked<part:
				# Look a little to both sides, so a shaky hand matters less.
				var way:Vector2=(stroke[mini(stroke.size()-1,i+2)]-stroke[maxi(0,i-3)]).normalized()
				var p:Vector2=(a.lerp(b,walked/part)-middle)*grow
				made.append(Vector4(p.x,p.y,way.x,way.y))
				walked+=step
			walked-=part
	return made

## How far apart two clouds are. Every point looks for its closest partner.
static func apart(a:PackedVector4Array,b:PackedVector4Array) -> float:
	var best_b:=PackedFloat32Array()
	best_b.resize(b.size())
	best_b.fill(9)
	var sum_a:=0.0
	for p in a:
		var best:=9.0
		for j in b.size():
			var q:=b[j]
			var x:=p.x-q.x
			var y:=p.y-q.y
			var d:=sqrt(x*x+y*y)+.16*(1-absf(p.z*q.z+p.w*q.w))
			if d<best: best=d
			if d<best_b[j]: best_b[j]=d
		sum_a+=best
	var sum_b:=0.0
	for d in best_b: sum_b+=d
	return maxf(sum_a/a.size(),sum_b/b.size())*.6+(sum_a/a.size()+sum_b/b.size())*.2

## All signs with how well the drawing matches, best first: [[name, 0 to 1], ...]
static func read(drawn:Array) -> Array:
	if strokes_of.is_empty(): _build()
	var mine:=cloud(drawn)
	var found:=[]
	if mine.is_empty(): return [["More",1.0]]
	for name in clouds:
		var best:=9.0
		for other in clouds[name]: best=minf(best,apart(mine,other))
		found.append([name,clampf(1.18-best*7.0,0,1)])
	found.sort_custom(func(a,b): return a[1]>b[1])
	return found

## A dot is anything tiny. No real sign is drawn this small, and people often
## make a dot by scribbling a little circle.
static func is_dot(stroke:PackedVector2Array) -> bool:
	var area:=box([stroke])
	return maxf(area.size.x,area.size.y)<24
