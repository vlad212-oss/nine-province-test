extends SceneTree
## Money is split into the right coins, and money, bag and realm survive a restart.
const Money:=preload("res://scripts/money.gd")
const PATH:="user://money_save_test.cfg"
const REALM_PATH:="user://money_save_test_realm.cfg"
var failed:=false

func check(ok:bool,what:String):
	if not ok:
		failed=true
		push_error(what)

func _initialize():
	run.call_deferred()

func market():
	var m=preload("res://scripts/market.gd").new()
	m.save_path=PATH
	m.restore()
	return m

func run():
	for path in [PATH,REALM_PATH]: preload("res://scripts/safe_save.gd").erase(path)
	check(Money.text(0)=="no money" and Money.short(0)=="0c","Nothing")
	check(Money.text(999)=="999 copper","Copper")
	check(Money.text(2_300)=="2 silver  300 copper","Silver")
	check(Money.text(Money.GOLD)=="1 gold","Gold")
	check(Money.text(Money.LOW*100)=="1 middle stone","Middle stone")
	check(Money.text(Money.HIGH*100+Money.LOW*2)=="1 peak stone  2 low stones","Peak stone")
	check(Money.short(Money.LOW*5+Money.GOLD)=="5 low 1g","Short")
	# Splitting never loses a coin.
	var rng:=RandomNumberGenerator.new()
	rng.seed=3
	for i in 5000:
		var sum:=0
		var amount:=absi(rng.randi()*rng.randi_range(1,4000))
		for part in Money.split(amount,9): sum+=part[0][2]*part[1]
		check(sum==amount,"Lost money")

	var m=market()
	check(m.copper==2*Money.SILVER and m.bag.is_empty(),"A new game")
	m.active=0
	m.exchange(true)
	m.collect({"Golden core":2,"Steppe wolf pelt":3})
	m.copper=3*Money.HIGH*100+7
	m.store()
	m.free()
	m=market()
	check(m.copper==3*Money.HIGH*100+7,"Money after a restart")
	check(m.bag=={"Iron jian":1,"Golden core":2,"Steppe wolf pelt":3},"Bag after a restart")
	m.collect({"Whetstone":1})
	m.free()
	# A broken file falls back to the save before it.
	var file:=FileAccess.open(PATH,FileAccess.WRITE)
	file.store_string("")
	file.close()
	m=market()
	check(m.copper==3*Money.HIGH*100+7 and m.bag.get("Golden core")==2 and not m.bag.has("Whetstone"),"Older copy")
	# Items that no longer exist are skipped.
	var cfg:=ConfigFile.new()
	cfg.set_value("purse","copper",-5)
	cfg.set_value("bag","Gone item",4)
	cfg.set_value("bag","Whetstone",2)
	cfg.save(PATH)
	m.restore()
	check(m.copper==0 and m.bag=={"Whetstone":2},"Unknown item")
	m.free()

	var path=preload("res://scripts/cultivation/breakthrough.gd").new()
	path.save_path=REALM_PATH
	root.add_child(path)
	for i in 3:
		path.prepare()
		path.gathered+=100.5
		path.advance()
	var reached:=[path.realm,path.stage,path.gathered]
	path.free()
	path=preload("res://scripts/cultivation/breakthrough.gd").new()
	path.save_path=REALM_PATH
	root.add_child(path)
	check(reached[0]>0 and [path.realm,path.stage,path.gathered]==reached,"Realm after a restart")
	path.free()
	# A save from before qi was counted keeps its realm and may go on from there.
	preload("res://scripts/safe_save.gd").erase(REALM_PATH)
	cfg=ConfigFile.new()
	cfg.set_value("path","realm",4)
	cfg.set_value("path","stage",0)
	cfg.save(REALM_PATH)
	path=preload("res://scripts/cultivation/breakthrough.gd").new()
	path.save_path=REALM_PATH
	path.load_progress()
	check(path.realm==4 and path.gathered==4000 and not path.ready_to_advance(),"Old save")
	path.free()
	for old in [PATH,REALM_PATH]: preload("res://scripts/safe_save.gd").erase(old)
	print("Money and saving ","FAILED" if failed else "passed")
	quit(1 if failed else 0)
