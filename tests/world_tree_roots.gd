extends SceneTree
## godot --headless -s tests/world_tree_roots.gd
const Props:=preload("res://scripts/spells/spell_props.gd")
const Magic:=preload("res://scripts/spells/world_magic.gd")
var failed:=false

func walk_height(x:float,z:float) -> float:
	return .18*x-.1*z

func check(ok:bool,label:String):
	if not ok:
		failed=true
		printerr(label)

func _initialize():
	run.call_deferred()

func run():
	var props:=Props.new()
	props.g=self
	root.add_child(props)
	var centre:=Vector3(32,0,-12)
	props.cast(49,centre,Vector2.UP,Magic.NOVA_RANGE)
	check(props.things.size()==24,"Ring without targets")
	props.tick(.34)
	for i in props.things.size():
		var mesh:MultiMeshInstance3D=props.things[i].node
		var p:=mesh.global_position
		var offset:=Vector2(p.x-centre.x,p.z-centre.z)
		check(offset.is_equal_approx(Vector2.UP.rotated(TAU*i/24)*Magic.NOVA_RANGE),"Ring position")
		check(is_equal_approx(p.y,walk_height(p.x,p.z)),"Ground contact")
		check(mesh.visible==(i<12),"Sweep order")
		check(mesh.multimesh.mesh is BoxMesh and mesh.multimesh.instance_count==8,"Block geometry")
	props.tick(.9)
	for item in props.things:
		check(item.node.visible,"Complete circle")
	props.land(49,centre)
	check(props.things.size()==26,"Two roots on hit")
	props.tick(1.17)
	check(props.things.size()==2,"Ring ends together")
	props.tick(1.24)
	await process_frame
	check(props.get_child_count()==0,"No leftover meshes")
	props.cast(49,centre,Vector2.RIGHT,Magic.NOVA_RANGE)
	props.clear()
	await process_frame
	check(props.get_child_count()==0 and props.things.is_empty(),"Cancel delayed roots")
	props.free()
	print("World Tree Roots checks complete, failed = ",failed)
	quit(1 if failed else 0)
