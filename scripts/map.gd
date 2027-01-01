extends Node
## Nine Provinces Map — Godot 4 version of the web map space.
##
## The whole continent as one generated scene: 24.9 x 18.0 km, nine
## provinces, all 180 towns, rivers, roads, bridges, human-scale instanced
## houses and trees, free cam + switchable first-person player.
##
## Standalone map. Regional artwork lives under res://assets/.
## Rendering note: unlike the playground's 400x240 SubViewport, the map
## renders full-resolution — at 400x240 the 180 town labels are illegible.
## The chunky look is kept through nearest-filtered low-res textures,
## vertex-colour terrain and the dusk grade. 60 FPS cap, F2 FPS counter.

const Towns := preload("res://scripts/towns.gd")
const Places := preload("res://scripts/places.gd")
const WorldCache := preload("res://scripts/world_cache.gd")

const WORLD_W := 24900.0
const WORLD_H := 18000.0
# Heights and roads are planned on the coarse grid. The ground you see and walk
# on has FINE times as many squares each way, rounded off between the points.
const COARSE_X := 256
const COARSE_Z := 192
const FINE := 2
const GRID_X := COARSE_X*FINE
const GRID_Z := COARSE_Z*FINE
const TIER_RANK := {"main": 0, "big": 1, "medium": 2, "small": 3}
const TIER_FOOTPRINT := {"main": 510.0, "big": 390.0, "medium": 270.0, "small": 200.0}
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
	[Vector2(-900, 1700), Vector2(-600, 3000), Vector2(300, 3560), Vector2(1250, 3400), Vector2(2250, 3870), Vector2(3650, 4050), Vector2(5700, 4750), Vector2(8300, 4300), Vector2(11200, 3900)], # Azure River
	[Vector2(-600, -4300), Vector2(-50, -2650), Vector2(600, -1200), Vector2(1450, 250), Vector2(2250, 1650)], # Yellow Silt River
	[Vector2(6700, 500), Vector2(8200, 1350), Vector2(9750, 2200), Vector2(12000, 3050)], # Donghai river to the sea
	[Vector2(-2700, 3700), Vector2(-1810, 5150), Vector2(-1450, 6950), Vector2(-650, 8900)], # Nanling river
	[Vector2(-9300, 550), Vector2(-7650, 1100), Vector2(-6200, 1000), Vector2(-4450, 1700), Vector2(-2650, 1950)], # Xichuan basin river
	[Vector2(-6300, -5150), Vector2(-4250, -5800), Vector2(-2250, -5550), Vector2(150, -6400), Vector2(3250, -7050)], # Northern River
	[Vector2(3550, -8650), Vector2(4600, -7000), Vector2(5400, -5400), Vector2(6650, -3550)], # Frozen River
	[Vector2(3750, 650), Vector2(5000, -200), Vector2(6000, -600), Vector2(7450, -1650), Vector2(9050, -2450)], # Hedong river
	# Tributaries meet existing river vertices or the Eastern Sea.
	[Vector2(4700,450),Vector2(3920,730),Vector2(3460,610),Vector2(2970,1020),Vector2(2290,1120),Vector2(1850,1480),Vector2(1450,1650)],
	[Vector2(1200,6280),Vector2(1990,6020),Vector2(2420,6280),Vector2(3160,6070),Vector2(3660,5520),Vector2(4580,5290),Vector2(5060,4850),Vector2(5700,4750)],
	[Vector2(6500,7060),Vector2(6040,6610),Vector2(6280,5940),Vector2(5890,5540),Vector2(5700,4750)],
	[Vector2(-6400,4380),Vector2(-5800,3920),Vector2(-5950,3310),Vector2(-4920,2670),Vector2(-4450,1700)],
	[Vector2(1440,-4900),Vector2(2180,-4340),Vector2(2070,-3680),Vector2(2700,-3170),Vector2(3250,-2190),Vector2(3750,650)],
	[Vector2(-11900, 850), Vector2(-10250, 200), Vector2(-8850, -650)], # Xisha dry riverbed
]

var market=preload("res://scripts/market.gd").new()
var loot:=preload("res://scripts/loot.gd").new()
var bag_view:=preload("res://scripts/bag_view.gd").new()
var population:=preload("res://scripts/townsfolk.gd").new()
var street_obstacles:=[]
var spellbook:=preload("res://scripts/spells/spellbook.gd").new()
var cultivation:=preload("res://scripts/cultivation/breakthrough.gd").new()
var magic:=preload("res://scripts/spells/world_magic.gd").new()
var cast_menu:=preload("res://scripts/spells/cast_menu.gd").new()
var desk:=preload("res://scripts/talismans/desk.gd").new()
var resolution:=preload("res://scripts/auto_resolution.gd").new()
var world: Node3D
var camera: Camera3D
var hud_label: Label
var help_label: Label
var fps_label: Label
var show_fps := true
var fps_timer := 0.0
var hud_timer := 0.0

var noise := FastNoiseLite.new()
var ranges := FastNoiseLite.new()

func _init():
	ranges.seed=713
	ranges.frequency=.00032
	ranges.fractal_type=FastNoiseLite.FRACTAL_NONE
var saved_world := {}              # terrain and roads from an earlier start
var cache_path := WorldCache.PATH
var town_height: Array = []        # flattened ground height per town index
var town_bucket := {}              # Vector2i cell -> Array of town indices
var lantern_points: Array = []     # Vector3 positions for the light pool
var light_pool: Array = []         # OmniLight3D nodes following the camera
var light_timer := 0.0
var time := 0.0

# Camera / player state
var player_mode := false
var cam_pos := Vector3(3300, 2600, 7600)   # high over Black Crane Port
var player_pos := Vector3.ZERO
var first_entry := true
var entry_yaw := 0.0
var player_vel_y := 0.0
var on_ground := true
var yaw := 0.0
var pitch := -0.62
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
	_trace_rivers()
	saved_world = WorldCache.read(cache_path)
	var first_start := saved_world.is_empty()
	if first_start: DisplayServer.window_set_title("Nine Provinces — building the world, only needed once…")
	_build_scene()
	_build_terrain()
	_build_sea()
	_build_roads_and_bridges()
	if first_start:
		WorldCache.write(saved_world,cache_path)
		DisplayServer.window_set_title(ProjectSettings.get_setting("application/config/name"))
	saved_world = {}
	_build_towns()
	world.add_child(population)
	world.add_child(loot)
	_build_places()
	_build_trees()
	_outcrops()
	habitats.build(self)
	_build_labels()
	_build_hud()
	add_child(market)
	var overlay:=CanvasLayer.new()
	overlay.layer=10
	add_child(overlay)
	overlay.add_child(magic)
	overlay.add_child(cultivation)
	overlay.add_child(spellbook)
	overlay.add_child(cast_menu)
	bag_view.market=market
	overlay.add_child(bag_view)
	desk.market=market
	desk.magic=magic
	desk.talismans=magic.paper.book
	overlay.add_child(desk)
	cultivation.spellbook=spellbook
	cultivation.world=self
	spellbook.book.path=cultivation
	cultivation.cast_menu=cast_menu
	magic.setup(self,spellbook.book)
	magic.paper.book.restore()
	add_child(resolution)
	_update_camera(0.0)

# ---------------------------------------------------------------- scene ---

func _build_scene() -> void:
	world = Node3D.new()
	add_child(world)
	camera = Camera3D.new()
	camera.fov = 70.0
	camera.near = 0.15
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
	var sky_mat := PanoramaSkyMaterial.new()
	sky_mat.panorama = preload("res://assets/settlements/dusk.png")
	sky_mat.filter = false
	e.fog_sky_affect = .18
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

var channels:Array=[]
var river_cells:Dictionary={}

# Lets the Azure River change course without moving the bends of the others.
const OTHER_RIVERS_STATE := 1867404633163452605

## Bends a channel around a town square it would otherwise run through.
func _avoid_squares(p:Vector2) -> Vector2:
	for t in Towns.TOWNS:
		if t[0] not in RIVERSIDE_TOWNS: continue
		var centre:=Vector2(t[4],t[5])
		var distance:=p.distance_to(centre)
		if distance>0 and distance<190: return centre+(p-centre)/distance*lerpf(66,190,distance/190)
	return p

const RIVERSIDE_TOWNS := ["Horse Fort","Pinecrown City"]

func _trace_rivers():
	var rng:=RandomNumberGenerator.new()
	rng.seed=9615
	for route in RIVERS.slice(0,-1):
		if route==RIVERS[1]: rng.state=OTHER_RIVERS_STATE
		var knots:=PackedVector2Array([route[0]])
		var direction:=1.0
		for j in route.size()-1:
			var a:Vector2=route[j]
			var b:Vector2=route[j+1]
			var normal:=(b-a).normalized().orthogonal()
			var steps:=maxi(2,roundi(a.distance_to(b)/rng.randf_range(340,485)))
			for k in range(1,steps):
				var scale:=minf(295,a.distance_to(b)/steps*.53)
				knots.append(a.lerp(b,float(k)/steps)+normal*direction*scale*rng.randf_range(.58,1.08))
				direction*=-1
			knots.append(b)
		var line:=PackedVector2Array([knots[0]])
		for j in knots.size()-1:
			var a:=knots[j]
			var b:=knots[j+1]
			var n:=ceili(a.distance_to(b)/40)
			for k in range(1,n+1):
				var point:=a.cubic_interpolate(b,knots[maxi(j-1,0)],knots[mini(j+2,knots.size()-1)],float(k)/n)
				point=_avoid_squares(point)
				var prev:=line[-1]
				line.append(point)
				var low:=((prev.min(point)-Vector2.ONE*150)/256).floor()
				var high:=((prev.max(point)+Vector2.ONE*150)/256).floor()
				for x in range(int(low.x),int(high.x)+1):
					for z in range(int(low.y),int(high.y)+1):
						var cell:=Vector2i(x,z)
						if not river_cells.has(cell): river_cells[cell]=[]
						river_cells[cell].append([prev,point])
		channels.append(line)

func _river_distance(x:float,z:float) -> float:
	var p:=Vector2(x,z)
	var best:=INF
	for segment in river_cells.get(Vector2i(floori(x/256),floori(z/256)),[]):
		best=minf(best,p.distance_to(Geometry2D.get_closest_point_to_segment(p,segment[0],segment[1])))
	return best

# Water level per channel point. It only ever falls towards the mouth.
const VALLEY_REACH := 560.0   # metres from the water that a valley can shape
const BANK := 70.0            # flat river bed; wider than half a terrain cell
var water_levels:Array=[]
var valley_cells:Dictionary={}

func _level_rivers():
	for i in channels.size():
		var line:PackedVector2Array=channels[i]
		var ground:=PackedFloat32Array()
		for p in line: ground.append(_natural_height(p.x,p.y))
		# Flow in whichever direction needs the shallower valley.
		var down:=_running_low(ground,false)
		var up:=_running_low(ground,true)
		var cut_down:=0.0
		var cut_up:=0.0
		for j in ground.size():
			cut_down=maxf(cut_down,ground[j]-down[j])
			cut_up=maxf(cut_up,ground[j]-up[j])
		var level:=down if cut_down<=cut_up else up
		# Water lies still while it passes a town, so the streets can be level.
		for t in Towns.TOWNS:
			var inside:=[]
			for j in line.size():
				if line[j].distance_to(Vector2(t[4],t[5]))<float(TIER_FOOTPRINT[t[2]])*.5+110: inside.append(j)
			if inside.is_empty(): continue
			var still:=INF
			for j in inside: still=minf(still,level[j])
			for j in inside: level[j]=still
			# Keep falling: nothing downstream may be higher.
			level=_running_low(level,cut_down>cut_up)
		# A tributary meets the main river at the main river's level.
		var last:=level.size()-1
		for main in i:
			for end in [0,last]:
				for j in channels[main].size():
					if channels[main][j].distance_to(line[end])>1: continue
					var meet:float=water_levels[main][j]
					for k in level.size():
						level[k]=maxf(level[k],meet)
						var away:=absf(k-end)*40.0
						level[k]=minf(level[k],meet+away*.25)
		water_levels.append(level)
		for j in last:
			var a:=line[j]
			var b:=line[j+1]
			var low:=((a.min(b)-Vector2.ONE*VALLEY_REACH)/256).floor()
			var high:=((a.max(b)+Vector2.ONE*VALLEY_REACH)/256).floor()
			for x in range(int(low.x),int(high.x)+1):
				for z in range(int(low.y),int(high.y)+1):
					var cell:=Vector2i(x,z)
					if not valley_cells.has(cell): valley_cells[cell]=[]
					valley_cells[cell].append([a,b,level[j],level[j+1]])

func _running_low(ground:PackedFloat32Array,reverse:bool) -> PackedFloat32Array:
	var level:=ground.duplicate()
	var last:=level.size()-1
	for j in range(1,level.size()):
		if reverse: level[last-j]=minf(level[last-j],level[last-j+1])
		else: level[j]=minf(level[j],level[j-1])
	return level

## Distance to the nearest water, its level, and the valley ceiling here.
func _valley(x:float,z:float) -> Vector3:
	var p:=Vector2(x,z)
	var best:=Vector3(INF,0,INF)
	for s in valley_cells.get(Vector2i(floori(x/256),floori(z/256)),[]):
		var a:Vector2=s[0]
		var ab:Vector2=s[1]-a
		var t:=clampf((p-a).dot(ab)/maxf(ab.length_squared(),.001),0,1)
		var distance:=p.distance_to(a+ab*t)
		var level:=lerpf(s[2],s[3],t)
		if distance<best.x:
			best.x=distance
			best.y=level
		best.z=minf(best.z,level+maxf(0,distance-BANK)*.75)
	return best

## Cuts a level bed with sloping valley sides into the natural ground.
func _river_shape(x:float,z:float,h:float) -> float:
	var v:=_valley(x,z)
	if v.x==INF: return h
	h=lerpf(minf(h,v.z),h,smoothstep(VALLEY_REACH*.75,VALLEY_REACH,v.x))
	return lerpf(v.y,h,smoothstep(BANK,BANK*2.4,v.x))

