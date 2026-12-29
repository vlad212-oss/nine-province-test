extends RefCounted
## Where spirit beasts live. Nothing is placed by hand: a zone is a circle on
## the map with a kind of beast, a range of realms and a number of beasts. It
## fills at random when you come near, and forgets its beasts when you leave.
const Beast:=preload("res://assets/beasts/spirit_beast.gd")
const Guardians=preload("res://assets/beasts/guardians.gd")
const WAKE:=360.0      # metres outside the circle; beasts appear at 240
const SLEEP:=520.0
const STEEP:=.8        # beasts climb slopes of up to 80%
const CELL:=1300.0     # one possible wilderness zone in each square

## Natural places by kind: weakest realm, strongest realm, number of beasts.
const KINDS:={
	"river":[0,2,5],"canal":[0,1,3],"plain":[0,2,6],"forest":[1,4,9],"mountain":[2,5,7],
	"lake":[1,3,5],"grove":[1,3,5],"bay":[1,3,5],"sea":[2,5,4],"reef":[1,4,6],
	"coast":[1,3,5],"island":[2,5,5],"valley":[1,4,6],"marsh":[2,5,8],"ravine":[1,4,6],
	"spring":[0,2,5],"pass":[1,4,7],"desert":[1,4,7],"ruin":[3,6,6],"steppe":[0,3,8],
	"hill":[0,3,6],"falls":[2,5,5],"mine":[1,3,5],"road":[0,1,3],"stream":[0,2,4],
	"pit":[2,4,6],"vein":[2,5,8],
}
## Places with a reputation of their own. A fourth number adds a second species.
const NAMED:={
	"Whispering Woods":[1,5,10,8],
	"Celestial Peak":[4,7,6],
	"Hundred Thousand Peaks":[3,7,8,7],
	"Poison Marshes":[2,6,8],
	"The Sandsea":[2,6,7],
	"City of Bells (ruin)":[4,7,6],
	"Glass Plain":[3,6,5],
	"The Snow Forest":[2,6,9],
	"Ice Falls":[3,6,5],
	"Spirit Ore Veins":[2,5,8,2],
}

class Zone:
	var name:String
	var kind:=""        # what sort of natural place, if it is one
	var centre:Vector2
	var radius:float
	var species:Array
	var low:int
	var high:int
	var count:int
	var awake:=false
	var beasts:=[]
	var returning:=[]   # [time, guardian] survives unloading the zone
	var guardian:Array=[]
	var residents:Array=[]

	func _init(title:String,at:Vector2,size:float,kinds:Array,row:Array):
		name=title
		centre=at
		radius=size
		species=kinds.duplicate()
		residents=kinds
		low=row[0]
		high=row[1]
		count=row[2]

	func holds(spot:Vector3) -> bool:
		return centre.distance_to(Vector2(spot.x,spot.z))<radius

	func update(g,now:float,eye:Vector2,rng:RandomNumberGenerator):
		var away:=centre.distance_to(eye)-radius
		if awake and away>SLEEP:
			awake=false
			for beast in beasts: beast.hide_node()
			beasts.clear()
		elif not awake and away<WAKE:
			awake=true
			var needs_guard:=not guardian.is_empty() and not returning.any(func(slot): return slot[1])
			for i in count-returning.size():
				var guard:=needs_guard and i==0
				if not spawn(g,eye,40,rng,guard): returning.append([now+20,guard])
		if not awake: return
		for i in range(returning.size()-1,-1,-1):
			if now<returning[i][0]: continue
			if spawn(g,eye,80,rng,returning[i][1]): returning.remove_at(i)
			else: returning[i][0]=now+20

	## Puts one beast on safe ground that is not too steep, at least `gap` metres from you.
	func spawn(g,eye:Vector2,gap:float,rng:RandomNumberGenerator,guard:=false) -> bool:
		var animal:int=guardian[0] if guard else residents[rng.randi()%residents.size()]
		for attempt in (240 if guard else 40):
			# Prefer a visible encounter near the marker, searching wider for shores and cliffs.
			var reach:=radius
			if guard and attempt<120: reach=110.0 if attempt<60 else 185.0
			var p:=centre+Vector2.from_angle(rng.randf()*TAU)*reach*sqrt(rng.randf())
			# Deer and wolves keep to their herd.
			if animal in [0,6] and attempt<10 and not beasts.is_empty() and rng.randf()<.7:
				p=beasts[rng.randi()%beasts.size()].home+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(6,14)
			if p.distance_to(eye)<gap: continue
			var y:float=g.height_at(p.x,p.y)
			if absf(g.height_at(p.x+4,p.y)-y)>STEEP*4 or absf(g.height_at(p.x,p.y+4)-y)>STEEP*4: continue
			var beast:=Beast.new(animal,Vector3(p.x,y,p.y),rng.randi(),high if guard else realm_at(p,rng))
			if not beast.safe(g,p): continue
			if guard: beast.assign_guardian(guardian)
			beasts.append(beast)
			return true
		return false

	## Checks once that the whole group fits here.
	func roomy(g,rng:RandomNumberGenerator) -> bool:
		var fits:=true
		for i in count: fits=fits and spawn(g,Vector2.INF,0,rng)
		beasts.clear()
		return fits

	## Qi thickens with depth: strong beasts live near the middle.
	func realm_at(p:Vector2,rng:RandomNumberGenerator) -> int:
		var depth:=clampf(1-p.distance_to(centre)/radius,0,1)
		var realm:=low
		while realm<high and rng.randf()<.22+.4*depth: realm+=1
		return realm

	## A beaten beast is gone. A stronger one takes longer to be replaced.
	func lose(beast,now:float):
		beast.hide_node()
		beasts.erase(beast)
		returning.append([now+120+60*beast.realm,not beast.guardian_name.is_empty()])

