extends SceneTree
const Beast=preload("res://assets/beasts/spirit_beast.gd")
func _initialize():
	run.call_deferred()

func run():
	var world:=Node3D.new()
	root.add_child(world)
	var paths:={}
	for k in 9:
		var last:=0.0
		var strongest:=0.0
		for level in 8:
			var b:=Beast.new(k,Vector3.ZERO,101,level)
			b.show_in(world)
			var tex:=b.sprite.texture
			if not tex or paths.has(tex.resource_path) or tex.get_size()!=Vector2(2048,704):
				quit(1)
				return
			paths[tex.resource_path]=true
			if b.body_scale<last or (k in [1,5] and b.body_scale!=1) or not b.title.text.contains(Beast.REALMS[level]):
				quit(1)
				return
			last=b.body_scale
			if b.max_hp<=strongest:
				push_error("A higher realm is not tougher")
				quit(1)
				return
			strongest=b.max_hp
			b.hit(9999,"bolt")
			b.tick(36)
			if b.realm!=level or b.hp!=b.max_hp or b.sprite.texture!=tex:
				quit(1)
				return
			b.node.free()
	var counts:={}
	for seed_value in 100:
		var b:=Beast.new(0,Vector3.ZERO,seed_value)
		counts[b.realm]=counts.get(b.realm,0)+1
	print(paths.size()," unique realm sheets. Spawn percentages ",counts)
	world.free()
	quit(0 if paths.size()==72 and counts.size()==8 else 1)
