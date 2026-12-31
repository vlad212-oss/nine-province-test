extends Control
const Style:=preload("res://scripts/desk_style.gd")
const Trial=preload("res://scripts/cultivation/trials.gd")
const Save=preload("res://scripts/safe_save.gd")
const SAVE_PATH="user://nine_provinces_cultivation.cfg"
## One number per realm, Mortal to Ascension. Layers and stages in between get
## a share, so every advance counts.
const ENTER:=[0.,50.,500.,1500.,4000.,10000.,25000.,60000.]   # qi to have gathered
const POWER:=[1.,1.3,1.7,2.3,3.,4.,5.5,8.]                    # spell damage, as beast health
const POOL:=[100.,120.,150.,200.,260.,340.,440.,600.]         # qi for casting
const SPIRIT:=[5,5,6,7,8,9,10,12]                             # spirit points
const GOLD=Color("f4c278")
const JADE=Color("76e9cd")
const PAPER=Color("f4eed9")
const INK=Color("0c1922")
const RED=Color("ff8368")
const MID=Vector2(600,343)
const FIGURE=preload("res://assets/characters/straw_hat_wanderer.png")
const SpiritPlane=preload("res://scripts/cultivation/spirit_plane.gd")
const Items=preload("res://scripts/items.gd")
const Book=preload("res://scripts/spells/catalog.gd")
## What entering a realm takes besides qi. Goods and money are used up only when
## you succeed. "qi" is how thick it must be around you, as meditation shows it;
## "kind" is a kind of natural place; "school" is a school to know a spell from.
const REQUIRES:={
	2:{"items":{"Ginseng":1,"Herbal salve":2}},
	3:{"items":{"Qi Condensation core":2},"qi":10},
	4:{"items":{"Foundation core":3},"copper":10*Items.Money.GOLD},
	5:{"items":{"Golden core":2},"school":10},
	6:{"items":{"Nascent Soul core":2},"kind":"mountain"},
	7:{"items":{"Mahayana core":1},"copper":10*Items.Money.LOW,"place":"Celestial Peak"},
}
var world=null   # the map; without it only qi counts
var spellbook:Control
var cast_menu:Control
var fight:SpiritPlane
enum Mode { READY, PLAY, LOST, VISION, WON, CHALLENGE, FIGHT }

func encounter() -> bool:
	return major or (practice<0 and (stage+2)%3==0)

func challenge(direct:=false):
	var rank:=realm if practice<0 else (practice if major else practice-6)
	fight=SpiritPlane.new(mini(6,rank),major)
	fight.direct=direct
	if spellbook!=null: fight.book=spellbook.book
	mode=Mode.CHALLENGE
var mode:=Mode.READY
var gathered:=0.0   # all the qi ever refined; breakthroughs do not use it up
var realm:=0
var stage:=0
var trial:Trial
var clock:=0.0
var major:=false
var save_path:=SAVE_PATH
var saved:=true
var practice:=-1
var previous_mouse:Input.MouseMode

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	hide()
	load_progress()

func load_progress():
	var cfg:=Save.read(save_path,"path","realm")
	if cfg==null: return
	realm=clampi(int(cfg.get_value("path","realm",0)),0,7)
	stage=clampi(int(cfg.get_value("path","stage",0)),0,Trial.COUNTS[realm]-1)
	# Saves from before qi was counted start with what their stage needed.
	gathered=maxf(float(cfg.get_value("path","qi",0.0)),share(ENTER))

func store():
	var cfg:=ConfigFile.new()
	cfg.set_value("path","realm",realm)
	cfg.set_value("path","stage",stage)
	cfg.set_value("path","qi",gathered)
	saved=Save.write(cfg,save_path)

## The value between this realm and the next, by stage.
func share(table:Array,steps:=0) -> float:
	if realm==7: return table[7]
	return roundf(lerpf(table[realm],table[realm+1],float(stage+steps)/Trial.COUNTS[realm])*100)/100