## Ground before rivers and settlements are cut into it.
func _natural_height(x:float,z:float) -> float:
	var base:=_raw_height(x,z)
	var h:=_lake_terrain(x,z,_frontier(x,z,base))
	var clear:=INF
	var cell:=Vector2i(floori(x/900.0),floori(z/900.0))
	for cx in range(cell.x-1,cell.x+2):
		for cz in range(cell.y-1,cell.y+2):
			for i in town_bucket.get(Vector2i(cx,cz),[]):
				var t:Array=Towns.TOWNS[i]
				clear=minf(clear,Vector2(x,z).distance_to(Vector2(t[4],t[5]))-float(TIER_FOOTPRINT[t[2]])*.5)
	return lerpf(base,h,smoothstep(230,730,clear))

## Level for a flattened site. By a river it is level with the water, so the
## river never climbs onto the site and docks meet the surface.
func _site_level(x:float,z:float,reach:float) -> float:
	var h:=_river_shape(x,z,_natural_height(x,z))
	var v:=_valley(x,z)
	if v.x<reach: h=lerpf(v.y,h,smoothstep(reach-130,reach,v.x))
	return maxf(h,5.0)

func _raw_height(x: float, z: float) -> float:
	var pw := _province_weights(x, z)
	var weights: Array = pw[0]
	var amp := 0.0
	for i in Towns.PROVINCES.size():
		amp += weights[i] * float(PROVINCE_AMP[Towns.PROVINCES[i][0]])
	var n := noise.get_noise_2d(x, z) * 0.5 + 0.5
	var original := 14.0 + amp * (0.25 + 0.75 * n * n)
	var interior:=1.0-smoothstep(-2500,-1150,maxf(absf(x)-WORLD_W*.5,absf(z)-WORLD_H*.5))
	var h:=lerpf(original,14.0+amp*(.31+.47*n*n),interior)
	# Roll off interior relief and preserve the original perimeter profile.
	var relief_base:=h
	h += _gauss(x, z, 1450, 2250, lerpf(950,1120,interior), 880)          # Celestial Peak
	h += _gauss(x, z, 900, -2150, lerpf(800,970,interior), 400)          # Mount Song
	h += _gauss(x, z, 5200, -2250, 1500, 470)        # Red Hills
	h += _gauss(x, z, 6300, -7300, 1600, 600)        # Xuebei snow peaks
	h += _gauss(x, z, -1800, 6600, 1900, 640)        # Nanling massif core
	# Nanling west flank: wider, softer gaussian so the left slope eases.
	h += _gauss(x, z, -4300, 6100, 2700, 300)
	# Xichuan rim mountains: a ring around the basin.
	var rim_d := Vector2(x, z).distance_to(Vector2(-6200, 1200))
	h += 460.0 * exp(-pow(rim_d - 2650.0, 2.0) / (2.0 * pow(lerpf(620,815,interior),2.0)))
	h=lerpf(h,relief_base,.21*interior)
	# Eastern Sea: land falls away east of Donghai.
	var sea_t := smoothstep(10200.0, 11900.0, x)
	h = lerpf(h, -34.0, sea_t)
	return h

func _prepare_towns() -> void:
	town_height.clear()
	town_bucket.clear()
	for i in Towns.TOWNS.size():
		var t: Array = Towns.TOWNS[i]
		var cell := Vector2i(floori(float(t[4]) / 900.0), floori(float(t[5]) / 900.0))
		if not town_bucket.has(cell):
			town_bucket[cell] = []
		town_bucket[cell].append(i)
	if not saved_world.is_empty():
		town_height=saved_world.towns
		station_height=saved_world.stations
		water_levels=saved_world.levels
		return
	_level_rivers()
	for t in Towns.TOWNS:
		town_height.append(_site_level(t[4],t[5],float(TIER_FOOTPRINT[t[2]])*.5+240))
	for station in WAYSTATIONS:
		station_height.append(_site_level(station[0].x,station[0].y,300))

## Ground height with town flattening (plazas and streets sit level).
var surface_rows: Array = []
var ground_x := COARSE_X   # squares in surface_rows; GRID_X once the ground is finished
var ground_z := COARSE_Z
var station_height: Array = []

# Interpolate on the same diagonal used by the visible mesh.
func height_at(x: float, z: float) -> float:
	var u := clampf((x/WORLD_W+.5)*ground_x,0,ground_x)
	var v := clampf((z/WORLD_H+.5)*ground_z,0,ground_z)
	var i := mini(floori(u),ground_x-1)
	var j := mini(floori(v),ground_z-1)
	u -= i
	v -= j
	var a:float = surface_rows[j][i]
	var b:float = surface_rows[j][i+1]
	var c:float = surface_rows[j+1][i]
	var d:float = surface_rows[j+1][i+1]
	if u+v <= 1.0: return a+(b-a)*u+(c-a)*v
	return d+(c-d)*(1-u)+(b-d)*(1-v)

# Counted in coarse squares. Extra rows carry the distant skyline
# beyond the camera limits and keep the Eastern Sea inside a mountain basin.
const MARGIN := 46

func _frontier(x:float,z:float,base:float) -> float:
	var dx := absf(x)-WORLD_W*.5
	var dz := absf(z)-WORLD_H*.5
	var edge := maxf(dx,dz)
	var corner := smoothstep(-4200,0,minf(dx,dz))
	if edge < -4300: return base
	var warp := noise.get_noise_2d(x*1.7,z*1.7)
	var fold := noise.get_noise_2d(x*4.2+500,z*4.2)
	var broad := ranges.get_noise_2d(x,z)
	var shoulder := ranges.get_noise_2d(x*1.85+4500,z*1.85)
	var ridge := pow(1.0-absf(fold),3.0)
	var h := base
	if corner > 0:
		var relief := 0.0
		if x<0 and z<0: # wind-cut sandstone terraces
			relief=310*smoothstep(-.2,.12,warp+fold*.36)+85*ridge
		elif x>0 and z<0: # ice spurs
			relief=175+250*ridge+130*warp
		elif x<0: # steep karst clusters
			relief=610*smoothstep(.03,.51,fold+warp*.45)+90*ridge
		else: # coastal stacks and channels
			relief=530*smoothstep(.05,.52,fold+warp*.5)-75
		var to_lake:=Vector2(x,z).distance_to(LAKES[_lake_index(x,z)][0])
		h+=corner*relief*smoothstep(1500,3300,to_lake)

	var d := edge+broad*370+shoulder*95
	var start := 40.0 if dx>dz and x>0 else -1150.0
	var rise := smoothstep(start,1250,d)
	var crest := 1.0-smoothstep(1300,2900,d)
	var outer := smoothstep(2000,3450,d)
	var rock := 830+290*broad+85*shoulder
	var distant := 1160+305*ranges.get_noise_2d(x+7000,z)+85*shoulder
	return lerpf(h,rock*(.64+.36*crest)+outer*(distant-rock*.64),rise)

# Centre, water level, shore colour, central building, map name.
const LAKES := [
	[Vector2(-9950,-6800),115.0,Color("#24958f"),"tower","Jade Spring Oasis"],
	[Vector2(9860,-6800),360.0,Color("#91bed0"),"pagoda","Frost Mirror Monastery"],
	[Vector2(-9950,6800),170.0,Color("#206958"),"hall","Emerald Hollow"],
	[Vector2(9860,6800),65.0,Color("#2b7292"),"inn","Reedwater Landing"]
]

func _lake_index(x:float,z:float) -> int:
	return (1 if x>0 else 0)+(2 if z>0 else 0)

func _lake_terrain(x:float,z:float,h:float) -> float:
	var lake:Array = LAKES[_lake_index(x,z)]
	var p := Vector2(x,z)-Vector2(lake[0])
	var r := (p/Vector2(990,650)).length()
	if r>4.0: return h
	var level:float = lake[1]
	var shore := r+clampf(noise.get_noise_2d(x*2,z*2)*.38,-.20,.20)
	# Blend by distance in metres so the minor axis has no abrupt lip.
	var metres := (r-1.0)*p.length()/maxf(r,.001)
	var bed := level+clampf((shore-1)*50,-26,20)
	var hills := 12.0*ranges.get_noise_2d(x*2,z*2)
	var bank := bed+hills*smoothstep(260,700,metres)
	var result := lerpf(bank,h,smoothstep(220,2050,metres))
	var distance := p.distance_to(Vector2(0,-920*signf(z)))
	return lerpf(level+15,result,smoothstep(185,395,distance))

# Small river landmarks outside the gazetteer's settlement roster.
const WAYSTATIONS := [
	[Vector2(1740,790),"Reed Brush Pavilion","hall"],
	[Vector2(3030,1150),"Willow Tea House","inn"],
	[Vector2(2000,5900),"Camellia Lodge","inn"],
	[Vector2(3650,5980),"Cloudbell Shrine","pagoda"],
	[Vector2(5950,6500),"Kingfisher Lookout","tower"]
]

func _build_waystations():
	for station in WAYSTATIONS:
		var c:Vector2=station[0]
		var site:=Vector3(c.x,height_at(c.x,c.y),c.y)
		_add(station[2],0,1,Transform3D(Basis.IDENTITY,site))
		for side in [-1,1]:
			for row in [-1,0,1]:
				var pos:=site+Vector3(side*30,0,row*21)
				_add("house",0,0,Transform3D(Basis(Vector3.UP,-side*PI/2),pos))
			_add("lamp",0,0,Transform3D(Basis.IDENTITY,site+Vector3(side*11,0,16)))
		var label:=Label3D.new()
		label.text=station[1]
		label.fixed_size=true
		label.pixel_size=.00085
		label.font_size=42
		label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		label.modulate=Color("#bde6d9")
		label.position=site+Vector3.UP*52
		label.visibility_range_begin=130
		label.visibility_range_end=3700
		world.add_child(label)

func _build_lakes():
	for lake in LAKES:
		var c:Vector2 = lake[0]
		var y:float = lake[1]
		var water := MeshInstance3D.new()
		var plane := CylinderMesh.new()
		plane.top_radius=1
		plane.bottom_radius=1
		plane.height=.1
		plane.radial_segments=72
		water.scale=Vector3(1400,1,920)
		water.mesh=plane
		water.material_override=_mat(lake[2],.14)
		water.position=Vector3(c.x,y-.05,c.y)
		world.add_child(water)
		var site := Vector3(c.x,y+15,c.y-signf(c.y)*920)
		var facing := Basis(Vector3.UP,PI if c.y<0 else 0.0)
		_add(lake[3],0,2,Transform3D(facing,site))
		for side in [-1,1]:
			for row in range(-2,3):
				_add("inn" if row==0 else "house",0,0,Transform3D(Basis(Vector3.UP,-side*PI/2),site+Vector3(side*39,0,row*24)))
			_add("lamp",0,0,Transform3D(facing,site+Vector3(side*9,0,signf(c.y)*22)))
		var label := Label3D.new()
		label.text=lake[4]
		label.fixed_size=true
		label.pixel_size=.00095
		label.font_size=42
		label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		label.modulate=Color("#bde6d9")
		label.position=site+Vector3.UP*65
		label.visibility_range_begin=135
		label.visibility_range_end=6300
		world.add_child(label)

func _terrain_sample(x:float,z:float) -> float:
	var h := _river_shape(x,z,_natural_height(x,z))
	var closest := INF
	var level := h
	var cell := Vector2i(floori(x / 900.0), floori(z / 900.0))
	for cx in range(cell.x - 1, cell.x + 2):
		for cz in range(cell.y - 1, cell.y + 2):
			var key := Vector2i(cx, cz)
			if not town_bucket.has(key):
				continue
			for i in town_bucket[key]:
				var t: Array = Towns.TOWNS[i]
				var r := float(TIER_FOOTPRINT[t[2]])*.50
				var d := Vector2(x, z).distance_to(Vector2(float(t[4]), float(t[5])))
				if d-r < closest:
					closest = d-r
					level = town_height[i]
	for k in WAYSTATIONS.size():
		var c:Vector2=WAYSTATIONS[k][0]
		var distance:=Vector2(x,z).distance_to(c)
		if distance<395:
			h=lerpf(station_height[k],h,smoothstep(172,395,distance))
	h = lerpf(level,h,smoothstep(138.0,355.0,closest))
	# Settlements flatten their surroundings, so cut the river back in: a full
	# valley outside the walls, and only a narrow bed inside.
	var v := _valley(x,z)
	if v.x==INF: return h
	var narrow := lerpf(v.y,h,smoothstep(30.0,80.0,v.x))
	var bed := lerpf(narrow,_river_shape(x,z,h),smoothstep(75.0,120.0,closest))
	for station in WAYSTATIONS:
		bed=lerpf(h,bed,smoothstep(172,260,Vector2(x,z).distance_to(station[0])))
	return bed

# -------------------------------------------------------------- terrain ---

func _terrain_colour(x: float, z: float, h: float, slope: float) -> Color:
	var pw := _province_weights(x, z)
	var weights: Array = pw[0]
	var col := Color(0, 0, 0, 0)
	for i in Towns.PROVINCES.size():
		col += (Towns.PROVINCES[i][3] as Color) * float(weights[i])
	col = col.lerp(Towns.PROVINCES[pw[1]][3],.58)
	# Ground grain so plains are not flat colour.
	var grain := noise.get_noise_2d(x * 6.0, z * 6.0) * 0.06
	col = col.lightened(grain)
	if h < 2.0:
		col = Color(0.16, 0.30, 0.38)            # seabed / shore
	elif x < -8600 and z < -5100 and h < 850:
		col = col.lerp(Color(.68,.39,.22).lightened(grain),smoothstep(80,360,h))
	elif h > 620.0:
		col = col.lerp(Color(0.82, 0.85, 0.88), smoothstep(620.0, 880.0, h))  # snow caps
	if slope > 0.55:
		col = col.lerp(Color(0.42, 0.38, 0.34), smoothstep(0.55, 1.1, slope)) # rock faces
	for station in WAYSTATIONS:
		var offset:=Vector2(x,z)-Vector2(station[0])
		var field:=(offset/Vector2(710,450)).length()
		if field<1:
			var band:=sin(offset.y*.019+offset.x*.005+grain*35)
			var leaves:=Color("#477543").lerp(Color("#b3ae56"),band*.5+.5)
			col=col.lerp(leaves,.78*(1-smoothstep(.55,1,field)))
	var river_dist := _river_distance(x,z)
	if h>2 and river_dist<130:
		col=col.lerp(Color(.26,.46,.32),.58*(1.0-smoothstep(28,130,river_dist)))
	if h < 16.0 and river_dist < 46.0:
		col = Color(0.14, 0.32, 0.44)            # river water in the channel
	return Habitat.tint(Vector2(x,z),col)

