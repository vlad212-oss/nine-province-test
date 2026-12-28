extends Node
## Nine Provinces Playground v0.2.3
## Daggerfall-style 2.5D pixel test, reskinned with the asset pack to
## match browser space v0.2.3: plaster houses with lattice windows and tiled
## gabled roofs, billboard sprite props/trees/characters, lanterns, banners.
## The mortal world renders chunky at 400x240 (1.5x Daggerfall's 320x200
## pixel count) in a SubViewport, while qi skills draw smooth on a
## full-resolution overlay — the harder the skill, the further outside the
## chunkiness it goes.

const VIEW_W := 400
const VIEW_H := 240
const WIN_W := 1200
const WIN_H := 720
const SCALE := 3.0
const A := "res://assets/"

var world: Node3D
var camera: Camera3D
var overlay: Control
var hud_label: Label
var help_label: Label
var qi_bar: ColorRect
var qi_bar_bg: ColorRect
var title_rect: TextureRect
var title_shown := true
var freeze_player := false

var player_pos := Vector3(0, 1.7, 16)
var player_vel_y := 0.0
var yaw := 0.0
var pitch := -0.05
var on_ground := true
var mouse_captured := false

var qi := 100.0
var skill := 1  # 1 palm strike, 2 qi wave, 3 heavenly palm
var cooldowns := {1: 0.0, 2: 0.0, 3: 0.0}
var skill_names := {1: "Palm Strike", 2: "Qi Palm Wave", 3: "Heavenly Palm"}
var skill_costs := {1: 8.0, 2: 22.0, 3: 55.0}
var skill_damage := {1: 18.0, 2: 34.0, 3: 80.0}

var characters: Array = []   # dicts: root, sprite, name, hp, home, flash, fall, respawn
var projectiles: Array = []  # dicts: pos, vel, skill, life, trail[]
var particles: Array = []    # dicts: pos, vel, life, max_life, size, colour
var floaters: Array = []     # dicts: pos, text, life, colour
var colliders: Array = []    # AABB list for houses/walls/props
var time := 0.0
var show_help := true
var _mat_cache := {}

func _ready() -> void:
	_build_viewport()
	_build_world()
	_build_town()
	_build_characters()
	_build_title()
	_build_overlay()
	_capture_mouse(true)
	if "--screenshot" in OS.get_cmdline_user_args():
		_screenshot_mode()

func _build_viewport() -> void:
	var container := SubViewportContainer.new()
	container.stretch = true
	container.stretch_shrink = 3  # 1200x720 window / 3 = 400x240 world
	container.set_anchors_preset(Control.PRESET_FULL_RECT)
	container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(container)
	var vp := SubViewport.new()
	vp.size = Vector2i(VIEW_W, VIEW_H)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_DISABLED
	container.add_child(vp)
	world = Node3D.new()
	vp.add_child(world)
	camera = Camera3D.new()
	camera.fov = 75.0
	camera.far = 260.0
	world.add_child(camera)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.15
	sun.shadow_enabled = false
	world.add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.62, 0.72, 0.78)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.78, 0.8)
	e.ambient_light_energy = 0.85
	e.fog_enabled = true
	e.fog_light_color = Color(0.68, 0.76, 0.8)
	e.fog_density = 0.012
	env.environment = e
	world.add_child(env)

# ---------- materials / textures ----------

