extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	var failed=false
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
	print("Connected ", reached.size()," houses ",total," trees ",g.tree_count," bridges ",g.bridge_sites.size()," lamps ",g.lantern_points.size()," links ",g.town_links.size())
	g._toggle_mode()
	print("player ",g.player_pos," nearest ",g._nearest_town(g.player_pos))
	if reached.size()!=180 or total!=12960 or g.bridge_sites.is_empty() or g.tree_count==0 or g.lantern_points.is_empty():
		failed=true
	for b in g.bridge_sites:
		var y=g.walk_height(b[0].x,b[0].y)
		if not is_finite(y) or y < b[2][6]-.001:
			failed=true
	if failed: push_error("Generated world check failed")
	quit(1 if failed else 0)