const TERRAIN_X := GRID_X+2*MARGIN*FINE
const TERRAIN_Z := GRID_Z+2*MARGIN*FINE

# Rows do not depend on each other, so every processor core takes a share.
func _height_row(gz:int,heights:Array) -> void:
	var row := PackedFloat64Array()
	for gx in COARSE_X+2*MARGIN+1:
		var x := -WORLD_W * 0.5 + (gx-MARGIN) * (WORLD_W / float(COARSE_X))
		var z := -WORLD_H * 0.5 + (gz-MARGIN) * (WORLD_H / float(COARSE_Z))
		if gx<MARGIN or gz<MARGIN or gx>COARSE_X+MARGIN or gz>COARSE_Z+MARGIN:
			var base := _raw_height(x,z) if maxf(absf(x)-WORLD_W*.5,absf(z)-WORLD_H*.5)<1700 else 0.0
			row.append(_river_shape(x,z,_lake_terrain(x,z,_frontier(x,z,base))))
		else:
			row.append(_terrain_sample(x,z))
	heights[gz]=row

func _shade_row(gz:int,heights:Array,rows:Array) -> void:
	var step_x := WORLD_W / float(GRID_X)
	var step_z := WORLD_H / float(GRID_Z)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	for gx in TERRAIN_X+1:
		var x := -WORLD_W * 0.5 + (gx-FINE*MARGIN) * step_x
		var z := -WORLD_H * 0.5 + (gz-FINE*MARGIN) * step_z
		var h: float = heights[gz][gx]
		var hx: float = heights[gz][mini(gx + 1, TERRAIN_X)] - heights[gz][maxi(gx - 1, 0)]
		var hz: float = heights[mini(gz + 1, TERRAIN_Z)][gx] - heights[maxi(gz - 1, 0)][gx]
		var normal := Vector3(-hx / (2.0 * step_x), 1.0, -hz / (2.0 * step_z)).normalized()
		verts.append(Vector3(x, h, z))
		normals.append(normal)
		colours.append(_terrain_colour(x, z, h, 1.0 - normal.y + Vector2(hx/step_x,hz/step_z).length() * 0.4))
	rows[gz]=[verts,normals,colours]

func _on_all_cores(task:Callable,count:int) -> void:
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(task,count,-1,true))

# Grade the same vertices that draw the terrain and support the player.
# Mark every cell beneath the carriageway, including both shoulders.
func _grade_corridors(heights:Array):
	var scale_x:=WORLD_W/COARSE_X
	var scale_z:=WORLD_H/COARSE_Z
	var width:=COARSE_X+1
	var mask:=PackedByteArray()
	mask.resize(width*(COARSE_Z+1))
	for entry in road_lines:
		var line:PackedVector2Array=entry[1]
		for i in line.size()-1:
			var a:=line[i]
			var b:=line[i+1]
			var count:=ceili(a.distance_to(b)/10)
			for j in count+1:
				var p:=(a.lerp(b,float(j)/count)+Vector2(WORLD_W,WORLD_H)*.5)/Vector2(scale_x,scale_z)
				for z in range(floori(p.y-.12),floori(p.y+.12)+2):
					for x in range(floori(p.x-.12),floori(p.x+.12)+2):
						mask[z*width+x]=1
	# Keep each town on a common level when lowering a mountain pass.
	var pads:=[]
	var levels:=town_height+station_height
	# A pass through a river valley must also drain downstream. Use the
	# same four supporting vertices as height_at, ordered from head to mouth.
	var beds:=[]
	for i in channels.size():
		var channel:PackedVector2Array=channels[i]
		var bed:=[]
		for j in channel.size():
			var p:=channel[j if water_levels[i][0]>=water_levels[i][-1] else -1-j]
			var cell:=Vector2i(((p+Vector2(WORLD_W,WORLD_H)*.5)/Vector2(scale_x,scale_z)).floor())
			if cell.x>=0 and cell.y>=0 and cell.x<COARSE_X and cell.y<COARSE_Z and (bed.is_empty() or bed.back()!=cell):
				bed.append(cell)
		beds.append(bed)
	for index in levels.size():
		var c:Vector2
		var r:float
		if index<town_height.size():
			var t:Array=Towns.TOWNS[index]
			c=Vector2(t[4],t[5])
			r=TIER_FOOTPRINT[t[2]]*.5+128
		else:
			c=WAYSTATIONS[index-town_height.size()][0]
			r=172
		var grid:=(c+Vector2(WORLD_W,WORLD_H)*.5)/Vector2(scale_x,scale_z)
		var pad:Array=[]
		for z in range(maxi(0,floori(grid.y-r/scale_z)),mini(COARSE_Z+1,ceili(grid.y+r/scale_z)+1)):
			for x in range(maxi(0,floori(grid.x-r/scale_x)),mini(COARSE_X+1,ceili(grid.x+r/scale_x)+1)):
				if ((Vector2(x,z)-grid)*Vector2(scale_x,scale_z)).length()<r:
					pad.append(Vector2i(x,z))
		pads.append(pad)
	# Relax downhill from both directions. Beyond the shoulders, taper cuts
	# into the surrounding hillside without changing the world border.
	for step in 64:
		var changed:=false
		for bed in beds:
			var ceiling:=INF
			for c in bed:
				for offset in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.ONE]:
					var p:Vector2i=c+offset
					var h:float=surface_rows[p.y][p.x]
					if h<heights[p.y+MARGIN][p.x+MARGIN]-.001: ceiling=minf(ceiling,h)
				if ceiling==INF: continue
				for offset in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.ONE]:
					var p:Vector2i=c+offset
					if surface_rows[p.y][p.x]>ceiling+2.0:
						surface_rows[p.y][p.x]=ceiling+2.0
						changed=true
		for i in pads.size():
			var h:float=levels[i]
			for p in pads[i]: h=minf(h,surface_rows[p.y][p.x])
			levels[i]=h
			for p in pads[i]:
				if surface_rows[p.y][p.x]>h+.001:
					surface_rows[p.y][p.x]=h
					changed=true
		for row in range(1,COARSE_Z):
			var z:=row if step%2==0 else COARSE_Z-row
			var data:PackedFloat64Array=surface_rows[z]
			for col in range(1,COARSE_X):
				var x:=col if step%2==0 else COARSE_X-col
				var idx:=z*width+x
				var limit:=.105 if mask[idx] else .55
				var h:=minf(minf(data[x-1],data[x+1])+scale_x*limit,minf(surface_rows[z-1][x],surface_rows[z+1][x])+scale_z*limit)
				if h<data[x]-.001 and (mask[idx] or step>0 and _near_cut(x,z,heights)):
					data[x]=h
					changed=true
			surface_rows[z]=data
		if not changed: break
	station_height=levels.slice(town_height.size())
	town_height=levels.slice(0,town_height.size())
	for z in COARSE_Z+1:
		var row:PackedFloat64Array=heights[z+MARGIN]
		for x in COARSE_X+1: row[x+MARGIN]=surface_rows[z][x]
		heights[z+MARGIN]=row

func _near_cut(x:int,z:int,heights:Array)->bool:
	for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
		if surface_rows[z+d.y][x+d.x]<heights[z+d.y+MARGIN][x+d.x+MARGIN]-.001: return true
	return false

## Points that keep their exact shape: roads, river beds, towns and lakes.
func _held_points() -> Array:
	var held:=[]
	for z in COARSE_Z+2*MARGIN+1:
		var row:=PackedFloat64Array()
		row.resize(COARSE_X+2*MARGIN+1)
		held.append(row)
	var cell:=Vector2(WORLD_W/COARSE_X,WORLD_H/COARSE_Z)
	var origin:=-Vector2(WORLD_W,WORLD_H)*.5-cell*MARGIN
	var strips:=channels.map(func(line): return [line,32.0])
	for entry in road_lines: strips.append([entry[1],10.0])
	for strip in strips:
		var line:PackedVector2Array=strip[0]
		var side:Vector2=Vector2.ONE*strip[1]
		for i in line.size()-1:
			var count:=ceili(line[i].distance_to(line[i+1])/20)
			for j in count+1:
				var p:=line[i].lerp(line[i+1],float(j)/count)-origin
				var low:=Vector2i(((p-side)/cell).floor())
				var high:=Vector2i(((p+side)/cell).floor())+Vector2i.ONE
				for z in range(maxi(0,low.y),mini(held.size()-1,high.y)+1):
					for x in range(maxi(0,low.x),mini(COARSE_X+2*MARGIN,high.x)+1): held[z][x]=1.0
	var sites:=[]
	for t in Towns.TOWNS: sites.append([Vector2(t[4],t[5]),Vector2.ONE*(TIER_FOOTPRINT[t[2]]*.5+150)])
	for station in WAYSTATIONS: sites.append([station[0],Vector2.ONE*195])
	for lake in LAKES: sites.append([lake[0],Vector2(1980,1450)])
	for site in sites:
		var low:=Vector2i(((site[0]-site[1]-origin)/cell).floor())
		var high:=Vector2i(((site[0]+site[1]-origin)/cell).ceil())
		for z in range(maxi(0,low.y),mini(held.size()-1,high.y)+1):
			for x in range(maxi(0,low.x),mini(COARSE_X+2*MARGIN,high.x)+1):
				if ((origin+Vector2(x,z)*cell-site[0])/site[1]).length()<1: held[z][x]=1.0
	return held

## A road may cut the slope beside it, but not the mountain behind. The cut
## fades out between CUT_NEAR and CUT_FAR squares away from anything held.
const CUT_NEAR := 1.5
const CUT_FAR := 8.0
const VALLEY_SQUARES := 12.0

func _restore_hills(heights:Array,before:Array,held:Array) -> Array:
	var away:=[]
	var level:=[]   # height of the nearest held point
	for z in held.size():
		var squares:=PackedFloat64Array()
		for h in held[z]: squares.append(0.0 if h>0 else 99.0)
		away.append(squares)
		level.append(heights[z].duplicate())
	# Distance in squares, swept once from each corner.
	var last_z:=away.size()-1
	var last_x:int=away[0].size()-1
	for sweep in 2:
		var back:=1 if sweep==0 else -1
		for row in range(1,last_z+1):
			var z:=row if sweep==0 else last_z-row
			for col in range(1,last_x):
				var x:=col if sweep==0 else last_x-col
				for side in [Vector2i(-back,0),Vector2i(0,-back),Vector2i(-1,-back),Vector2i(1,-back)]:
					var far:float=away[z+side.y][x+side.x]+(1.4 if side.x!=0 and side.y!=0 else 1.0)
					if far>=away[z][x]: continue
					away[z][x]=far
					level[z][x]=level[z+side.y][x+side.x]
	for z in last_z+1:
		for x in last_x+1:
			var d:float=away[z][x]
			if d<=0: continue
			var h:float=heights[z][x]
			if h<before[z][x]: h=lerpf(h,before[z][x],smoothstep(CUT_NEAR,CUT_FAR,d))
			# A round valley: gentle beside the road, steeper further up.
			if d<VALLEY_SQUARES: h=minf(h,level[z][x]+WORLD_W/COARSE_X*(.16*d+.05*d*d))
			heights[z][x]=h
	return away

## Rounds off hard folds and ridges. Held points stay, and pull their
## neighbours less the further away those are.
func _soften(rows:Array,firm:Array,passes:int) -> Array:
	for step in passes:
		var next:=[]
		next.resize(rows.size())
		_on_all_cores(_soften_row.bind(rows,firm,next),rows.size())
		rows=next
	return rows

func _soften_row(z:int,rows:Array,firm:Array,next:Array) -> void:
	var row:PackedFloat64Array=rows[z].duplicate()
	if z>0 and z<rows.size()-1:
		var up:PackedFloat64Array=rows[z-1]
		var own:PackedFloat64Array=rows[z]
		var down:PackedFloat64Array=rows[z+1]
		var fixed:PackedFloat64Array=firm[z]
		for x in range(1,row.size()-1):
			if fixed[x]>=1: continue
			var mean:=(up[x-1]+up[x+1]+down[x-1]+down[x+1]+2*(up[x]+down[x]+own[x-1]+own[x+1])+4*own[x])/16
			row[x]=lerpf(mean,own[x],fixed[x])
	next[z]=row

## Mountains with a real top: centre, height, radius. Each centre is the middle
## of a ground square, so shrines stand on a small level top. The markers in
## places.gd are the same spots, but Celestial Peak's is halfway up its stairs.
const SUMMITS := [
	[Vector2(1434.7,2273.4),1000.0,1100.0],     # Celestial Peak
	[Vector2(753.8,-2695.3),560.0,520.0],      # Mount Song
	[Vector2(-3525.9,5882.8),950.0,640.0],     # Hundred Thousand Peaks
	[Vector2(-6881.5,3726.6),910.0,800.0],     # Rim Mountains
]
const TERRACE := 65.0   # metres of rounded ground on top