func _mat(colour: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = 1.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	return m

## Textured material from the asset pack, nearest filtering, repeating.
## uv_scale/uv_offset also serve to crop a region (door, window) out of a
## full wall panel texture.
func _asset_mat(path: String, uv_scale := Vector2.ONE, uv_offset := Vector2.ZERO,
		alpha_scissor := false, double_sided := false) -> StandardMaterial3D:
	var key := "%s|%s|%s|%s|%s" % [path, uv_scale, uv_offset, alpha_scissor, double_sided]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(A + path)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.texture_repeat = 1  # repeat enabled
	m.uv1_scale = Vector3(uv_scale.x, uv_scale.y, 1.0)
	m.uv1_offset = Vector3(uv_offset.x, uv_offset.y, 0.0)
	m.roughness = 1.0
	if alpha_scissor:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.5
	if double_sided:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_cache[key] = m
	return m

func _box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, rot_y := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = mat
	mi.mesh = mesh
	mi.position = pos
	mi.rotation.y = rot_y
	parent.add_child(mi)
	return mi

func _cone(parent: Node3D, pos: Vector3, radius: float, height: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 7
	mesh.material = mat
	mi.mesh = mesh
	mi.position = pos
	parent.add_child(mi)
	return mi

func _quad(parent: Node3D, pos: Vector3, size: Vector2, mat: Material, rot_y := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = size
	mesh.material = mat
	mi.mesh = mesh
	mi.position = pos
	mi.rotation.y = rot_y
	parent.add_child(mi)
	return mi

## Billboard sprite standing on the ground at pos, given total height.
## Cylindrical billboard (fixed Y) like Daggerfall; alpha-scissor cutout.
func _sprite(parent: Node3D, path: String, pos: Vector3, height: float,
		flip := false) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = load(A + path)
	s.pixel_size = height / float(s.texture.get_height())
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.alpha_scissor_threshold = 0.5
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.shaded = false
	s.flip_h = flip
	s.position = pos + Vector3(0, height * 0.5, 0)
	parent.add_child(s)
	return s

func _collider(x: float, z: float, w: float, d: float, h := 4.0) -> void:
	colliders.append(AABB(Vector3(x - w * 0.5, 0, z - d * 0.5), Vector3(w, h, d)))

# ---------- world / town ----------

func _build_world() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(180, 180)
	plane.material = _asset_mat("ground/grass.png", Vector2(64, 64))
	ground.mesh = plane
	world.add_child(ground)
	# packed-earth crossroads streets, slightly above the grass
	var road_mat := _asset_mat("ground/packed_earth.png", Vector2(2, 38), Vector2(0.5, 0))
	var road_ns := MeshInstance3D.new()
	var p1 := PlaneMesh.new()
	p1.size = Vector2(5.5, 95)
	p1.material = road_mat
	road_ns.mesh = p1
	road_ns.position = Vector3(0, 0.03, 0)
	world.add_child(road_ns)
	var road_ew := MeshInstance3D.new()
	var p2 := PlaneMesh.new()
	p2.size = Vector2(54, 5)
	p2.material = _asset_mat("ground/packed_earth.png", Vector2(20, 2), Vector2(0, 0.5))
	road_ew.mesh = p2
	road_ew.position = Vector3(0, 0.03, 2)
	world.add_child(road_ew)
	# stone-paved square at the crossroads
	var square := MeshInstance3D.new()
	var p3 := PlaneMesh.new()
	p3.size = Vector2(15, 13)
	p3.material = _asset_mat("ground/stone.png", Vector2(6, 5))
	square.mesh = p3
	square.position = Vector3(0, 0.06, 0.5)
	world.add_child(square)
	# distant mountains (cones) + painted panorama backdrop to the north
	var mmat := _mat(Color(0.45, 0.55, 0.58))
	var smat := _mat(Color(0.92, 0.94, 0.95))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 14:
		var ang := TAU * float(i) / 14.0 + rng.randf_range(-0.1, 0.1)
		var dist := rng.randf_range(82.0, 102.0)
		var h := rng.randf_range(16.0, 30.0)
		var p := Vector3(sin(ang) * dist, h * 0.5 - 1.0, cos(ang) * dist)
		_cone(world, p, rng.randf_range(16.0, 26.0), h, mmat)
		_cone(world, p + Vector3(0, h * 0.38, 0), 5.0, h * 0.28, smat)
	_sprite(world, "backgrounds/mountain_temple_panorama.png",
		Vector3(0, -2.0, -92), 23.0)
	_sprite(world, "backgrounds/mountain_temple_panorama.png",
		Vector3(-76, -2.0, -62), 18.0, true)
	_sprite(world, "backgrounds/mountain_temple_panorama.png",
		Vector3(76, -2.0, -62), 18.0)
	# nature billboards: trees, bamboo, bushes, rocks
	var tree_kinds := ["nature/pine_tree.png", "nature/broadleaf_tree.png",
		"nature/pine_tree.png", "nature/cherry_blossom_tree.png"]
	for i in 52:
		var x := rng.randf_range(-54.0, 54.0)
		var z := rng.randf_range(-54.0, 54.0)
		if absf(x) < 9.0 or absf(z - 2.0) < 7.0:
			continue
		if absf(x) < 27.0 and absf(z) < 25.0 and rng.randf() < 0.68:
			continue
		_sprite(world, tree_kinds[i % tree_kinds.size()], Vector3(x, 0, z),
			rng.randf_range(5.0, 7.0), i % 2 == 0)
	for spot in [Vector3(-21, 0, -20), Vector3(21, 0, -18), Vector3(-23, 0, 11),
			Vector3(23, 0, 17), Vector3(-19, 0, -26), Vector3(19, 0, 24)]:
		for j in 4:
			_sprite(world, "nature/bamboo.png",
				spot + Vector3(rng.randf_range(-1.2, 1.2), 0, rng.randf_range(-1.2, 1.2)),
				rng.randf_range(4.0, 5.2), j % 2 == 0)
	for spot in [Vector3(-6.2, 0, 20), Vector3(6.2, 0, 20), Vector3(7.0, 0, -7),
			Vector3(-12.5, 0, 6.5)]:
		_sprite(world, "nature/cherry_blossom_tree.png", spot, 5.6)
	for i in 26:
		var x := rng.randf_range(-40.0, 40.0)
		var z := rng.randf_range(-40.0, 40.0)
		if absf(x) < 5.0 or absf(z - 2.0) < 4.5:
			continue
		var bush: String = ["nature/green_bush.png", "nature/red_flower_bush.png",
			"nature/white_flowers.png"][i % 3]
		_sprite(world, bush, Vector3(x, 0, z), rng.randf_range(0.8, 1.25), i % 2 == 0)
	for spot in [Vector3(-26, 0, -6), Vector3(27, 0, 4), Vector3(-17, 0, 26),
			Vector3(18, 0, -27), Vector3(30, 0, -20)]:
		_sprite(world, "nature/rock_formation.png", spot, 2.6)

## Closed 3D house: plaster walls, cropped door/window panels flush on the
## street facade, dark-wood posts and beam, stone skirt, gabled tiled roof
## with plaster gable triangles so there are no holes.
func _house(x: float, z: float, rot_y: float, red_roof: bool,
		w := 6.0, d := 5.0, h := 3.2, banner := "") -> void:
	var root := Node3D.new()
	root.position = Vector3(x, 0, z)
	root.rotation.y = rot_y
	world.add_child(root)
	var wood_mat := _asset_mat("walls/dark_wood.png", Vector2(1, 3))
	var wall_mat := _asset_mat("walls/plaster_wall.png",
		Vector2(maxf(1.0, roundf(w / 3.0)), 1), Vector2.ZERO, false, true)
	var side_mat := _asset_mat("walls/plaster_wall.png",
		Vector2(maxf(1.0, roundf(d / 3.0)), 1), Vector2.ZERO, false, true)
	_quad(root, Vector3(0, h * 0.5, d * 0.5), Vector2(w, h), wall_mat)
	_quad(root, Vector3(0, h * 0.5, -d * 0.5), Vector2(w, h), wall_mat, PI)
	_quad(root, Vector3(w * 0.5, h * 0.5, 0), Vector2(d, h), side_mat, PI * 0.5)
	_quad(root, Vector3(-w * 0.5, h * 0.5, 0), Vector2(d, h), side_mat, -PI * 0.5)
	# stone skirt + top beam trim
	_box(root, Vector3(0, 0.27, 0), Vector3(w + 0.2, 0.55, d + 0.2),
		_asset_mat("walls/stone_bricks.png", Vector2(4, 1)))
	_box(root, Vector3(0, h + 0.02, 0), Vector3(w + 0.3, 0.28, d + 0.3), wood_mat)
	# corner posts
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_box(root, Vector3(sx * w * 0.5, h * 0.5, sz * d * 0.5),
				Vector3(0.3, h + 0.1, 0.3), wood_mat)
	# gabled roof: two textured slabs, ridge beam, eaves overhang
	var roof_path := "roofs/red_roof_surface.png" if red_roof else "roofs/blue_roof_surface.png"
	var roof_mat := _asset_mat(roof_path, Vector2(6, 3))
	var rise := 1.6
	var eave_z := d * 0.5 + 0.75
	var eave_y := h + 0.08
	var ridge_y := h + 0.12 + rise
	var slab_len := sqrt(eave_z * eave_z + pow(ridge_y - eave_y, 2))
	var ang := atan2(ridge_y - eave_y, eave_z)
	var mid_y := (ridge_y + eave_y) * 0.5
	var s1 := _box(root, Vector3(0, mid_y, -eave_z * 0.5),
		Vector3(w + 1.2, 0.16, slab_len), roof_mat)
	s1.rotation.x = -ang
	var s2 := _box(root, Vector3(0, mid_y, eave_z * 0.5),
		Vector3(w + 1.2, 0.16, slab_len), roof_mat)
	s2.rotation.x = ang
	_box(root, Vector3(0, ridge_y + 0.05, 0), Vector3(w + 1.25, 0.22, 0.45), wood_mat)
	# gable triangles (plaster, double-sided) closing the roof ends
	var gable_mat := _asset_mat("walls/plaster_wall.png", Vector2(1, 1),
		Vector2.ZERO, false, true)
	for sx in [-1.0, 1.0]:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([
			Vector3(sx * w * 0.5, h + 0.05, -d * 0.5),
			Vector3(sx * w * 0.5, h + 0.05, d * 0.5),
			Vector3(sx * w * 0.5, ridge_y - 0.05, 0)])
		arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([
			Vector3(sx, 0, 0), Vector3(sx, 0, 0), Vector3(sx, 0, 0)])
		arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([
			Vector2(0, 1), Vector2(1, 1), Vector2(0.5, 0.3)])
		var gmesh := ArrayMesh.new()
		gmesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		gmesh.surface_set_material(0, gable_mat)
		var gable := MeshInstance3D.new()
		gable.mesh = gmesh
		root.add_child(gable)
	# door + lattice windows flush on the street facade (+z local);
	# cropped out of the full plaster panel textures
	var door_mat := _asset_mat("walls/plaster_door.png",
		Vector2(0.40, 0.68), Vector2(0.30, 0.32))
	var win_mat := _asset_mat("walls/plaster_window.png",
		Vector2(0.44, 0.44), Vector2(0.28, 0.19))
	_quad(root, Vector3(0, 1.02, d * 0.5 + 0.04), Vector2(1.2, 2.04), door_mat)
	_box(root, Vector3(0, 0.09, d * 0.5 + 0.38), Vector3(1.7, 0.18, 0.7),
		_asset_mat("ground/stone.png", Vector2(1, 1)))
	for sx in [-1.0, 1.0]:
		_quad(root, Vector3(sx * w * 0.32, 1.9, d * 0.5 + 0.04),
			Vector2(1.25, 1.25), win_mat)
		# one window on each side wall, one on the back
		_quad(root, Vector3(sx * (w * 0.5 + 0.04), 1.9, 0),
			Vector2(1.25, 1.25), win_mat, sx * PI * 0.5)
	_quad(root, Vector3(0, 1.9, -d * 0.5 - 0.04), Vector2(1.25, 1.25), win_mat, PI)
	if banner != "":
		var bmat := _asset_mat(banner, Vector2.ONE, Vector2.ZERO, true, true)
		for sx in [-1.0, 1.0]:
			_quad(root, Vector3(sx * 1.55, 2.0, d * 0.5 + 0.09),
				Vector2(0.95, 2.05), bmat)
	# collider in world space (axis-aligned approximation)
	var ext := Vector3(w, h, d)
	if absf(sin(rot_y)) > 0.7:
		ext = Vector3(d, h, w)
	_collider(x, z, ext.x, ext.z, h + 2.0)

func _build_town() -> void:
	# houses along the crossroads, blue and red roofs mixed
	_house(-9, -8, PI / 2, false)
	_house(-9, 0, PI / 2, true)
	_house(-9, 9, PI / 2, false, 5.0, 4.5, 2.8)
	_house(9, -9, -PI / 2, true)
	_house(9, -1, -PI / 2, false)
	_house(9, 8, -PI / 2, true, 5.5, 4.5, 3.0)
	_house(-14, -16, 0, true, 7.0, 5.5, 3.6)
	_house(14, -16, 0, false, 7.0, 5.5, 3.6)
	_house(-16, 14, PI, false)
	_house(16, 14, PI, true)
	# teahouse, bigger, red roof, calligraphy banners flanking the door
	_house(-15, -2, PI / 2, true, 8.0, 6.0, 4.2, "banners/calligraphy_banner.png")
	_sprite(world, "props/porcelain_vase.png", Vector3(-11.4, 0, -4.6), 0.85)
	_sprite(world, "props/table_and_bench.png", Vector3(-10.8, 0, 1.8), 1.35)
	_sprite(world, "props/red_lantern.png", Vector3(-11.3, 0, -5.6), 3.1)
	_sprite(world, "props/red_lantern.png", Vector3(-11.3, 0, 1.6), 3.1, true)
	# village gate to the south: 3D posts + tiled roof, walk through it
	var wood_mat := _asset_mat("walls/dark_wood.png", Vector2(1, 4))
	for sx in [-3.4, 3.4]:
		_box(world, Vector3(sx, 2.6, 24), Vector3(0.7, 5.2, 0.7), wood_mat)
		_collider(sx, 24, 0.8, 0.8, 5.2)
	_box(world, Vector3(0, 4.55, 24), Vector3(8.2, 0.45, 0.8), wood_mat)
	var gate_roof := _asset_mat("roofs/blue_roof_surface.png", Vector2(7, 2))
	var g1 := _box(world, Vector3(0, 5.55, 23.35), Vector3(9.6, 0.16, 1.9), gate_roof)
	g1.rotation.x = -0.62
	var g2 := _box(world, Vector3(0, 5.55, 24.65), Vector3(9.6, 0.16, 1.9), gate_roof)
	g2.rotation.x = 0.62
	_box(world, Vector3(0, 6.05, 24), Vector3(9.7, 0.22, 0.45), wood_mat)
	# gate banner hanging in the middle (fixed quad, double-sided)
	# billboard banner + sign so both read correctly from either side
	_sprite(world, "banners/gate_banner.png", Vector3(0, 1.85, 24), 2.65)
	for side in [-0.5, 0.5]:
		var gate_label := Label3D.new()
		gate_label.text = "GREENSTREAM"
		gate_label.font_size = 64
		gate_label.pixel_size = 0.009
		gate_label.modulate = Color(0.95, 0.88, 0.7)
		gate_label.outline_size = 10
		gate_label.outline_modulate = Color(0.15, 0.12, 0.08)
		gate_label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		gate_label.position = Vector3(0, 4.55, 24.0 + side)
		world.add_child(gate_label)
	_sprite(world, "props/stone_lantern.png", Vector3(-4.6, 0, 22.6), 1.9)
	_sprite(world, "props/stone_lantern.png", Vector3(4.6, 0, 22.6), 1.9, true)
	# well in the square
	_sprite(world, "props/water_well.png", Vector3(-4.5, 0, 5.5), 2.5)
	_collider(-4.5, 5.5, 2.0, 2.0, 2.5)
	# market stalls on the east side of the square
	for i in 3:
		var x := 5.8 + float(i) * 3.6
		_sprite(world, "props/market_stall.png", Vector3(x, 0, 6.5), 2.75, i == 1)
		_collider(x, 6.5, 3.0, 1.8, 2.75)
	_sprite(world, "props/crate_stack_wide.png", Vector3(4.6, 0, 8.6), 1.45)
	_sprite(world, "props/barrel.png", Vector3(13.8, 0, 8.4), 0.95)
	_sprite(world, "props/barrel.png", Vector3(14.6, 0, 8.0), 0.95, true)
	_sprite(world, "props/sack_left.png", Vector3(12.9, 0, 8.7), 0.62)
	_sprite(world, "props/sack_right.png", Vector3(13.4, 0, 8.8), 0.62)
	_collider(4.6, 8.6, 1.5, 1.5, 1.5)
	# crates, barrels, sacks, drying rack around the houses
	_sprite(world, "props/crate_stack_wide.png", Vector3(-6.0, 0, -11.5), 1.45, true)
	_sprite(world, "props/crate_stack.png", Vector3(6.1, 0, -12.2), 1.5)
	_sprite(world, "props/barrel.png", Vector3(-6.2, 0, 12.6), 0.95)
	_sprite(world, "props/sack_left.png", Vector3(-5.5, 0, 12.9), 0.62)
	_sprite(world, "props/drying_rack.png", Vector3(12.6, 0, -5.5), 2.2)
	_sprite(world, "props/stone_lantern.png", Vector3(-6.4, 0, -5.8), 1.9)
	_sprite(world, "props/table_and_bench.png", Vector3(6.8, 0, 12.8), 1.35, true)
	# banners on posts by the square
	for spot in [[Vector3(-6.6, 0, 3.2), "banners/dragon_banner.png"],
			[Vector3(6.6, 0, -3.4), "banners/red_emblem_banner.png"],
			[Vector3(-6.6, 0, -13.5), "banners/blossom_banner.png"]]:
		var p: Vector3 = spot[0]
		_box(world, p + Vector3(0, 1.7, 0), Vector3(0.16, 3.4, 0.16), wood_mat)
		_sprite(world, spot[1], p + Vector3(0, 0.55, 0), 2.85)
	# lanterns along the road (sprite includes its pole)
	for i in 6:
		var z := -18.0 + float(i) * 7.5
		var path := "props/red_lantern.png" if i % 2 == 0 else "props/yellow_lantern.png"
		_sprite(world, path, Vector3(-3.7, 0, z), 3.3)
		_sprite(world, path, Vector3(3.7, 0, z), 3.3, true)
	# training yard: posts and a stone
	for i in 4:
		_box(world, Vector3(-13.0 + float(i) * 2.2, 0.8, -9.0),
			Vector3(0.4, 1.6, 0.4), wood_mat)
	_sprite(world, "nature/rock_formation.png", Vector3(13, 0, 3), 1.7)

# ---------- characters (billboard robed sprites) ----------

func _character(name_text: String, pos: Vector3, sprite_path: String) -> void:
	var root := Node3D.new()
	root.position = pos
	world.add_child(root)
	var height := 2.2
	var spr := Sprite3D.new()
	spr.texture = load(A + sprite_path)
	spr.pixel_size = height / float(spr.texture.get_height())
	spr.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	spr.alpha_scissor_threshold = 0.5
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	spr.shaded = false
	spr.position = Vector3(0, height * 0.5, 0)  # feet at root, fall pivots there
	root.add_child(spr)
	# name label (chunky, in-world)
	var label := Label3D.new()
	label.text = name_text
	label.font_size = 56
	label.pixel_size = 0.0075
	label.modulate = Color(0.98, 0.94, 0.82)
	label.outline_size = 10
	label.outline_modulate = Color(0.15, 0.12, 0.08)
	label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	label.position = Vector3(0, 2.68, 0)
	root.add_child(label)
	characters.append({
		"root": root, "sprite": spr, "name": name_text, "hp": 100.0, "home": pos,
		"flash": 0.0, "fall": 0.0, "respawn": 0.0, "bob_phase": randf() * TAU,
	})

func _build_characters() -> void:
	_character("Town Folk", Vector3(-3.2, 0, -2.0), "characters/grey_robed_swordsman.png")
	_character("Guard", Vector3(0.0, 0, -4.5), "characters/red_robed_warrior.png")
	_character("Student", Vector3(3.2, 0, -2.0), "characters/white_robed_cultivator.png")
	for c in characters:
		(c["root"] as Node3D).rotation.y = PI  # face the player start (south)

# ---------- title backdrop + overlay (smooth qi + HUD, full resolution) ----------

func _build_title() -> void:
	title_rect = TextureRect.new()
	title_rect.texture = load(A + "Village_Preview_400x240.png")
	title_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	title_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	title_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	title_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title_rect)

func _dismiss_title() -> void:
	if not title_shown:
		return
	title_shown = false
	title_rect.visible = false
	overlay.visible = true

func _build_overlay() -> void:
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.visible = false  # crosshair/health bars appear after the title
	add_child(overlay)
	overlay.draw.connect(_draw_overlay)
	hud_label = Label.new()
	hud_label.position = Vector2(16, WIN_H - 64)
	hud_label.add_theme_font_size_override("font_size", 20)
	hud_label.add_theme_color_override("font_color", Color(0.97, 0.94, 0.85))
	hud_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	hud_label.add_theme_constant_override("shadow_offset_x", 2)
	hud_label.add_theme_constant_override("shadow_offset_y", 2)
	add_child(hud_label)
	help_label = Label.new()
	help_label.position = Vector2(16, 14)
	help_label.add_theme_font_size_override("font_size", 19)
	help_label.add_theme_color_override("font_color", Color(0.97, 0.94, 0.85))
	help_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	help_label.add_theme_constant_override("shadow_offset_x", 2)
	help_label.add_theme_constant_override("shadow_offset_y", 2)
	help_label.text = "NINE PROVINCES PLAYGROUND v0.2.3\n" \
		+ "WASD move · mouse look · Shift sprint · Space jump\n" \
		+ "Left click / F: cast skill · 1 Palm Strike · 2 Qi Palm Wave · 3 Heavenly Palm\n" \
		+ "H help · Esc release mouse · click to recapture\n" \
		+ "World is chunky 400x240. Qi is not. Harder skill = smoother qi.\n" \
		+ "Press any key or click to enter Greenstream."
	add_child(help_label)
	qi_bar_bg = ColorRect.new()
	qi_bar_bg.color = Color(0.1, 0.12, 0.16, 0.75)
	qi_bar_bg.position = Vector2(16, WIN_H - 34)
	qi_bar_bg.size = Vector2(260, 16)
	add_child(qi_bar_bg)
	qi_bar = ColorRect.new()
	qi_bar.color = Color(0.45, 0.85, 1.0)
	qi_bar.position = Vector2(18, WIN_H - 32)
	qi_bar.size = Vector2(256, 12)
	add_child(qi_bar)

func _capture_mouse(on: bool) -> void:
	mouse_captured = on
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE

func _input(event: InputEvent) -> void:
	if title_shown:
		if (event is InputEventKey and (event as InputEventKey).pressed) \
				or (event is InputEventMouseButton
					and (event as InputEventMouseButton).pressed):
			_dismiss_title()
			return
	if event is InputEventMouseMotion and mouse_captured:
		var mm := event as InputEventMouseMotion
		yaw -= mm.relative.x * 0.0026
		pitch = clampf(pitch - mm.relative.y * 0.0026, -1.35, 1.35)
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if mouse_captured:
				_cast()
			else:
				_capture_mouse(true)
	if event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed or k.echo:
			return
		match k.keycode:
			KEY_ESCAPE:
				_capture_mouse(false)
			KEY_1:
				skill = 1
			KEY_2:
				skill = 2
			KEY_3:
				skill = 3
			KEY_F:
				_cast()
			KEY_H:
				show_help = not show_help
				help_label.visible = show_help

func _cast() -> void:
	if cooldowns[skill] > 0.0 or qi < skill_costs[skill]:
		return
	qi -= skill_costs[skill]
	cooldowns[skill] = [0.0, 0.45, 1.1, 2.6][skill]
	var dir := -camera.global_transform.basis.z.normalized()
	var start := player_pos + dir * 0.8 + Vector3(0, -0.12, 0)
	var speed: float = [0.0, 26.0, 20.0, 15.0][skill]
	projectiles.append({
		"pos": start, "vel": dir * speed, "skill": skill,
		"life": 2.6, "trail": [],
	})
	# cast burst at the hand
	_spawn_particles(start, 10 + skill * 8, Color(0.6, 0.9, 1.0), 2.2, 0.5)

func _spawn_particles(pos: Vector3, count: int, colour: Color, spread: float, life: float) -> void:
	for i in count:
		var v := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1))
		if v.length() < 0.05:
			v = Vector3.UP
		particles.append({
			"pos": pos, "vel": v.normalized() * randf_range(0.4, spread),
			"life": life * randf_range(0.6, 1.15), "max_life": life,
			"size": randf_range(2.0, 5.0), "colour": colour,
		})

