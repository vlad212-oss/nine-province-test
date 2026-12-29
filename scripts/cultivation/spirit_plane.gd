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
	var bound:=0.0
	var mark:=0.0
	var dot:=0.0
	var next_tick:=0.0
	var poison:=false

var foes:Array[Spirit]=[]
var bolts:Array=[]
var keys:Dictionary={}
var player:=CENTER+Vector2(-225,0)
var health:=5
var invulnerable:=0.0
var hurt_flash:=0.0   # red frame after a real hit, not while a ward runs out
var time:=0.0
var tier:int
var major:bool
var direct:=false

func _init(rank:int,is_major:bool):
	timers.resize(Book.DATA.size())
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

const Book=preload("res://scripts/spells/catalog.gd")
var book:=Book.new()
var pulse_color:=CYAN
var pulse:=0.0
var reflect:=0.0
var rebirth:=0.0
var haste:=0.0
var boost:=0.0
var slow:=0.0
var distraction:=0.0
var decoy:=Vector2.ZERO
var qi:=100.0
var skill:=1
var timers:=PackedFloat32Array()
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
	var id:int=book.slots[skill-1]
	var row:Array=Book.DATA[id]
	var effect:String=row[2]
	var power:int=row[5]
	if timers[id]>0 or qi<row[3] or (effect in ["fury","sacrifice"] and health<=1):
		feedback="Recovering" if timers[id]>0 else ("Gather more qi" if qi<row[3] else "Requires two spirit points")
		message_time=.36
		return
	qi-=row[3]
	timers[id]=row[4]
	var dir:=Vector3.FORWARD.rotated(Vector3.RIGHT,pitch).rotated(Vector3.UP,yaw)
	feedback=row[0]
	message_time=.52
	pulse_color=Book.SCHOOLS[row[1]][3]
	pulse=.36
	if effect in ["sacrifice","fury"]: health-=1
	match effect:
		"ward": invulnerable=maxf(invulnerable,1.1+power*.035)
		"reflect": reflect=4
		"focus": qi=minf(100,qi+35)
		"rebirth": rebirth=15
		"slow": slow=5
		"haste": haste=6
		"fury","sight": boost=8 if effect=="fury" else 6
		"decoy":
			decoy=player
			distraction=4
		"heal": health=mini(5,health+1+int(power/35.0))
		"clean","cleanse":
			bolts.clear()
			if effect=="cleanse": health=mini(5,health+1)
		"leap":
			vy=8.5
			invulnerable=maxf(invulnerable,1.1)
		"phase","blink":
			player=(player+Vector2(dir.x,dir.z).normalized()*(92+power*2)).clamp(BOUNDS.position,BOUNDS.end)
			invulnerable=maxf(invulnerable,2.1 if effect=="phase" else .45)
		"nova","burnnova","frostnova","roots","purge","bloom","sacrifice":
			if effect=="purge": bolts.clear()
			if effect=="bloom": health=mini(5,health+1)
			for s in foes:
				if player.distance_to(s.pos)<=288:
					damage(s,power*2 if effect=="sacrifice" else power,effect)
		_:
			var spread:=2 if effect in ["fan","burnfan"] else 0
			for i in range(-spread,spread+1):
				var ray:=dir.rotated(Vector3.UP,i*.145)
				var start:=arena.point(player,1.58+height)+ray*.8
				shots.append({"pos":start,"vel":ray*row[6],"skill":id,"life":2.6,"trail":[]})
			pulse=.12
	remove_dead()

func damage(s:Spirit,power:int,effect:String):
	var amount:=roundi(power*(1.4 if boost>0 else 1.0)*(1.4 if s.mark>0 else 1.0))
	s.hp-=amount
	s.flash=.2
	match effect:
		"freeze","root","stun","roots","frostnova":
			s.charge=0
			s.wait=.45
			s.bound=1.35 if effect=="stun" else 2.0
		"burn","burnfan","burnnova","venom":
			s.dot=6 if effect=="venom" else 3
			s.poison=effect=="venom"
			s.next_tick=.5
		"push": s.pos=(s.pos+player.direction_to(s.pos)*97).clamp(BOUNDS.position,BOUNDS.end)
		"drain": health=mini(5,health+1)
		"mark": s.mark=7
	feedback="−%d   %s"%[amount,effect.capitalize()]
	message_time=.48

func remove_dead():
	for s in foes.duplicate():
		if s.hp<=0: foes.erase(s)

func nearest(p:Vector2):
	var best:=INF
	var found:Spirit
	for s in foes:
		var dist:=s.pos.distance_squared_to(p)
		if dist<best:
			found=s
			best=dist
	return found