## Raises the ground towards each summit, steeper near the top, and leaves
## roads, towns and rivers as they are.
func _raise_summits(fine:Array,away:Array) -> void:
	var step:=Vector2(WORLD_W/GRID_X,WORLD_H/GRID_Z)
	var origin:=-Vector2(WORLD_W,WORLD_H)*.5-step*MARGIN*FINE
	for summit in SUMMITS:
		var middle:Vector2i=Vector2i(((summit[0]-origin)/step).round())
		var lift:float=summit[1]-fine[middle.y][middle.x]
		var reach:Vector2i=Vector2i((Vector2.ONE*summit[2]/step).ceil())
		for z in range(middle.y-reach.y,middle.y+reach.y+1):
			for x in range(middle.x-reach.x,middle.x+reach.x+1):
				var distance:float=(origin+Vector2(x,z)*step).distance_to(summit[0])
				var part:float=(sqrt(distance*distance+TERRACE*TERRACE)-TERRACE)/(summit[2]-TERRACE)
				if part>=1: continue
				var i:int=x/FINE
				var j:int=z/FINE
				var u:=float(x)/FINE-i
				var v:=float(z)/FINE-j
				var free:float=lerpf(lerpf(away[j][i],away[j][i+1],u),lerpf(away[j+1][i],away[j+1][i+1],u),v)
				fine[z][x]+=lift*pow(1-part,2)*smoothstep(0,2.5,free)
		var corner:=Vector2i(((summit[0]-origin)/step).floor())
		for offset in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.ONE]: fine[corner.y+offset.y][corner.x+offset.x]=summit[1]

## One row of the finished ground: a smooth curve through the coarse points,
## and the straight triangles between them wherever a point is held.
func _refine_row(gz:int,coarse:Array,held:Array,fine:Array,firm:Array) -> void:
	var last_x:=COARSE_X+2*MARGIN
	var last_z:=COARSE_Z+2*MARGIN
	var j:=mini(gz/FINE,last_z-1)
	var v:=float(gz)/FINE-j
	var r0:PackedFloat64Array=coarse[maxi(j-1,0)]
	var r1:PackedFloat64Array=coarse[j]
	var r2:PackedFloat64Array=coarse[j+1]
	var r3:PackedFloat64Array=coarse[mini(j+2,last_z)]
	var hold_1:PackedFloat64Array=held[j]
	var hold_2:PackedFloat64Array=held[j+1]
	var across:=PackedFloat64Array()
	for x in last_x+1: across.append(cubic_interpolate(r1[x],r2[x],r0[x],r3[x],v))
	var row:=PackedFloat64Array()
	var holds:=PackedFloat64Array()
	for gx in TERRAIN_X+1:
		var i:=mini(gx/FINE,last_x-1)
		var u:=float(gx)/FINE-i
		var curve:=cubic_interpolate(across[i],across[i+1],across[maxi(i-1,0)],across[mini(i+2,last_x)],u)
		var a:=r1[i]
		var b:=r1[i+1]
		var c:=r2[i]
		var d:=r2[i+1]
		var flat:=a+(b-a)*u+(c-a)*v if u+v<=1.0 else d+(c-d)*(1-u)+(b-d)*(1-v)
		var hold:=lerpf(lerpf(hold_1[i],hold_1[i+1],u),lerpf(hold_2[i],hold_2[i+1],u),v)
		row.append(lerpf(curve,flat,hold))
		holds.append(hold)
	fine[gz]=row
	firm[gz]=holds

func _calculate_terrain() -> Array:
	var heights := []
	heights.resize(COARSE_Z+2*MARGIN+1)
	_on_all_cores(_height_row.bind(heights),heights.size())
	for gz in range(MARGIN,COARSE_Z+MARGIN+1):
		surface_rows.append(heights[gz].slice(MARGIN,MARGIN+COARSE_X+1))
	road_lines=_plan_roads()
	var before := heights.map(func(row): return row.duplicate())
	_grade_corridors(heights)
	var held := _held_points()
	var away := _restore_hills(heights,before,held)
	heights=_soften(heights,held,4)
	var fine := []
	fine.resize(TERRAIN_Z+1)
	var firm := []
	firm.resize(TERRAIN_Z+1)
	_on_all_cores(_refine_row.bind(heights,held,fine,firm),TERRAIN_Z+1)
	fine=_soften(fine,firm,2)
	_raise_summits(fine,away)
	# Level the vertices supporting the wetland pools before baking the mesh.
	for c in [Habitat.MARSH,Habitat.SPA]:
		var grid:=Vector2(WORLD_W/GRID_X,WORLD_H/GRID_Z)
		var pool:Vector2=c/grid+Vector2(TERRAIN_X,TERRAIN_Z)*.5
		var level:float=fine[roundi(pool.y)][roundi(pool.x)]
		for z in range(floori(pool.y)-4,ceili(pool.y)+5):
			for x in range(floori(pool.x)-4,ceili(pool.x)+5):
				var radius:=((Vector2(x,z)-pool)*grid).length()
				fine[z][x]=lerpf(level,fine[z][x],smoothstep(102,120,radius))
	heights=fine
	surface_rows.clear()
	for gz in range(MARGIN*FINE,GRID_Z+MARGIN*FINE+1):
		surface_rows.append(heights[gz].slice(MARGIN*FINE,MARGIN*FINE+GRID_X+1))
	ground_x=GRID_X
	ground_z=GRID_Z
	var rows := []
	rows.resize(TERRAIN_Z+1)
	_on_all_cores(_shade_row.bind(heights,rows),TERRAIN_Z+1)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	for row in rows:
		verts.append_array(row[0])
		normals.append_array(row[1])
		colours.append_array(row[2])
	var indices := PackedInt32Array()
	indices.resize(TERRAIN_X*TERRAIN_Z*6)
	var at := 0
	for gz in TERRAIN_Z:
		for gx in TERRAIN_X:
			var a := gz * (TERRAIN_X + 1) + gx
			var c := a + TERRAIN_X + 1
			for corner in [a, a+1, c, a+1, c+1, c]:
				indices[at]=corner
				at+=1
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays

func _build_terrain() -> void:
	_prepare_towns()
	town_links=_road_pairs()
	if saved_world.is_empty():
		saved_world={"mesh":_calculate_terrain(),"rows":surface_rows,"towns":town_height,"stations":station_height,"levels":water_levels}
	else:
		surface_rows=saved_world.rows
		ground_x=GRID_X
		ground_z=GRID_Z
	var arrays:Array = saved_world.mesh
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.name = "FrontierTerrain"
	mi.mesh = mesh
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/terrain.gdshader")
	mi.material_override = m
	world.add_child(mi)

func _build_sea() -> void:
	var sea := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(7600, WORLD_H + 3600)
	sea.mesh = plane
	sea.position = Vector3(10400, 1.5, 0)
	var m := _mat(Color(0.10, 0.26, 0.38, 0.92))
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sea.material_override = m
	world.add_child(sea)

# -------------------------------------------------------- roads/bridges ---

var exits:Array=[]
var gate_sites:Array=[]
const MIN_JUNCTION := PI/6.0

func _clear_angle(index:int,dir:Vector2) -> bool:
	for other in exits[index]:
		if absf(dir.angle_to(other))<MIN_JUNCTION: return false
	return true

func _road_pairs() -> Array:
	# Build a connected backbone first, then add non-crossing local loops.
	var points:=PackedVector2Array()
	var radii:=PackedFloat32Array()
	var components:=[]
	var candidates:=[]
	var pairs:=[]
	for t in Towns.TOWNS:
		var i:=points.size()
		points.append(Vector2(t[4],t[5]))
		radii.append(TIER_FOOTPRINT[t[2]]*.5)
		components.append(i)
		exits.append([])
		for j in i:
			candidates.append([points[i].distance_to(points[j]),i,j])
	candidates.sort()
	for loops in [false,true]:
		for item in candidates:
			if pairs.size()>=235 or (loops and item[0]>2200): break
			var i:int=item[1]
			var j:int=item[2]
			if not loops and components[i]==components[j]: continue
			var a:=points[i]
			var b:=points[j]
			var dir:=a.direction_to(b)
			if not _clear_angle(i,dir) or not _clear_angle(j,-dir): continue
			var gate_a:=a+dir*radii[i]
			var gate_b:=b-dir*radii[j]
			if _river_distance(gate_a.x,gate_a.y)<35 or _river_distance(gate_b.x,gate_b.y)<35: continue
			var valid:=true
			for k in points.size():
				if k==i or k==j: continue
				if points[k].distance_to(Geometry2D.get_closest_point_to_segment(points[k],a,b))<radii[k]+18:
					valid=false
					break
			if not valid: continue
			for edge in pairs:
				if i in edge or j in edge: continue
				if Geometry2D.segment_intersects_segment(a,b,points[edge[0]],points[edge[1]])!=null:
					valid=false
					break
			if not valid: continue
			pairs.append([i,j])
			exits[i].append(dir)
			exits[j].append(-dir)
			var old:int=components[j]
			for k in components.size():
				if components[k]==old: components[k]=components[i]
			if not loops and pairs.size()==points.size()-1: break
	return pairs

var roads: Array = []        # straight pieces, as [from, to]
var planned_roads: Array = []   # while planning, the pieces already decided
var road_lines: Array = []   # [town pair, points from square to square]
var bridge_sites: Array = []
var road_cells := {}
var town_links := []


# Straight roads steeper than this look for a gentler way round.
const MAX_GRADE := .30
const ROUTE_STEP := 70.0
const ROUTE_MARGIN := 9   # extra search cells around the two gates
const ROUTE_MOVES := [Vector2i(1,0),Vector2i(1,1),Vector2i(1,-1),Vector2i(2,1),Vector2i(2,-1)]

func road_grade(a:Vector2,b:Vector2) -> float:
	var n := maxi(1,ceili(a.distance_to(b)/35))
	var last := height_at(a.x,a.y)
	var steepest := 0.0
	for i in range(1,n+1):
		var p := a.lerp(b,float(i)/n)
		var h := height_at(p.x,p.y)
		steepest=maxf(steepest,absf(h-last)*n/a.distance_to(b))
		last=h
	return steepest

## Finds a gentle path between two gates. Leaves both towns straight through
## their gates and never crosses a road that is already laid.
func _route(pair:Array) -> PackedVector2Array:
	var ta:Array = Towns.TOWNS[pair[0]]
	var tb:Array = Towns.TOWNS[pair[1]]
	var a := Vector2(ta[4],ta[5])
	var b := Vector2(tb[4],tb[5])
	var straight := PackedVector2Array([a,b])
	if road_grade(a,b)<=MAX_GRADE: return straight
	var dir := a.direction_to(b)
	var start:Vector2 = a+dir*(TIER_FOOTPRINT[ta[2]]*.5+30)
	var goal:Vector2 = b-dir*(TIER_FOOTPRINT[tb[2]]*.5+30)
	var side := dir.orthogonal()
	var columns := ceili(start.distance_to(goal)/ROUTE_STEP)
	if columns<2: return straight
	var stride:float = start.distance_to(goal)/columns
	var target := Vector2i(columns,0)
	var walls := _obstacles(a,b)
	var best := {Vector2i.ZERO:0.0}
	var came := {}
	var closed := {}
	var spots := {}   # cell -> [position, height, blocked, near water]
	var queue := [[0.0,0,Vector2i.ZERO]]
	var order := 0
	while not queue.is_empty():
		var cell:Vector2i = _pop(queue)[2]
		if closed.has(cell): continue
		closed[cell]=true
		if cell==target: break
		var here:Array = _route_spot(cell,start,dir,side,stride,walls,spots,target)
		for move in ROUTE_MOVES:
			var next:Vector2i = cell+move
			if closed.has(next): continue
			if next.x>columns or absi(next.y)>ROUTE_MARGIN+columns/2: continue
			var there:Array = _route_spot(next,start,dir,side,stride,walls,spots,target)
			if there[2]: continue
			var length:float = here[0].distance_to(there[0])
			var middle:Vector2 = (here[0]+there[0])*.5
			var h := height_at(middle.x,middle.y)
			var grade := maxf(absf(h-here[1]),absf(there[1]-h))*2/length
			var price := length*(1+pow(minf(grade,.85)/.22,2)+(2.5 if there[3] else 0.0))
			if came.has(cell):
				var before:Vector2i = cell-came[cell]
				price+=length*2.5*pow(Vector2(before).angle_to(Vector2(move)),2)
			var total:float = best[cell]+price
			if total>=best.get(next,INF): continue
			var crossed := false
			for wall in walls[1]:
				if Geometry2D.segment_intersects_segment(here[0],there[0],wall[0],wall[1])!=null:
					crossed=true
					break
			if crossed: continue
			best[next]=total
			came[next]=cell
			order+=1
			_push(queue,[total+there[0].distance_to(goal),order,next])
	if not came.has(target): return straight
	var points := PackedVector2Array([b,goal])
	var step:Vector2i = came[target]
	while step!=Vector2i.ZERO:
		points.append(spots[step][0])
		step=came[step]
	points.append(start)
	points.append(a)
	points.reverse()
	var line := _smooth(points)
	# Keep the straight road where winding would not help.
	return line if _line_grade(line)<_line_grade(straight)*.85 else straight

func _line_grade(line:PackedVector2Array) -> float:
	var steepest := 0.0
	for i in line.size()-1: steepest=maxf(steepest,road_grade(line[i],line[i+1]))
	return steepest

func _obstacles(a:Vector2,b:Vector2) -> Array:
	var centre := (a+b)*.5
	var reach := a.distance_to(b)*.8+900
	var circles := []
	for t in Towns.TOWNS:
		var c := Vector2(t[4],t[5])
		if c.distance_to(centre)<reach: circles.append([c,float(TIER_FOOTPRINT[t[2]])*.5+27])
	for station in WAYSTATIONS: circles.append([station[0],85.0])
	var lines := []
	for edge in planned_roads:
		# Roads that share a town start at its square, away from this search.
		if Geometry2D.get_closest_point_to_segment(centre,edge[0],edge[1]).distance_to(centre)<reach: lines.append(edge)
	return [circles,lines]

func _route_spot(cell:Vector2i,start:Vector2,dir:Vector2,side:Vector2,stride:float,walls:Array,spots:Dictionary,target:Vector2i) -> Array:
	if spots.has(cell): return spots[cell]
	var p := start+dir*cell.x*stride+side*cell.y*stride
	var blocked := absf(p.x)>WORLD_W*.5-60 or absf(p.y)>WORLD_H*.5-60
	if cell!=Vector2i.ZERO and cell!=target:
		for circle in walls[0]:
			if p.distance_to(circle[0])<circle[1]: blocked=true
		var lake:Array = LAKES[_lake_index(p.x,p.y)]
		if ((p-Vector2(lake[0]))/Vector2(1450,970)).length()<1: blocked=true
		for wall in walls[1]:
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p,wall[0],wall[1]))<14: blocked=true
	spots[cell]=[p,height_at(p.x,p.y),blocked,_river_distance(p.x,p.y)<45]
	return spots[cell]