static func build(g) -> Array:
	var zones:=[]
	var rng:=RandomNumberGenerator.new()
	rng.seed=12371
	for place in g.place_sites:
		var province:int=g.Towns.PROVINCES.find_custom(func(entry): return entry[0]==place[2])
		var row:Array=NAMED.get(place[0],KINDS[place[1]])
		zones.append(Zone.new(place[0],Vector2(place[3].x,place[3].z),320,[province]+row.slice(3),row))
		var zone:Zone=zones[-1]
		zone.kind=place[1]
		zone.guardian=Guardians.BY_PLACE.get(place[0],[])
		if not zone.guardian.is_empty():
			zone.count+=1
			if zone.guardian[0] not in zone.species: zone.species.append(zone.guardian[0])
	# Weak beasts outside every town, at the first gate with room for them.
	var done:={}
	for gate in g.gate_sites:
		var town:Array=g.Towns.TOWNS[gate[0]]
		if done.has(gate[0]): continue
		var province:int=g.Towns.PROVINCES.find_custom(func(entry): return entry[0]==town[1])
		var out:=Vector2(town[4],town[5]).direction_to(gate[1])
		var zone:=Zone.new("Outside "+town[0],gate[1]+out*150,130,[province],[0,2,4 if province in [0,6] else 2])
		if not zone.roomy(g,rng): continue
		done[gate[0]]=true
		zones.append(zone)
	# The empty land between. The further from a town, the stronger.
	var settled:=zones.duplicate()
	for x in range(-9,9):
		for z in range(-6,7):
			var p:=Vector2((x+rng.randf_range(.25,.75))*CELL,(z+rng.randf_range(-.25,.25))*CELL)
			if absf(p.x)>11800 or absf(p.y)>8400: continue
			var nearest:=INF
			for zone in settled: nearest=minf(nearest,p.distance_to(zone.centre))
			if nearest<650: continue
			var row:=[0,3,3] if nearest<900 else ([1,4,4] if nearest<1300 else [2,6,4])
			var zone:=Zone.new("Wilderness",p,300,[g._province_weights(p.x,p.y)[1]],row)
			if not zone.roomy(g,rng): continue
			zones.append(zone)
	return zones