func _process(delta: float) -> void:
	time += delta
	_update_player(delta)
	_update_projectiles(delta)
	_update_characters(delta)
	qi = minf(100.0, qi + delta * 11.0)
	for s in cooldowns:
		cooldowns[s] = maxf(0.0, cooldowns[s] - delta)
	qi_bar.size.x = 256.0 * qi / 100.0
	hud_label.text = "Skill %d: %s   (qi cost %d)      Qi %d" % [
		skill, skill_names[skill], int(skill_costs[skill]), int(qi)]
	overlay.queue_redraw()

func _update_player(delta: float) -> void:
	if freeze_player:
		camera.position = player_pos
		camera.rotation = Vector3(pitch, yaw, 0)
		return
	var input_dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_W):
		input_dir.y -= 1
	if Input.is_key_pressed(KEY_S):
		input_dir.y += 1
	if Input.is_key_pressed(KEY_A):
		input_dir.x -= 1
	if Input.is_key_pressed(KEY_D):
		input_dir.x += 1
	var speed := 9.0 if Input.is_key_pressed(KEY_SHIFT) else 5.2
	var forward := Vector3(-sin(yaw), 0, -cos(yaw))
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	var move := (right * input_dir.x - forward * input_dir.y)
	if move.length() > 0.01:
		player_pos += move.normalized() * speed * delta
	# jump / gravity (eye height 1.7)
	if on_ground and Input.is_key_pressed(KEY_SPACE):
		player_vel_y = 5.4
		on_ground = false
	player_vel_y -= 14.0 * delta
	player_pos.y += player_vel_y * delta
	if player_pos.y <= 1.7:
		player_pos.y = 1.7
		player_vel_y = 0.0
		on_ground = true
	# keep in town bounds
	player_pos.x = clampf(player_pos.x, -34.0, 34.0)
	player_pos.z = clampf(player_pos.z, -34.0, 34.0)
	# simple AABB push-out
	for box in colliders:
		var b := box as AABB
		var p := Vector3(player_pos.x, 0.5, player_pos.z)
		if b.has_point(p):
			var left := p.x - b.position.x
			var right_d := b.position.x + b.size.x - p.x
			var near := p.z - b.position.z
			var far := b.position.z + b.size.z - p.z
			var m := minf(minf(left, right_d), minf(near, far))
			if m == left:
				player_pos.x = b.position.x - 0.05
			elif m == right_d:
				player_pos.x = b.position.x + b.size.x + 0.05
			elif m == near:
				player_pos.z = b.position.z - 0.05
			else:
				player_pos.z = b.position.z + b.size.z + 0.05
	camera.position = player_pos
	camera.rotation = Vector3(pitch, yaw, 0)