# Repeated corner cutting leaves the gate centre lines straight through
# the walls. Keep a short tangent beyond the gate on each end.
func _smooth(points:PackedVector2Array) -> PackedVector2Array:
	var line:=points
	for pass_index in 3:
		var next:=PackedVector2Array([line[0]])
		for i in range(1,line.size()-1):
			var p:=line[i]
			var incoming:=p.distance_to(line[i-1])*.25
			var outgoing:=p.distance_to(line[i+1])*.25
			if i==1: incoming=12.0/pow(2,pass_index)
			if i==line.size()-2: outgoing=12.0/pow(2,pass_index)
			next.append(p.move_toward(line[i-1],incoming))
			next.append(p.move_toward(line[i+1],outgoing))
		next.append(line[-1])
		line=next
	return line

# Small binary heap; sorting the whole queue each step is far too slow.
func _push(heap:Array,item:Array):
	heap.append(item)
	var i := heap.size()-1
	while i>0:
		var up := (i-1)>>1
		if heap[up][0]<=heap[i][0]: break
		var swap:Array = heap[up]
		heap[up]=heap[i]
		heap[i]=swap
		i=up

func _pop(heap:Array) -> Array:
	var top:Array = heap[0]
	var last:Array = heap.pop_back()
	if heap.is_empty(): return top
	heap[0]=last
	var i := 0
	while true:
		var child := i*2+1
		if child>=heap.size(): break
		if child+1<heap.size() and heap[child+1][0]<heap[child][0]: child+=1
		if heap[i][0]<=heap[child][0]: break
		var swap:Array = heap[child]
		heap[child]=heap[i]
		heap[i]=swap
		i=child
	return top

func _water_crossing(a:Vector2,b:Vector2) -> Variant:
	var middle := (a+b)*.5
	for segment in river_cells.get(Vector2i((middle/256).floor()),[]):
		var hit:Variant = Geometry2D.segment_intersects_segment(a,b,segment[0],segment[1])
		if hit!=null: return hit
	return null

func road_distance(p:Vector2) -> float:
	var best := INF
	var key := Vector2i(floori(p.x/128),floori(p.y/128))
	for edge in road_cells.get(key,[]):
		best = minf(best,p.distance_to(Geometry2D.get_closest_point_to_segment(p,edge[0],edge[1])))
	return best

# Clip each ribbon to the terrain grid. Every resulting triangle sits on
# exactly one ground face, even when crossing a steep valley.
func _ribbon(st:SurfaceTool, a:Vector2,b:Vector2,width:float,lift:float,left:=Vector2.ZERO,right:=Vector2.ZERO):
	var tangent := (b-a).normalized()
	var side := Vector2(-tangent.y,tangent.x)*width*.5
	if left==Vector2.ZERO: left=side
	if right==Vector2.ZERO: right=side
	var grid := Vector2(WORLD_W/GRID_X,WORLD_H/GRID_Z)
	var origin := Vector2(-WORLD_W,-WORLD_H)*.5
	var steps := ceili(a.distance_to(b)/100)
	for j in steps:
		var p := a.lerp(b,float(j)/steps)
		var q := a.lerp(b,float(j+1)/steps)
		var start_side:=left.lerp(right,float(j)/steps)
		var end_side:=left.lerp(right,float(j+1)/steps)
		var reach:=start_side.abs().max(end_side.abs())
		var strip := PackedVector2Array([p-start_side,q-end_side,q+end_side,p+start_side])
		var low := ((p.min(q)-reach-origin)/grid).floor()
		var high := ((p.max(q)+reach-origin)/grid).floor()
		for x in range(maxi(0,int(low.x)),mini(GRID_X,int(high.x)+1)):
			for z in range(maxi(0,int(low.y)),mini(GRID_Z,int(high.y)+1)):
				var u := origin+Vector2(x,z)*grid
				var v := u+Vector2(grid.x,0)
				var w := u+Vector2(0,grid.y)
				for tri in [PackedVector2Array([u,v,w]),PackedVector2Array([v,u+grid,w])]:
					for poly in Geometry2D.intersect_polygons(strip,tri):
						for i in range(1,poly.size()-1):
							for point in [poly[0],poly[i],poly[i+1]]:
								var pos:Vector2 = point
								st.set_normal(Vector3.UP)
								st.set_uv(Vector2((pos-a).dot(tangent)/5.0,(pos-a).dot(side.normalized())/5.0))
								st.add_vertex(Vector3(pos.x,height_at(pos.x,pos.y)+lift,pos.y))

## Works out the course of every road, as [town pair, points].
func _plan_roads() -> Array:
	# Gentle roads first, so the winding ones can find a way between them.
	var order := []
	for pair in town_links:
		var ta:Array = Towns.TOWNS[pair[0]]
		var tb:Array = Towns.TOWNS[pair[1]]
		var steepness := road_grade(Vector2(ta[4],ta[5]),Vector2(tb[4],tb[5]))
		order.append([steepness if steepness>MAX_GRADE else 0.0,order.size(),pair])
	order.sort()
	var lines := []
	planned_roads = []
	for entry in order:
		var line := _route(entry[2])
		if line.size()>2:
			var valid:=true
			for k in line.size()-1:
				if _water_crossing(line[k],line[k+1])!=null:
					valid=false
					break
			if not valid: line=PackedVector2Array([line[0],line[-1]])
		lines.append([entry[2],line])
		for k in line.size()-1: planned_roads.append([line[k],line[k+1]])
	return lines

# A shared cross section at each bend keeps both banks continuous.
const RAPIDS := .10   # a drop of 10 m in 100 m gives the fastest water
const RAPIDS_SPEED := 4.5

## How fast the water runs at each point: 1 on level ground, more downhill.
func _water_speeds(line:PackedVector2Array,flow:float) -> PackedFloat32Array:
	var speeds:=PackedFloat32Array()
	for j in line.size():
		var a:=line[maxi(0,j-2)]
		var b:=line[mini(line.size()-1,j+2)]
		var drop:=(height_at(a.x,a.y)-height_at(b.x,b.y))*flow/maxf(1,a.distance_to(b))
		speeds.append(lerpf(1,RAPIDS_SPEED,clampf(drop/RAPIDS,0,1)))
	# Water speeds up and calms down over some distance.
	for step in 2:
		var before:=speeds.duplicate()
		for j in range(1,speeds.size()-1): speeds[j]=(before[j-1]+before[j]*2+before[j+1])*.25
	return speeds

func _water_strip(st:SurfaceTool,index:int):
	var line:PackedVector2Array=channels[index]
	var levels:PackedFloat32Array=water_levels[index]
	var flow:=1.0 if levels[0]>=levels[-1] else -1.0
	var grid:=Vector2(WORLD_W/GRID_X,WORLD_H/GRID_Z)
	var origin:=Vector2(-WORLD_W,-WORLD_H)*.5
	var sections:=[]
	var length:=0.0
	var speeds:=_water_speeds(line,flow)
	var drift:=0.0   # how long the water has been under way, so fast parts stretch
	for j in line.size():
		var p:=line[j]
		if j>0:
			length+=p.distance_to(line[j-1])
			drift+=p.distance_to(line[j-1])*2/(speeds[j]+speeds[j-1])
		var dir:=line[maxi(0,j-1)].direction_to(line[mini(j+1,line.size()-1)])
		var half_width:float=(23.0 if index<8 else 13.0)+1.55*sin(length*.022+index)+.65*sin(length*.053)
		var side:=dir.orthogonal()*(half_width+1.8)
		sections.append([p,dir,side,drift*flow,half_width,speeds[j]])
	for j in sections.size()-1:
		var a:Array=sections[j]
		var b:Array=sections[j+1]
		var strip:=PackedVector2Array([a[0]-a[2],b[0]-b[2],b[0]+b[2],a[0]+a[2]])
		var bounds:=Rect2(strip[0],Vector2.ZERO)
		for p in strip: bounds=bounds.expand(p)
		var low:=((bounds.position-origin)/grid).floor()
		var high:=((bounds.end-origin)/grid).floor()
		for x in range(maxi(0,int(low.x)),mini(GRID_X,int(high.x)+1)):
			for z in range(maxi(0,int(low.y)),mini(GRID_Z,int(high.y)+1)):
				var u:=origin+Vector2(x,z)*grid
				var v:=u+Vector2(grid.x,0)
				var w:=u+Vector2(0,grid.y)
				for tri in [PackedVector2Array([u,v,w]),PackedVector2Array([v,u+grid,w])]:
					for poly in Geometry2D.intersect_polygons(strip,tri):
						for k in range(1,poly.size()-1):
							for p in [poly[0],poly[k],poly[k+1]]:
								var da:float=absf((p-a[0]).dot(a[1]))
								var db:float=absf((p-b[0]).dot(b[1]))
								var t:=da/maxf(.0001,da+db)
								var center:Vector2=a[0].lerp(b[0],t)
								var normal:Vector2=a[1].lerp(b[1],t).normalized().orthogonal()
								st.set_normal(Vector3.UP)
								st.set_uv(Vector2(lerpf(a[3],b[3],t),(p-center).dot(normal)))
								st.set_uv2(Vector2(lerpf(a[4],b[4],t),lerpf(a[5],b[5],t)))
								st.add_vertex(Vector3(p.x,height_at(p.x,p.y)+.025+index*.00045,p.y))

func _build_roads_and_bridges():
	var path := SurfaceTool.new()
	var river := SurfaceTool.new()
	var squares := SurfaceTool.new()
	squares.begin(Mesh.PRIMITIVE_TRIANGLES)
	path.begin(Mesh.PRIMITIVE_TRIANGLES)
	river.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in channels.size(): _water_strip(river,i)
	if not saved_world.has("lines"): saved_world["lines"]=road_lines
	road_lines = saved_world.lines
	for entry in road_lines:
		var pair:Array = entry[0]
		var line:PackedVector2Array = entry[1]
		var width := 8.0 if Towns.TOWNS[pair[0]][2] in ["main","big"] else 5.0
		# Use the same edge on both sides of each bend so the road
		# cannot overlap itself or expose a wedge of grass.
		var edge:=line[0].direction_to(line[1]).orthogonal()*(width*.5)
		for k in line.size()-1:
			var normal:=line[k].direction_to(line[k+1]).orthogonal()
			var join:=normal
			if k+2<line.size():
				join=(normal+line[k+1].direction_to(line[k+2]).orthogonal()).normalized()
			var next_edge:=join*(width*.5/maxf(.75,join.dot(normal)))
			_lay_road(path,line[k],line[k+1],width,edge,next_edge)
			edge=next_edge
	for t in Towns.TOWNS:
		var center := Vector2(t[4],t[5])
		_ribbon(squares,center-Vector2(22,0),center+Vector2(22,0),44,PLAZA_LIFT)
	for tool in [path,river,squares]:
		var mi := MeshInstance3D.new()
		mi.mesh=tool.commit()
		if tool==river:
			mi.name="RiverSurface"
			var water:=ShaderMaterial.new()
			water.shader=preload("res://scripts/river.gdshader")
			mi.material_override=water
			mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			world.add_child(mi)
			continue
		var mat := _mat(Color.WHITE)
		if tool==path: mat.albedo_texture=preload("res://assets/ground/packed_earth.png")
		if tool==squares: mat.albedo_texture=preload("res://assets/ground/stone.png")
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		mi.material_override=mat
		world.add_child(mi)

func _lay_road(path:SurfaceTool,a:Vector2,b:Vector2,width:float,start_edge:Vector2,end_edge:Vector2):
	var edge := [a,b,width*.5]
	roads.append([a,b])
	var steps := ceili(a.distance_to(b)/64)
	for j in steps+1:
		var p := a.lerp(b,float(j)/steps)
		var key := Vector2i(floori(p.x/128),floori(p.y/128))
		for dx in range(-1,2):
			for dz in range(-1,2):
				var cell := key+Vector2i(dx,dz)
				if not road_cells.has(cell): road_cells[cell]=[]
				var bucket:Array = road_cells[cell]
				if bucket.is_empty() or bucket.back()!=edge: bucket.append(edge)
	_ribbon(path,a,b,width,ROAD_LIFT,start_edge,end_edge)
	var reach := Rect2(a,Vector2.ZERO).expand(b)
	for piece in _river_pieces():
		if not reach.intersects(piece[0],true): continue
		var i:int = piece[1]
		for j in range(piece[2],piece[3]):
			var hit = Geometry2D.segment_intersects_segment(a,b,channels[i][j],channels[i][j+1])
			if hit!=null:
				if not bridge_sites.is_empty() and bridge_sites[-1][0].distance_to(hit)<8: continue
				_bridge(hit,(b-a).normalized())

var river_pieces := []

## Rivers in short runs with their bounds: [bounds, channel, first, end].
func _river_pieces() -> Array:
	if river_pieces.is_empty():
		for i in channels.size():
			for first in range(0,channels[i].size()-1,12):
				var end := mini(first+12,channels[i].size()-1)
				var bounds := Rect2(channels[i][first],Vector2.ZERO)
				for j in range(first+1,end+1): bounds=bounds.expand(channels[i][j])
				river_pieces.append([bounds,i,first,end])
	return river_pieces

func _bridge(center:Vector2,dir:Vector2):
	var side := Vector2(-dir.y,dir.x)
	var levels := PackedFloat32Array()
	for i in 13:
		var pos := center+dir*(i-6)*5
		levels.append(height_at(pos.x,pos.y)+ROAD_LIFT+sin(PI*i/12.0)*2.6)
	bridge_sites.append([center,dir,levels])
	for j in 12:
		var p := center+dir*(j-5.5)*5
		var dy := levels[j+1]-levels[j]
		var y := (levels[j]+levels[j+1])*.5
		var basis := Basis(Vector3.UP,atan2(dir.x,dir.y))*Basis(Vector3.RIGHT,-atan2(dy,5))
		var length := sqrt(25+dy*dy)
		_add("deck",0,0,Transform3D(basis.scaled_local(Vector3(8.7,.55,length+.04)),Vector3(p.x,y-.275,p.y)))
		for sign_value in [-1,1]:
			var q:Vector2 = p+side*4.08*sign_value
			_add("rail",0,0,Transform3D(basis.scaled_local(Vector3(.23,.22,length+.1)),Vector3(q.x,y+1.12,q.y)))
			_add("pier",0,0,Transform3D(Basis.from_scale(Vector3(.42,6,.42)),Vector3(q.x,y-1.6,q.y)))

