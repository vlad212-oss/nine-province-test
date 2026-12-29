extends Node
## Nine Provinces Map — Godot 4 version of the web map space.
##
## The whole continent as one generated scene: 24.9 x 18.0 km, nine
## provinces, all 180 towns, rivers, roads, bridges, human-scale instanced
## houses and trees, free cam + switchable first-person player.
##
## Self-contained single script (plus scripts/towns.gd data) so it can be
## merged into the playground project later. Asset-pack textures are used
## when present under res://assets/... and guarded with
## ResourceLoader.exists, so the map also runs with fallback colours.
##
## Rendering note: unlike the playground's 400x240 SubViewport, the map
## renders full-resolution — at 400x240 the 180 town labels are illegible.
## The chunky look is kept through nearest-filtered low-res textures,
## vertex-colour terrain and the dusk grade. 60 FPS cap, F2 FPS counter.

const Towns := preload("res://scripts/towns.gd")

const WORLD_W := 24900.0
const WORLD_H := 18000.0
const GRID_X := 256
const GRID_Z := 192
const TIER_RANK := {"main": 0, "big": 1, "medium": 2, "small": 3}
const TIER_FOOTPRINT := {"main": 480.0, "big": 360.0, "medium": 230.0, "small": 145.0}
const TIER_HOUSES := {"main": 400, "big": 200, "medium": 80, "small": 30}
const TIER_LABEL_RANGE := {"main": 16000.0, "big": 12000.0, "medium": 6500.0, "small": 3200.0}

# Province relief amplitude (metres) — relief x1.2 feel, as in the web map.
const PROVINCE_AMP := {
	"Zhongzhou": 70.0, "Cangjiang": 145.0, "Donghai": 95.0, "Nanling": 620.0,
	"Xichuan": 210.0, "Xisha": 110.0, "Beiyuan": 85.0, "Xuebei": 310.0,
	"Hedong": 410.0,
}

# Rivers as world-space polylines (x east, z south). Xisha's is a dry bed.
const RIVERS := [
	[Vector2(-900, 1700), Vector2(700, 2550), Vector2(2200, 3300), Vector2(3650, 4050), Vector2(5700, 4750), Vector2(8300, 4300), Vector2(11200, 3900)], # Azure River
	[Vector2(-600, -4300), Vector2(-50, -2650), Vector2(600, -1200), Vector2(1450, 250), Vector2(2250, 1650)], # Yellow Silt River
	[Vector2(6700, 500), Vector2(8200, 1350), Vector2(9750, 2200), Vector2(12000, 3050)], # Donghai river to the sea
	[Vector2(-2700, 3700), Vector2(-2050, 5150), Vector2(-1450, 6950), Vector2(-650, 8900)], # Nanling river
	[Vector2(-9300, 550), Vector2(-7650, 1100), Vector2(-6200, 1000), Vector2(-4450, 1700), Vector2(-2650, 1950)], # Xichuan basin river
	[Vector2(-6300, -5150), Vector2(-4250, -5800), Vector2(-2250, -5550), Vector2(150, -6400), Vector2(3250, -7050)], # Northern River
	[Vector2(3550, -8650), Vector2(4600, -7000), Vector2(5400, -5400), Vector2(6650, -3550)], # Frozen River
	[Vector2(3750, 650), Vector2(5000, -200), Vector2(6000, -600), Vector2(7450, -1650), Vector2(9050, -2450)], # Hedong river
	[Vector2(-11900, 850), Vector2(-10250, 200), Vector2(-8850, -650)], # Xisha dry riverbed
]

var world: Node3D
var camera: Camera3D
var hud_label: Label
var help_label: Label
var fps_label: Label
var show_fps := true
var fps_timer := 0.0
var hud_timer := 0.0

var noise := FastNoiseLite.new()
var town_height: Array = []        # flattened ground height per town index
var town_bucket := {}              # Vector2i cell -> Array of town indices
var lantern_points: Array = []     # Vector3 positions for the light pool
var light_pool: Array = []         # OmniLight3D nodes following the camera
var light_timer := 0.0
var time := 0.0

# Camera / player state
var player_mode := false
var cam_pos := Vector3(3300, 2600, 7600)   # high over Black Crane Port
var player_pos := Vector3(211, 60, 3350)   # south of Greenstream
var player_vel_y := 0.0
var on_ground := true
var yaw := 0.0
var pitch := -0.42
var fly_speed := 650.0
var mouse_captured := false
var dragging := false
var qi_run := false
var last_shift_tap := -10.0

