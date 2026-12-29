extends Node
## Nine Provinces Playground v0.2.13
## Daggerfall-style 2.5D pixel test, reskinned with the asset pack to
## match browser space v0.2.13: dusk grade, glowing lanterns, layered dusk sky
## with a ridge panorama, plaster houses with lattice windows and tiled
## gabled roofs, billboard sprite props/trees/characters, banners.
## The mortal world renders chunky at 400x240 (1.5x Daggerfall's 320x200
## pixel count) in a SubViewport, while qi skills draw smooth on a
## full-resolution overlay — the harder the skill, the further outside the
## chunkiness it goes.

const VIEW_W := 400
const VIEW_H := 240
const WIN_W := 1200
const WIN_H := 720
const SCALE := 3.0
const ENTER_HINT := "Press any key or click to enter Greenstream."
const A := "res://assets/"
const PLAYER_RADIUS := 0.4
const CHARACTER_RADIUS := 0.5

# The editor can preview all four settlement ranks on the same road plan.
@export_enum("Small", "Medium", "Big", "Main") var settlement_rank := 0
const Regions = preload("res://assets/biomes/regions.gd")
@export var biome: Regions.Region = Regions.Region.CANGJIANG
const HALL := Vector3(-10,0,-24.4)

var world: Node3D
var camera: Camera3D
var overlay: Control
var hud_label: Label
var help_label: Label
var fps_label: Label
var show_fps := true
var fps_timer := 0.0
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
var circle_colliders: Array = []  # Vector3(x, z, radius): trees/props/posts
var lantern_lights: Array = []    # dicts: light, halo, base, phase
var time := 0.0
var show_help := true
var _mat_cache := {}

func _ready() -> void:
	Engine.max_fps = 60
	_build_viewport()
	_build_world()
	_build_town()
	_build_fortifications()
	_build_nature()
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
	# Fixed world-direction sun: it never turns with the player.
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-24, -38, 0)
	sun.light_color = Color(1.0, 0.72, 0.48)
	sun.light_energy = 0.55
	sun.shadow_enabled = false
	world.add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	# Fixed dusk panorama, including the distant ridges and stars.
	var sky_mat := PanoramaSkyMaterial.new()
	sky_mat.panorama = preload("res://assets/settlements/dusk.png")
	sky_mat.filter = false
	e.fog_sky_affect = 0.19
	var sky := Sky.new()
	sky.sky_material = sky_mat
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.34, 0.38, 0.48)
	e.ambient_light_energy = 0.62
	e.fog_enabled = true
	e.fog_light_color = Color(0.30, 0.33, 0.40)
	e.fog_density = 0.010
	# Dusk grade: close to Daggerfall darkness, a bit brighter.
	e.adjustment_enabled = true
	e.adjustment_brightness = 0.94
	e.adjustment_contrast = 1.10
	e.adjustment_saturation = 0.92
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
		alpha_scissor := false, double_sided := false,
		emission_energy := 0.0) -> StandardMaterial3D:
	var key := "%s|%s|%s|%s|%s|%s" % [path, uv_scale, uv_offset, alpha_scissor,
		double_sided, emission_energy]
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
	if emission_energy > 0.0:
		m.emission_enabled = true
		m.emission = Color(1.0, 0.72, 0.38)
		m.emission_texture = m.albedo_texture
		m.emission_energy_multiplier = emission_energy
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
		flip := false, collide_radius := 0.0) -> Sprite3D:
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
	if collide_radius > 0.0:
		_circle_collider(pos.x, pos.z, collide_radius)
	return s

## True if a point is inside a building/stall or closer to it than margin.
func _near_building(x: float, z: float, margin: float) -> bool:
	for box in colliders:
		if (box as AABB).grow(margin).has_point(Vector3(x, 0.5, z)):
			return true
	return false

func _collider(x: float, z: float, w: float, d: float, h := 4.0) -> void:
	colliders.append(AABB(Vector3(x - w * 0.5, 0, z - d * 0.5), Vector3(w, h, d)))

func _circle_collider(x: float, z: float, radius: float) -> void:
	circle_colliders.append(Vector3(x, z, radius))