const ROAD_LIFT:=.045
const PLAZA_LIFT:=.06

func walk_height(x:float,z:float) -> float:
	var p := Vector2(x,z)
	var y := height_at(x,z)
	var lake:Array=LAKES[_lake_index(x,z)]
	if ((p-Vector2(lake[0]))/Vector2(1400,920)).length()<1:
		y=maxf(y,lake[1])
	var lift:=0.0
	for edge in road_cells.get(Vector2i((p/128).floor()),[]):
		var distance:=p.distance_to(Geometry2D.get_closest_point_to_segment(p,edge[0],edge[1]))
		lift=maxf(lift,ROAD_LIFT*(1.0-smoothstep(edge[2]-1.1,edge[2]+.65,distance)))
	var cell := Vector2i(floori(x/900),floori(z/900))
	for dx in range(-1,2):
		for dz in range(-1,2):
			for i in town_bucket.get(cell+Vector2i(dx,dz),[]):
				var t:Array = Towns.TOWNS[i]
				var v := (p-Vector2(t[4],t[5])).abs()
				lift=maxf(lift,PLAZA_LIFT*(1.0-smoothstep(21,23,maxf(v.x,v.y))))
	y+=lift
	for path in pilgrim_paths:
		var d:Vector2=p-path[0]
		var u:float=d.dot(path[1])/path[2]
		if absf(d.x)<=2.22 and u>=-.5 and u<=96.5:
			u=clampf(u,0,96)
			var i:=mini(95,floori(u))
			y=maxf(y,lerpf(path[3][i],path[3][i+1],u-i))
	for ti in ports:
		var pose:Transform3D=ports[ti]
		if absf(x-pose.origin.x)>18 or absf(z-pose.origin.z)>18: continue
		var local:=pose.affine_inverse()*Vector3(x,y,z)
		var half:=10 if Towns.TOWNS[ti][2] in ["main","big"] else 7
		if absf(local.x)<=half and local.z>=-2 and local.z<=10:
			y=maxf(y,pose.origin.y+.48)
		elif absf(local.x)<=2 and local.z>=-3 and local.z< -2:
			y=maxf(y,pose.origin.y+.21)
	for bridge in bridge_sites:
		var d:Vector2 = p-bridge[0]
		var along := d.dot(bridge[1])
		if absf(along)<30 and absf(d.cross(bridge[1]))<4.35:
			var u := clampf(along/5+6,0,11.9999)
			y=maxf(y,lerpf(bridge[2][int(u)],bridge[2][int(u)+1],u-floorf(u)))
	return habitats.floor_at(p,y)

# ---------------------------------------------------------------- towns ---

# How far away things are still drawn, in metres.
const SEE_FAR := WORLD_W*.25   # buildings, walls and trees: a quarter of the map's longer side
const SEE_DETAIL := 1250.0     # full houses and walls, simple shapes beyond
const SEE_ROCKS := 2500.0      # smaller than a pixel beyond this
const SEE_GRASS := 600.0

## Sorts things into squares, so each square can be hidden by distance and
## when it is behind the camera. The distance counts from its middle.
func _squares(poses:Array,wide:float) -> Array:
	var cells := {}
	for pose in poses:
		var cell := Vector2i(floori(pose.origin.x/wide),floori(pose.origin.z/wide))
		if not cells.has(cell): cells[cell]=[]
		cells[cell].append(pose)
	return cells.values()

func _multimesh(mesh: Mesh, material: Material, transforms: Array, colours: Array, cutoff := 0.0, start := 0.0) -> void:
	if transforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colours.is_empty()
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
		if mm.use_colors: mm.set_instance_color(i, colours[i])
	if material is StandardMaterial3D:
		# Per-instance colours only reach the shader as vertex colour.
		(material as StandardMaterial3D).vertex_color_use_as_albedo = true
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = material
	mmi.visibility_range_end = cutoff
	mmi.visibility_range_begin = start
	world.add_child(mmi)

# ------------------------------------------------------------ collision ---

const PLAYER_RADIUS := 0.4
const SOLID_CELL := 16.0
var solids := {}   # Vector2i cell -> Array of [centre, x axis, half size, top]

## Registers a mesh-space box as a solid footprint on the ground plane.
func _solid(pose:Transform3D, box:AABB):
	var centre := pose*box.get_center()
	var x := Vector2(pose.basis.x.x,pose.basis.x.z)
	var z := Vector2(pose.basis.z.x,pose.basis.z.z)
	_block(Vector2(centre.x,centre.z),x.normalized(),Vector2(box.size.x*x.length(),box.size.z*z.length())*.5,(pose*box).end.y)

func _block(centre:Vector2, axis:Vector2, half:Vector2, top := INF):
	if top==INF: top=height_at(centre.x,centre.y)+5
	var entry := [centre,axis,half,top]
	var reach := Vector2.ONE*(half.length()+PLAYER_RADIUS)
	var low := ((centre-reach)/SOLID_CELL).floor()
	var high := ((centre+reach)/SOLID_CELL).floor()
	for x in range(int(low.x),int(high.x)+1):
		for z in range(int(low.y),int(high.y)+1):
			var cell := Vector2i(x,z)
			if not solids.has(cell): solids[cell]=[]
			solids[cell].append(entry)

func _solids_near(p:Vector2) -> Array:
	return solids.get(Vector2i((p/SOLID_CELL).floor()),[])

## How far a circle reaches into the deepest solid. Zero means free ground.
func overlap(p:Vector2) -> float:
	var deepest := 0.0
	for s in _solids_near(p):
		var local := _to_solid(p,s)
		var closest := local.clamp(-s[2],s[2])
		if closest==local:
			var inside:Vector2 = s[2]-local.abs()
			deepest=maxf(deepest,PLAYER_RADIUS+minf(inside.x,inside.y))
		else:
			deepest=maxf(deepest,PLAYER_RADIUS-local.distance_to(closest))
	return deepest

## Whether a point is inside a building, wall or trunk. Used by spells.
func solid_at(pos:Vector3) -> bool:
	var p := Vector2(pos.x,pos.z)
	for s in _solids_near(p):
		if pos.y>s[3]: continue
		var local := _to_solid(p,s).abs()
		if local.x<s[2].x and local.y<s[2].y: return true
	return false

## Every building with its real shape, roof included, for spells and sight.
var models := {}   # Vector2i cell -> Array of [triangles, pose, inverse pose]

func _model(shape:TriangleMesh,box:AABB,pose:Transform3D):
	var area := pose*box
	var entry := [shape,pose,pose.affine_inverse()]
	for x in range(floori(area.position.x/SOLID_CELL),floori(area.end.x/SOLID_CELL)+1):
		for z in range(floori(area.position.z/SOLID_CELL),floori(area.end.z/SOLID_CELL)+1):
			var cell := Vector2i(x,z)
			if not models.has(cell): models[cell]=[]
			models[cell].append(entry)

## The first point where a building stands between two places, or null.
func wall_between(from:Vector3,to:Vector3):
	var parts := maxi(1,ceili(from.distance_to(to)/(SOLID_CELL*.5)))
	for i in parts:
		var a := from.lerp(to,float(i)/parts)
		var b := from.lerp(to,float(i+1)/parts)
		var low := Vector2i(floori(minf(a.x,b.x)/SOLID_CELL),floori(minf(a.z,b.z)/SOLID_CELL))
		var high := Vector2i(floori(maxf(a.x,b.x)/SOLID_CELL),floori(maxf(a.z,b.z)/SOLID_CELL))
		var first = null
		for x in range(low.x,high.x+1):
			for z in range(low.y,high.y+1):
				for model in models.get(Vector2i(x,z),[]):
					var hit:Dictionary = model[0].intersect_segment(model[2]*a,model[2]*b)
					if hit.is_empty(): continue
					var spot:Vector3 = model[1]*hit.position
					if first==null or a.distance_squared_to(spot)<a.distance_squared_to(first): first=spot
		if first!=null: return first
	return null

## Whether nothing but air, trees and people is between two places.
func in_sight(from:Vector3,to:Vector3) -> bool:
	var steps := ceili(from.distance_to(to)/2)
	for i in range(1,steps):
		var p := from.lerp(to,float(i)/steps)
		if p.y<height_at(p.x,p.z): return false
	return wall_between(from,to)==null

func _to_solid(p:Vector2, s:Array) -> Vector2:
	var d:Vector2 = p-s[0]
	return Vector2(d.dot(s[1]),d.dot((s[1] as Vector2).orthogonal()))

## Moves a circle out of every solid. Repeats, since one push can cause another.
func push_out(p:Vector2) -> Vector2:
	for attempt in 6:
		var start := p
		for s in _solids_near(p):
			var local := _to_solid(p,s)
			var half:Vector2 = s[2]
			var closest := local.clamp(-half,half)
			var gap := local.distance_to(closest)
			if gap>=PLAYER_RADIUS: continue
			if gap>.0001:
				local=closest+(local-closest)/gap*PLAYER_RADIUS
			elif half.x-absf(local.x)<half.y-absf(local.y):
				local.x=(half.x+PLAYER_RADIUS)*(1.0 if local.x>=0 else -1.0)
			else:
				local.y=(half.y+PLAYER_RADIUS)*(1.0 if local.y>=0 else -1.0)
			var axis:Vector2 = s[1]
			p=s[0]+axis*local.x+axis.orthogonal()*local.y
		if p.distance_to(start)<.001: break
	return p

## Walks from one point to another in short steps, sliding along solids.
func slide(from:Vector2, to:Vector2) -> Vector2:
	var p := from
	var steps := maxi(1,ceili(from.distance_to(to)/(PLAYER_RADIUS*.5)))
	for i in steps:
		var next := push_out(p+(to-from)/steps)
		# Wedged between two solids: stay put instead of clipping in.
		if overlap(next)>maxf(.01,overlap(p)): break
		p=next
	return p

const Regions = preload("res://assets/biomes/regions.gd")
const Architecture = preload("res://scripts/architecture.gd")
var batches := {}
var lots := {}
var house_counts := []
var model_cache := {}

func _add(kind:String,region:int,rank:int,pose:Transform3D):
	var key := "%s_%d_%d" % [kind,region,rank]
	if not batches.has(key): batches[key]=[]
	batches[key].append(pose)

func _flush():
	var factory := Architecture.new()
	for key in batches:
		var parts := String(key).split("_")
		var kind:String=parts[0]
		if kind in ["deck","rail","pier","plaza"]:
			var mat := _mat(Color.WHITE)
			mat.albedo_texture = preload("res://assets/walls/dark_wood.png") if kind in ["rail","deck"] else preload("res://assets/ground/stone.png")
			_multimesh(BoxMesh.new(),mat,batches[key],[])
			if kind=="rail":
				for pose in batches[key]: _solid(pose,AABB(Vector3.ONE*-.5,Vector3.ONE))
		else:
			var mesh := factory.build(kind,int(parts[1]),int(parts[2]))
			model_cache[key]=mesh
			var shape := mesh.generate_triangle_mesh()
			var extent := mesh.get_aabb()
			for pose in batches[key]: _model(shape,extent,pose)
			for box in factory.bounds:
				for pose in batches[key]: _solid(pose,box)
			if kind=="lamp":
				var card:=QuadMesh.new()
				card.size=Vector2(1.96,3.36)
				card.center_offset.y=1.68
				var paper:=StandardMaterial3D.new()
				paper.albedo_texture=preload("res://assets/sprites/lantern.svg")
				paper.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
				paper.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
				paper.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				paper.billboard_mode=BaseMaterial3D.BILLBOARD_FIXED_Y
				for square in _squares(batches[key],800): _multimesh(card,paper,square,[],SEE_DETAIL)
				continue
			if kind not in ["shop","house","inn","rampart","tower","lamp","stall"]:
				for square in _squares(batches[key],800): _multimesh(mesh,null,square,[],SEE_FAR)
				continue
			var far_mesh := factory.build("far"+kind,int(parts[1]),int(parts[2])) if kind in ["house","inn","rampart","tower"] else null
			if kind=="shop": far_mesh=factory.build("farhouse",0,0)
			# One distance decision per settlement, not per house or entire continent.
			for square in _squares(batches[key],800):
				_multimesh(mesh,null,square,[],SEE_DETAIL)
				if far_mesh: _multimesh(far_mesh,null,square,[],SEE_FAR,SEE_DETAIL)
	factory.free()

func free_lot(p:Vector2,spacing:float) -> bool:
	var cell := Vector2i(floori(p.x/16),floori(p.y/16))
	for i in range(-1,2):
		for j in range(-1,2):
			for other in lots.get(cell+Vector2i(i,j),[]):
				if p.distance_to(other)<spacing: return false
	if not lots.has(cell): lots[cell]=[]
	lots[cell].append(p)
	return true

var ports:Dictionary={}

func _find_port(ti:int,c:Vector2,radius:float):
	var large:bool=Towns.TOWNS[ti][2] in ["main","big"]
	var best:=INF
	for i in channels.size():
		var width:=23.0 if i<8 else 13.0
		var line:PackedVector2Array=channels[i]
		for j in line.size()-1:
			var a:=line[j]
			var b:=line[j+1]
			if c.distance_to(Geometry2D.get_closest_point_to_segment(c,a,b))>radius+width: continue
			for side in [-1,1]:
				var inward:Vector2=a.direction_to(b).orthogonal()*side
				for f in [.5,.3,.7,.15,.85]:
					var bank:=a.lerp(b,f)-inward*width
					var dock:=bank+inward*5
					if bank.distance_to(c)>radius+2 or dock.distance_to(c)<38: continue
					if road_distance(dock)<19 or _river_distance(bank.x,bank.y)<width-1: continue
					var score:=bank.distance_to(c)+absf(f-.5)*8
					if score>=best: continue
					ports[ti]=Transform3D(Basis(Vector3.UP,atan2(inward.x,inward.y)),Vector3(bank.x,height_at(bank.x,bank.y),bank.y))
					best=score
	if not ports.has(ti): return
	var pose:Transform3D=ports[ti]
	_add("port",0,1 if large else 0,pose)
	var label:=Label3D.new()
	label.text=Towns.TOWNS[ti][0]+(" Wharf" if large else " Landing")
	label.position=pose*Vector3(0,8,4)
	label.fixed_size=true
	label.pixel_size=.00085
	label.font_size=42
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate=Color("a2e3e1")
	label.visibility_range_begin=22
	label.visibility_range_end=850
	world.add_child(label)