## Qi you must have gathered for the next stage or realm.
func needed() -> float:
	return ceilf(share(ENTER,1))

func ready_to_advance() -> bool:
	return realm<7 and gathered>=needed() and checklist().all(func(line): return line[1])

func terms() -> Dictionary:
	if world==null or realm==7 or stage+1<Trial.COUNTS[realm]: return {}
	return REQUIRES.get(realm+1,{})

## Everything needed besides qi, as [text, whether you have it].
func checklist() -> Array:
	var need:=terms()
	var lines:=[]
	for item in need.get("items",{}):
		var have:int=world.market.bag.get(item,0)
		var count:int=need.items[item]
		lines.append(["%s   %d / %d"%[item,mini(have,count),count],have>=count])
	if need.has("copper"): lines.append([Items.Money.text(need.copper),world.market.copper>=need.copper])
	if need.has("school"):
		lines.append(["Know a %s spell"%Book.SCHOOLS[need.school][0],not spellbook.book.learned(need.school).is_empty()])
	if need.has("qi"):
		lines.append(["Be where meditation gives %d qi or more"%need.qi,world.magic.thickness_at(world.player_pos)>=need.qi])
	if need.has("kind") or need.has("place"):
		var there:bool=world.magic.zones.any(func(zone): return zone.holds(world.player_pos) and (zone.name==need.get("place") or zone.kind==need.get("kind","none")))
		lines.append(["Be on "+need.place if need.has("place") else "Be on a famous "+need.kind,there])
	return lines

func pay():
	var need:=terms()
	if need.is_empty(): return
	var market=world.market
	for item in need.get("items",{}):
		market.bag[item]-=need.items[item]
		if market.bag[item]<=0: market.bag.erase(item)
	market.copper-=need.get("copper",0)
	market.store()

func open():
	previous_mouse=Input.mouse_mode
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	show()
	prepare()

func choose(id:int):
	fight=null
	practice=posmod(id,Trial.TITLES.size())
	major=practice<7
	mode=Mode.READY
	clock=0
	trial=Trial.new()
	trial.start(practice,0)

func prepare():
	practice=-1
	fight=null
	mode=Mode.READY
	clock=0
	if realm==7: return
	major=stage+1==Trial.COUNTS[realm]
	trial=Trial.new()
	trial.start(realm if major else Trial.MINORS[realm],stage)

func advance():
	if practice>=0:
		mode=Mode.VISION if major else Mode.WON
		clock=0
		return
	if major:
		pay()
		realm+=1
		stage=0
	else: stage+=1
	store()
	mode=Mode.VISION if major else Mode.WON
	clock=0

## In the middle of a breakthrough that counts.
func attempting() -> bool:
	return visible and practice<0 and mode not in [Mode.READY,Mode.WON,Mode.LOST]

func handle(event:InputEvent):
	if mode==Mode.FIGHT:
		if event is InputEventMouseMotion:
			fight.aim(event.relative)
			return
	if not event is InputEventKey or event.echo: return
	var code:int=event.physical_keycode
	if code==KEY_ESCAPE and event.pressed:
		if mode==Mode.FIGHT: fight.leave()
		hide()
		Input.mouse_mode=previous_mouse
		return
	if mode==Mode.FIGHT:
		fight.key(code,event.pressed)
		return
	if mode==Mode.CHALLENGE:
		if event.pressed and code==KEY_ENTER:
			fight.enter(self)
			mode=Mode.FIGHT
		return
	if event.pressed and mode in [Mode.READY,Mode.WON,Mode.LOST]:
		if code==KEY_P:
			if practice>=0: prepare()
			else: choose(0)
			return
		if practice>=0 and code in [KEY_LEFT,KEY_RIGHT]:
			choose(practice+(1 if code==KEY_RIGHT else -1))
			return
		if practice>=0 and code==KEY_F:
			challenge(true)
			return
		if practice>=0 and major and code==KEY_V:
			mode=Mode.VISION
			clock=0
			return
	if event.pressed and code==KEY_ENTER:
		if practice<0 and spellbook!=null: spellbook.book.set_debug(false)   # a real attempt
		match mode:
			Mode.READY:
				if practice>=0 or ready_to_advance(): mode=Mode.PLAY
			Mode.LOST:
				if practice>=0 and fight!=null and fight.direct:
					challenge(true)
					return
				if practice>=0: choose(practice)
				else: prepare()
				mode=Mode.PLAY
			Mode.VISION: mode=Mode.WON
			Mode.WON:
				if practice>=0: choose(practice)
				else: prepare()
	elif mode==Mode.PLAY:
		trial.key(code,event.pressed)