var _glow_texture: Texture2D
func _radial_glow_texture() -> Texture2D:
	if _glow_texture:
		return _glow_texture
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var d := Vector2(x - 31.5, y - 31.5).length() / 31.5
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	_glow_texture = ImageTexture.create_from_image(img)
	return _glow_texture

const KIT := "res://assets/settlements/"

func _piece(kind: String, pos: Vector3, angle := 0.0, span := 1.0) -> MeshInstance3D:
	var scene := load(KIT + kind + ".tscn") as PackedScene
	var piece := scene.instantiate() as MeshInstance3D
	piece.set("biome", biome)
	piece.position = pos
	piece.rotation.y = angle
	piece.scale.x = span
	world.add_child(piece)
	# Claude's movement and projectile tests use world-space boxes.
	for local_box in piece.get("bounds"):
		colliders.append(piece.transform * (local_box as AABB))
	return piece

func _build_fortifications() -> void:
	var kit: String = ["Palisade", "Town", "Citadel", "Citadel"][settlement_rank]
	if settlement_rank == 3:
		_piece("CityPavilion", HALL)
	if settlement_rank > 0:
		_piece(kit+"Gate", Vector3(0,0,24))
	_piece("Pagoda", Vector3(10,0,-25))
	for side in [-1,1]:
		var x: float = 30.0 * side
		_piece(kit+"Corner", Vector3(x,0,-30), 0.0 if side < 0 else -PI/2)
		_piece(kit+"Corner", Vector3(x,0,24), PI/2 if side < 0 else PI)
		for j in 4:
			var wx: float = side*(6.0+6.0*j)
			_piece(kit+"Wall", Vector3(wx,0,-30))
			_piece(kit+"Wall", Vector3(wx,0,24))
		for z in [-24,-18,-12]:
			_piece(kit+"Wall", Vector3(x,0,z), PI/2)
		_piece(kit+"Wall", Vector3(x,0,-5), PI/2, 8.0/6.0)
		_piece(kit+"Gate", Vector3(x,0,2), PI/2)
		for j in 3:
			_piece(kit+"Wall", Vector3(x,0,5+(j+.5)*16.0/3.0), PI/2, 8.0/9.0)
	_piece(kit+"Gate", Vector3(0,0,-30))

## Lantern mesh + warm halo + ground light pool + gentle flicker.
## Real OmniLights only where with_light, to keep the light count sane;
## every lantern gets the emissive halo/pool, depth-tested in 3D.
func _lantern(path: String, pos: Vector3, height: float, flip := false,
		with_light := false, head_frac := 0.79) -> void:
	var stone := path.contains("stone")
	var kind := "StoneLamp" if stone else ("Scarlet" if path.contains("red") else "Amber")
	var lamp := (load(KIT + kind + ".tscn") as PackedScene).instantiate() as Node3D
	var factor := height / (1.9 if stone else 3.3)
	lamp.position = pos
	lamp.scale = Vector3.ONE * factor
	lamp.rotation.y = PI if flip else 0.0
	world.add_child(lamp)
	_circle_collider(pos.x,pos.z,0.32)
	var offset := 0.0 if stone else (0.58 * factor * (-1 if flip else 1))
	var head := pos + Vector3(offset, height * head_frac, 0)
	var halo := Sprite3D.new()
	halo.texture = _radial_glow_texture()
	halo.pixel_size = 2.6 / 64.0
	halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	halo.shaded = false
	halo.modulate = Color(1.0, 0.72, 0.38, 0.42)
	halo.position = head
	world.add_child(halo)
	var pool := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(4.6, 4.6)
	var pool_mat := StandardMaterial3D.new()
	pool_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pool_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pool_mat.albedo_texture = _radial_glow_texture()
	pool_mat.albedo_color = Color(1.0, 0.66, 0.32, 0.30)
	pool_mat.no_depth_test = false
	quad.material = pool_mat
	pool.mesh = quad
	pool.rotation_degrees.x = -90.0
	pool.position = pos + Vector3(0, 0.09, 0)
	world.add_child(pool)
	var entry := {"light": null, "halo": halo, "base": 0.0,
		"phase": randf() * TAU}
	if with_light:
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.70, 0.40)
		light.light_energy = 1.15
		light.omni_range = 8.0
		light.omni_attenuation = 1.4
		light.shadow_enabled = false
		light.position = head
		world.add_child(light)
		entry["light"] = light
		entry["base"] = 1.15
	lantern_lights.append(entry)

