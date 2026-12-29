extends SceneTree
## Breakthroughs that need more than qi, and what they use up.
const Save:=preload("res://scripts/safe_save.gd")
const Items:=preload("res://scripts/items.gd")
var failed:=false
var g

func check(ok:bool,what:String):
	if not ok:
		failed=true
		push_error(what)

func _initialize():
	run.call_deferred()

func stand(zone):
	g.player_pos=Vector3(zone.centre.x,0,zone.centre.y)

func run():
	g=load("res://main.tscn").instantiate()
	g.market.save_path="user://requirements_test_bag.cfg"
	g.cultivation.save_path="user://requirements_test_path.cfg"
	g.spellbook.book.file="user://requirements_test_spells.cfg"
	for file in [g.market.save_path,g.cultivation.save_path,g.spellbook.book.file]: Save.erase(file)
	root.add_child(g)
	await process_frame
	g.set_process(false)
	var path=g.cultivation
	var market=g.market
	var town=g.magic.zones.filter(func(z): return z.name.begins_with("Outside"))[0]
	var peak=g.magic.zones.filter(func(z): return z.name=="Celestial Peak")[0]
	path.gathered=60000
	for realm in 7:
		path.realm=realm
		path.stage=path.Trial.COUNTS[realm]-1
		var need:Dictionary=path.REQUIRES.get(realm+1,{})
		for item in need.get("items",{}): check(Items.LIST.has(item),"No such item "+item)
		market.bag={"Whetstone":1}
		market.copper=5
		g.spellbook.book.known={1:true,2:true,3:true}
		stand(town)
		path.prepare()
		check(path.ready_to_advance()==need.is_empty(),"Requirement ignored at realm %d"%realm)
		# One thing after another, and never ready before the last.
		var lines:int=path.checklist().size()
		var done:=0
		for item in need.get("items",{}):
			market.bag[item]=need.items[item]+1
			done+=1
			check(path.checklist().filter(func(l): return l[1]).size()==done,"Item not counted "+item)
		if need.has("copper"):
			market.copper+=need.copper
			done+=1
		if need.has("school"):
			check(g.spellbook.book.learn(path.Book.SCHOOLS[need.school][1]),"Needed spell cannot be learned yet")
			done+=1
		check(path.checklist().filter(func(l): return l[1]).size()==done,"List at realm %d"%realm)
		if done<lines:
			check(not path.ready_to_advance(),"Place ignored at realm %d"%realm)
			stand(peak)
		check(path.ready_to_advance(),"Not ready at realm %d"%realm)
		path.gathered=path.needed()-1
		check(not path.ready_to_advance(),"Qi ignored")
		path.gathered=60000
		path.advance()
		check(path.realm==realm+1 and market.copper==5 and market.bag.get("Whetstone")==1,"Payment")
		for item in need.get("items",{}): check(market.bag.get(item)==1,"Used up the wrong amount of "+item)
		# Stages inside a realm need only qi.
		if path.realm<7:
			market.bag.clear()
			check(path.checklist().is_empty() and path.ready_to_advance(),"Stage needs more than qi")
	for file in [market.save_path,path.save_path,g.spellbook.book.file]: Save.erase(file)
	print("Requirements ","FAILED" if failed else "passed")
	quit(1 if failed else 0)