func _by_port(ti:int,p:Vector2) -> bool:
	if not ports.has(ti): return false
	var pose:Transform3D=ports[ti]
	var local:=pose.affine_inverse()*Vector3(p.x,0,p.y)
	return absf(local.x)<16 and local.z> -9 and local.z<20

func _build_towns():
	for ti in Towns.TOWNS.size():
		var t:Array = Towns.TOWNS[ti]
		var centre := Vector2(t[4],t[5])
		var region := Regions.FOLDERS.find(String(t[1]).to_lower())
		var rank:int = [2,2,1,0][TIER_RANK[t[2]]]
		var radius := float(TIER_FOOTPRINT[t[2]])*.50
		_find_port(ti,centre,radius)
		if t[0]=="Greenstream":
			var approach:Vector2=exits[ti][0]
			var spawn:=centre+approach*(radius+23)
			player_pos=Vector3(spawn.x,0,spawn.y)
			entry_yaw=atan2(approach.x,approach.y)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(String(t[0]))
		var reserved := []
		street_obstacles.append(reserved)
		var buildings:=[]
		var count := 0
		for attempt in int(TIER_HOUSES[t[2]])*24:
			if count>=TIER_HOUSES[t[2]]: break
			var cells := floori(radius/16.0)
			var offset := Vector2(rng.randi_range(-cells,cells),rng.randi_range(-cells,cells))*16
			if offset.length()>radius-10 or offset.length()<34: continue
			var p := centre+offset
			if _by_port(ti,p) or road_distance(p)<11 or _river_distance(p.x,p.y)<29 or not free_lot(p,15.9): continue
			var y := height_at(p.x,p.y)
			var angle := atan2(-offset.x,-offset.y)
			var basis := Basis(Vector3.UP,snappedf(angle,PI/2))*Basis.from_scale(Vector3.ONE*rng.randf_range(.89,1.08))
			var kind:="inn" if rng.randf()<.23 else "house"
			var score:=offset.length()+minf(road_distance(p),50)*.5
			buildings.append([score,kind,Transform3D(basis,Vector3(p.x,y,p.y))])
			count+=1
		buildings.sort_custom(func(a,b): return a[0]<b[0])
		var quota:int=[12,10,7,5][TIER_RANK[t[2]]]
		for index in buildings.size():
			var building:Transform3D=buildings[index][2]
			if index>=quota:
				_add(buildings[index][1],0,0,building)
				continue
			var trade:=index if index<3 else 3+posmod(ti+index-3,9)
			building.basis=building.basis.orthonormalized()
			_add("shop",trade,0,building)
			market.sites.append([trade,building,building*Vector3(0,0,4.6),ti])
		house_counts.append(count)
		var landmark := centre+Vector2(-13,-12)
		var best := -INF
		for i in 12:
			var p := centre+Vector2.from_angle(i*TAU/12)*15
			var score := minf(road_distance(p),_river_distance(p.x,p.y)-16)
			if score>best:
				best=score
				landmark=p
		reserved.append(landmark)
		var loc := Vector3(landmark.x,height_at(landmark.x,landmark.y)+PLAZA_LIFT,landmark.y)
		if t[2]=="main":
			_add("hall",0,0,Transform3D(Basis.IDENTITY,loc))
		elif t[2]=="big":
			_add("pagoda",0,0,Transform3D(Basis.IDENTITY,loc))
		else:
			_add("tower",region if rank==0 else 0,rank,Transform3D(Basis.IDENTITY,loc))
		# Each gate is centred on its radial road. Fit wall chords between jambs.
		var angles:=[]
		for dir in exits[ti]:
			var p:Vector2=centre+dir*radius
			var spot:=Vector3(p.x,height_at(p.x,p.y),p.y)
			var basis:=Basis(Vector3.UP,atan2(dir.x,dir.y))
			_add("gate",region if rank==0 else 0,rank,Transform3D(basis.scaled_local(Vector3(2.4,1.25,1.25)),spot))
			gate_sites.append([ti,p])
			angles.append(dir.angle())
		angles.sort()
		for k in angles.size():
			var start:float=angles[k]+7.1/radius
			var finish:float=angles[(k+1)%angles.size()]-7.1/radius
			if k==angles.size()-1: finish+=TAU
			var n:=ceili((finish-start)*radius/12)
			var step:float=(finish-start)/n
			for j in n:
				var dir:=Vector2.from_angle(start+(j+.5)*step)
				var p:=centre+dir*radius*cos(step*.5)
				if _by_port(ti,p) or _river_distance(p.x,p.y)<29: continue
				var basis:=Basis(Vector3.UP,atan2(dir.x,dir.y))
				var spot:=Vector3(p.x,height_at(p.x,p.y),p.y)
				if j%8==4 and j<n-1:
					_add("tower",region if rank==0 else 0,rank,Transform3D(basis,spot))
				var length:=2*radius*sin(step*.5)+.22
				_add("rampart",region if rank==0 else 0,rank,Transform3D(basis.scaled_local(Vector3(length/12,1,1)),spot))
		for side in [-1,1]:
			for row in [-1,1]:
				var stall_pos := centre+Vector2(side*17,row*8)
				if stall_pos.distance_to(landmark)<7 or road_distance(stall_pos)<7 or _river_distance(stall_pos.x,stall_pos.y)<20: continue
				reserved.append(stall_pos)
				_add("stall",0,0,Transform3D(Basis(Vector3.UP,-side*PI/2),Vector3(stall_pos.x,height_at(stall_pos.x,stall_pos.y)+PLAZA_LIFT,stall_pos.y)))
		var lights:int = [14,10,7,5][TIER_RANK[t[2]]]
		for li in lights:
			var p := centre+Vector2.from_angle(TAU*(li+.36)/lights)*20
			if minf(absf(p.x-centre.x),absf(p.y-centre.y))<3 or road_distance(p)<4.5 or _river_distance(p.x,p.y)<18: continue
			var occupied := false
			for site in reserved:
				if p.distance_to(site)<4.8: occupied=true
			if occupied: continue
			reserved.append(p)
			var base := Vector3(p.x,height_at(p.x,p.y)+PLAZA_LIFT,p.y)
			lantern_points.append(base+Vector3(.58,2.60,0))
			_add("lamp",0,0,Transform3D(Basis.IDENTITY,base))
	_build_waystations()
	_build_lakes()
	_flush()

const Habitat=preload("res://assets/nanling/habitats.gd")
var habitats:=Habitat.new()
var tree_count := 0

func _build_trees():
	var groups := {}
	var rng := RandomNumberGenerator.new()
	rng.seed=777
	# Group frontier trees into groves at the foot of the crags.
	var grove_count := 0
	for attempt in 71000:
		if attempt>=11000 and tree_count>=9000+grove_count: break
		var x := rng.randf_range(-WORLD_W*.5,WORLD_W*.5)
		var z := rng.randf_range(-WORLD_H*.5,WORLD_H*.5)
		if attempt<11000:
			x = (1 if attempt%2 else -1)*rng.randf_range(8600,12000)
			z = (1 if attempt%4<2 else -1)*rng.randf_range(5400,8500)
			if attempt<6000:
				var shore_center:Vector2=LAKES[attempt%4][0]
				var arc := floorf(attempt/4.0/75)*TAU/20
				var patch := shore_center+Vector2.from_angle(arc)*Vector2(1230,835)
				x=patch.x+rng.randfn(0,68)
				z=patch.y+rng.randfn(0,68)
			elif noise.get_noise_2d(x*5,z*5)<.04: continue
		var region:int = _province_weights(x,z)[1]
		var density:float = [.35,.95,.55,1.0,.5,.04,.18,.9,.4][region]
		if attempt>=11000 and rng.randf()>density: continue
		var y := height_at(x,z)
		if y<3 or y>850 or _river_distance(x,z)<26 or road_distance(Vector2(x,z))<7: continue
		var lake:Array=LAKES[_lake_index(x,z)]
		var offset:=Vector2(x,z)-Vector2(lake[0])
		if absf(offset.x)<1420 and absf(offset.y)<930 and y<lake[1]+2: continue
		if offset.distance_to(Vector2(0,-920*signf(z)))<80: continue
		var near_town := false
		for station in WAYSTATIONS:
			if Vector2(x,z).distance_to(station[0])<60: near_town=true
		var cell := Vector2i(floori(x/900),floori(z/900))
		for dx in range(-1,2):
			for dz in range(-1,2):
				for index in town_bucket.get(cell+Vector2i(dx,dz),[]):
					var town:Array = Towns.TOWNS[index]
					if _by_port(index,Vector2(x,z)): near_town=true
					if Vector2(x,z).distance_to(Vector2(town[4],town[5])) < TIER_FOOTPRINT[town[2]]*.5+10:
						near_town=true
		if near_town or Habitat.reserved(Vector2(x,z)) or _on_stairs(Vector2(x,z)): continue
		var height := rng.randf_range(5.2,12.0)
		var tex := Regions.path(region,"tree_a" if rng.randf()<.62 else "tree_b")
		if not groups.has(tex): groups[tex]=[]
		groups[tex].append(Transform3D(Basis.from_scale(Vector3.ONE*height),Vector3(x,y+height*.48,z)))
		_block(Vector2(x,z),Vector2.RIGHT,Vector2.ONE*.3)
		tree_count+=1
		if attempt<11000: grove_count+=1
	# Vernacular planting at street scale, including the player's first approach.
	for ti in Towns.TOWNS.size():
		var town:Array=Towns.TOWNS[ti]
		var region := Regions.FOLDERS.find(String(town[1]).to_lower())
		var centre := Vector2(town[4],town[5])
		var radius := float(TIER_FOOTPRINT[town[2]])*.5
		for j in 36:
			var p := centre + Vector2.from_angle(j*TAU/36+.08)*(radius+rng.randf_range(10,38))
			if _by_port(ti,p) or minf(absf(p.x-centre.x),absf(p.y-centre.y))<5 or road_distance(p)<7 or _river_distance(p.x,p.y)<21: continue
			var tall := j%3==0
			var file := ("tree_a" if j%2==0 else "tree_b") if tall else "tuft"
			var tex := Regions.path(region,file)
			if not groups.has(tex): groups[tex]=[]
			var h := rng.randf_range(5.2,8.0) if tall else rng.randf_range(.55,1.0)
			groups[tex].append(Transform3D(Basis.from_scale(Vector3.ONE*h),Vector3(p.x,height_at(p.x,p.y)+h*.48,p.y)))
			if tall:
				tree_count+=1
				_block(p,Vector2.RIGHT,Vector2.ONE*.3)
	# Parallel orchard rows leave the central courtyard and water clear.
	for station in WAYSTATIONS:
		var c:Vector2=station[0]
		var tex:=Regions.path(1,"tree_a")
		if not groups.has(tex): groups[tex]=[]
		for row in range(-9,10):
			for column in range(-16,17):
				var p:=c+Vector2(column*13,row*17).rotated(.28)
				if p.distance_to(c)<70 or road_distance(p)<9 or _river_distance(p.x,p.y)<32: continue
				var size:=rng.randf_range(5.5,8.5)
				var spot:=Vector3(p.x,height_at(p.x,p.y)+size*.48,p.y)
				groups[tex].append(Transform3D(Basis.from_scale(Vector3.ONE*size),spot))
				_block(p,Vector2.RIGHT,Vector2.ONE*.3)
				tree_count+=1
	_thicken(groups)
	for tex in groups:
		var mesh := QuadMesh.new()
		mesh.size=Vector2(1.5 if "tuft" in tex else .89,1)
		var mat := _mat(Color.WHITE)
		mat.albedo_texture=load("res://assets/"+tex)
		mat.billboard_mode=BaseMaterial3D.BILLBOARD_FIXED_Y
		mat.billboard_keep_scale=true
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold=.5
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		var grass:bool="tuft" in tex
		for square in _squares(groups[tex],200 if grass else 800):
			_multimesh(mesh,mat,square,[],SEE_GRASS if grass else SEE_FAR)

# Plant a second cohort using the same regional species as the first.
func _thicken(groups:Dictionary):
	var rng:=RandomNumberGenerator.new()
	rng.seed=34191
	for tex in groups:
		if "tuft" in tex: continue
		var trees:Array=groups[tex]
		var count:=trees.size()
		for j in count*12:
			if trees.size()==2*count: break
			var tree:Transform3D=trees[j%count]
			var p:=Vector2(tree.origin.x,tree.origin.z)+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(6,34)
			if not _open_ground(p): continue
			var h:=rng.randf_range(5.2,11.0)
			trees.append(Transform3D(Basis.from_scale(Vector3.ONE*h),Vector3(p.x,height_at(p.x,p.y)+h*.48,p.y)))
			_block(p,Vector2.RIGHT,Vector2.ONE*.3)
			tree_count+=1

func _on_stairs(p:Vector2)->bool:
	for path in pilgrim_paths:
		var d:Vector2=p-path[0]
		if absf(d.x)<7 and d.dot(path[1])>=-5 and d.dot(path[1])<=96*path[2]+5: return true
	return false