# ---------- world / town ----------

func _build_world() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(280, 280)
	plane.material = _asset_mat(Regions.path(biome,"ground"), Vector2(100, 100))
	ground.mesh = plane
	world.add_child(ground)
	# packed-earth crossroads streets, slightly above the grass
	# Main road runs straight through the gate to the horizon (south).
	var road_mat := _asset_mat("ground/packed_earth.png", Vector2(2, 60), Vector2(0.5, 0))
	var road_ns := MeshInstance3D.new()
	var p1 := PlaneMesh.new()
	p1.size = Vector2(5.5, 150)
	p1.material = road_mat
	road_ns.mesh = p1
	road_ns.position = Vector3(0, 0.03, 25)
	world.add_child(road_ns)
	# Straight stone kerbs so road edges never stair-step.
	var kerb_mat := _asset_mat("ground/stone.png", Vector2(30, 1))
	for sx in [-2.9, 2.9]:
		# Split at the square, so they don't cut across the crossroads.
		_box(world, Vector3(sx, 0.07, -28), Vector3(0.3, 0.14, 44), kerb_mat)
		_box(world, Vector3(sx, 0.07, 53.5), Vector3(0.3, 0.14, 93), kerb_mat)
	# Field patches either side of the road beyond the gate.
	var field_cols := [Color(0.30, 0.34, 0.16), Color(0.38, 0.34, 0.18),
		Color(0.24, 0.30, 0.15), Color(0.42, 0.36, 0.20)]
	for i in 8:
		var fx := -26.0 if i % 2 == 0 else 26.0
		var field := MeshInstance3D.new()
		var fp := PlaneMesh.new()
		fp.size = Vector2(38, 17)
		fp.material = _mat(Regions.pigment(Regions.GRASS[biome]).lerp(field_cols[i % field_cols.size()],.38))
		field.mesh = fp
		field.position = Vector3(fx, 0.02, 38.0 + float(i / 2) * 18.0)
		world.add_child(field)
	var road_ew := MeshInstance3D.new()
	var p2 := PlaneMesh.new()
	p2.size = Vector2(76, 5)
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

## Trees, bushes and rocks. Runs after _build_town so it can keep clear of houses.
func _crowded(x: float, z: float, radius: float) -> bool:
	for c in circle_colliders:
		if Vector2(c.x,c.y).distance_to(Vector2(x,z)) < c.z+radius:
			return true
	return false

const FEATURE_TREES := [Vector3(-13.8, 0, 20.6), Vector3(13.8, 0, 20.6), Vector3(18, 0, -7),
			Vector3(-14.2, 0, 7.6)]
const ROCKS := [Vector3(-26, 0, -6), Vector3(24, 0, 8), Vector3(-17, 0, 28),
			Vector3(18, 0, -27), Vector3(27, 0, -20)]

func _reserved_tree_spot(x:float,z:float) -> bool:
	for p in FEATURE_TREES + ROCKS:
		if Vector2(x,z).distance_to(Vector2(p.x,p.z)) < 2.0:
			return true
	return false