func travel(dt:float):
	var speed:=30.0 if qi_run else (9.0 if keys.has(KEY_SHIFT) else 5.0)
	if haste>0: speed*=1.6
	player=(player+movement().rotated(-yaw)*speed*24*dt).clamp(BOUNDS.position,BOUNDS.end)
	vy-=14*dt
	height=maxf(0,height+vy*dt)
	if height<=0: vy=0
	message_time-=dt
	qi=minf(100,qi+11*dt)
	pulse=maxf(0,pulse-dt)
	reflect=maxf(0,reflect-dt)
	distraction=maxf(0,distraction-dt)
	slow=maxf(0,slow-dt)
	haste=maxf(0,haste-dt)
	boost=maxf(0,boost-dt)
	rebirth=maxf(0,rebirth-dt)
	for i in range(1,timers.size()): timers[i]=maxf(0,timers[i]-dt)
	for s in foes:
		s.bound=maxf(0,s.bound-dt)
		s.mark=maxf(0,s.mark-dt)
		s.flash=maxf(0,s.flash-dt)
		if s.dot>0:
			s.dot-=dt
			s.next_tick-=dt
			if s.next_tick<=0:
				s.next_tick+=.5
				s.hp-=3 if s.poison else 4
				s.flash=.09
	remove_dead()
	for i in range(shots.size()-1,-1,-1):
		var pr:Dictionary=shots[i]
		var row:Array=Book.DATA[pr.skill]
		var effect:String=row[2]
		var prev:Vector3=pr.pos
		pr.trail.push_front(prev)
		if pr.trail.size()>8: pr.trail.pop_back()
		if effect=="hunt" and not foes.is_empty():
			var target:Spirit=nearest(Vector2(prev.x,prev.z)*24)
			pr.vel=prev.direction_to(arena.point(target.pos,1.2))*row[6]
		pr.pos+=pr.vel*dt
		pr.life-=dt
		var victim:Spirit
		var closest:=INF
		for s in foes:
			var center:=arena.point(s.pos,1.23 if s.leader else 1.05)
			var p:=Geometry3D.get_closest_point_to_segment(center,prev,pr.pos)
			if p.distance_to(center)<row[7] and prev.distance_to(center)<closest:
				victim=s
				closest=prev.distance_to(center)
		if victim!=null:
			var power:int=row[5]
			if effect in ["fan","burnfan"]: power=ceili(power*.46)
			damage(victim,power,effect)
			if effect in ["burst","chain"]:
				for other in foes:
					if other!=victim and other.pos.distance_to(victim.pos)<(275 if effect=="chain" else 140):
						damage(other,roundi(power*.65),effect)
			remove_dead()
		if victim!=null or pr.life<=0 or pr.pos.y<0: shots.remove_at(i)

func hurt():
	if invulnerable<=0:
		health-=1
		hurt_flash=.32
		if health<=0 and rebirth>0:
			health=3
			rebirth=0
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
	hurt_flash=maxf(0,hurt_flash-dt)
	travel(dt)
	var lure:=decoy if distraction>0 else player
	if slow>0: dt*=.45
	for s in foes:
		if s.bound>0: continue
		if s.charge>0:
			s.charge=maxf(0,s.charge-dt)
			if s.charge==0: strike(s)
			continue
		s.wait-=dt
		var distance:=lure.distance_to(s.pos)
		var reach:float=[235,900,104][s.style]
		if distance<=reach and s.wait<=0:
			s.charge=.72-.05*tier
			s.aim=lure
			if s.style==Style.BLADE:
				s.aim=(lure+s.pos.direction_to(lure)*42).clamp(BOUNDS.position,BOUNDS.end)
		else:
			var dir:=s.pos.direction_to(lure)
			if s.style==Style.SEER and distance<240: dir=-dir
			elif distance<44: dir=Vector2.ZERO
			s.pos=(s.pos+dir*dt*(87+tier*10)).clamp(BOUNDS.position,BOUNDS.end)
	for i in range(bolts.size()-1,-1,-1):
		var b:Array=bolts[i]
		var prev:Vector2=b[0]
		b[0]+=b[1]*dt
		if height<.85 and player.distance_to(Geometry2D.get_closest_point_to_segment(player,prev,b[0]))<19:
			if reflect>0 and not foes.is_empty():
				damage(nearest(player),26,"reflect")
				remove_dead()
			else: hurt()
			bolts.remove_at(i)
		elif not BOUNDS.grow(18).has_point(b[0]): bolts.remove_at(i)

	arena.sync(self)

func _to_screen(pos:Vector3) -> Vector2:
	return camera.unproject_position(pos)*3

