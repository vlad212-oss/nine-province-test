extends SceneTree
const Beast=preload("res://assets/beasts/spirit_beast.gd")
const People=preload("res://scripts/townsfolk.gd")
var camera:=Camera3D.new()
const PLAZA_LIFT:=0.0
const ROAD_LIFT:=0.0

func height_at(_x,_y):
	return 0.0

func _initialize():
	run.call_deferred()

func run():
	var world:=Node3D.new()
	root.add_child(world)
	world.add_child(camera)
	camera.make_current()
	camera.position=Vector3(0,1,6)
	for i in 126:
		var b=Beast.new(i%9,Vector3.ZERO,123,i/9%8)
		if i>=72: b.assign_guardian(Beast.Guardians.BY_PLACE.values()[i-72])
		b.show_in(world)
		var frames:={}
		for j in 30:
			b.walking=true
			b.gait=TAU*j/30.0
			b.pose()
			frames[b.sprite.frame]=true
		assert(frames.size()==(6 if i<72 else 8))
		b.bound=2
		b.pose()
		assert(b.sprite.frame_coords.x==0 if i<72 else b.sprite.frame%9==0)
		b.bound=0
		b.cooldown=1.8
		b.pose()
		if i<72: assert(b.sprite.frame_coords.x==8 and b.sprite.texture==b.rest_sheet)
		b.node.free()
	var people:=People.new()
	world.add_child(people)
	for tex in People.ART:
		assert(tex.get_size()==Vector2(432,336))
		var crowd:=People.Crowd.new()
		var w:=People.Walker.new()
		w.sprite=Sprite3D.new()
		w.sprite.texture=tex
		w.sprite.hframes=6
		w.sprite.vframes=3
		w.sprite.pixel_size=1.0/64
		w.speed=1.375
		world.add_child(w.sprite)
		crowd.walkers.append(w)
		for dir in [Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN,Vector2.UP]:
			w.route=[w.p+dir*6]
			var frames:={}
			for tick in 30:
				people.advance(self,crowd,1.0/30)
				frames[w.sprite.frame]=true
			assert(frames.size()==6)
			assert(w.sprite.flip_h==(dir==Vector2.LEFT))
			assert(w.sprite.frame/6==(1 if dir.x!=0 else (0 if dir.y>0 else 2)))
		w.pause=1.0
		var phase:=w.phase
		people.advance(self,crowd,1.0/30)
		assert(w.phase==phase)
		for dir in [Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN,Vector2.UP]:
			w.heading=dir
			people.advance(self,crowd,1.0/60)
			assert(w.sprite.frame in [0,12])
		crowd.root.free()
	world.free()
	print("Walk cycles passed: 5 townsfolk, 72 realm variants, 54 guardians.")
	quit()
