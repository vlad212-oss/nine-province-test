extends SceneTree

func _initialize():
	run.call_deferred()

func press(code:int):
	var key:=InputEventKey.new()
	key.physical_keycode=code
	key.pressed=true
	root.push_input(key,true)
	key.pressed=false
	root.push_input(key,true)

func run():
	var g=load("res://main.tscn").instantiate()
	g.spellbook.book.file="user://travel_test_book.cfg"
	if FileAccess.file_exists(g.spellbook.book.file):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(g.spellbook.book.file))
	g.cultivation.save_path="user://travel_test_path.cfg"
	preload("res://scripts/safe_save.gd").erase(g.cultivation.save_path)
	root.add_child(g)
	await process_frame
	g.cultivation.realm=1   # high enough to learn the first sword spell
	press(KEY_TAB)
	await process_frame
	var origin:Vector3=g.player_pos
	var view:Transform3D=g.camera.transform
	var mouse:=Input.mouse_mode
	for code in [KEY_C,KEY_P,KEY_F,KEY_ENTER]:
		press(code)
		await process_frame
	var f=g.cultivation.fight
	if f==null or f.arena==null or f.camera.get_world_3d()==g.camera.get_world_3d():
		push_error("No independent spiritual plane")
		quit(1)
		return
	var initial:Vector3=f.camera.position
	var motion:=InputEventMouseMotion.new()
	motion.relative=Vector2(12,2)
	root.push_input(motion,true)
	press(KEY_SPACE)
	press(KEY_2)
	var click:=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	root.push_input(click,true)
	var unspent:bool=f.qi==100   # a click must not cast
	press(KEY_F)
	await process_frame
	await process_frame
	var ok:bool=unspent and f.height>0 and f.camera.position.y>initial.y and f.book.ready==2 and f.qi<85 and f.yaw< -PI/2
	var frozen:float=f.time
	press(KEY_B)
	await process_frame
	ok=ok and g.spellbook.visible and f.time==frozen
	for code in [KEY_RIGHT,KEY_ENTER,KEY_2,KEY_B,KEY_F]:
		press(code)
	await process_frame
	ok=ok and not g.spellbook.visible and f.book.slots[1]==16 and f.timers[16]>0 and f.timers[2]>0
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.spellbook.book.file))
	press(KEY_ESCAPE)
	await process_frame
	ok=ok and not g.cultivation.visible and f.arena==null and g.player_pos.is_equal_approx(origin) and view.is_equal_approx(g.camera.transform) and Input.mouse_mode==mouse
	print("Independent arena, jump, aim, cast, retreat and map restoration ",ok)
	quit(0 if ok else 1)