func _process(delta:float):
	if not visible or (spellbook!=null and spellbook.visible) or (cast_menu!=null and cast_menu.visible): return
	clock+=delta
	if mode==Mode.PLAY:
		trial.tick(minf(delta,.08))
		if trial.success():
			if encounter(): challenge()
			else: advance()
		elif trial.finished(): mode=Mode.LOST
	elif mode==Mode.FIGHT:
		fight.tick(minf(delta,.05))
		if fight.health<=0 or fight.foes.is_empty(): fight.leave()
		if fight.health<=0: mode=Mode.LOST
		elif fight.foes.is_empty(): advance()
	elif mode==Mode.VISION and clock>=4.5: mode=Mode.WON
	queue_redraw()

func text_at(s:String,y:float,px:int,col:Color=PAPER,x:float=600):
	draw_string(ThemeDB.fallback_font,Vector2(x-560,y),s,HORIZONTAL_ALIGNMENT_CENTER,1120,px,col)

func show_list(list:Array):
	Style.panel(self,Rect2(54,218,388,98+list.size()*34),Style.INDIGO)
	var font:=ThemeDB.fallback_font
	draw_string(font,Vector2(72,254),"ALSO NEEDED",HORIZONTAL_ALIGNMENT_LEFT,360,15,GOLD)
	for i in list.size():
		var y:=288+i*34
		var col:Color=JADE if list[i][1] else RED
		if list[i][1]: draw_circle(Vector2(80,y-6),6,col)
		else: circle(Vector2(80,y-6),6,col)
		draw_string(font,Vector2(98,y),list[i][0],HORIZONTAL_ALIGNMENT_LEFT,330,18,PAPER if list[i][1] else col)
	draw_string(font,Vector2(72,294+list.size()*34),"Used up only if you succeed.",HORIZONTAL_ALIGNMENT_LEFT,360,14,Color(PAPER,.6))

func circle(p:Vector2,r:float,col:Color,width:=2.0):
	draw_arc(p,r,0,TAU,96,col,width,true)

func spark(p:Vector2,r:float,col:Color):
	draw_circle(p,r*2.7,Color(col,.10))
	draw_circle(p,r*1.6,Color(col,.21))
	draw_circle(p,r,col)

func arrow(p:Vector2,id:int,col:Color):
	var d:=Vector2.UP.rotated(id*PI/2)
	draw_line(p-d*15,p+d*15,col,5,true)
	for side in [-1,1]:
		draw_line(p+d*15,p+d*2+d.orthogonal()*side*13,col,5,true)