func _update_projectiles(delta: float) -> void:
	var alive: Array = []
	for pr in projectiles:
		pr["life"] -= delta
		pr["pos"] += pr["vel"] * delta
		var trail: Array = pr["trail"]
		trail.push_front(pr["pos"])
		while trail.size() > 16:
			trail.pop_back()
		var hit := false
		# hit characters
		for c in characters:
			if c["fall"] > 0.0:
				continue
			var centre: Vector3 = (c["root"] as Node3D).position + Vector3(0, 1.5, 0)
			var radius: float = [0.0, 0.95, 1.35, 2.1][pr["skill"]]
			if (pr["pos"] as Vector3).distance_to(centre) < radius:
				_hit_character(c, pr)
				hit = true
				break
		# hit ground / houses
		if not hit and pr["pos"].y < 0.1:
			hit = true
		if not hit:
			for box in colliders:
				if (box as AABB).has_point(pr["pos"]):
					hit = true
					break
		if hit:
			_spawn_particles(pr["pos"], 14 + pr["skill"] * 12,
				Color(0.65, 0.92, 1.0), 3.2, 0.7)
		elif pr["life"] > 0.0:
			alive.append(pr)
	projectiles = alive
	# particles + floaters
	var palive: Array = []
	for p in particles:
		p["life"] -= delta
		p["pos"] += p["vel"] * delta
		p["vel"] *= (1.0 - delta * 1.6)
		p["vel"].y += delta * 0.7
		if p["life"] > 0.0:
			palive.append(p)
	particles = palive
	var falive: Array = []
	for f in floaters:
		f["life"] -= delta
		f["pos"].y += delta * 1.1
		if f["life"] > 0.0:
			falive.append(f)
	floaters = falive