func _ready() -> void:
	Engine.max_fps = 60
	noise.seed = 20261229
	noise.frequency = 0.00035
	noise.fractal_octaves = 4
	_build_scene()
	_build_terrain()
	_build_sea()
	_build_roads_and_bridges()
	_build_towns()
	_build_trees()
	_build_labels()
	_build_hud()
	_update_camera(0.0)

# ---------------------------------------------------------------- scene ---

func _build_scene() -> void:
	world = Node3D.new()
	add_child(world)
	camera = Camera3D.new()
	camera.fov = 70.0
	camera.near = 0.5
	camera.far = 42000.0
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
	# Banded dusk sky, matching playground v0.2.13. No panorama image.
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.10, 0.14, 0.24)
	sky_mat.sky_horizon_color = Color(0.42, 0.36, 0.34)
	sky_mat.sky_curve = 0.14
	sky_mat.sky_energy_multiplier = 0.85
	sky_mat.ground_bottom_color = Color(0.08, 0.09, 0.10)
	sky_mat.ground_horizon_color = Color(0.30, 0.27, 0.26)
	sky_mat.ground_curve = 0.08
	sky_mat.sun_angle_max = 12.0
	sky_mat.sun_curve = 0.06
	var sky := Sky.new()
	sky.sky_material = sky_mat
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.34, 0.38, 0.48)
	e.ambient_light_energy = 0.62
	e.fog_enabled = true
	e.fog_light_color = Color(0.30, 0.33, 0.40)
	e.fog_density = 0.000045
	e.adjustment_enabled = true
	e.adjustment_brightness = 0.94
	e.adjustment_contrast = 1.10
	e.adjustment_saturation = 0.92
	env.environment = e
	world.add_child(env)
	# Lantern light pool: a few real lights that follow the camera and sit
	# on the nearest lantern points (thousands of emissive points do the
	# rest). No shadows, short range — performance-sane.
	for i in 6:
		var omni := OmniLight3D.new()
		omni.light_color = Color(1.0, 0.72, 0.42)
		omni.light_energy = 1.4
		omni.omni_range = 26.0
		omni.shadow_enabled = false
		omni.visible = false
		world.add_child(omni)
		light_pool.append(omni)

