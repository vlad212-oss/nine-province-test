extends SceneTree
## Buildings, trees, rocks and grass stop being drawn far away and nothing got lost.
const Map:=preload("res://scripts/map.gd")

func _initialize():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	var ok:=is_equal_approx(Map.SEE_FAR,Map.WORLD_W/4)
	var poses:=[]
	for i in 500: poses.append(Transform3D(Basis(),Vector3(i*37%9000-4500,0,i*91%7000-3500)))
	var count:=0
	for square in g._squares(poses,800):
		count+=square.size()
		var box:=Rect2(square[0].origin.x,square[0].origin.z,0,0)
		for pose in square: box=box.expand(Vector2(pose.origin.x,pose.origin.z))
		ok=ok and box.size.x<=800 and box.size.y<=800
	ok=ok and count==poses.size()
	var trees:=0
	for n in g.world.find_children("*","MultiMeshInstance3D",true,false):
		var mat=n.material_override
		if mat is StandardMaterial3D and mat.albedo_texture and "tree" in mat.albedo_texture.resource_path:
			trees+=n.multimesh.instance_count
			ok=ok and n.visibility_range_end==Map.SEE_FAR
		for key in g.model_cache:
			if g.model_cache[key]==n.multimesh.mesh: ok=ok and n.visibility_range_end>0 and n.visibility_range_end<=Map.SEE_FAR
	print("Trees with a render distance ",trees," of ",g.tree_count)
	ok=ok and trees>30000
	if not ok: push_error("FAILED: render distance")
	g.queue_free()
	await process_frame
	quit(0 if ok else 1)