func _build_nature() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var primary := Regions.path(biome,"tree_a")
	var secondary := Regions.path(biome,"tree_b")
	var tuft := Regions.path(biome,"tuft")
	var tree_kinds := [primary,secondary,primary,primary,secondary]
	var arid := biome in [Regions.Region.XISHA,Regions.Region.BEIYUAN]
	# Distant tree lines flanking the road to the horizon.
	for i in range(0,16,3 if arid else 1):
		var tz := 36.0 + float(i) * 4.5
		_sprite(world, tree_kinds[i % tree_kinds.size()],
			Vector3(-7.5 - float(i % 3) * 2.0, 0, tz), 6.0, i % 2 == 0)
		_sprite(world, tree_kinds[(i + 1) % tree_kinds.size()],
			Vector3(7.5 + float(i % 3) * 2.0, 0, tz + 2.0), 6.0, i % 2 == 1)
	# nature billboards: trees, bamboo, bushes, rocks
	for i in Regions.TREE_COUNT[biome]:
		var x := rng.randf_range(-54.0, 54.0)
		var z := rng.randf_range(-54.0, 54.0)
		if absf(x) < 9.0 or absf(z - 2.0) < 7.0:
			continue
		if absf(x) < 27.0 and absf(z) < 25.0 and rng.randf() < 0.68:
			continue
		if _near_building(x, z, 2.5) or _crowded(x,z,.55) or _reserved_tree_spot(x,z):
			continue
		_sprite(world, tree_kinds[i % tree_kinds.size()], Vector3(x, 0, z),
			rng.randf_range(5.0, 7.0), i % 2 == 0, 0.45)
	for spot in [Vector3(-21, 0, -20), Vector3(21, 0, -18), Vector3(-23, 0, 11),
			Vector3(23, 0, 17), Vector3(-19, 0, -26), Vector3(20, 0, 20)]:
		for j in (4 if biome in [Regions.Region.CANGJIANG, Regions.Region.NANLING] else 1):
			var p: Vector3 = spot + Vector3(rng.randf_range(-1.2, 1.2), 0, rng.randf_range(-1.2, 1.2))
			if _near_building(p.x,p.z,.7) or _crowded(p.x,p.z,.33) or _reserved_tree_spot(p.x,p.z):
				continue
			var grove := "nature/bamboo.png" if biome in [Regions.Region.CANGJIANG,Regions.Region.NANLING] else primary
			_sprite(world, grove, p,
				rng.randf_range(4.0, 5.2), j % 2 == 0, 0.30)
	for spot in FEATURE_TREES:
		_sprite(world, secondary, spot, 5.6, false, 0.45)
	for i in Regions.TUFT_COUNT[biome]:
		var x := rng.randf_range(-31.0, 31.0)
		var z := rng.randf_range(-31.0, 25.0)
		if absf(x) < 3.25 or absf(z - 2.0) < 3.0 or (absf(x)<7.8 and absf(z-.5)<6.8):
			continue
		if _near_building(x, z, 1.0) or _crowded(x,z,.65):
			continue
		if i % 5 == 0 and biome in [Regions.Region.CANGJIANG,Regions.Region.ZHONGZHOU,Regions.Region.NANLING,Regions.Region.XICHUAN]:
			var bush: String = ["nature/green_bush.png","nature/red_flower_bush.png","nature/white_flowers.png"][i%3]
			_sprite(world, bush, Vector3(x,0,z),rng.randf_range(.8,1.25), i%2==0)
		else:
			_sprite(world, tuft, Vector3(x,0,z),rng.randf_range(.32,.68),i%2==0)
	for spot in ROCKS:
		_sprite(world, "nature/rock_formation.png", spot, 2.6, false, 1.0)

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
		Vector2(0.44, 0.44), Vector2(0.28, 0.19), false, false, 0.85)
	_quad(root, Vector3(0, 1.02, d * 0.5 + 0.04), Vector2(1.2, 2.04), door_mat)
	# One low grounded step, door width, flush with the plinth skirt.
	_box(root, Vector3(0, 0.11, d * 0.5 + 0.24), Vector3(1.3, 0.22, 0.48),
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
	var ext := Vector3(w + 0.3, h, d + 0.3)  # including the corner posts
	if absf(sin(rot_y)) > 0.7:
		ext = Vector3(ext.z, h, ext.x)
	_collider(x, z, ext.x, ext.z, h + 2.0)

func _build_town() -> void:
	# houses along the crossroads, blue and red roofs mixed
	_house(-9, -8, PI / 2, false)
	_house(-9, 17, PI / 2, true)
	_house(-9, 9, PI / 2, false, 5.0, 4.5, 2.8)
	_house(9, -9, -PI / 2, true)
	_house(9, 17, -PI / 2, false)
	_house(9, 8, -PI / 2, true, 5.5, 4.5, 3.0)
	_house(-14, -16, 0, true, 7.0, 5.5, 3.6)
	_house(14, -16, 0, false, 7.0, 5.5, 3.6)
	_house(-16, 14, PI, false)
	_house(16, 14, PI, true)
	# teahouse on the west road, facing it: bigger, red roof, calligraphy banners flanking the door
	_house(-17.5, -6.5, 0, true, 8.0, 6.0, 4.2, "banners/calligraphy_banner.png")
	_sprite(world, "props/porcelain_vase.png", Vector3(-19.9, 0, -2.6), 0.85, false, 0.4)
	_sprite(world, "props/table_and_bench.png", Vector3(-11.6, 0, -2.6), 1.35, false, 0.9)
	_lantern("props/red_lantern.png", Vector3(-20.9, 0, -2.6), 3.1, false, true)
	_lantern("props/red_lantern.png", Vector3(-14.1, 0, -2.6), 3.1, true, true)
	# village gate to the south: 3D posts + tiled roof, walk through it
	var wood_mat := _asset_mat("walls/dark_wood.png", Vector2(1, 4))
	if settlement_rank == 0:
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
	_lantern("props/stone_lantern.png", Vector3(-4.6, 0, 21.7), 1.9, false, true, 0.62)
	_lantern("props/stone_lantern.png", Vector3(4.6, 0, 21.7), 1.9, true, true, 0.62)
	# well in the square
	_sprite(world, "props/water_well.png", Vector3(-4.5, 0, 5.5), 2.5)
	_collider(-4.5, 5.5, 2.0, 2.0, 2.5)
	# market stalls along the east road
	for i in 3:
		var x := 7.0 + float(i) * 3.7
		_sprite(world, "props/market_stall.png", Vector3(x, 0, -2.2), 2.75, i == 1)
		_collider(x, -2.2, 3.0, 1.8, 2.75)
	_sprite(world, "props/crate_stack_wide.png", Vector3(4.6, 0, 8.6), 1.45, false, 0.8)
	_sprite(world, "props/barrel.png", Vector3(16.8, 0, -2.6), 0.95, false, 0.45)
	_sprite(world, "props/barrel.png", Vector3(17.7, 0, -2.2), 0.95, true, 0.45)
	_sprite(world, "props/sack_left.png", Vector3(8.9, 0, -3.4), 0.62, false, 0.4)
	_sprite(world, "props/sack_right.png", Vector3(12.5, 0, -3.4), 0.62, false, 0.4)
	# crates, barrels, sacks, drying rack around the houses
	_sprite(world, "props/crate_stack_wide.png", Vector3(-5.3, 0, -11.9), 1.45, true, 0.8)
	_sprite(world, "props/crate_stack.png", Vector3(5.3, 0, -12.7), 1.5, false, 0.8)
	_sprite(world, "props/barrel.png", Vector3(-6.2, 0, 12.6), 0.95, false, 0.45)
	_sprite(world, "props/sack_left.png", Vector3(-5.1, 0, 12.9), 0.62, false, 0.4)
	_sprite(world, "props/drying_rack.png", Vector3(12.6, 0, -5.5), 2.2, false, 0.7)
	_lantern("props/stone_lantern.png", Vector3(-5.6, 0, -4.4), 1.9, false, true, 0.62)
	_sprite(world, "props/table_and_bench.png", Vector3(6.8, 0, 12.8), 1.35, true, 0.9)
	# banners on posts by the square
	for spot in [[Vector3(-6.6, 0, -1.6), "banners/dragon_banner.png"],
			[Vector3(5.0, 0, -4.4), "banners/red_emblem_banner.png"],
			[Vector3(-6.6, 0, -13.5), "banners/blossom_banner.png"]]:
		var p: Vector3 = spot[0]
		# Pole only below the cloth, so it doesn't cut through the banner.
		_box(world, p + Vector3(0, 0.4, 0), Vector3(0.16, 0.8, 0.16), wood_mat)
		_sprite(world, spot[1], p + Vector3(0, 0.55, 0), 2.85, false, 0.3)
	# lanterns along the road (mesh includes its pole)
	for i in 6:
		var z: float = [-18.0,-10.5,-3.0,7.4,12.0,19.5][i]
		var path := "props/red_lantern.png" if i % 2 == 0 else "props/yellow_lantern.png"
		# Real light on alternating pairs; halo + pool on every lantern.
		_lantern(path, Vector3(-3.7, 0, z), 3.3, false, i % 2 == 0)
		_lantern(path, Vector3(3.7, 0, z), 3.3, true, i % 2 == 1)
	# training yard south of the west road, plus a rock by the east houses
	for i in 4:
		_box(world, Vector3(-24.0 + float(i) * 2.2, 0.8, 7.5),
			Vector3(0.4, 1.6, 0.4), wood_mat)
		_circle_collider(-24.0 + float(i) * 2.2, 7.5, 0.35)
	_sprite(world, "nature/rock_formation.png", Vector3(14.5, 0, -9), 1.7, false, 0.8)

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
	title_rect.modulate = Color(0.72, 0.74, 0.82)
	title_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title_rect)