func _open_ground(p:Vector2)->bool:
	if _on_stairs(p) or Habitat.reserved(p) and habitats.paths.is_empty(): return false
	if absf(p.x)>=WORLD_W*.5 or absf(p.y)>=WORLD_H*.5: return false
	var y:=height_at(p.x,p.y)
	if y<3 or road_distance(p)<9 or _river_distance(p.x,p.y)<32 or overlap(p)>0: return false
	var lake:Array=LAKES[_lake_index(p.x,p.y)]
	var delta:=p-Vector2(lake[0])
	if absf(delta.x)<1420 and absf(delta.y)<930 and y<lake[1]+2: return false
	if delta.distance_to(Vector2(0,-920*signf(p.y)))<80: return false
	for station in WAYSTATIONS:
		if p.distance_to(station[0])<70: return false
	var cell:=Vector2i((p/900).floor())
	for dx in range(-1,2):
		for dz in range(-1,2):
			for i in town_bucket.get(cell+Vector2i(dx,dz),[]):
				var t:Array=Towns.TOWNS[i]
				if p.distance_to(Vector2(t[4],t[5]))<TIER_FOOTPRINT[t[2]]*.5+10 or _by_port(i,p): return false
	return true

var rock_count:=0
var pilgrim_paths:Array=[]
var shrines:Array=[]

func _outcrops():
	var rng:=RandomNumberGenerator.new()
	rng.seed=6177
	var sets:=[[],[],[],[],[],[]]
	var ratios:=[]
	for k in sets.size():
		var texture:Texture2D=load("res://assets/rocks/rock%d.png"%k)
		ratios.append(float(texture.get_height())/texture.get_width())
	for i in 5100:
		var centre:=Vector2(rng.randf_range(-12100,12100),rng.randf_range(-8700,8700))
		var biome:int=_province_weights(centre.x,centre.y)[1]
		var h:=height_at(centre.x,centre.y)
		var style:int=[0,1,0,1,4,2,0,3,2][biome]
		if h>700: style=3
		if h<200 and rng.randf()<.5: continue
		for j in rng.randi_range(2,5):
			var p:=centre+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(2,16)
			if not _open_ground(p): continue
			var kind:=style if j==0 else (5 if j%2 else 0)
			var width:=rng.randf_range(2.4,6.0) if j==0 else rng.randf_range(.8,2.5)
			var y:=height_at(p.x,p.y)
			sets[kind].append(Transform3D(Basis.from_scale(Vector3.ONE*width),Vector3(p.x,y+width*ratios[kind]*.41,p.y)))
			if width>2.2: _block(p,Vector2.RIGHT,Vector2.ONE*width*.26,y+width*ratios[kind]*.83)
			rock_count+=1
	for k in sets.size():
		var mat:=_mat(Color.WHITE)
		mat.albedo_texture=load("res://assets/rocks/rock%d.png"%k)
		mat.billboard_mode=BaseMaterial3D.BILLBOARD_FIXED_Y
		mat.billboard_keep_scale=true
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		var quad:=QuadMesh.new()
		quad.size=Vector2(1,ratios[k])
		for square in _squares(sets[k],800): _multimesh(quad,mat,square,[],SEE_ROCKS)

func _monument(label:String,p:Vector2):
	if label=="The Sword Gate":
		# Place the arch on dry ground beside the river.
		for i in 16:
			var bank:=p+Vector2.from_angle(i*TAU/16)*62
			if _open_ground(bank) and road_distance(bank)>18:
				p=bank
				break
		if _river_distance(p.x,p.y)<32: return
	var moon:=label=="Celestial Peak"
	var ladder:=label=="Ladder of Ghosts"
	var bell:=label=="City of Bells (ruin)"
	if not (moon or ladder or bell or label in ["The Sword Gate","Mount Song","Wolf Passes","The Throat","Hundred Thousand Peaks"]): return
	var kit:=preload("res://assets/settlements/pilgrim.gd").new()
	var direction:=Vector2.DOWN if moon else Vector2.UP
	var basis:=Basis(Vector3.UP,PI if moon else 0.0)
	if ladder or moon:
		var run:=.5 if moon else .85
		var start:=p-direction*run*48
		var levels:=PackedFloat32Array()
		for i in 97:
			var q:=start+direction*i*run
			var y:=height_at(q.x,q.y)+.22
			levels.append(y)
			if i%8==0:
				for side in [-1,1]: _block(q+Vector2.RIGHT*side*2.52,Vector2.RIGHT,Vector2.ONE*.23,y+2)
			if ladder and i%24==12:
				_block(q+Vector2.RIGHT*(3.5 if i%48==12 else -3.5),Vector2.RIGHT,Vector2(.73,.58),y+2.5)
		pilgrim_paths.append([start,direction,run,levels])
		_multimesh(kit.stairs(levels,run,moon),null,[Transform3D(basis,Vector3(start.x,0,start.y))],[])
		p=start+direction*run*96
	var pose:=Transform3D(basis,Vector3(p.x,height_at(p.x,p.y),p.y))
	_multimesh(kit.shrine(moon,bell),null,[pose],[])
	for bounds in kit.bounds: _solid(pose,bounds)
	shrines.append(label)
	kit.free()

func _build_labels() -> void:
	for ti in Towns.TOWNS.size():
		var t: Array = Towns.TOWNS[ti]
		var label := Label3D.new()
		label.text = String(t[0])
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.fixed_size = true
		label.pixel_size = .00135 if t[2]=="main" else .001 if t[2]=="big" else .00085
		label.visibility_range_begin = 110
		label.visibility_range_begin_margin = 40
		label.font_size = 48
		label.modulate = Color(0.98, 0.90, 0.74)
		label.outline_size = 10
		label.outline_modulate = Color(0.08, 0.07, 0.06, 0.9)
		label.position = Vector3(float(t[4]), height_at(t[4],t[5]) + (95.0 if t[2] == "main" else 65.0), float(t[5]))
		label.visibility_range_end = minf(6700,float(TIER_LABEL_RANGE[t[2]]))
		label.visibility_range_end_margin = 900.0
		label.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		world.add_child(label)
	for p in Towns.PROVINCES:
		var label := Label3D.new()
		label.text = String(p[0]).to_upper()
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.fixed_size = true
		label.pixel_size = .00165
		label.font_size = 64
		label.modulate = Color(0.92, 0.85, 0.66, 0.85)
		label.outline_size = 12
		label.outline_modulate = Color(0.08, 0.07, 0.06, 0.85)
		label.position = Vector3(float(p[1]), height_at(float(p[1]), float(p[2])) + 620.0, float(p[2]))
		label.visibility_range_begin = 5200.0
		label.visibility_range_begin_margin = 1600.0
		label.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		world.add_child(label)

var place_sites := []   # [name, kind, province, position, note]

## Names the forests, lakes, passes and other natural places.
func _build_places() -> void:
	for place in Places.PLACES:
		var p := Vector2(place[3],place[4])
		if place.size()>6:
			var line:PackedVector2Array = channels[place[6]]
			var nearest := line[0]
			for point in line:
				if point.distance_to(p)<nearest.distance_to(p): nearest=point
			p=nearest
		else:
			# Town positions differ from the web map, so step clear of them.
			for t in Towns.TOWNS:
				var centre := Vector2(t[4],t[5])
				var reach := float(TIER_FOOTPRINT[t[2]])*.5+90
				if p.distance_to(centre)<reach:
					p=centre+centre.direction_to(p)*reach
		var site := Vector3(p.x,maxf(height_at(p.x,p.y),1.5),p.y)
		_monument(place[0],p)
		place_sites.append([place[0],place[2],place[1],site,place[5]])
		var label := Label3D.new()
		label.text=place[0]
		label.fixed_size=true
		label.pixel_size=.0008
		label.font_size=42
		label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		label.modulate=Color("#bde6d9")
		label.outline_size=9
		label.outline_modulate=Color(.05,.09,.09,.9)
		label.position=site+Vector3.UP*45
		label.visibility_range_begin=130
		label.visibility_range_end=3700
		world.add_child(label)

## The natural place the player is standing in, or an empty string.
func _place_here(pos:Vector3) -> String:
	for t in Towns.TOWNS:
		if Vector2(pos.x-t[4],pos.z-t[5]).length()<TIER_FOOTPRINT[t[2]]*.5+10: return ""
	for place in place_sites:
		if Vector2(pos.x,pos.z).distance_to(Vector2(place[3].x,place[3].z))<260:
			return "%s (%s, %s) — %s" % [place[0],place[1],place[2],place[4]]
	return ""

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
		help_label.text = "F cast · Q spells · 1–9 quick · B learn · T talismans · I bag · E trade · Shift sprint · Space jump · CapsLock qi-run · M meditate · C cultivate · Tab camera"
	else:
		help_label.text = "FREE CAM  B spells · WASD fly · mouse look · Q/E turn · R/F up/down · Shift fast · wheel speed · Tab/V player · C cultivate · F2 FPS"

## F3: try out every spell. Not during a real breakthrough.
func _toggle_debug():
	if cultivation.attempting(): return
	magic.let_go()
	spellbook.book.set_debug(not spellbook.book.debug)
	magic.say("Debug on: every spell is free" if spellbook.book.debug else "Debug off",1.5)
	if cast_menu.visible: cast_menu.fill()
	spellbook.queue_redraw()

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
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_F3:
		_toggle_debug()
		return
	if spellbook.visible:
		spellbook.handle(event)
		return
	if cast_menu.visible:
		cast_menu.handle(event)
		return
	if bag_view.visible:
		bag_view.handle(event)
		return
	if desk.visible:
		desk.handle(event)
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_B and market.active<0:
		if cultivation.visible and cultivation.mode==cultivation.Mode.FIGHT:
			cultivation.fight.keys.clear()
		if cultivation.trial!=null: cultivation.trial.release_keys()
		spellbook.open()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_Q,KEY_BACKSPACE] and market.active<0:
		if cultivation.visible and cultivation.mode==cultivation.Mode.FIGHT:
			cultivation.fight.keys.clear()
			cast_menu.open(spellbook.book,cultivation.fight)
			return
		if player_mode and not cultivation.visible:
			cast_menu.open(spellbook.book,magic)
			return
	if cultivation.visible:
		cultivation.handle(event)
		return
	if player_mode and market.handle(event,player_pos): return
	if player_mode and magic.handle(event): return
	if player_mode and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_T:
		magic.let_go()
		desk.open()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_I:
		bag_view.open()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_C:
		cultivation.open()
		return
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
	magic.reset()
	if player_mode:
		# Drop in where the free cam is looking, if it is low enough;
		# otherwise return to the last player spot (Greenstream first time).
		if cam_pos.y - height_at(cam_pos.x, cam_pos.z) < 900.0:
			player_pos = Vector3(cam_pos.x, height_at(cam_pos.x, cam_pos.z) + 2.0, cam_pos.z)
		elif first_entry:
			yaw=entry_yaw
		first_entry=false
		# The free camera may be hovering over a roof.
		var landing := push_out(Vector2(player_pos.x,player_pos.z))
		player_pos.x=landing.x
		player_pos.z=landing.y
		player_pos.y = walk_height(player_pos.x,player_pos.z)
		pitch = -0.08
		player_vel_y = 0.0
		pitch = clampf(pitch, -1.2, 1.2)
	else:
		cam_pos = player_pos + Vector3(0, 60, 0)
		pitch = -0.35
	_refresh_help()

func _key(code: Key) -> bool:
	return Input.is_physical_key_pressed(code)

func _process(delta: float) -> void:
	magic.visible=player_mode and market.active<0 and not cultivation.visible
	if market.active>=0 or cultivation.visible or spellbook.visible or cast_menu.visible or bag_view.visible or desk.visible:
		magic.let_go()
		return
	time += delta
	if player_mode:
		_step_player(delta)
		_update_camera(delta)
		magic.tick(minf(delta,.1))
	else:
		_step_free_cam(delta)
	_update_camera(delta)
	magic.wildlife(minf(delta,.1))
	_pick_up(loot.tick(minf(delta,.1),player_pos,player_mode))
	population.tick(self,delta*(.45 if magic.slow>0 else 1.0))
	fps_timer += delta
	if fps_timer >= 0.5:
		fps_timer = 0.0
		if show_fps:
			fps_label.text = "%d FPS\n%s" % [Engine.get_frames_per_second(),resolution.text()]
	hud_timer += delta
	if hud_timer >= 0.3:
		hud_timer = 0.0
		var pos := player_pos if player_mode else cam_pos
		market.refresh(pos,player_mode)
		var alt := pos.y - height_at(pos.x, pos.z)
		var here := _place_here(pos) if alt<150 else ""
		hud_label.text = "Nine Provinces Map · %s · alt %d m%s\n%s" % [
			"PLAYER" if player_mode else "FREE CAM", int(alt),
			" · QI-RUN" if player_mode and qi_run else "", here if here!="" else _nearest_town(pos)]
	light_timer += delta
	if light_timer >= 0.4:
		light_timer = 0.0
		_update_light_pool()

func _pick_up(found:Dictionary) -> void:
	if found.is_empty(): return
	market.collect(found)
	var names := PackedStringArray()
	for item in found: names.append("+%d %s" % [found[item],item])
	magic.say("     ".join(names),2.0)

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
	cam_pos.x = clampf(cam_pos.x, -WORLD_W * 0.5, WORLD_W * 0.5)
	cam_pos.z = clampf(cam_pos.z, -WORLD_H * 0.5, WORLD_H * 0.5)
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
	if magic.haste>0: speed*=1.6
	if move.length() > 0.0:
		var from := Vector2(player_pos.x,player_pos.z)
		var stride := move.normalized()*speed*minf(delta,.1)
		var spot := slide(from,from+Vector2(stride.x,stride.z))
		player_pos.x=spot.x
		player_pos.z=spot.y
	player_pos.x = clampf(player_pos.x, -WORLD_W * 0.5, WORLD_W * 0.5)
	player_pos.z = clampf(player_pos.z, -WORLD_H * 0.5, WORLD_H * 0.5)
	var ground := walk_height(player_pos.x, player_pos.z)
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
		camera.position = player_pos + Vector3.UP*preload("res://scripts/player_scale.gd").EYES
	else:
		camera.position = cam_pos
	camera.rotation = Vector3(pitch, yaw, 0)
	# Keep the depth buffer precise enough to resolve roads and water from orbit.
	var altitude:=camera.position.y-height_at(camera.position.x,camera.position.z)
	camera.near=.15 if player_mode else clampf(altitude*.025,.15,240)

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
