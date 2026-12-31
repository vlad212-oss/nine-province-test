extends SceneTree
## The 3D world gets less sharp on a slow card, sharp again later, and never flickers.
const Auto:=preload("res://scripts/auto_resolution.gd")
var failed:=false

func check(ok:bool,what:String):
	if not ok:
		failed=true
		push_error("FAILED: "+what)

## A pretend card: `full` ms at full resolution, `fixed` ms whatever the resolution.
func play(auto,full:float,fixed:float,samples:int) -> int:
	var changes:=0
	for i in samples:
		var was:float=auto.sharp
		auto.decide(fixed+full*auto.sharp*auto.sharp)
		if auto.sharp!=was: changes+=1
	return changes

func _initialize():
	var auto=Auto.new()
	check(play(auto,6,1,100)==0 and auto.sharp==1,"A fast card stays at full resolution")
	auto.decide(40); auto.decide(5)
	check(auto.sharp==1,"One slow moment changes nothing")
	play(auto,22,2,40)
	check(auto.sharp<1 and 2+22*auto.sharp*auto.sharp<=Auto.LIMIT,"A slow card ends up under 90%")
	check(play(auto,22,2,200)==0,"It settles instead of going up and down")
	play(auto,6,1,200)
	check(auto.sharp==1,"Sharp again when there is room")
	play(auto,200,0,40)
	check(is_equal_approx(auto.sharp,Auto.LEAST),"Never below half")
	auto.free()
	auto=Auto.new()
	play(auto,0,30,12)
	check(auto.sharp==1 and auto.rest>0,"Stays sharp when fewer pixels do not help")
	auto.free()
	print("auto resolution ","FAILED" if failed else "ok")
	quit(1 if failed else 0)