func _dismiss_title() -> void:
	if not title_shown:
		return
	title_shown = false
	help_label.text = help_label.text.replace("\n" + ENTER_HINT, "")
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
	help_label.text = "NINE PROVINCES PLAYGROUND v0.2.13\n" \
		+ "WASD move · mouse look · Shift sprint · Space jump\n" \
		+ "Left click / F: cast skill · 1 Palm Strike · 2 Qi Palm Wave · 3 Heavenly Palm\n" \
		+ "H help · F2 FPS counter · Esc release mouse · click to recapture\n" \
		+ "World is chunky 400x240. Qi is not. Harder skill = smoother qi.\n" \
		+ ENTER_HINT
	add_child(help_label)
	fps_label = Label.new()
	fps_label.position = Vector2(WIN_W - 110, 14)
	fps_label.add_theme_font_size_override("font_size", 20)
	fps_label.add_theme_color_override("font_color", Color(0.97, 0.94, 0.85))
	fps_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	fps_label.add_theme_constant_override("shadow_offset_x", 2)
	fps_label.add_theme_constant_override("shadow_offset_y", 2)
	fps_label.text = "60 FPS"
	add_child(fps_label)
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
			KEY_F2:
				show_fps = not show_fps
				fps_label.visible = show_fps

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
	delta = minf(delta, 0.1)  # a long hitch must not become one huge step
	time += delta
	_update_player(delta)
	_update_projectiles(delta)
	_update_characters(delta)
	qi = minf(100.0, qi + delta * 11.0)
	for s in cooldowns:
		cooldowns[s] = maxf(0.0, cooldowns[s] - delta)
	# Lantern flicker: gentle, per-lantern phase.
	for entry in lantern_lights:
		var flick := 0.92 + 0.08 * sin(time * 7.0 + entry["phase"]) \
			+ 0.04 * sin(time * 13.7 + entry["phase"] * 2.0)
		if entry["light"]:
			(entry["light"] as OmniLight3D).light_energy = entry["base"] * flick
		(entry["halo"] as Sprite3D).modulate.a = 0.42 * flick
	fps_timer += delta
	if fps_timer >= 0.5:
		fps_timer = 0.0
		fps_label.text = "%d FPS" % Engine.get_frames_per_second()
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
	var before := player_pos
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
	var floor_eye := 1.7
	if settlement_rank == 3:
		var hall_offset := (player_pos-HALL).abs()
		var edge := maxf(hall_offset.x,hall_offset.z)
		for step in 3:
			if edge < 3.9 - .22*step:
				floor_eye += .12
	if player_pos.y <= floor_eye:
		player_pos.y = floor_eye
		player_vel_y = 0.0
		on_ground = true
	# keep in town bounds
	player_pos.x = clampf(player_pos.x, -34.0, 34.0)
	player_pos.z = clampf(player_pos.z, -34.0, 34.0)
	var target := player_pos
	player_pos = _slide(before, target, PLAYER_RADIUS)
	player_pos.y = target.y
	camera.position = player_pos
	camera.rotation = Vector3(pitch, yaw, 0)

