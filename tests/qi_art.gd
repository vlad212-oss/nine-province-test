extends SceneTree
const Fx=preload("res://scripts/spells/spell_fx.gd")
const Canvas=preload("res://scripts/spells/fx_canvas.gd")
func _initialize():
	run.call_deferred()

func run():
	var failed:=false
	for width in [400,1200]:
		var view:=SubViewport.new()
		view.size=Vector2i(width,width*3/5)
		root.add_child(view)
		var camera:=Camera3D.new()
		view.add_child(camera)
		var canvas:=Canvas.new()
		view.add_child(canvas)
		var low:=0
		var deep:=0
		var pos:=Vector3(.32,.68,-8)
		for id in Fx.Book.all()+[Fx.Book.PALM]:
			var shot:={"pos":pos,"skill":id,"trail":[],"reach":1.0,"size":1.0 if low>0 and id==Fx.Book.PALM else 0.0}
			canvas.begin(camera)
			Fx.shot(canvas,.24,shot)
			var q:float=Fx.detail(shot)
			if canvas.points.is_empty(): failed=true
			if q<.24:
				low+=1
				Fx.burst(canvas,pos,.28,Color.WHITE,1,q)
				for v in canvas.points:
					var pixel:=canvas.spot(v)/3
					if pixel.distance_to(pixel.round())>.002:
						print("Off grid ",pixel," spell ",id)
						failed=true
						break
			if q>=.53:
				deep+=1
				var bounds:=AABB(pos,Vector3.ZERO)
				for v in canvas.points: bounds=bounds.expand(v)
				if bounds.position.z>=pos.z or bounds.end.z<=pos.z: failed=true
		print(width,"px across: ",low," pixel casts, ",deep," depth casts")
		if low<10 or deep<10: failed=true
		view.free()
	quit(1 if failed else 0)