func _hit_character(c: Dictionary, pr: Dictionary) -> void:
	var dmg: float = skill_damage[pr["skill"]]
	c["hp"] -= dmg
	c["flash"] = 0.18
	var root := c["root"] as Node3D
	var push: Vector3 = (pr["vel"] as Vector3).normalized()
	push.y = 0
	root.position += push * (0.25 + 0.3 * pr["skill"])
	floaters.append({
		"pos": root.position + Vector3(0, 2.7, 0),
		"text": "-%d" % int(dmg), "life": 1.1,
		"colour": Color(0.75, 0.95, 1.0),
	})
	if c["hp"] <= 0.0 and c["fall"] <= 0.0:
		c["fall"] = 0.0001
		c["respawn"] = 4.0
		# stop billboarding so the sprite actually topples flat
		(c["sprite"] as Sprite3D).billboard = BaseMaterial3D.BILLBOARD_DISABLED
		floaters.append({
			"pos": root.position + Vector3(0, 3.2, 0),
			"text": c["name"] + " is down!", "life": 1.8,
			"colour": Color(1.0, 0.85, 0.5),
		})

func _update_characters(delta: float) -> void:
	for c in characters:
		var root := c["root"] as Node3D
		var spr := c["sprite"] as Sprite3D
		c["flash"] = maxf(0.0, c["flash"] - delta)
		# red-white flash on the sprite itself
		var f := clampf(c["flash"] / 0.18, 0.0, 1.0)
		spr.modulate = Color(1, 1, 1).lerp(Color(2.4, 0.55, 0.55), f)
		if c["fall"] > 0.0:
			c["fall"] = minf(1.0, c["fall"] + delta * 2.4)
			c["respawn"] -= delta
			root.rotation.x = -PI * 0.5 * c["fall"]
			root.position.y = 0.1 * c["fall"]  # lie on top of the paving
			if c["respawn"] <= 0.0:
				c["hp"] = 100.0
				c["fall"] = 0.0
				root.rotation.x = 0.0
				root.position = c["home"]
				spr.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		else:
			# gentle idle bob
			root.position.y = sin(time * 1.6 + c["bob_phase"]) * 0.035
			root.rotation.y = PI + sin(time * 0.5 + c["bob_phase"]) * 0.07
		var s: float = 1.0 + c["flash"] * 0.9
		root.scale = Vector3(s, s, s)

