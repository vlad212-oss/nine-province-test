extends RefCounted

const NAMES:=["Iron Revenant","Meridian Thief","Drowned Abbot","Hollow Sun","Second Self","Keeper of Debts","Warden of the Ninth Gate"]
const FOES:=[
	preload("res://assets/characters/red_robed_warrior.png"),
	preload("res://assets/characters/white_robed_cultivator.png"),
	preload("res://assets/characters/grey_robed_swordsman.png")
]
const CENTER:=Vector2.ZERO
const BOUNDS:=Rect2(-432,-330,864,660)
const CRIMSON:=Color("ff684f")
const CYAN:=Color("72f5da")
const GOLD:=Color("ffc26b")
const PALE:=Color("eee7ce")
enum Style { BLADE, SEER, GUARD }

class Spirit:
	var pos:Vector2
	var aim:Vector2
	var style:int
	var hp:int
	var maximum:int
	var wait:float
	var charge:=0.0
	var flash:=0.0
	var leader:=false

var foes:Array[Spirit]=[]
var bolts:Array=[]
var keys:Dictionary={}
var player:=CENTER+Vector2(-225,0)
var health:=5
var invulnerable:=0.0
var time:=0.0
var tier:int
var major:bool
var direct:=false

func _init(rank:int,is_major:bool):
	tier=rank
	major=is_major
	var count:=1+int(tier>=2)+int(tier>=5) if major else 1+int(tier>=4)
	for i in count:
		var s:=Spirit.new()
		s.leader=i==0 and major
		s.pos=CENTER+[Vector2(228,0),Vector2(78,-112),Vector2(140,113)][i]
		s.style=[0,1,2,0,1,2,0][tier] if i==0 else (1 if i==1 else 2)
		s.maximum=126+tier*35 if s.leader else 60+tier*9
		s.hp=s.maximum
		s.wait=.55+i*.43
		foes.append(s)

func movement() -> Vector2:
	return Vector2(int(keys.has(KEY_D))-int(keys.has(KEY_A)),int(keys.has(KEY_S))-int(keys.has(KEY_W))).normalized()

const SKILLS:=["","Palm Strike","Qi Palm Wave","Heavenly Palm"]
const COST:=[0,8,22,55]
const DAMAGE:=[0,18,34,80]
const SPEED:=[0,26,20,15]
const COOLDOWN:=[0.0,.45,1.1,2.6]
const RADIUS:=[0.0,.95,1.35,2.1]
var qi:=100.0
var skill:=1
var timers:=[0.0,0.0,0.0,0.0]
var shots:Array=[]
var yaw:=-PI/2
var pitch:=-.035
var height:=0.0
var vy:=0.0
var qi_run:=false
var last_shift:=-2.0
const Arena=preload("res://scripts/cultivation/spirit_arena.gd")
var arena:Arena
var camera:Camera3D
var feedback:=""
var message_time:=0.0

func enter(ui):
	arena=Arena.new()
	ui.add_child(arena)
	camera=arena.camera
	arena.sync(self)
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func leave():
	if is_instance_valid(arena): arena.queue_free()
	arena=null
	camera=null
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func aim(relative:Vector2):
	yaw-=relative.x*.0026
	pitch=clampf(pitch-relative.y*.0026,-1.45,1.45)

func key(code:int,down:bool):
	if not down:
		keys.erase(code)
		return
	if health<=0 or foes.is_empty(): return
	keys[code]=true
	match code:
		KEY_1,KEY_2,KEY_3: skill=code-KEY_1+1
		KEY_F: cast()
		KEY_SPACE:
			if height==0: vy=5.2
		KEY_CAPSLOCK: qi_run=not qi_run
		KEY_SHIFT:
			if time-last_shift<.35: qi_run=not qi_run
			last_shift=time

func cast():
	if timers[skill]>0 or qi<COST[skill]:
		feedback="Gather more qi" if qi<COST[skill] else "Recovering"
		message_time=.36
		return
	qi-=COST[skill]
	timers[skill]=COOLDOWN[skill]
	var dir:=Vector3.FORWARD.rotated(Vector3.RIGHT,pitch).rotated(Vector3.UP,yaw)
	var start:=arena.point(player,1.58+height)+dir*.8
	shots.append({"pos":start,"vel":dir*SPEED[skill],"skill":skill,"life":2.6,"trail":[]})