func paint(ui):
	if arena==null: return
	ui.draw_texture_rect(arena.get_texture(),Rect2(0,0,1200,720),false)
	for pr in shots:
		if pr.skill<=3: _draw_palm_shot(ui,pr)
		else: draw_spell(ui,pr)
	if pulse>0: ui.circle(Vector2(600,360),20+(.36-pulse)*620,Color(pulse_color,pulse*2),4)
	if distraction>0:
		var ghost:=arena.point(decoy,1.2)
		if not camera.is_position_behind(ghost): ui.spark(_to_screen(ghost),18,CYAN)
	for s in foes:
		var head:=arena.point(s.pos,2.8 if s.leader else 2.25)
		var sp:=_to_screen(head)
		if camera.is_position_behind(head) or sp.x<10 or sp.x>1190:
			var relative:Vector2=(s.pos-player).rotated(yaw)
			ui.arrow(Vector2(50 if relative.x<0 else 1150,360),3 if relative.x<0 else 1,CRIMSON)
		else:
			var effect:="Bound" if s.bound>0 else ("Marked" if s.mark>0 else (("Poison" if s.poison else "Burn") if s.dot>0 else ""))
			if effect!="": ui.text_at(effect,sp.y-8,16,CYAN,sp.x)
			ui.draw_rect(Rect2(sp-Vector2(45,0),Vector2(90,6)),Color("331a2a"))
			ui.draw_rect(Rect2(sp-Vector2(45,0),Vector2(90.0*s.hp/s.maximum,6)),GOLD if s.leader else CRIMSON)
	ui.draw_rect(Rect2(0,0,1200,56),Color("081427cb"))
	ui.draw_rect(Rect2(0,618,1200,102),Color("081427df"))
	ui.text_at("SPIRIT PLANE     /     "+(NAMES[tier] if major else "Restless shades")+"      ·      %d remaining"%foes.size(),36,22,GOLD)
	ui.circle(Vector2(600,360),8,PALE,2)
	ui.draw_circle(Vector2(600,360),2,CYAN)
	if hurt_flash>0: ui.draw_rect(Rect2(4,4,1192,712),Color(CRIMSON,.7),false,9)
	var effects:=PackedStringArray()
	var durations:=[invulnerable,reflect,rebirth,boost,slow,haste,distraction]
	for i in durations.size():
		if durations[i]>0:
			effects.append("%s %.1f"%[["Guard","Reflect","Rebirth","Power","Slow","Haste","Decoy"][i],durations[i]])
	if effects.size()>0: ui.text_at("    ".join(effects),88,17,CYAN)
	if message_time>0: ui.text_at(feedback,412,18,GOLD)
	for i in range(1,4):
		var id:int=book.slots[i-1]
		var row:Array=Book.DATA[id]
		var label:="%d   %s   ·   "%[i,row[0]]+("%.1fs"%timers[id] if timers[id]>0 else "%d qi"%row[3])
		ui.text_at(label,652,14 if label.length()>32 else 19,GOLD if i==skill else PALE,200+(i-1)*400)
	ui.text_at("Spirit %d / 5      Qi %d / 100       Click or F   Cast       B   Spells       Space   Jump       Esc   Retreat"%[health,int(qi)],695,19,CYAN)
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



func draw_spell(ui,pr:Dictionary):
	if camera.is_position_behind(pr.pos): return
	var id:int=pr.skill
	var school:Array=Book.SCHOOLS[Book.DATA[id][1]]
	var tint:Color=school[3]
	var rank:float=float(id-school[1])/(school[2]-school[1])
	var grid:=lerpf(3,1,rank)
	var point:=_to_screen(pr.pos).snapped(Vector2.ONE*grid)
	var radius:=clampf(175*(1+rank)/maxf(1,camera.position.distance_to(pr.pos)),5,75)
	for j in pr.trail.size():
		if camera.is_position_behind(pr.trail[j]): continue
		var tail:=_to_screen(pr.trail[j]).snapped(Vector2.ONE*grid)
		ui.draw_line(point,tail,Color(tint,.34),radius/(2+j))
		point=tail
	point=_to_screen(pr.pos)
	ui.spark(point,radius*.48,tint)
	var count:=int(5+rank*34)
	ui.draw_arc(point,radius,time*4,time*4+TAU*.86,count,tint,3,rank>.4)
	if Book.DATA[id][1]==1:
		ui.draw_line(point-Vector2(radius*.8,radius),point+Vector2(radius*.8,radius),PALE,4)
	else:
		ui.draw_arc(point,radius*1.38,-time*5,-time*5+PI,count,Color(tint,.65),2)