# ---------- smooth qi drawing ----------

func _to_screen(pos: Vector3) -> Vector2:
	# camera lives in the 400x240 SubViewport; scale up to the window
	return camera.unproject_position(pos) * SCALE

func _draw_overlay() -> void:
	# crosshair
	var centre := Vector2(WIN_W, WIN_H) * 0.5
	overlay.draw_circle(centre, 3.0, Color(1, 1, 1, 0.9))
	overlay.draw_arc(centre, 11.0, 0, TAU, 40, Color(1, 1, 1, 0.55), 1.6, true)
	# character health bars
	for c in characters:
		var root := c["root"] as Node3D
		var head: Vector3 = root.position + Vector3(0, 3.0, 0)
		if camera.is_position_behind(head):
			continue
		var sp := _to_screen(head)
		var w := clampf(900.0 / maxf(1.0, player_pos.distance_to(head)), 34.0, 110.0)
		overlay.draw_rect(Rect2(sp - Vector2(w * 0.5, 4), Vector2(w, 8)),
			Color(0.08, 0.1, 0.12, 0.75))
		var frac := clampf(c["hp"] / 100.0, 0.0, 1.0)
		overlay.draw_rect(Rect2(sp - Vector2(w * 0.5, 4) + Vector2(1, 1),
			Vector2((w - 2) * frac, 6)),
			Color(0.45, 0.9, 0.5) if frac > 0.35 else Color(0.95, 0.45, 0.35))
	# qi projectiles: smooth palm shots
	for pr in projectiles:
		_draw_palm_shot(pr)
	# smooth qi particles
	for p in particles:
		if camera.is_position_behind(p["pos"]):
			continue
		var sp := _to_screen(p["pos"])
		var a := clampf(p["life"] / p["max_life"], 0.0, 1.0)
		var col: Color = p["colour"]
		col.a = a * 0.9
		overlay.draw_circle(sp, p["size"] * (0.5 + a * 0.7), col)
	# floating damage text
	var font := ThemeDB.fallback_font
	for f in floaters:
		if camera.is_position_behind(f["pos"]):
			continue
		var sp := _to_screen(f["pos"])
		var col: Color = f["colour"]
		col.a = clampf(f["life"], 0.0, 1.0)
		overlay.draw_string(font, sp + Vector2(1, 1), f["text"],
			HORIZONTAL_ALIGNMENT_CENTER, -1, 26, Color(0, 0, 0, col.a * 0.8))
		overlay.draw_string(font, sp, f["text"],
			HORIZONTAL_ALIGNMENT_CENTER, -1, 26, col)