func _draw():
	draw_set_transform(Vector2.ZERO,0,size/Vector2(1200,720))
	if mode in [Mode.READY,Mode.CHALLENGE,Mode.LOST,Mode.WON]:
		Style.desk(self)
		Style.panel(self,Rect2(26,24,1148,672))
		draw_texture_rect(Style.SCROLL,Rect2(271,32,658,64),false)
		Style.panel(self,Rect2(46,620,1108,56),Style.INDIGO)
	else:
		draw_rect(Rect2(0,0,1200,720),Color("09141cf8"))
		for j in 3:
			var poly:=PackedVector2Array([Vector2(0,720)])
			for i in 121:
				var y:=462+j*66+39*sin(i*.107+j*4)+18*cos(i*.26+j)+6*sin(i*.9)
				poly.append(Vector2(i*10,y))
			poly.append(Vector2(1200,720))
			draw_colored_polygon(poly,[Color("152e39"),Color("102731"),INK][j])
		for i in 45:
			var p:=Vector2(fmod(i*193.7+clock*3,1200),fposmod(i*87.3-clock*(3+i%9),720))
			draw_circle(p,1+i%2,Color(GOLD,.18))
		draw_rect(Rect2(26,24,1148,672),Color(GOLD,.4),false,1)
		for x in [46,1154]:
			for y in [44,676]:
				draw_rect(Rect2(x-5,y-5,10,10),GOLD,false,2)
	text_at("N I N E   P R O V I N C E S     /     C U L T I V A T I O N",70,15,Style.INK if mode in [Mode.READY,Mode.CHALLENGE,Mode.LOST,Mode.WON] else GOLD)
	if mode==Mode.CHALLENGE:
		text_at("The spiritual plane opens",186,36,GOLD)
		text_at(SpiritPlane.NAMES[fight.tier] if major else "Restless shades",263,34,RED)
		text_at("WASD   Move      Mouse   Aim      Shift   Sprint      Space   Jump",352,22)
		text_at("F   Cast, hold for a stronger palm      1 – 9   Quick spells      Q   Freeze time and choose",402,20)
		text_at("Ready:   "+fight.book.DATA[fight.book.ready][0]+"          B   Learn spells",440,20,GOLD)
		text_at("Enter   Cross the veil          Esc   Retreat",657,24,JADE)
		return
	if mode==Mode.FIGHT:
		fight.paint(self)
		return
	if mode==Mode.VISION:
		text_at(Trial.REALMS[practice+1 if practice>=0 else realm],140,39)
		vision(clock/4.5,practice+1 if practice>=0 else realm)
		text_at("Enter   Skip",658,18)
		return
	if practice>=0 and mode==Mode.WON:
		text_at("Practice complete",320,38,JADE)
		text_at("Your cultivation save is unchanged.",385,23)
		text_at("Enter   Replay     ← →   Change trial     P   Progression",650,20)
		return
	if mode==Mode.WON or (realm==7 and mode==Mode.READY and practice<0):
		text_at("The veil has opened" if realm==7 else "Breakthrough complete",190,36,GOLD)
		circle(MID,109,JADE)
		draw_texture_rect(FIGURE,Rect2(572,270,56,146),false)
		text_at(Trial.stage_name(realm,stage),530,32)
		text_at("Progress saved" if saved else "Save failed · progress is temporary",580,19,JADE if saved else RED)
		if stage==0 and practice<0:
			var fresh:=Book.all().filter(func(id): return Book.realm_of(id)==realm).size()
			text_at("%d more spells can be learned now (B)"%fresh,611,18,GOLD)
		text_at("P   Practice          Esc   Return to world" if realm==7 else "Enter   Next trial          Esc   Return to world",650,20)
		return
	if practice>=0:
		text_at("Practice    ·    %d / 13    ·    "%(practice+1)+Trial.REALMS[practice+1 if major else practice-6],119,22)
	else:
		text_at(Trial.stage_name(realm,stage)+"     →     "+Trial.stage_name(realm+int(major),0 if major else stage+1),119,22)
	text_at(("Major breakthrough    /    " if major else "Stage training    /    ")+Trial.TITLES[trial.kind],168,29,GOLD)
	if mode==Mode.LOST:
		text_at("Your spirit fell" if fight!=null else "Your circulation broke",330,37,RED)
		text_at("Your current stage is safe.",382,22)
		text_at("Enter   Retry          Esc   Leave",647,21)
		return
	if mode==Mode.READY:
		Style.page(self,Rect2(451,194,298,298))
		draw_circle(MID,135,Style.INDIGO)
		draw_arc(MID,134,0,TAU,96,Style.GOLD,2)
		for i in 3:
			draw_arc(MID,85+i*22,clock*(i+1)*.34,clock*(i+1)*.34+5.25,80,Color(JADE,.4+i*.2),2,true)
		draw_texture_rect(preload("res://assets/spells/player_sitting.png"),Rect2(525,268,150,150),false)
		if practice>=0:
			text_at("← →   Trial      Enter   Begin      F   Fight      P   Progression"+("      V   Preview animation" if major else ""),650,20,GOLD)
		else:
			var enough:=ready_to_advance()
			text_at("Qi gathered   %d / %d"%[floori(gathered),int(needed())],563,20,JADE if gathered>=needed() else RED)
			var list:=checklist()
			if not list.is_empty(): show_list(list)
			if gathered<needed(): text_at("Meditate (M) in the world or beat spirit beasts to gather more.",592,18)
			elif not enough: text_at("You still need something from the list.",592,18)
			elif encounter(): text_at("A spirit guards this breakthrough",592,18,RED)
			text_at(("Enter   Begin          " if enough else "")+"P   Practice          Esc   Leave",650,22,GOLD)
	else:
		board()
		text_at("%d / %d       ·       %d s       ·       %d chances" % [trial.score,trial.goal,ceili(trial.limit-trial.elapsed),trial.lives] if trial.kind!=Trial.Game.STILL else "%d / 7 seconds balanced      ·      %d s left"%[trial.score,ceili(trial.limit-trial.elapsed)],594,22,RED if trial.hit<0 else JADE)
		text_at("Esc   Abandon attempt",652,18)
	text_at(Trial.HELP[trial.kind],535,21)