## Moves from one spot to another on the ground without entering anything solid.
## Long moves are split into short steps, so nothing can skip through a wall.
## Pass the character that is moving as `ignore`; leave it empty for the player.
func _slide(from: Vector3, to: Vector3, radius: float, ignore := {}) -> Vector3:
	var pos := Vector2(from.x, from.z)
	var motion := Vector2(to.x, to.z) - pos
	var steps := maxi(1, ceili(motion.length() / (radius * 0.5)))
	for i in steps:
		var next := _push_out(pos + motion / steps, radius, ignore)
		# Wedged in a gap that is too narrow: stay put instead of clipping in.
		if _overlap(next, radius, ignore) > maxf(0.01, _overlap(pos, radius, ignore)):
			break
		pos = next
	return Vector3(pos.x, to.y, pos.y)

## Everything round and solid: props, standing characters and the player.
func _solid_circles(ignore: Dictionary) -> Array:
	var circles := circle_colliders.duplicate()
	for ch in characters:
		if is_same(ch, ignore) or ch["fall"] > 0.0:
			continue
		var p := (ch["root"] as Node3D).position
		circles.append(Vector3(p.x, p.z, CHARACTER_RADIUS))
	if not ignore.is_empty():
		circles.append(Vector3(player_pos.x, player_pos.z, PLAYER_RADIUS))
	return circles

