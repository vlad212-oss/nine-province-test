extends SceneTree
## Draws every sign many times with a shaky hand and checks what the game reads.
const Signs:=preload("res://scripts/talismans/signs.gd")
var rng:=RandomNumberGenerator.new()

## A drawing of a sign as a person would make it: crooked, uneven, in any order.
func shaky(name:String,mess:float) -> Array:
	var made:=[]
	var turn:=rng.randf_range(-.16,.16)*mess
	var stretch:=Vector2(rng.randf_range(1-.25*mess,1+.25*mess),1)
	var size:=rng.randf_range(90,300)
	for stroke in Signs.strokes(name):
		var off:=Vector2(rng.randf_range(-1,1),rng.randf_range(-1,1))*.045*mess
		var grow:=rng.randf_range(1-.12*mess,1+.12*mess)
		var middle:=Signs.box([stroke]).get_center()
		var wave_a:=rng.randf()*TAU
		var wave_b:=rng.randf()*TAU
		var s:=PackedVector2Array()
		for i in stroke.size():
			var t:float=float(i)/stroke.size()
			var p:Vector2=middle+(stroke[i]-middle)*grow+off
			p+=Vector2(sin(t*7+wave_a),sin(t*6+wave_b))*.022*mess
			s.append((p*stretch).rotated(turn)*size+Vector2(rng.randf(),rng.randf()))
		if rng.randf()<.5: s.reverse()
		made.append(s)
	made.shuffle()
	return made

func _initialize():
	rng.seed=5
	var failed:=false
	for mess in [.5,1.0,1.6]:
		var right:=0
		var in_three:=0
		var count:=0
		var wrong:={}
		var lines:=PackedStringArray()
		for name in Signs.clouds if not Signs.clouds.is_empty() else _names():
			var sum:=0.0
			var least:=1.0
			for i in 60:
				var guess:Array=Signs.read(shaky(name,mess))
				count+=1
				if guess[0][0]==name:
					right+=1
					sum+=guess[0][1]
					least=minf(least,guess[0][1])
				else: wrong[name+" read as "+guess[0][0]]=wrong.get(name+" read as "+guess[0][0],0)+1
				for k in 3: if guess[k][0]==name: in_three+=1
			lines.append("%s %.2f"%[name,sum/60])
		print("mess %.1f: first guess right %.1f%%, in the best three %.1f%%  "%[mess,100.0*right/count,100.0*in_three/count],wrong,"  ",", ".join(lines))
		if right<count*(.97 if mess<=1 else .85): failed=true
	# A dot may be a click or a small scribbled circle, never a sign.
	for size in [0.0,60.0,110.0,140.0]:
		var dot:PackedVector2Array=Transform2D(0,Vector2.ONE*size,0,Vector2(100,100))*Signs.strokes("More")[0]
		if not Signs.is_dot(dot):
			failed=true
			print("FAILED: a dot of %d is not read as a dot"%int(size*.16))
	for name in _names():
		if Signs.is_dot(shaky(name,1)[0]) and name=="Longer":
			failed=true
			print("FAILED: a line is read as a dot")
	# Scribbles must not look like good signs.
	var high:=0
	for i in 200:
		var s:=PackedVector2Array()
		var p:=Vector2(100,100)
		var way:=rng.randf()*TAU
		for k in 60:
			way+=rng.randf_range(-.9,.9)
			p+=Vector2.from_angle(way)*8
			s.append(p)
		if Signs.read([s])[0][1]>=.6: high+=1
	print("Scribbles that look like a good sign: %d of 200"%high)
	if high>20: failed=true
	var start:=Time.get_ticks_usec()
	for i in 10: Signs.read(shaky("Wall",1))
	print("Reading takes %.1f ms"%((Time.get_ticks_usec()-start)/10000.0))
	print("Sign checks complete, failed = ",failed)
	quit(1 if failed else 0)

func _names() -> Array:
	Signs.strokes("Line")
	return Signs.clouds.keys()