func travel(dt:float):
	var speed:=30.0 if qi_run else (9.0 if keys.has(KEY_SHIFT) else 5.0)
	player=(player+movement().rotated(-yaw)*speed*24*dt).clamp(BOUNDS.position,BOUNDS.end)
	vy-=14*dt
	height=maxf(0,height+vy*dt)
	if height<=0: vy=0
	message_time-=dt
	qi=minf(100,qi+11*dt)
	for i in range(1,4): timers[i]=maxf(0,timers[i]-dt)
	for i in range(shots.size()-1,-1,-1):
		var pr:Dictionary=shots[i]
		var prev:Vector3=pr.pos
		pr.trail.push_front(prev)
		if pr.trail.size()>8: pr.trail.pop_back()
		pr.pos+=pr.vel*dt
		pr.life-=dt
		var victim:Spirit
		var closest:=INF
		for s in foes:
			var center:=arena.point(s.pos,1.23 if s.leader else 1.05)
			var p:=Geometry3D.get_closest_point_to_segment(center,prev,pr.pos)
			if p.distance_to(center)<RADIUS[pr.skill] and prev.distance_to(center)<closest:
				victim=s
				closest=prev.distance_to(center)
		if victim!=null:
			victim.hp-=DAMAGE[pr.skill]
			victim.flash=.2
			feedback="−%d   %s"%[DAMAGE[pr.skill],SKILLS[pr.skill]]
			message_time=.45
			if victim.hp<=0: foes.erase(victim)
		if victim!=null or pr.life<=0 or pr.pos.y<0: shots.remove_at(i)

func hurt():
	if invulnerable<=0:
		health-=1
		invulnerable=.72

func strike(s:Spirit):
	match s.style:
		Style.BLADE:
			var end:Vector2=s.aim
			if player.distance_to(Geometry2D.get_closest_point_to_segment(player,s.pos,end))<29: hurt()
			s.pos=end
		Style.SEER:
			var dir:=s.pos.direction_to(s.aim)
			if dir==Vector2.ZERO: dir=Vector2.LEFT
			var spread:=2 if tier>=4 else 1
			for i in range(-spread,spread+1):
				bolts.append([s.pos,dir.rotated(i*.27)*(190+tier*16)])
		Style.GUARD:
			if height<.45 and player.distance_to(s.pos)<125: hurt()
	s.wait=1.04-.068*tier
	if s.leader and tier>=3: s.style=(s.style+1)%3

func tick(dt:float):
	if health<=0 or foes.is_empty(): return
	time+=dt
	invulnerable=maxf(0,invulnerable-dt)
	travel(dt)
	for s in foes:
		s.flash=maxf(0,s.flash-dt)
		if s.charge>0:
			s.charge=maxf(0,s.charge-dt)
			if s.charge==0: strike(s)
			continue
		s.wait-=dt
		var distance:=player.distance_to(s.pos)
		var reach:float=[235,900,104][s.style]
		if distance<=reach and s.wait<=0:
			s.charge=.72-.05*tier
			s.aim=player
			if s.style==Style.BLADE:
				s.aim=(player+s.pos.direction_to(player)*42).clamp(BOUNDS.position,BOUNDS.end)
		else:
			var dir:=s.pos.direction_to(player)
			if s.style==Style.SEER and distance<240: dir=-dir
			elif distance<44: dir=Vector2.ZERO
			s.pos=(s.pos+dir*dt*(87+tier*10)).clamp(BOUNDS.position,BOUNDS.end)
	for i in range(bolts.size()-1,-1,-1):
		var b:Array=bolts[i]
		var prev:Vector2=b[0]
		b[0]+=b[1]*dt
		if height<.85 and player.distance_to(Geometry2D.get_closest_point_to_segment(player,prev,b[0]))<19:
			hurt()
			bolts.remove_at(i)
		elif not BOUNDS.grow(18).has_point(b[0]): bolts.remove_at(i)

	arena.sync(self)

func _to_screen(pos:Vector3) -> Vector2:
	return camera.unproject_position(pos)*3