func board():
	var t:=trial
	const g=Trial.Game
	match t.kind:
		g.HAMMER,g.STILL,g.POUR:
			var span:float=.085 if t.kind==g.STILL else (.068 if t.kind==g.POUR else .073)
			draw_rect(Rect2(290,324,620,38),Color("334856"))
			draw_rect(Rect2(290+620*(t.target-span),324,1240*span,38),JADE)
			spark(Vector2(290+t.gauge*620,343),13,GOLD)
			if t.kind==g.POUR: text_at("Release" if t.held else "Hold SPACE",435,23)
		g.CORE,g.TWIN,g.DOMAIN:
			circle(MID,105,Color("3b5660"))
			var a:float=t.gauge if t.kind==g.DOMAIN else t.target
			var arc:float=.34 if t.kind==g.DOMAIN else (.32 if t.kind==g.TWIN else .265)
			draw_arc(MID,105,a-arc,a+arc,44,JADE,11,true)
			if t.kind==g.TWIN: spark(MID+Vector2.from_angle(a)*105,9,JADE)
			var pos:=Vector2.from_angle(t.target)*(158-53*t.phase) if t.kind==g.DOMAIN else Vector2.from_angle(t.phase)*105
			spark(MID+pos,11,GOLD)
			spark(MID,18,Color(GOLD,.65))
		g.STORM:
			circle(MID,82,JADE,4)
			circle(MID,63,JADE,4)
			circle(MID,177-130*t.phase,GOLD,4)
			arrow(MID,int(t.target),PAPER)
		g.RAIN:
			draw_line(Vector2(286,456),Vector2(914,456),Color("517888"),3)
			draw_rect(Rect2(600+250*t.gauge-45,442,90,14),JADE)
			spark(Vector2(600+250*t.target,230+t.phase*212),10,GOLD)
		g.ECHO,g.CHANNEL:
			for i in t.goal:
				var p:=MID+Vector2((i-(t.goal-1)*.5)*90,0)
				var col:=JADE if i<t.score else (GOLD if i==t.score and t.reveal<=0 else PAPER)
				circle(p,32,col)
				if t.kind==g.CHANNEL or t.reveal>0 or i<t.score: arrow(p,t.sequence[i],col)
			if t.kind==g.ECHO: text_at("Memorize   %d"%ceili(t.reveal) if t.reveal>0 else "Repeat the sequence",442,23)
		_:
			var p:=MID
			if t.kind==g.STRIDE:
				for x in [-85,85]: circle(MID+Vector2(x,0),56,Color("57616b"))
				p.x+=-85 if t.sequence[t.score]==3 else 85
			circle(p,51,RED if t.kind==g.MIRROR else JADE,4)
			arrow(p,t.sequence[t.score],GOLD)

