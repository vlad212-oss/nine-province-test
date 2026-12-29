extends SceneTree
## Beast drops, picking them up, the bag and selling them.
const Items:=preload("res://scripts/items.gd")
const Beast:=preload("res://assets/beasts/spirit_beast.gd")
var failed:=false
var g

func _initialize():
	run.call_deferred()

func check(ok:bool,what:String):
	if ok: return
	failed=true
	print("FAILED: ",what)

func press(code:int):
	var key:=InputEventKey.new()
	key.physical_keycode=code
	key.pressed=true
	root.push_input(key,true)

func shop(trade:int) -> Vector3:
	for site in g.market.sites:
		if site[0]==trade: return site[2]
	return Vector3.ZERO

func run():
	for item in Items.LIST:
		check(ResourceLoader.exists(Items.FOLDER+Items.LIST[item][0]+".png"),"No picture for "+item)
		check(Items.picture(item)==Items.picture(item) and Items.pictures.has(item),"Picture is not kept: "+item)
		check(Items.price(item)>0 and Items.KINDS.has(Items.kind(item)),"Bad entry "+item)
	check(Items.MATERIALS.size()==Beast.NAMES.size() and Items.CORES.size()==Beast.REALMS.size(),"One material per beast, one core per realm")
	g=load("res://main.tscn").instantiate()
	g.spellbook.book.file="user://loot_test_only.cfg"
	g.market.save_path="user://loot_test_bag.cfg"
	preload("res://scripts/safe_save.gd").erase(g.market.save_path)
	g.cultivation.save_path="user://loot_test_path.cfg"
	preload("res://scripts/safe_save.gd").erase(g.cultivation.save_path)
	root.add_child(g)
	await process_frame
	for trade in g.market.TRADES: check(Items.LIST.has(trade[2]) and Items.LIST.has(trade[3]),"Unknown ware in "+trade[0])
	press(KEY_TAB)
	await process_frame
	g.set_process(false)

	# Every beast at every realm leaves the right things.
	for species in 9:
		for realm in 8:
			var beast:=Beast.new(species,Vector3.ZERO,1,realm)
			var found:Array=g.loot.contents(beast)
			check(found.count(Items.MATERIALS[species])==1+realm/3,"Material amount")
			check((Items.CORES[realm] in found)==(realm>0),"Core of the realm")

	# Beat a real one with a spell, wait, then walk over what it left.
	var m=g.magic
	var zone=m.zones.filter(func(z): return z.name=="The Steppe")[0]
	check(zone.spawn(g,Vector2.INF,0,m.wild_rng),"No room on the steppe")
	var beast=Beast.new(6,zone.beasts[0].spot,1,3)
	zone.beasts=[beast]
	zone.awake=true
	g.player_pos=beast.spot+Vector3(6,0,0)
	g.player_pos.y=g.walk_height(g.player_pos.x,g.player_pos.z)
	g._update_camera(0)
	m.wild_scan=0
	m.wildlife(.02)
	m.strike(beast,999,"bolt")
	m.wildlife(.02)
	m.wildlife(.02)
	check(g.loot.pieces.size()==2,"A pile of pelts and a core on the ground, found %d"%g.loot.pieces.size())
	g._pick_up(g.loot.tick(1,g.player_pos,true))
	check(g.market.bag.is_empty(),"Picked up from too far away")
	g._pick_up(g.loot.tick(.1,beast.spot,false))
	check(g.market.bag.is_empty(),"Free camera picks things up")
	g._pick_up(g.loot.tick(.1,beast.spot,true))
	check(g.market.bag=={"Steppe wolf pelt":2,"Foundation core":1} and g.loot.pieces.is_empty(),"Picked up "+str(g.market.bag))
	check(m.feedback.contains("+2 Steppe wolf pelt"),"Message")

	# The bag stops time.
	g.set_process(true)
	press(KEY_I)
	await process_frame
	var clock:float=g.time
	for i in 4: await process_frame
	check(g.bag_view.visible and g.time==clock and g.bag_view.contents()[0]=="Foundation core","Bag")
	press(KEY_I)
	await process_frame
	check(not g.bag_view.visible,"Bag closes")
	g.set_process(false)

	# Clothing shop takes pelts but not cores, the apothecary the other way.
	for visit in [[1,"Steppe wolf pelt","Foundation core"],[3,"Foundation core","Steppe wolf pelt"]]:
		g.player_pos=shop(visit[0])
		press(KEY_E)
		check(g.market.active==visit[0],"Shop opens")
		var goods:Array=g.market.wares()
		check(visit[1] in goods and visit[2] not in goods,"Wrong goods in shop %d"%visit[0])
		var money:int=g.market.copper
		while g.market.wares()[g.market.cursor]!=visit[1]: press(KEY_DOWN)
		press(KEY_B)
		check(g.market.copper==money,"Bought a resale item")
		press(KEY_S)
		check(g.market.copper==money+Items.resale(visit[1]),"Sale price")
		press(KEY_ESCAPE)
	g.player_pos=shop(2)
	press(KEY_E)
	check("Steppe wolf pelt" in g.market.wares(),"Pawnshop takes everything")
	press(KEY_ESCAPE)

	g.loot.drop("Golden core",Vector3.ZERO)
	g.loot.tick(241,Vector3(500,0,500),true)
	check(g.loot.pieces.is_empty(),"Old drops disappear")
	print(Items.LIST.size()," items, loot ","FAILED" if failed else "passed")
	quit(1 if failed else 0)