func _draw_palm_shot(pr: Dictionary) -> void:
	var pos: Vector3 = pr["pos"]
	if camera.is_position_behind(pos):
		return
	var sk: int = pr["skill"]
	var dist := maxf(1.2, player_pos.distance_to(pos))
	var base: float = [0.0, 30.0, 52.0, 96.0][sk]
	var r := clampf(base * 9.0 / dist, 7.0, 190.0)
	var sp := _to_screen(pos)
	# smooth trail
	var trail: Array = pr["trail"]
	for i in trail.size():
		var tp: Vector3 = trail[i]
		if camera.is_position_behind(tp):
			continue
		var tsp := _to_screen(tp)
		var f := 1.0 - float(i) / float(maxi(1, trail.size()))
		overlay.draw_circle(tsp, r * 0.75 * f,
			Color(0.45, 0.8, 1.0, 0.16 * f * float(sk)))
	# outer glow — smoother and larger for harder skills
	for ring in 4:
		var rr := r * (1.9 - float(ring) * 0.32)
		overlay.draw_circle(sp, rr,
			Color(0.4, 0.78, 1.0, 0.05 + 0.035 * float(sk)))
	# the palm itself: a glowing handprint, fingers up
	var palm_col := Color(0.82, 0.96, 1.0, 0.95)
	var core_col := Color(1.0, 1.0, 1.0, 0.98)
	# fingers: four long, thumb to the side
	var finger_len := [0.78, 1.0, 1.08, 0.92]
	for i in 4:
		var fx := sp.x + (float(i) - 1.5) * r * 0.34
		var top: float = sp.y - r * (0.55 + finger_len[i] * 0.75)
		overlay.draw_line(Vector2(fx, sp.y - r * 0.25), Vector2(fx, top),
			palm_col, r * 0.3, true)
		overlay.draw_circle(Vector2(fx, top), r * 0.15, palm_col)
	# thumb
	overlay.draw_line(sp + Vector2(-r * 0.42, r * 0.18),
		sp + Vector2(-r * 0.95, -r * 0.42), palm_col, r * 0.3, true)
	overlay.draw_circle(sp + Vector2(-r * 0.95, -r * 0.42), r * 0.15, palm_col)
	# palm pad
	overlay.draw_set_transform(sp, 0.0, Vector2(1.0, 1.18))
	overlay.draw_circle(Vector2.ZERO, r * 0.62, palm_col)
	overlay.draw_circle(Vector2.ZERO, r * 0.38, core_col)
	overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# rotating qi ring for wave / heavenly palm
	if sk >= 2:
		var rr := r * (1.45 + 0.12 * sin(time * 9.0))
		overlay.draw_arc(sp, rr, time * 2.6, time * 2.6 + TAU * 0.82, 64,
			Color(0.65, 0.92, 1.0, 0.85), 3.0 + float(sk), true)
	if sk >= 3:
		var rr2 := r * 1.85
		overlay.draw_arc(sp, rr2, -time * 1.7, -time * 1.7 + TAU * 0.7, 72,
			Color(1.0, 0.9, 0.6, 0.8), 4.0, true)