func vision(t:float,destination:int):
	var p:=MID+Vector2(0,30)
	var rise:=smoothstep(.48,1,t)
	var aura:=JADE if destination%2==0 else GOLD
	for i in 3:
		circle(p,75+160*fmod(t+i/3.0,1.0),Color(aura,.3*(1-fmod(t+i/3.0,1.0))))
	var lift:float=225*rise if destination==7 else 0.0
	if destination==7:
		for side in [-1,1]:
			var x:float=600+side*(22+145*rise)
			draw_rect(Rect2(x-12,203,24,343),GOLD)
			draw_rect(Rect2(x-17,207,34,335),Color(GOLD,.3))
	draw_texture_rect(FIGURE,Rect2(562,p.y-104-lift,76,200),false,Color(1,1,1,1-rise if destination==7 else 1.0))
	match destination:
		1: # Nine waves of tempering move from the feet to the crown.
			for i in 9:
				var u:=clampf(2*t-i*.12,0,1)
				if u>0 and u<1:
					draw_arc(p+Vector2(0,92-u*185),40+u*12,0,TAU,48,Color(GOLD,sin(PI*u)),4)
					for side in [-1,1]: spark(p+Vector2(side*(38+u*60),90-u*171),4,GOLD)
		2: # Qi winds inward.
			for i in 120:
				var u:=fmod(t+i/120.0,1)
				spark(p+Vector2.from_angle(15*u+i%3*TAU/3)*(1-u)*215*(1-rise),1+3*u,JADE)
			spark(p,4+rise*21,PAPER)
		3: # Droplets liquefy and settle into a stepped foundation.
			for i in 29:
				var u:=fmod(i*.347+t*2,1.0)
				spark(p+Vector2(sin(i*42)*145*(1-u),-168+u*255),3,JADE)
			for i in 5:
				var w:float=(174-i*19)*smoothstep(i*.13,i*.13+.28,t)
				draw_rect(Rect2(600-w,512-i*12,w*2,9),GOLD if i==4 else JADE)
		4: # Fragments fuse around the core.
			for i in 22:
				var d:=Vector2.from_angle(TAU*i/22+3*t)
				var a:=p+d*(50+128*(1-smoothstep(0,.68,t)))
				draw_line(a,a+d*(8+20*rise),GOLD,4)
			spark(p,7+34*smoothstep(0,.65,t),GOLD)
			circle(p,48+sin(t*22)*4,PAPER,2)
		5: # A second, translucent self steps out.
			var spirit:=p+Vector2(112*sin(t*PI),-118*t)
			draw_texture_rect(FIGURE,Rect2(spirit-Vector2(26,65),Vector2(52,130)),false,Color(.65,.94,1,.78))
			circle(spirit,76,Color("afefff"))
			draw_line(p,spirit,Color(JADE,.65),2)
		6: # A sheltering domain parts the rain.
			var r:=185*smoothstep(0,.65,t)
			draw_circle(p,r,Color(JADE,.10))
			circle(p,r,JADE,3)
			for i in 96:
				var a:=p+Vector2(fmod(i*173.0,690)-345,fmod(i*43+t*950,440)-220)
				if a.distance_to(p)>r+15: draw_line(a,a+Vector2(-3,13),PAPER,1)
		7: # Nine bolts open the gate.
			for i in 9:
				var u:=t-i*.068
				if u<0 or u>.19: continue
				var last:=Vector2(600+sin(i*11)*260,165)
				for k in range(1,10):
					var next:=last.lerp(p,1.0/(10-k))
					if k<9: next.x+=sin(k*35+i*13)*29
					draw_line(last,next,Color(PAPER,1-u/.19),3)
					last=next
			for i in 48:
				var d:=Vector2.from_angle(i*TAU/48)
				spark(p+d*rise*244,2+rise*3,GOLD)
