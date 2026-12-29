extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	var g=load("res://main.tscn").instantiate()
	g.market.save_path="user://world_test_bag.cfg"
	preload("res://scripts/safe_save.gd").erase(g.market.save_path)
	root.add_child(g)
	await process_frame
	var failed=false
	var expected:=[]
	for ti in g.Towns.TOWNS.size():
		var t:Array=g.Towns.TOWNS[ti]
		var center:=Vector2(t[4],t[5])
		var radius:float=g.TIER_FOOTPRINT[t[2]]*.5
		for i in g.channels.size():
			var line:PackedVector2Array=g.channels[i]
			for j in line.size()-1:
				var p:=Geometry2D.get_closest_point_to_segment(center,line[j],line[j+1])
				if center.distance_to(p)<=radius+(23 if i<8 else 13):
					expected.append(ti)
					break
			if ti in expected: break
	if expected!=g.ports.keys(): failed=true
	for ti in g.ports:
		var tr:Transform3D=g.ports[ti]
		var deck:=tr*Vector3(0,.48,5)
		var point:=Vector2(deck.x,deck.z)
		var large:bool=g.Towns.TOWNS[ti][2] in ["main","big"]
		if absf(g.walk_height(deck.x,deck.z)-deck.y)>.01 or g.road_distance(point)<19: failed=true
		for gate in g.gate_sites:
			if point.distance_to(gate[1])<18: failed=true
		for bridge in g.bridge_sites:
			var end:Vector2=bridge[1]*30
			if point.distance_to(Geometry2D.get_closest_point_to_segment(point,bridge[0]-end,bridge[0]+end))<18: failed=true
		for x in ([-9,0,9] if large else [-4,0,4]):
			var boat:=tr*Vector3(x,.1,11.85)
			if g._river_distance(boat.x,boat.z)>12.9 or absf(g.height_at(boat.x,boat.z)+.1-boat.y)>.1:
				print("Check boat ",ti," ",g._river_distance(boat.x,boat.z))
				failed=true
	print("River ports ",g.ports.size())
	var reached={0:true}
	var total=0
	for i in g.Towns.TOWNS.size():
		for pair in g.town_links:
			if reached.has(pair[0]) or reached.has(pair[1]):
				reached[pair[0]]=true
				reached[pair[1]]=true
	for i in g.house_counts.size():
		var t=g.Towns.TOWNS[i]
		total+=g.house_counts[i]
		if g.house_counts[i]!=g.TIER_HOUSES[t[2]]:
			failed=true
			print(t[0]," ",g.house_counts[i],"/",g.TIER_HOUSES[t[2]])
	print("Connected ", reached.size()," building lots ",total," trees ",g.tree_count," bridges ",g.bridge_sites.size()," lamps ",g.lantern_points.size()," links ",g.town_links.size())
	var tightest:=180.0
	var spacing:=INF
	for i in g.exits.size():
		var dirs:Array=g.exits[i]
		if dirs.is_empty(): failed=true
		for j in dirs.size():
			for k in j:
				tightest=minf(tightest,absf(rad_to_deg(dirs[j].angle_to(dirs[k]))))
		if g.Towns.TOWNS[i][0] in ["Greenstream","Scribe's Rest","Siltgate","Ferry Steps"]:
			print(g.Towns.TOWNS[i][0]," ",dirs)
	for cell in g.lots:
		for p in g.lots[cell]:
			if g.road_distance(p)<11: failed=true
			for dx in range(-1,2):
				for dz in range(-1,2):
					for q in g.lots.get(cell+Vector2i(dx,dz),[]):
						if p!=q: spacing=minf(spacing,p.distance_to(q))
	for gate in g.gate_sites:
		var p:Vector2=gate[1]
		if g.road_distance(p)>.01 or g._river_distance(p.x,p.y)<35: failed=true
	# Roads may bend, but they only meet in towns and never loop over themselves.
	var steep_roads:=0
	for i in g.road_lines.size():
		var pair:Array=g.road_lines[i][0]
		var line:PackedVector2Array=g.road_lines[i][1]
		if line[0]!=Vector2(g.Towns.TOWNS[pair[0]][4],g.Towns.TOWNS[pair[0]][5]): failed=true
		if line[-1]!=Vector2(g.Towns.TOWNS[pair[1]][4],g.Towns.TOWNS[pair[1]][5]): failed=true
		if g._line_grade(line)>.8: steep_roads+=1
		for k in line.size()-1:
			for n in range(k+2,line.size()-1):
				if Geometry2D.segment_intersects_segment(line[k],line[k+1],line[n],line[n+1])!=null:
					print("Road loops: ",g.Towns.TOWNS[pair[0]][0]," to ",g.Towns.TOWNS[pair[1]][0])
					failed=true
			for j in i:
				var other:PackedVector2Array=g.road_lines[j][1]
				for n in other.size()-1:
					if line[k]==other[n] or line[k]==other[n+1] or line[k+1]==other[n] or line[k+1]==other[n+1]: continue
					if Geometry2D.segment_intersects_segment(line[k],line[k+1],other[n],other[n+1])!=null:
						print("Roads cross: ",g.Towns.TOWNS[pair[0]][0]," to ",g.Towns.TOWNS[pair[1]][0])
						failed=true
	print("Very steep roads ",steep_roads)
	if steep_roads>10: failed=true
	print("Min angle ",tightest," spacing ",spacing," gates ",g.gate_sites.size())
	if tightest<30 or spacing<15.99 or g.gate_sites.size()!=2*g.town_links.size(): failed=true
	g._toggle_mode()
	if g.road_distance(Vector2(g.player_pos.x,g.player_pos.z))>.01: failed=true
	print("player ",g.player_pos," nearest ",g._nearest_town(g.player_pos))
	if reached.size()!=180 or total!=12960 or g.bridge_sites.is_empty() or g.tree_count==0 or g.lantern_points.is_empty():
		failed=true
	if g.place_sites.size()!=54: failed=true
	for place in g.place_sites:
		var p:=Vector2(place[3].x,place[3].z)
		if absf(p.x)>g.WORLD_W*.5 or absf(p.y)>g.WORLD_H*.5: failed=true
		if place[1]=="river": continue
		for t in g.Towns.TOWNS:
			if p.distance_to(Vector2(t[4],t[5]))<g.TIER_FOOTPRINT[t[2]]*.5+20:
				print(place[0]," is inside ",t[0])
				failed=true
	if g.channels.size()!=13: failed=true
	for i in g.channels.size():
		var length:=0.0
		var original:=0.0
		var curve:PackedVector2Array=g.channels[i]
		var route:Array=g.RIVERS[i]
		for j in curve.size()-1:
			length+=curve[j].distance_to(curve[j+1])
		for j in route.size()-1:
			original+=route[j].distance_to(route[j+1])
		if length<original*1.07: failed=true
	for station in g.WAYSTATIONS:
		var site:Vector2=station[0]
		if g.road_distance(site)<50: failed=true
		var y=g.height_at(site.x,site.y)
		if g._river_distance(site.x,site.y)<80:
			print("Channel too close to ",station[1])
			failed=true
		for side in [-30,30]:
			for row in [-21,0,21]:
				if absf(g.height_at(site.x+side,site.y+row)-y)>.1:
					print("Unlevel site ",station[1])
					failed=true
	for b in g.bridge_sites:
		if g._river_distance(b[0].x,b[0].y)>.05: failed=true
		var y=g.walk_height(b[0].x,b[0].y)
		if not is_finite(y) or y < b[2][6]-.001:
			failed=true
	# Check the actual outer mesh, including both sides of each corner.
	for node in g.world.get_children():
		if node is Label3D and node not in g.market.signs and not node.fixed_size: failed=true
	var market=g.market
	var shops:={}
	for site in market.sites:
		if not shops.has(site[3]): shops[site[3]]=[]
		shops[site[3]].append(site[0])
		if market.nearby(site[2])!=site[0]: failed=true
	for i in 180:
		if not shops.has(i) or shops[i].slice(0,3)!=[0,1,2]: failed=true
	if market.sites.size()!=1116: failed=true
	print("Stores ",market.sites.size()," across ",shops.size()," towns")
	var event:=InputEventKey.new()
	event.pressed=true
	var door:Vector3=market.sites[0][2]
	market.refresh(door,true)
	if not market.signs[0].visible or market.signs[0].fixed_size: failed=true
	for key in [KEY_E,KEY_B,KEY_B,KEY_B,KEY_ESCAPE]:
		event.physical_keycode=key
		if not market.handle(event,door): failed=true
	if market.copper!=600 or market.bag.get("Iron jian")!=2 or market.active!=-1: failed=true
	for key in [KEY_E,KEY_DOWN,KEY_DOWN,KEY_S,KEY_S,KEY_S,KEY_ESCAPE]:
		event.physical_keycode=key
		market.handle(event,market.sites[2][2])
	if market.copper!=1440 or not market.bag.is_empty() or market.active!=-1: failed=true
	var terrain=g.world.get_node("FrontierTerrain")
	var data=terrain.mesh.surface_get_arrays(0)
	var vertices:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var lowest=INF
	var highest=-INF
	for v in vertices:
		var distance=maxf(absf(v.x)-g.WORLD_W*.5,absf(v.z)-g.WORLD_H*.5)
		if distance>=3200:
			lowest=minf(lowest,v.y)
			highest=maxf(highest,v.y)
	if not is_finite(lowest) or lowest<500 or highest>1550: failed=true
	print("Outer range ",lowest," to ",highest," m")
	# Rivers fall towards the mouth. The coarse terrain grid allows small ripples.
	for i in g.channels.size():
		var line:PackedVector2Array=g.channels[i]
		var downhill:bool=g.water_levels[i][0]>=g.water_levels[i][-1]
		var low:=INF
		var climb:=0.0
		for j in line.size():
			var p:=line[j if downhill else line.size()-1-j]
			var y:float=g.height_at(p.x,p.y)
			low=minf(low,y)
			climb=maxf(climb,y-low)
		if climb>12:
			print("River ",i," climbs ",climb," m")
			failed=true
	# Each named mountain has its top at its marker, and falls away on all sides.
	for place in g.place_sites:
		if place[1]!="mountain": continue
		var spot:=Vector2(place[3].x,place[3].z)
		var plan:Array=g.SUMMITS.filter(func(row): return row[0].distance_to(spot)<25)[0]
		var top:float=g.height_at(spot.x,spot.y)
		var highest_near:=top
		for x in range(-12,13):
			for z in range(-12,13): highest_near=maxf(highest_near,g.height_at(spot.x+x*40,spot.y+z*40))
		var fall:=INF
		for i in 32:
			var p:=spot+Vector2.from_angle(i*TAU/32)*300
			fall=minf(fall,top-g.height_at(p.x,p.y))
		print(place[0]," ",int(top)," m, falls at least ",int(fall)," m within 300 m")
		if top<plan[1]-40 or highest_near>top+15 or fall<60: failed=true
	for lake in g.LAKES:
		var c:Vector2=lake[0]
		var margin:=INF
		var steepest:=0.0
		for i in 180:
			var dir:=Vector2.from_angle(i*TAU/180)
			var radius:=1.0/(dir/Vector2(990,650)).length()
			var last:=lake[1] as float
			for j in range(-300,861,40):
				var point:=c+dir*(radius+j)
				var h:float=g.height_at(point.x,point.y)
				if j>-300: steepest=maxf(steepest,absf(h-last)/40)
				last=h
		print("Max bank grade ",steepest)
		if steepest>.55: failed=true
		for i in 360:
			var p:=c+Vector2.from_angle(i*TAU/360)*Vector2(1400,920)
			margin=minf(margin,g.height_at(p.x,p.y)-lake[1])
		print(lake[4]," shore clearance ",margin)
		if margin<1 or g.height_at(c.x,c.y)>=lake[1]: failed=true
		for dx in [-55,0,55]:
			for dz in [-58,0,58]:
				if absf(g.height_at(c.x+dx,c.y-signf(c.y)*920+dz)-lake[1]-15)>.1: failed=true
	# Solid buildings, open gates and reachable shop counters.
	var into_house:=0
	for site in market.sites:
		var tr:Transform3D=site[1]
		var front:Vector3=site[2]
		var from:=Vector2(front.x,front.z)
		if g.overlap(from)>.01:
			print("Blocked shop front in ",g.Towns.TOWNS[site[3]][0])
			failed=true
		var end:Vector2=g.slide(from,Vector2(tr.origin.x,tr.origin.z))
		if g.overlap(end)>.02 or end.distance_to(Vector2(tr.origin.x,tr.origin.z))<2.5: into_house+=1
	if into_house>0:
		print("Walked into shops: ",into_house)
		failed=true
	for gate in g.gate_sites:
		var centre:=Vector2(g.Towns.TOWNS[gate[0]][4],g.Towns.TOWNS[gate[0]][5])
		var out:Vector2=centre.direction_to(gate[1])
		for lane in [-2,0,2]:
			var goal:Vector2=gate[1]+out*8+out.orthogonal()*lane
			if g.slide(goal-out*16,goal).distance_to(goal)>.05:
				print("Gate blocked in ",g.Towns.TOWNS[gate[0]][0])
				failed=true
	for ti in g.ports:
		var tr:Transform3D=g.ports[ti]
		var shore:=tr*Vector3(0,0,-3.5)
		var deck_end:=tr*Vector3(0,0,8)
		var goal:=Vector2(deck_end.x,deck_end.z)
		if g.slide(Vector2(shore.x,shore.z),goal).distance_to(goal)>.1:
			print("Dock blocked in ",g.Towns.TOWNS[ti][0])
			failed=true
	print("Solid cells ",g.solids.size())
	if failed: push_error("Generated world check failed")
	quit(1 if failed else 0)
