extends RefCounted

const NAMES:=["Iron Revenant","Meridian Thief","Drowned Abbot","Hollow Sun","Second Self","Keeper of Debts","Warden of the Ninth Gate"]
const FOES:=[
	preload("res://assets/characters/red_robed_warrior.png"),
	preload("res://assets/characters/white_robed_cultivator.png"),
	preload("res://assets/characters/grey_robed_swordsman.png")
]
const HERO:=preload("res://assets/characters/blue_robed_swordsman.png")
const CENTER:=Vector2(600,365)
const BOUNDS:=Rect2(154,212,892,306)
const CRIMSON:=Color("ff684f")
const CYAN:=Color("72f5da")
const GOLD:=Color("ffc26b")
const PALE:=Color("eee7ce")
const REACH:=99.0
const DASH_COST:=1.15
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
var face:=Vector2.RIGHT
var dash_dir:=Vector2.RIGHT
var health:=5
var invulnerable:=0.0
var dash:=0.0
var recovery:=0.0
var attack:=0.0
var qi:=0
var pulse:=0.0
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
		s.maximum=6+tier*2 if s.leader else 3+int(tier/2.0)
		s.hp=s.maximum
		s.wait=.55+i*.43
		foes.append(s)

func movement() -> Vector2:
	return Vector2(int(keys.has(KEY_D))-int(keys.has(KEY_A)),int(keys.has(KEY_S))-int(keys.has(KEY_W))).normalized()

func key(code:int,down:bool):
	if not down:
		keys.erase(code)
		return
	if health<=0 or foes.is_empty(): return
	keys[code]=true
	if code==KEY_SHIFT and recovery<=0:
		dash_dir=movement() if movement()!=Vector2.ZERO else face
		dash=.15
		recovery=DASH_COST
		invulnerable=maxf(invulnerable,.25)
	if code==KEY_SPACE and attack<=0:
		attack=.36
		var nearest:=INF
		for s in foes:
			var distance:=player.distance_to(s.pos)
			if distance<nearest:
				nearest=distance
				face=player.direction_to(s.pos) if distance>.01 else Vector2.RIGHT
		for s in foes:
			if player.distance_to(s.pos)<=REACH and player.direction_to(s.pos).dot(face)>=-.08:
				s.hp-=1
				s.flash=.13
				qi=mini(4,qi+1)
	if code==KEY_Q and qi==4:
		qi=0
		pulse=.32
		bolts.clear()
		for s in foes:
			if player.distance_to(s.pos)<208:
				s.hp-=3
				s.flash=.18
				s.charge=0
				s.wait=.58
	for s in foes.duplicate():
		if s.hp<=0: foes.erase(s)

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
			if player.distance_to(s.pos)<125: hurt()
	s.wait=1.04-.068*tier
	if s.leader and tier>=3: s.style=(s.style+1)%3

func tick(dt:float):
	if health<=0 or foes.is_empty(): return
	time+=dt
	attack=maxf(0,attack-dt)
	pulse=maxf(0,pulse-dt)
	recovery=maxf(0,recovery-dt)
	invulnerable=maxf(0,invulnerable-dt)
	var move:=movement()
	if move!=Vector2.ZERO and attack<.15: face=move
	player+=dash_dir*720*minf(dash,dt)+move*198*maxf(0,dt-dash)
	dash=maxf(0,dash-dt)
	player=player.clamp(BOUNDS.position,BOUNDS.end)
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
		if player.distance_to(Geometry2D.get_closest_point_to_segment(player,prev,b[0]))<19:
			hurt()
			bolts.remove_at(i)
		elif not BOUNDS.grow(18).has_point(b[0]): bolts.remove_at(i)

func paint(ui):
	ui.text_at("SPIRIT PLANE     /     "+(NAMES[tier] if major else "Restless shades"),123,28,GOLD)
	ui.draw_rect(BOUNDS.grow(23),Color("101c2a"))
	ui.draw_rect(BOUNDS.grow(23),Color("87644a"),false,2)
	for r in [55,110,142]:
		ui.circle(CENTER,r,Color("28434e"))
	for i in 12:
		var v:=Vector2.from_angle(i*TAU/12+time*.09)
		ui.draw_line(CENTER+v*110,CENTER+v*141,Color("28434e"),2)
	for s in foes:
		if s.charge<=0: continue
		var warn:=Color(CRIMSON,.21)
		match s.style:
			Style.BLADE:
				ui.draw_line(s.pos,s.aim,warn,58)
				ui.draw_line(s.pos,s.aim,CRIMSON,2)
				ui.circle(s.aim,28,CRIMSON)
			Style.GUARD:
				ui.draw_circle(s.pos,125,warn)
				ui.circle(s.pos,125,CRIMSON)
			Style.SEER:
				var count:=2 if tier>=4 else 1
				for j in range(-count,count+1):
					ui.draw_line(s.pos,s.pos+s.pos.direction_to(s.aim).rotated(j*.27)*245,Color(GOLD,.6),2)
		ui.circle(s.pos,14+s.charge*41,GOLD)
	for b in bolts: ui.spark(b[0],7,CRIMSON)
	for s in foes:
		var h:=86 if s.leader else 64
		ui.draw_texture_rect(FOES[s.style],Rect2(s.pos-Vector2(h*.21,h-10),Vector2(h*.42,h)),false,CRIMSON if s.flash>0 else PAPER_TINT)
		ui.draw_rect(Rect2(s.pos+Vector2(-28,-h-3),Vector2(56,5)),Color("562c36"))
		ui.draw_rect(Rect2(s.pos+Vector2(-28,-h-3),Vector2(56.0*s.hp/s.maximum,5)),CRIMSON)
	ui.circle(player,17,CYAN if invulnerable>0 else PALE)
	ui.draw_texture_rect(HERO,Rect2(player-Vector2(16,60),Vector2(32,70)),false,CYAN if invulnerable>0 else Color.WHITE)
	if attack>.18:
		ui.draw_arc(player,REACH,face.angle()-1.6,face.angle()+1.6,42,CYAN,5,true)
	if pulse>0: ui.circle(player,208*(1-pulse/.32),CYAN,6)
	ui.text_at("Spirit   %d / 5          Qi   %d / 4          Dodge   %s"%[health,qi,"ready" if recovery==0 else "%.1f s"%recovery],586,22,CYAN)
	ui.text_at("WASD   Move      Space   Slash      Shift   Dodge      Q   Qi burst at 4 hits",635,20)
	ui.text_at("Leave red zones before impact. A burst clears projectiles.     Esc   Retreat",671,16,PALE)

const PAPER_TINT=Color("f9d1da")