## Pushes a circle out of all colliders. Repeats a few times, because leaving
## one collider can push it into the next one.
func _push_out(pos: Vector2, radius: float, ignore: Dictionary) -> Vector2:
	var circles := _solid_circles(ignore)
	for attempt in 6:
		var start := pos
		for c in circles:
			var centre := Vector2(c.x, c.y)
			var min_dist: float = c.z + radius
			var dist := pos.distance_to(centre)
			if dist < min_dist:
				var dir := (pos - centre) / dist if dist > 0.001 else Vector2.DOWN
				pos = centre + dir * min_dist
		# Buildings last, so a prop never has the final word over a wall.
		for box in colliders:
			pos = _push_out_of_box(pos, radius, box)
		if pos.distance_to(start) < 0.001:
			break
	return pos

func _push_out_of_box(pos: Vector2, radius: float, box: AABB) -> Vector2:
	var low := Vector2(box.position.x, box.position.z)
	var high := Vector2(box.end.x, box.end.z)
	var closest := pos.clamp(low, high)
	var dist := pos.distance_to(closest)
	if dist >= radius:
		return pos
	if dist > 0.001:  # outside: slide along the wall and around the corner
		return closest + (pos - closest) / dist * radius
	# Centre is inside: leave through the nearest side.
	var left := pos.x - low.x
	var right := high.x - pos.x
	var back := pos.y - low.y
	var front := high.y - pos.y
	var nearest := minf(minf(left, right), minf(back, front))
	if nearest == left:
		return Vector2(low.x - radius, pos.y)
	if nearest == right:
		return Vector2(high.x + radius, pos.y)
	if nearest == back:
		return Vector2(pos.x, low.y - radius)
	return Vector2(pos.x, high.y + radius)

## How deep a circle is inside the worst collider (0 = touching nothing).
func _overlap(pos: Vector2, radius: float, ignore: Dictionary) -> float:
	var deepest := 0.0
	for c in _solid_circles(ignore):
		deepest = maxf(deepest, c.z + radius - pos.distance_to(Vector2(c.x, c.y)))
	for box in colliders:
		var b := box as AABB
		var closest := pos.clamp(Vector2(b.position.x, b.position.z), Vector2(b.end.x, b.end.z))
		deepest = maxf(deepest, radius - pos.distance_to(closest))
	return deepest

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
	root.position = _slide(root.position,
		root.position + push * (0.25 + 0.3 * pr["skill"]), CHARACTER_RADIUS, c)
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

## True if a building/prop collider blocks the view of pos, so smooth
## qi, health bars and floaters never shine through houses.
func _is_occluded(pos: Vector3) -> bool:
	var from := player_pos
	var dist := from.distance_to(pos)
	if dist < 1.2:
		return false
	var to := pos - (pos - from).normalized() * 0.35
	for box in colliders:
		if (box as AABB).intersects_segment(from, to):
			return true
	return false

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
		if camera.is_position_behind(head) or _is_occluded(head):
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
		if camera.is_position_behind(p["pos"]) or _is_occluded(p["pos"]):
			continue
		var sp := _to_screen(p["pos"])
		var a := clampf(p["life"] / p["max_life"], 0.0, 1.0)
		var col: Color = p["colour"]
		col.a = a * 0.9
		overlay.draw_circle(sp, p["size"] * (0.5 + a * 0.7), col)
	# floating damage text
	var font := ThemeDB.fallback_font
	for f in floaters:
		if camera.is_position_behind(f["pos"]) or _is_occluded(f["pos"]):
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
	if camera.is_position_behind(pos) or _is_occluded(pos):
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
		if camera.is_position_behind(tp) or _is_occluded(tp):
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
