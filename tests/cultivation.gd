extends SceneTree
const UI=preload("res://scripts/cultivation/breakthrough.gd")
const T=preload("res://scripts/cultivation/trials.gd")
const G=T.Game
const PATH="user://breakthrough_test_only.cfg"
var ui:=UI.new()

func _initialize():
	run.call_deferred()

func press(code:int,down:=true):
	var event:=InputEventKey.new()
	event.physical_keycode=code
	event.pressed=down
	ui.handle(event)

func step(t:T):
	match t.kind:
		G.HAMMER:
			if absf(t.gauge-t.target)<.07: press(KEY_SPACE)
		G.STILL:
			press(KEY_SPACE,t.gauge<t.target)
		G.CORE,G.TWIN:
			if absf(angle_difference(t.phase,t.target))<.18: press(KEY_SPACE)
		G.POUR:
			press(KEY_SPACE,t.gauge<t.target)
		G.DOMAIN,G.RAIN:
			var diff:=angle_difference(t.gauge,t.target) if t.kind==G.DOMAIN else t.target-t.gauge
			press(KEY_RIGHT,diff>.06)
			press(KEY_LEFT,diff<-.06)
		G.STORM:
			if t.phase>.75: press(t.expected())
		_:
			if t.reveal<=0: press(t.expected())

const HOLDS:=[20,8,45]   # how much qi the test player pours into each palm
var tries:=0

func duel():
	var hold:int=HOLDS[tries%HOLDS.size()]
	press(KEY_ENTER)
	for i in 2700:
		if ui.mode!=UI.Mode.FIGHT: break
		var f=ui.fight
		var target=f.foes[0]
		var danger=false
		for enemy in f.foes:
			if enemy.pos.distance_to(f.player)<target.pos.distance_to(f.player): target=enemy
			if enemy.charge>0 and enemy.charge<.16: danger=true
		var offset:Vector2=target.pos-f.player
		f.aim(Vector2(-wrapf(atan2(-offset.x,-offset.y)-f.yaw,-PI,PI)/.0026,(f.pitch-atan2(1.13-1.58-f.height,offset.length()/24))/.0026))
		press(KEY_D,true)
		press(KEY_SHIFT,true)
		if danger: press(KEY_SPACE)
		if f.charge>=hold or (f.charge>0 and f.qi<=0): press(KEY_F,false)
		elif f.charge==0 and f.qi>=hold and f.timers[1]<=0:
			press(KEY_F)
			if hold==8: press(KEY_F,false)
		ui._process(1.0/60)

func run():
	preload("res://scripts/safe_save.gd").erase(PATH)
	ui.save_path=PATH
	root.add_child(ui)
	ui.set_process(false)
	ui.open()
	await process_frame
	# Without enough qi there is no attempt.
	press(KEY_ENTER)
	if ui.mode!=UI.Mode.READY or ui.needed()!=50:
		push_error("Began without enough qi")
		quit(1)
		return
	var last:=0.0
	for r in 7:
		for s in T.COUNTS[r]:
			ui.realm=r
			ui.stage=s
			if ui.needed()<=last:
				push_error("Qi needed does not grow")
				quit(1)
				return
			last=ui.needed()
	if last!=60000: quit(1); return
	ui.realm=0
	ui.stage=0
	ui.gathered=60000
	press(KEY_ENTER)
	for i in 2:
		press(KEY_SPACE)
		for j in 25: ui._process(.02)
	if ui.mode!=UI.Mode.LOST or ui.realm!=0:
		push_error("Failure changed progress")
		quit(1)
		return
	press(KEY_ESCAPE)
	ui.open()
	# A lost duel must leave a successful trial uncommitted.
	press(KEY_ENTER)
	for i in 1500:
		if ui.mode!=UI.Mode.PLAY: break
		step(ui.trial)
		ui._process(1.0/60)
	press(KEY_ENTER)
	for i in 600:
		ui._process(.05)
		if i%50==0: await process_frame
	if ui.mode!=UI.Mode.LOST or ui.realm!=0 or FileAccess.file_exists(PATH):
		push_error("Defeat bypassed the spirit gate")
		quit(1)
		return
	press(KEY_ESCAPE)
	ui.open()
	var fights:=0
	var count:=0
	var visions:=0
	while ui.realm<7 and count<35:
		press(KEY_ENTER)
		await process_frame
		for i in 2100:
			if ui.mode!=UI.Mode.PLAY: break
			step(ui.trial)
			ui._process(1.0/60)
		if ui.mode==UI.Mode.CHALLENGE:
			await process_frame
			fights+=1
			duel()
			print("Spirit fight ",count," HP ",ui.fight.health)
			# A lost fight may be tried again, with another way of fighting.
			if ui.mode==UI.Mode.LOST and tries<HOLDS.size()-1:
				tries+=1
				fights-=1
				continue
			tries=0
		if ui.mode==UI.Mode.VISION:
			visions+=1
			for i in 10:
				ui._process(.46)
				await process_frame
		if ui.mode!=UI.Mode.WON or not ui.saved:
			push_error("Cannot clear "+T.TITLES[ui.trial.kind])
			quit(1)
			return
		var copy:=UI.new()
		copy.save_path=PATH
		copy.load_progress()
		if copy.realm!=ui.realm or copy.stage!=ui.stage:
			quit(1)
			return
		copy.free()
		count+=1
		press(KEY_ENTER)
		await process_frame
	press(KEY_P)
	var before:=FileAccess.get_file_as_string(PATH)
	press(KEY_F)
	duel()
	if ui.mode!=UI.Mode.VISION or FileAccess.get_file_as_string(PATH)!=before:
		quit(1)
		return
	press(KEY_ENTER)
	press(KEY_ENTER)
	for i in 13:
		if ui.practice!=i: quit(1); return
		if i<7:
			press(KEY_V)
			ui._process(.5)
			await process_frame
			press(KEY_ENTER)
		press(KEY_RIGHT)
		await process_frame
	press(KEY_P)
	if ui.realm!=7 or ui.practice!=-1: quit(1); return
	print("Completed ",count," breakthroughs including ",visions," visions")
	preload("res://scripts/safe_save.gd").erase(PATH)
	quit(0 if count==34 and visions==7 and fights==17 else 1)