func _mat(colour: Color, emission := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = 1.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = colour
		m.emission_energy_multiplier = emission
	return m

## Asset-pack texture if present, else null (fallback colour is used).
func _asset_texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null

# --------------------------------------------------------------- height ---

func _province_weights(x: float, z: float) -> Array:
	# Gaussian weights per province; returns [weights, dominant_index].
	var weights: Array = []
	var total := 0.0
	var best := 0
	var best_w := -1.0
	for i in Towns.PROVINCES.size():
		var p: Array = Towns.PROVINCES[i]
		var dx := x - float(p[1])
		var dz := z - float(p[2])
		var w := exp(-(dx * dx + dz * dz) / (2.0 * 3400.0 * 3400.0))
		weights.append(w)
		total += w
		if w > best_w:
			best_w = w
			best = i
	for i in weights.size():
		weights[i] = weights[i] / total
	return [weights, best]

func _gauss(x: float, z: float, cx: float, cz: float, sigma: float, amp: float) -> float:
	var dx := x - cx
	var dz := z - cz
	return amp * exp(-(dx * dx + dz * dz) / (2.0 * sigma * sigma))

func _river_distance(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var best := 1e9
	for river in RIVERS:
		for i in river.size() - 1:
			var a: Vector2 = river[i]
			var b: Vector2 = river[i + 1]
			var ab := b - a
			var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
			best = minf(best, p.distance_to(a + ab * t))
	return best

func _raw_height(x: float, z: float) -> float:
	var pw := _province_weights(x, z)
	var weights: Array = pw[0]
	var amp := 0.0
	for i in Towns.PROVINCES.size():
		amp += weights[i] * float(PROVINCE_AMP[Towns.PROVINCES[i][0]])
	var n := noise.get_noise_2d(x, z) * 0.5 + 0.5
	var h := 14.0 + amp * (0.25 + 0.75 * n * n)
	# Named relief. Celestial Peak is the highest summit (~950 m).
	h += _gauss(x, z, 1450, 2250, 950, 880)          # Celestial Peak
	h += _gauss(x, z, 900, -2150, 800, 400)          # Mount Song
	h += _gauss(x, z, 5200, -2250, 1500, 470)        # Red Hills
	h += _gauss(x, z, 6300, -7300, 1600, 600)        # Xuebei snow peaks
	h += _gauss(x, z, -1800, 6600, 1900, 640)        # Nanling massif core
	# Nanling west flank: wider, softer gaussian so the left slope eases.
	h += _gauss(x, z, -4300, 6100, 2700, 300)
	# Xichuan rim mountains: a ring around the basin.
	var rim_d := Vector2(x, z).distance_to(Vector2(-6200, 1200))
	h += 460.0 * exp(-pow(rim_d - 2650.0, 2.0) / (2.0 * 620.0 * 620.0))
	# Eastern Sea: land falls away east of Donghai.
	var sea_t := smoothstep(10200.0, 11900.0, x)
	h = lerpf(h, -34.0, sea_t)
	# Rivers carve a shallow channel.
	var rd := _river_distance(x, z)
	if rd < 110.0 and sea_t < 0.5:
		var carve := smoothstep(110.0, 28.0, rd)
		h = lerpf(h, minf(h, 11.0), carve * 0.92)
	return h

func _prepare_towns() -> void:
	town_height.clear()
	town_bucket.clear()
	for i in Towns.TOWNS.size():
		var t: Array = Towns.TOWNS[i]
		var h := maxf(_raw_height(float(t[4]), float(t[5])), 5.0)
		town_height.append(h)
		var cell := Vector2i(floori(float(t[4]) / 900.0), floori(float(t[5]) / 900.0))
		if not town_bucket.has(cell):
			town_bucket[cell] = []
		town_bucket[cell].append(i)

## Ground height with town flattening (plazas and streets sit level).
func height_at(x: float, z: float) -> float:
	var h := _raw_height(x, z)
	var cell := Vector2i(floori(x / 900.0), floori(z / 900.0))
	for cx in range(cell.x - 1, cell.x + 2):
		for cz in range(cell.y - 1, cell.y + 2):
			var key := Vector2i(cx, cz)
			if not town_bucket.has(key):
				continue
			for i in town_bucket[key]:
				var t: Array = Towns.TOWNS[i]
				var r := float(TIER_FOOTPRINT[t[2]]) * 1.25
				var d := Vector2(x, z).distance_to(Vector2(float(t[4]), float(t[5])))
				if d < r:
					var blend := smoothstep(r, r * 0.45, d)
					h = lerpf(h, float(town_height[i]), blend)
	return h

# -------------------------------------------------------------- terrain ---

func _terrain_colour(x: float, z: float, h: float, slope: float) -> Color:
	var pw := _province_weights(x, z)
	var weights: Array = pw[0]
	var col := Color(0, 0, 0)
	for i in Towns.PROVINCES.size():
		col += (Towns.PROVINCES[i][3] as Color) * float(weights[i])
	# Ground grain so plains are not flat colour.
	var grain := noise.get_noise_2d(x * 6.0, z * 6.0) * 0.06
	col = col.lightened(grain)
	if h < 2.0:
		col = Color(0.16, 0.30, 0.38)            # seabed / shore
	elif h > 620.0:
		col = col.lerp(Color(0.82, 0.85, 0.88), smoothstep(620.0, 880.0, h))  # snow caps
	if slope > 0.55:
		col = col.lerp(Color(0.42, 0.38, 0.34), smoothstep(0.55, 1.1, slope)) # rock faces
	if h < 16.0 and _river_distance(x, z) < 46.0:
		col = Color(0.14, 0.32, 0.44)            # river water in the channel
	return col

func _build_terrain() -> void:
	_prepare_towns()
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var indices := PackedInt32Array()
	var heights: Array = []
	var step_x := WORLD_W / float(GRID_X)
	var step_z := WORLD_H / float(GRID_Z)
	for gz in GRID_Z + 1:
		var row: Array = []
		for gx in GRID_X + 1:
			var x := -WORLD_W * 0.5 + gx * step_x
			var z := -WORLD_H * 0.5 + gz * step_z
			row.append(height_at(x, z))
		heights.append(row)
	for gz in GRID_Z + 1:
		for gx in GRID_X + 1:
			var x := -WORLD_W * 0.5 + gx * step_x
			var z := -WORLD_H * 0.5 + gz * step_z
			var h: float = heights[gz][gx]
			var hx: float = heights[gz][mini(gx + 1, GRID_X)] - heights[gz][maxi(gx - 1, 0)]
			var hz: float = heights[mini(gz + 1, GRID_Z)][gx] - heights[maxi(gz - 1, 0)][gx]
			var normal := Vector3(-hx / (2.0 * step_x), 1.0, -hz / (2.0 * step_z)).normalized()
			verts.append(Vector3(x, h, z))
			normals.append(normal)
			colours.append(_terrain_colour(x, z, h, 1.0 - normal.y + absf(hx) / step_x * 0.4))
	for gz in GRID_Z:
		for gx in GRID_X:
			var a := gz * (GRID_X + 1) + gx
			var b := a + 1
			var c := a + GRID_X + 1
			var d := c + 1
			indices.append_array(PackedInt32Array([a, c, b, b, c, d]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	mi.material_override = m
	world.add_child(mi)

func _build_sea() -> void:
	var sea := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(16000, WORLD_H + 8000)
	sea.mesh = plane
	sea.position = Vector3(14800, 1.5, 0)
	var m := _mat(Color(0.10, 0.26, 0.38, 0.92))
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sea.material_override = m
	world.add_child(sea)

# -------------------------------------------------------- roads/bridges ---

func _road_pairs() -> Array:
	# Each town roads to its nearest larger-or-equal town (as on the
	# province maps), plus highways between province main towns.
	var pairs: Array = []
	var seen := {}
	for i in Towns.TOWNS.size():
		var t: Array = Towns.TOWNS[i]
		if t[2] == "main":
			continue
		var best := -1
		var best_d := 1e18
		for j in Towns.TOWNS.size():
			if j == i:
				continue
			var o: Array = Towns.TOWNS[j]
			if int(TIER_RANK[o[2]]) > int(TIER_RANK[t[2]]):
				continue
			var d := Vector2(float(t[4]), float(t[5])).distance_squared_to(Vector2(float(o[4]), float(o[5])))
			if d < best_d:
				best_d = d
				best = j
		var key := "%d_%d" % [mini(i, best), maxi(i, best)]
		if not seen.has(key):
			seen[key] = true
			pairs.append([i, best])
	var mains: Array = []
	for i in Towns.TOWNS.size():
		if Towns.TOWNS[i][2] == "main":
			mains.append(i)
	for a in mains:
		var sorted := mains.duplicate()
		sorted.sort_custom(func(p: int, q: int) -> bool:
			var ta: Array = Towns.TOWNS[a]
			var tp: Array = Towns.TOWNS[p]
			var tq: Array = Towns.TOWNS[q]
			return Vector2(float(ta[4]), float(ta[5])).distance_squared_to(Vector2(float(tp[4]), float(tp[5]))) \
				< Vector2(float(ta[4]), float(ta[5])).distance_squared_to(Vector2(float(tq[4]), float(tq[5]))))
		for k in range(1, mini(3, sorted.size())):
			var b: int = sorted[k]
			var key := "%d_%d" % [mini(a, b), maxi(a, b)]
			if not seen.has(key):
				seen[key] = true
				pairs.append([a, b])
	return pairs

func _build_roads_and_bridges() -> void:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var bridge_spots: Array = []   # [position, angle, deck_y]
	for pair in _road_pairs():
		var ta: Array = Towns.TOWNS[pair[0]]
		var tb: Array = Towns.TOWNS[pair[1]]
		var a := Vector2(float(ta[4]), float(ta[5]))
		var b := Vector2(float(tb[4]), float(tb[5]))
		var width := 8.0 if int(TIER_RANK[ta[2]]) <= 1 and int(TIER_RANK[tb[2]]) <= 1 else 5.0
		var dir := (b - a).normalized()
		var side := Vector2(-dir.y, dir.x) * width * 0.5
		var steps := maxi(2, int(a.distance_to(b) / 130.0))
		var base := verts.size()
		var last_bridge_at := -1e9
		for s in steps + 1:
			var p := a.lerp(b, float(s) / float(steps))
			var y := height_at(p.x, p.y) + 0.35
			if _river_distance(p.x, p.y) < 85.0:
				# Road rises onto the bridge deck instead of dipping in.
				y = maxf(y, 15.0)
				var along := a.distance_to(p)
				if along - last_bridge_at > 300.0:
					last_bridge_at = along
					bridge_spots.append([Vector3(p.x, 15.0, p.y), atan2(dir.x, dir.y)])
			verts.append(Vector3(p.x + side.x, y, p.y + side.y))
			verts.append(Vector3(p.x - side.x, y, p.y - side.y))
			normals.append(Vector3.UP)
			normals.append(Vector3.UP)
		for s in steps:
			var i0 := base + s * 2
			indices.append_array(PackedInt32Array([i0, i0 + 2, i0 + 1, i0 + 1, i0 + 2, i0 + 3]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(Color(0.36, 0.27, 0.18))
	world.add_child(mi)
	_build_bridges(bridge_spots)

func _build_bridges(spots: Array) -> void:
	# Simple arched deck (three slabs) + piers, snapped to road direction
	# and deck height so road and bridge meet.
	var deck_mesh := BoxMesh.new()
	deck_mesh.size = Vector3(9, 1.2, 62)
	var pier_mesh := CylinderMesh.new()
	pier_mesh.top_radius = 2.2
	pier_mesh.bottom_radius = 2.8
	pier_mesh.height = 18.0
	var wood := _mat(Color(0.38, 0.26, 0.16))
	var stone := _mat(Color(0.45, 0.44, 0.42))
	for spot in spots:
		var pos: Vector3 = spot[0]
		var angle: float = spot[1]
		var root := Node3D.new()
		root.position = pos
		root.rotation.y = angle
		world.add_child(root)
		for k in 3:
			var deck := MeshInstance3D.new()
			deck.mesh = deck_mesh
			deck.material_override = wood
			var t := float(k - 1)
			deck.position = Vector3(0, 1.6 - absf(t) * 1.5, t * 58.0)
			deck.rotation.x = t * 0.045
			root.add_child(deck)
		for pz in [-52.0, 0.0, 52.0]:
			var pier := MeshInstance3D.new()
			pier.mesh = pier_mesh
			pier.material_override = stone
			pier.position = Vector3(0, -7.0, pz)
			root.add_child(pier)

# ---------------------------------------------------------------- towns ---

func _multimesh(mesh: Mesh, material: Material, transforms: Array, colours: Array) -> void:
	if transforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
		mm.set_instance_color(i, colours[i])
	if material is StandardMaterial3D:
		# Per-instance colours only reach the shader as vertex colour.
		(material as StandardMaterial3D).vertex_color_use_as_albedo = true
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = material
	world.add_child(mmi)

func _build_towns() -> void:
	var body_transforms: Array = []
	var body_colours: Array = []
	var roof_transforms: Array = []
	var roof_colours: Array = []
	var lantern_transforms: Array = []
	var lantern_colours: Array = []
	var plaster := [Color(0.78, 0.72, 0.62), Color(0.72, 0.66, 0.56), Color(0.82, 0.76, 0.66), Color(0.66, 0.58, 0.48)]
	var roofs := [Color(0.20, 0.26, 0.38), Color(0.45, 0.20, 0.16), Color(0.30, 0.30, 0.32)]
	for ti in Towns.TOWNS.size():
		var t: Array = Towns.TOWNS[ti]
		var centre := Vector2(float(t[4]), float(t[5]))
		var footprint := float(TIER_FOOTPRINT[t[2]])
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(String(t[0]))
		var placed := 0
		var attempts := 0
		while placed < int(TIER_HOUSES[t[2]]) and attempts < int(TIER_HOUSES[t[2]]) * 6:
			attempts += 1
			var ang := rng.randf() * TAU
			var rad := footprint * sqrt(rng.randf())
			if rad < 30.0:
				continue  # plaza
			var p := centre + Vector2(cos(ang), sin(ang)) * rad
			# Snap loosely to street rows.
			p.x = snappedf(p.x, 15.0) + rng.randf_range(-2.5, 2.5)
			p.y = snappedf(p.y, 15.0) + rng.randf_range(-2.5, 2.5)
			var y := height_at(p.x, p.y)
			if y < 3.0:
				continue
			var rot := (0.0 if rng.randf() < 0.5 else PI * 0.5) + rng.randf_range(-0.08, 0.08)
			var scale := rng.randf_range(0.85, 1.35)
			var two_storey := rng.randf() < 0.22
			var body_h := 7.6 if two_storey else 4.6
			var basis := Basis(Vector3.UP, rot).scaled(Vector3(scale, 1.0, scale))
			body_transforms.append(Transform3D(basis, Vector3(p.x, y + body_h * 0.5, p.y)))
			body_colours.append(plaster[rng.randi() % plaster.size()])
			roof_transforms.append(Transform3D(basis, Vector3(p.x, y + body_h + 1.25, p.y)))
			roof_colours.append(roofs[rng.randi() % roofs.size()])
			placed += 1
		# Lanterns: plaza ring + a main-street line. Emissive points; the
		# light pool puts real lights on the nearest few.
		var lantern_count := 14 if t[2] == "main" else 10 if t[2] == "big" else 7 if t[2] == "medium" else 5
		for li in lantern_count:
			var ang2 := TAU * float(li) / float(lantern_count)
			var lp := centre + Vector2(cos(ang2), sin(ang2)) * footprint * 0.45
			var ly := height_at(lp.x, lp.y) + 3.6
			var pos := Vector3(lp.x, ly, lp.y)
			lantern_points.append(pos)
			lantern_transforms.append(Transform3D(Basis.IDENTITY, pos))
			lantern_colours.append(Color(1.0, 0.72, 0.38))
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(6.4, 1.0, 5.4)  # height scaled per instance below
	# Body height varies by storeys, so bake it into the transform instead:
	# rebuild transforms with Y scale. (Done by scaling basis Y here.)
	for i in body_transforms.size():
		var tr: Transform3D = body_transforms[i]
		var h := 7.6 if tr.origin.y - height_at(tr.origin.x, tr.origin.z) > 3.0 else 4.6
		tr.basis = tr.basis.scaled(Vector3(1.0, h, 1.0))
		body_transforms[i] = tr
	var body_mat := _mat(Color.WHITE)
	var plaster_tex := _asset_texture("res://assets/walls/plaster_wall.png")
	if plaster_tex != null:
		body_mat.albedo_texture = plaster_tex
	_multimesh(body_mesh, body_mat, body_transforms, body_colours)
	var roof_mesh := PrismMesh.new()
	roof_mesh.size = Vector3(7.4, 2.6, 6.2)
	roof_mesh.left_to_right = 0.5
	var roof_mat := _mat(Color.WHITE)
	var roof_tex := _asset_texture("res://assets/roofs/red_roof_surface.png")
	if roof_tex != null:
		roof_mat.albedo_texture = roof_tex
	_multimesh(roof_mesh, roof_mat, roof_transforms, roof_colours)
	var lantern_mesh := SphereMesh.new()
	lantern_mesh.radius = 0.42
	lantern_mesh.height = 0.84
	_multimesh(lantern_mesh, _mat(Color(1.0, 0.72, 0.38), 2.4), lantern_transforms, lantern_colours)

func _build_trees() -> void:
	var transforms: Array = []
	var colours: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var attempts := 0
	while transforms.size() < 9000 and attempts < 60000:
		attempts += 1
		var x := rng.randf_range(-WORLD_W * 0.5, WORLD_W * 0.5)
		var z := rng.randf_range(-WORLD_H * 0.5, WORLD_H * 0.5)
		var pw := _province_weights(x, z)
		var province: String = Towns.PROVINCES[int(pw[1])][0]
		var density := {"Cangjiang": 0.95, "Nanling": 1.0, "Xuebei": 0.9, "Donghai": 0.55,
			"Zhongzhou": 0.35, "Xichuan": 0.5, "Hedong": 0.4, "Beiyuan": 0.18, "Xisha": 0.04}[province]
		if rng.randf() > float(density):
			continue
		var y := height_at(x, z)
		if y < 3.0 or y > 760.0:
			continue
		if _river_distance(x, z) < 70.0:
			continue
		var near_town := false
		var cell := Vector2i(floori(x / 900.0), floori(z / 900.0))
		for cx in range(cell.x - 1, cell.x + 2):
			for cz in range(cell.y - 1, cell.y + 2):
				var key := Vector2i(cx, cz)
				if town_bucket.has(key):
					for i in town_bucket[key]:
						var t: Array = Towns.TOWNS[i]
						if Vector2(x, z).distance_to(Vector2(float(t[4]), float(t[5]))) < float(TIER_FOOTPRINT[t[2]]) + 50.0:
							near_town = true
		if near_town:
			continue
		var s := rng.randf_range(0.8, 1.6)
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.5), s))
		transforms.append(Transform3D(basis, Vector3(x, y + 4.0 * basis.y.y, z)))
		var col := Color(0.16, 0.34, 0.18).lightened(rng.randf_range(-0.05, 0.10))
		if province == "Xuebei":
			col = col.lerp(Color(0.75, 0.82, 0.85), 0.45)
		elif province == "Xisha":
			col = Color(0.35, 0.48, 0.22)
		colours.append(col)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.15
	cone.bottom_radius = 2.3
	cone.height = 8.0
	cone.radial_segments = 7
	var tree_mat := _mat(Color.WHITE)
	var tree_tex := _asset_texture("res://assets/nature/pine_tree.png")
	if tree_tex != null:
		tree_mat.albedo_texture = tree_tex
	_multimesh(cone, tree_mat, transforms, colours)

func _build_labels() -> void:
	for ti in Towns.TOWNS.size():
		var t: Array = Towns.TOWNS[ti]
		var label := Label3D.new()
		label.text = String(t[0])
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.pixel_size = 2.6 if t[2] == "main" else 2.0 if t[2] == "big" else 1.5 if t[2] == "medium" else 1.15
		label.font_size = 48
		label.modulate = Color(0.98, 0.90, 0.74)
		label.outline_size = 10
		label.outline_modulate = Color(0.08, 0.07, 0.06, 0.9)
		label.position = Vector3(float(t[4]), float(town_height[ti]) + (95.0 if t[2] == "main" else 65.0), float(t[5]))
		label.visibility_range_end = float(TIER_LABEL_RANGE[t[2]])
		label.visibility_range_end_margin = 900.0
		label.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		world.add_child(label)
	for p in Towns.PROVINCES:
		var label := Label3D.new()
		label.text = String(p[0]).to_upper()
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.pixel_size = 9.0
		label.font_size = 64
		label.modulate = Color(0.92, 0.85, 0.66, 0.85)
		label.outline_size = 12
		label.outline_modulate = Color(0.08, 0.07, 0.06, 0.85)
		label.position = Vector3(float(p[1]), height_at(float(p[1]), float(p[2])) + 620.0, float(p[2]))
		label.visibility_range_begin = 5200.0
		label.visibility_range_begin_margin = 1600.0
		label.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		world.add_child(label)

# ------------------------------------------------------------------ HUD ---

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud_label = Label.new()
	hud_label.position = Vector2(14, 10)
	hud_label.add_theme_font_size_override("font_size", 20)
	hud_label.add_theme_color_override("font_color", Color(0.96, 0.90, 0.76))
	hud_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	hud_label.add_theme_constant_override("shadow_offset_x", 2)
	hud_label.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(hud_label)
	help_label = Label.new()
	help_label.position = Vector2(14, 660)
	help_label.add_theme_font_size_override("font_size", 16)
	help_label.add_theme_color_override("font_color", Color(0.88, 0.84, 0.72))
	help_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	help_label.add_theme_constant_override("shadow_offset_x", 2)
	help_label.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(help_label)
	fps_label = Label.new()
	fps_label.position = Vector2(1110, 10)
	fps_label.add_theme_font_size_override("font_size", 18)
	fps_label.add_theme_color_override("font_color", Color(0.85, 0.95, 0.80))
	layer.add_child(fps_label)
	_refresh_help()

func _refresh_help() -> void:
	if player_mode:
		help_label.text = "PLAYER  WASD move · mouse look (click captures, Esc releases) · Shift sprint · Space jump · CapsLock qi-run · Tab/V free cam · F2 FPS"
	else:
		help_label.text = "FREE CAM  WASD fly · mouse look (click captures, Esc releases) · Q/E turn · R/F up/down · Shift fast · wheel speed · Tab/V player · F2 FPS"

func _nearest_town(pos: Vector3) -> String:
	var best := ""
	var best_d := 1e18
	for t in Towns.TOWNS:
		var d := Vector2(pos.x, pos.z).distance_squared_to(Vector2(float(t[4]), float(t[5])))
		if d < best_d:
			best_d = d
			best = "%s (%s, %s) — %s" % [t[0], t[2], t[1], t[6]]
	return best

# ---------------------------------------------------------------- input ---

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			fly_speed = clampf(fly_speed * 1.25, 40.0, 6000.0)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			fly_speed = clampf(fly_speed / 1.25, 40.0, 6000.0)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and not mouse_captured:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
				mouse_captured = true
			dragging = mb.pressed
	elif event is InputEventMouseMotion:
		if mouse_captured or dragging:
			var mm := event as InputEventMouseMotion
			yaw -= mm.relative.x * 0.0026
			pitch = clampf(pitch - mm.relative.y * 0.0026, -1.45, 1.45)
	elif event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed or k.echo:
			return
		match k.physical_keycode:
			KEY_ESCAPE:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
				mouse_captured = false
			KEY_TAB, KEY_V:
				_toggle_mode()
			KEY_F2:
				show_fps = not show_fps
				fps_label.visible = show_fps
			KEY_CAPSLOCK:
				qi_run = not qi_run
			KEY_SHIFT:
				if Time.get_ticks_msec() / 1000.0 - last_shift_tap < 0.35:
					qi_run = not qi_run
				last_shift_tap = Time.get_ticks_msec() / 1000.0

func _toggle_mode() -> void:
	player_mode = not player_mode
	if player_mode:
		# Drop in where the free cam is looking, if it is low enough;
		# otherwise return to the last player spot (Greenstream first time).
		if cam_pos.y - height_at(cam_pos.x, cam_pos.z) < 900.0:
			player_pos = Vector3(cam_pos.x, height_at(cam_pos.x, cam_pos.z) + 2.0, cam_pos.z)
		player_vel_y = 0.0
		pitch = clampf(pitch, -1.2, 1.2)
	else:
		cam_pos = player_pos + Vector3(0, 60, 0)
		pitch = -0.35
	_refresh_help()

func _key(code: Key) -> bool:
	return Input.is_physical_key_pressed(code)

func _process(delta: float) -> void:
	time += delta
	if player_mode:
		_step_player(delta)
	else:
		_step_free_cam(delta)
	_update_camera(delta)
	fps_timer += delta
	if fps_timer >= 0.5:
		fps_timer = 0.0
		if show_fps:
			fps_label.text = "%d FPS" % Engine.get_frames_per_second()
	hud_timer += delta
	if hud_timer >= 0.3:
		hud_timer = 0.0
		var pos := player_pos if player_mode else cam_pos
		var alt := pos.y - height_at(pos.x, pos.z)
		hud_label.text = "Nine Provinces Map · %s · alt %d m%s\n%s" % [
			"PLAYER" if player_mode else "FREE CAM", int(alt),
			" · QI-RUN" if player_mode and qi_run else "", _nearest_town(pos)]
	light_timer += delta
	if light_timer >= 0.4:
		light_timer = 0.0
		_update_light_pool()

func _step_free_cam(delta: float) -> void:
	var turn := 0.0
	if _key(KEY_Q):
		turn += 1.0
	if _key(KEY_E):
		turn -= 1.0
	yaw += turn * 1.4 * delta
	var forward := Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	var move := Vector3.ZERO
	if _key(KEY_W):
		move += forward
	if _key(KEY_S):
		move -= forward
	if _key(KEY_D):
		move += right
	if _key(KEY_A):
		move -= right
	if _key(KEY_R) or _key(KEY_SPACE):
		move += Vector3.UP
	if _key(KEY_F) or _key(KEY_CTRL):
		move -= Vector3.UP
	var speed := fly_speed * (4.0 if _key(KEY_SHIFT) else 1.0)
	if move.length() > 0.0:
		cam_pos += move.normalized() * speed * delta
	cam_pos.x = clampf(cam_pos.x, -WORLD_W * 0.62, WORLD_W * 0.62)
	cam_pos.z = clampf(cam_pos.z, -WORLD_H * 0.62, WORLD_H * 0.62)
	cam_pos.y = clampf(cam_pos.y, height_at(cam_pos.x, cam_pos.z) + 2.0, 12000.0)

func _step_player(delta: float) -> void:
	var forward := Vector3(-sin(yaw), 0, -cos(yaw))
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	var move := Vector3.ZERO
	if _key(KEY_W):
		move += forward
	if _key(KEY_S):
		move -= forward
	if _key(KEY_D):
		move += right
	if _key(KEY_A):
		move -= right
	var speed := 30.0 if qi_run else 9.0 if _key(KEY_SHIFT) else 5.0
	if move.length() > 0.0:
		player_pos += move.normalized() * speed * delta
	player_pos.x = clampf(player_pos.x, -WORLD_W * 0.5, WORLD_W * 0.5)
	player_pos.z = clampf(player_pos.z, -WORLD_H * 0.5, WORLD_H * 0.5)
	var ground := height_at(player_pos.x, player_pos.z)
	if on_ground and _key(KEY_SPACE):
		player_vel_y = 5.2
		on_ground = false
	if not on_ground:
		player_vel_y -= 14.0 * delta
		player_pos.y += player_vel_y * delta
		if player_pos.y <= ground:
			player_pos.y = ground
			player_vel_y = 0.0
			on_ground = true
	else:
		player_pos.y = ground

func _update_camera(_delta: float) -> void:
	if player_mode:
		camera.position = player_pos + Vector3(0, 1.7, 0)
	else:
		camera.position = cam_pos
	camera.rotation = Vector3(pitch, yaw, 0)

func _update_light_pool() -> void:
	# Put the pooled omni lights on the lantern points nearest the camera.
	var pos := camera.position
	var sorted := lantern_points.duplicate()
	sorted.sort_custom(func(a: Vector3, b: Vector3) -> bool:
		return a.distance_squared_to(pos) < b.distance_squared_to(pos))
	for i in light_pool.size():
		var omni: OmniLight3D = light_pool[i]
		if i < sorted.size() and sorted[i].distance_to(pos) < 220.0:
			omni.position = sorted[i]
			omni.visible = true
			omni.light_energy = 1.3 + 0.25 * sin(time * 7.0 + float(i) * 1.7)
		else:
			omni.visible = false
