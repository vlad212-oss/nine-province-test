extends SceneTree
## The saved world must match a freshly calculated one, and a damaged or
## outdated file must never reach the game.
const Cache:=preload("res://scripts/world_cache.gd")
const PATH:="user://world_cache_test_only.bin"
var failed:=false

func _initialize():
	run.call_deferred()

func check(ok:bool,what:String):
	if ok: return
	failed=true
	print("FAILED: ",what)

func start() -> Array:
	var g=load("res://main.tscn").instantiate()
	g.cache_path=PATH
	var before:=Time.get_ticks_msec()
	root.add_child(g)
	var took:=Time.get_ticks_msec()-before
	var mesh:Array=g.world.get_node("FrontierTerrain").mesh.surface_get_arrays(0)
	var result:=[hash([g.surface_rows,g.road_lines,g.roads,g.bridge_sites,g.water_levels,g.town_height,g.station_height]),
		hash([g.batches,g.lots,g.gate_sites,g.ports,g.market.sites,g.tree_count,g.solids.size()]),
		hash([mesh[Mesh.ARRAY_VERTEX],mesh[Mesh.ARRAY_NORMAL],mesh[Mesh.ARRAY_COLOR],mesh[Mesh.ARRAY_INDEX]]),g.road_lines.size()]
	g.free()
	return [result,took]

func run():
	if FileAccess.file_exists(PATH): DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	var first:=start()
	check(first[0][3]==235,"All roads built")
	check(not Cache.read(PATH).is_empty(),"World saved")
	var second:=start()
	check(first[0]==second[0],"Saved world differs from the calculated one")
	print("First start %d ms, later starts %d ms"%[first[1],second[1]])

	var bytes:=FileAccess.get_file_as_bytes(PATH)
	for damage in ["cut","empty","old"]:
		var broken:=bytes.duplicate()
		if damage=="cut": broken=broken.slice(0,bytes.size()/3)
		elif damage=="empty": broken=PackedByteArray()
		else: broken[8]=broken[8]^1   # inside the fingerprint
		var file:=FileAccess.open(PATH,FileAccess.WRITE)
		file.store_buffer(broken)
		file.close()
		check(Cache.read(PATH).is_empty(),"Accepted a file that is "+damage)
	var repaired:=start()
	check(repaired[0]==first[0],"Recovers from a damaged file")
	check(not Cache.read(PATH).is_empty(),"Saves the world again")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	print("World cache ","FAILED" if failed else "passed")
	quit(1 if failed else 0)
