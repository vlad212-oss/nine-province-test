extends SceneTree

var failed:=false

func check(ok:bool):
	if not ok:
		failed=true
		push_error("Sprite check failed at "+str(get_stack()))

func _initialize():
	run.call_deferred()

func run():
	var world:=Node3D.new()
	root.add_child(world)
	var camera:=Camera3D.new()
	world.add_child(camera)
	camera.make_current()
	for k in 9:
		var b:=preload("res://assets/beasts/spirit_beast.gd").new(k,Vector3.ZERO,42)
		b.facing=0
		b.show_in(world)
		check(b.sprite.texture.get_size()==Vector2(2048,704))
		for j in 8:
			camera.position=Vector3(0,1,6).rotated(Vector3.UP,j*TAU/8)
			b.tick(.01)
			check(b.sprite.frame_coords==Vector2i(0,j))
		b.walking=true
		b.tick(.01)
		check(b.sprite.frame_coords.x==2)
		b.cooldown=1.8
		b.tick(.01)
		check(b.sprite.frame_coords.x==8)
		b.hit(9999,"bolt")
		b.tick(.6)
		check(b.sprite.frame_coords.x==15)
		b.tick(1)
		check(not b.node.visible)
		b.tick(34)
		check(b.node.visible and b.hp==b.max_hp and b.sprite.frame_coords.x<2)
		b.hide_node()
	var dummy:=preload("res://scripts/spells/training_dummy.gd").new()
	dummy.show_in(world)
	dummy.hit(500,"bolt")
	dummy.tick(.5)
	check(dummy.sprite.rotation.z>1)
	world.free()
	print("Sprite checks complete, failed = ",failed)
	quit(1 if failed else 0)