func _screenshot_mode() -> void:
	# dev check: title, town views, then cast skills at the characters
	freeze_player = true
	await get_tree().create_timer(0.8).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/np-title.png")
	_dismiss_title()
	show_help = false
	help_label.visible = false
	await get_tree().create_timer(0.25).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/np-town.png")
	player_pos = Vector3(11, 2.6, 15)
	yaw = 0.55
	pitch = -0.1
	await get_tree().create_timer(0.25).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/np-town2.png")
	player_pos = Vector3(0, 1.7, 9)
	yaw = PI
	pitch = -0.02
	await get_tree().create_timer(0.25).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/np-gate.png")
	player_pos = Vector3(0, 1.7, 16)
	yaw = 0.0
	pitch = -0.05
	await get_tree().create_timer(0.25).timeout
	skill = 1
	_cast()
	await get_tree().create_timer(0.42).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/playground-palm.png")
	await get_tree().create_timer(1.2).timeout
	skill = 3
	qi = 100.0
	_cast()
	await get_tree().create_timer(0.55).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/playground-heavenly.png")
	# dev check: knock the Guard down and look at the fallen sprite up close
	await get_tree().create_timer(1.0).timeout
	player_pos = Vector3(0, 1.7, 3.5)
	yaw = 0.0
	pitch = -0.12
	characters[1]["hp"] = 10.0
	_hit_character(characters[1], {"skill": 3, "vel": Vector3(0, 0, -15)})
	await get_tree().create_timer(0.65).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/np-fallen.png")
	await get_tree().create_timer(4.4).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/np-respawn.png")
	get_tree().quit()