func paint(ui):
	if arena==null: return
	ui.draw_texture_rect(arena.get_texture(),Rect2(0,0,1200,720),false)
	for pr in shots: _draw_palm_shot(ui,pr)
	for s in foes:
		var head:=arena.point(s.pos,2.8 if s.leader else 2.25)
		var sp:=_to_screen(head)
		if camera.is_position_behind(head) or sp.x<10 or sp.x>1190:
			var relative:Vector2=(s.pos-player).rotated(yaw)
			ui.arrow(Vector2(50 if relative.x<0 else 1150,360),3 if relative.x<0 else 1,CRIMSON)
		else:
			ui.draw_rect(Rect2(sp-Vector2(45,0),Vector2(90,6)),Color("331a2a"))
			ui.draw_rect(Rect2(sp-Vector2(45,0),Vector2(90.0*s.hp/s.maximum,6)),GOLD if s.leader else CRIMSON)
	ui.draw_rect(Rect2(0,0,1200,56),Color("081427cb"))
	ui.draw_rect(Rect2(0,618,1200,102),Color("081427df"))
	ui.text_at("SPIRIT PLANE     /     "+(NAMES[tier] if major else "Restless shades")+"      ·      %d remaining"%foes.size(),36,22,GOLD)
	ui.circle(Vector2(600,360),8,PALE,2)
	ui.draw_circle(Vector2(600,360),2,CYAN)
	if invulnerable>.4: ui.draw_rect(Rect2(4,4,1192,712),Color(CRIMSON,.7),false,9)
	if message_time>0: ui.text_at(feedback,412,18,GOLD)
	for i in range(1,4):
		var label:="%d   %s   ·   "%[i,SKILLS[i]]+("%.1fs"%timers[i] if timers[i]>0 else "%d qi"%COST[i])
		ui.text_at(label,652,21,GOLD if i==skill else PALE,200+(i-1)*400)
	ui.text_at("Spirit %d / 5      Qi %d / 100       Click or F   Cast       Shift   Sprint       Space   Jump       Esc   Retreat"%[health,int(qi)],695,19,CYAN)
	if time<.65:
		ui.draw_rect(Rect2(0,0,1200,720),Color(CYAN,.85*(1-time/.65)))
		ui.circle(Vector2(600,360),time*1140,GOLD,5)

func _draw_palm_shot(overlay,pr: Dictionary) -> void:
	var scale_ui:Vector2=overlay.size/Vector2(1200,720)
	var pos: Vector3 = pr["pos"]
	if camera.is_position_behind(pos):
		return
	var sk: int = pr["skill"]
	var dist := maxf(1.2, camera.position.distance_to(pos))
	var base: float = [0.0, 30.0, 52.0, 96.0][sk]
	var r := clampf(base * 9.0 / dist, 7.0, 190.0)
	var sp := _to_screen(pos)
	# smooth trail
	var trail: Array = pr["trail"]
	for i in trail.size():
		var tp: Vector3 = trail[i]
		if camera.is_position_behind(tp):
			continue
		var tsp := _to_screen(tp)
		var f := 1.0 - float(i) / float(maxi(1, trail.size()))
		overlay.draw_circle(tsp, r * 0.75 * f,
			Color(0.45, 0.8, 1.0, 0.16 * f * float(sk)))
	# outer glow — smoother and larger for harder skills
	for ring in 4:
		var rr := r * (1.9 - float(ring) * 0.32)
		overlay.draw_circle(sp, rr,
			Color(0.4, 0.78, 1.0, 0.05 + 0.035 * float(sk)))
	# the palm itself: a glowing handprint, fingers up
	var palm_col := Color(0.82, 0.96, 1.0, 0.95)
	var core_col := Color(1.0, 1.0, 1.0, 0.98)
	# fingers: four long, thumb to the side
	var finger_len := [0.78, 1.0, 1.08, 0.92]
	for i in 4:
		var fx := sp.x + (float(i) - 1.5) * r * 0.34
		var top: float = sp.y - r * (0.55 + finger_len[i] * 0.75)
		overlay.draw_line(Vector2(fx, sp.y - r * 0.25), Vector2(fx, top),
			palm_col, r * 0.3, true)
		overlay.draw_circle(Vector2(fx, top), r * 0.15, palm_col)
	# thumb
	overlay.draw_line(sp + Vector2(-r * 0.42, r * 0.18),
		sp + Vector2(-r * 0.95, -r * 0.42), palm_col, r * 0.3, true)
	overlay.draw_circle(sp + Vector2(-r * 0.95, -r * 0.42), r * 0.15, palm_col)
	# palm pad
	overlay.draw_set_transform(sp*scale_ui, 0.0, scale_ui*Vector2(1.0, 1.18))
	overlay.draw_circle(Vector2.ZERO, r * 0.62, palm_col)
	overlay.draw_circle(Vector2.ZERO, r * 0.38, core_col)
	overlay.draw_set_transform(Vector2.ZERO, 0.0, scale_ui)
	# rotating qi ring for wave / heavenly palm
	if sk >= 2:
		var rr := r * (1.45 + 0.12 * sin(time * 9.0))
		overlay.draw_arc(sp, rr, time * 2.6, time * 2.6 + TAU * 0.82, 64,
			Color(0.65, 0.92, 1.0, 0.85), 3.0 + float(sk), true)
	if sk >= 3:
		var rr2 := r * 1.85
		overlay.draw_arc(sp, rr2, -time * 1.7, -time * 1.7 + TAU * 0.7, 72,
			Color(1.0, 0.9, 0.6, 0.8), 4.0, true)


