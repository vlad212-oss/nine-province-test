extends Control
## The desk where you draw talismans. Time stands still while it is open.
## Laid out as 1200 x 720, like every other screen.
const Signs:=preload("res://scripts/talismans/signs.gd")
const Talismans:=preload("res://scripts/talismans/talismans.gd")
const Fx:=preload("res://scripts/spells/spell_fx.gd")
const Props:=preload("res://scripts/spells/spell_props.gd")
const SHEET:=Rect2(420,80,360,560)
const DRAWING:=Rect2(438,100,324,520)     # inside the red border
const BOOK:=Rect2(18,70,250,470)
const STONE:=Rect2(905,15,265,275)
const PANEL:=Rect2(800,302,384,404)
const SEAL:=Rect2(1100,628,64,64)
const PAGES:=Rect2(16,40,392,640)
const PAUSE:=1.0          # seconds without drawing before a sign is read
const INKED:=Color("1b1210")
var market
var magic
var talismans:Talismans
var groups:Array=[]       # {strokes, guesses, pick}
var current:Array=[]      # strokes of the sign you are drawing
var drawing:=false
var rest:=0.0
var pages:=-1             # -1 closed, 0 the signs, 1 your talismans
var top:=0
var hover:=""
var blood:=false
var message:=""
var message_time:=0.0
var burning:=0.0
var stamped:=0.0
var mouse:=Vector2(600,360)
var title:=LineEdit.new()
var own_title:=false
var previous_mouse:Input.MouseMode

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	title.max_length=32
	title.placeholder_text="Name"
	title.alignment=HORIZONTAL_ALIGNMENT_CENTER
	title.text_changed.connect(func(_t): own_title=true)
	title.text_submitted.connect(func(_t): title.release_focus())
	add_child(title)
	hide()

func open():
	previous_mouse=Input.mouse_mode
	Input.mouse_mode=Input.MOUSE_MODE_HIDDEN
	fresh_sheet()
	message=""
	pages=-1
	blood=blood and has(Talismans.BLOOD)
	title.scale=size/Vector2(1200,720)
	title.position=Vector2(438,650)*title.scale
	title.size=Vector2(324,32)
	show()

func close():
	title.release_focus()
	hide()
	Input.mouse_mode=previous_mouse

func fresh_sheet():
	groups.clear()
	current.clear()
	drawing=false
	rest=0
	own_title=false
	title.text=""
	queue_redraw()

func free_play() -> bool: return magic.book.debug
func has(item:String) -> bool: return free_play() or market.bag.get(item,0)>0
func ink() -> String: return Talismans.BLOOD if blood else Talismans.INK
func say(words:String):
	message=words
	message_time=4

## The chosen reading of every sign: [name, match].
func reading() -> Array:
	return groups.map(func(group): return group.guesses[group.pick])

func knows(name:String) -> bool:
	return has(Talismans.PRIMER) or talismans.found.has(name)

func handle(event:InputEvent):
	if event is InputEventMouse: mouse=event.position*Vector2(1200,720)/size
	if event is InputEventMouseMotion:
		if drawing:
			var stroke:PackedVector2Array=current[-1]
			var p:=mouse.clamp(DRAWING.position,DRAWING.end)
			if stroke[-1].distance_to(p)>2:
				stroke.append(p)
				current[-1]=stroke
		hover=_sign_at(mouse) if pages==0 else ""
	elif event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed: _press()
			elif drawing:
				drawing=false
				rest=0
		elif event.pressed:
			match event.button_index:
				MOUSE_BUTTON_RIGHT: wipe(groups.size()-1)
				MOUSE_BUTTON_WHEEL_UP: top=maxi(0,top-1)
				MOUSE_BUTTON_WHEEL_DOWN: top=clampi(top+1,0,maxi(0,talismans.made.size()-6))
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE:
				if pages>=0: pages=-1
				else: close()
			KEY_T: close()
			KEY_B: pages=0 if pages<0 else -1
			KEY_BACKSPACE: wipe(groups.size()-1)
			KEY_ENTER,KEY_KP_ENTER: finish()
	queue_redraw()

func _press():
	title.release_focus()
	if pages>=0 and PAGES.has_point(mouse):
		_press_page()
		return
	if burning>0 or stamped>0: return
	if DRAWING.has_point(mouse):
		# Going on with a sign that could not be read yet.
		if current.is_empty() and not groups.is_empty():
			var last:Dictionary=groups[-1]
			if last.guesses[0][1]<.6 and Signs.box(last.strokes).grow(20).has_point(mouse):
				current=last.strokes
				groups.pop_back()
		drawing=true
		rest=0
		current.append(PackedVector2Array([mouse]))
	elif SEAL.grow(6).has_point(mouse): finish()
	elif STONE.has_point(mouse):
		if blood or has(Talismans.BLOOD): blood=not blood
		else: say("You have no beast blood ink. Apothecaries sell it.")
	elif BOOK.has_point(mouse): pages=0
	elif PANEL.has_point(mouse):
		var row:=int((mouse.y-PANEL.position.y-34)/27)
		if row<0 or row>=groups.size(): return
		var x:=mouse.x-PANEL.position.x
		if x>350: wipe(row)
		elif x>34 and groups[row].guesses.size()>1:
			groups[row].pick=clampi(int((x-34)/105),0,mini(2,groups[row].guesses.size()-1))
			_retitle()

func _press_page():
	if mouse.y<PAGES.position.y+44:
		pages=0 if mouse.x<PAGES.position.x+170 else (1 if mouse.x<PAGES.end.x-44 else -1)
		top=0
	elif pages==1:
		var row:=top+int((mouse.y-PAGES.position.y-54)/92)
		if row<talismans.made.size() and mouse.x>PAGES.end.x-98: copy(row)

func wipe(row:int):
	if not current.is_empty(): current.clear()
	elif row>=0 and row<groups.size(): groups.remove_at(row)
	drawing=false
	_retitle()

func _process(dt:float):
	if not visible: return
	message_time=maxf(0,message_time-dt)
	if burning>0:
		burning-=dt
		if burning<=0: fresh_sheet()
	if stamped>0:
		stamped-=dt
		if stamped<=0: fresh_sheet()
	if not current.is_empty() and not drawing:
		rest+=dt
		if rest>=PAUSE: read_now()
	queue_redraw()

## The brush has rested: find out what was drawn.
func read_now():
	if current.is_empty(): return
	var lines:=current.filter(func(s): return not Signs.is_dot(s))
	var dots:=current.filter(func(s): return Signs.is_dot(s))
	current=[]
	drawing=false
	if not lines.is_empty():
		var guesses:Array=Signs.read(lines).slice(0,3)
		groups.append({"strokes":lines,"guesses":guesses,"pick":0})
		if guesses[0][1]>=.7 and not knows(guesses[0][0]): say("You discovered the sign %s!"%guesses[0][0])
		if guesses[0][1]>=.7: talismans.found[guesses[0][0]]=true
	for dot in dots: groups.append({"strokes":[dot],"guesses":[["More",1.0]],"pick":0})
	_retitle()

func _retitle():
	if own_title and title.text!="": return
	own_title=false
	title.text=Talismans.compose(reading()).get("name","")

func cost() -> int:
	return 0 if free_play() else Talismans.price(groups.size(),magic.max_qi())

## Why this talisman cannot be made right now, or "".
func missing(signs:int) -> String:
	if free_play(): return ""
	var realm:int=magic.g.cultivation.realm
	if realm==0: return "Reach Body Tempering first (C)"
	if signs>Talismans.limit(realm): return "Your realm holds %d signs together"%Talismans.limit(realm)
	if not has(Talismans.PAPER): return "You need talisman paper. Booksellers sell it."
	if not has(ink()): return "You need ink. Booksellers sell it."
	if magic.qi<Talismans.price(signs,magic.max_qi()): return "Not enough qi: %d needed"%Talismans.price(signs,magic.max_qi())
	return ""

func pay(signs:int):
	if free_play(): return
	for item in [Talismans.PAPER,ink()]:
		market.bag[item]-=1
		if market.bag[item]<=0: market.bag.erase(item)
	market.store()
	magic.qi-=Talismans.price(signs,magic.max_qi())
	blood=blood and has(Talismans.BLOOD)

func finish():
	read_now()
	if groups.is_empty() or burning>0 or stamped>0: return
	var why:=missing(groups.size())
	if why!="":
		say(why)
		return
	var tal:Dictionary=Talismans.compose(reading())
	var strong:=blood
	pay(groups.size())
	if tal.has("error"):
		say(tal.error+". The paper burns!")
		burning=.9
		return
	if strong: tal.strength*=1.25
	if own_title and title.text.strip_edges()!="": tal.name=title.text.strip_edges()
	# The drawing, small, for the menus.
	var kept:=[]
	for group in groups:
		for stroke in group.strokes:
			var small:=PackedVector2Array()
			for i in range(0,stroke.size(),2): small.append((stroke[i]-SHEET.position)/SHEET.size)
			small.append((stroke[-1]-SHEET.position)/SHEET.size)
			kept.append(small)
	tal.drawing=kept
	talismans.armed=talismans.add(tal)
	say("Made: %s. F uses it."%tal.name if talismans.saved else "Could not save your talismans!")
	stamped=1.0

func copy(row:int):
	var tal:Dictionary=talismans.made[row]
	var why:=missing(tal.signs)
	if why!="":
		say(why)
		return
	pay(tal.signs)
	tal.count+=1
	talismans.store()
	say("%s: you have %d now"%[tal.name,tal.count])

# -------------------------------------------------------------- drawing ---

static func brush_line(ui,stroke:PackedVector2Array,col:Color,width:=7.0):
	if stroke.size()<2:
		ui.draw_circle(stroke[0],width*.7,col)
		return
	ui.draw_polyline(stroke,col,width)
	for i in range(0,stroke.size(),3): ui.draw_circle(stroke[i],width*.5,col)
	ui.draw_circle(stroke[0],width*.62,col)
	ui.draw_circle(stroke[-1],width*.42,col)

## A finished talisman, small. Also used by the spell menu.
static func thumbnail(ui,tal:Dictionary,box:Rect2):
	ui.draw_rect(box,Color("f0c230"))
	ui.draw_rect(box,Color("a05a18"),false,1)
	for stroke in tal.drawing:
		var line:=PackedVector2Array()
		for p in stroke: line.append(box.position+p*box.size)
		if line.size()<2 or Signs.length(line)<1.5: ui.draw_circle(line[0],1.5,INKED)
		else: ui.draw_polyline(line,INKED,1.6)

func _draw():
	if talismans==null: return
	draw_set_transform(Vector2.ZERO,0,size/Vector2(1200,720))
	draw_texture_rect(Props.art("talisman_desk"),Rect2(0,0,1200,720),false)
	var shade:=1.0-clampf((.9-burning)/.7,0,1)*.8 if burning>0 else 1.0
	draw_texture_rect(Props.art("drawing_paper"),SHEET,false,Color(shade,shade*.8 if burning>0 else 1.0,shade*.7 if burning>0 else 1.0))
	var signs:=reading()
	for i in groups.size():
		var good:=clampf(remap(signs[i][1],Talismans.READABLE,Talismans.PERFECT,0,1),0,1)
		for stroke in groups[i].strokes:
			if signs[i][1]>=Talismans.READABLE: brush_line(self,stroke,Color(1,.93,.55,.35+.45*good),13)
			brush_line(self,stroke,INKED.lerp(Color("7a1410"),1.0 if blood else 0.0))
		if groups[i].guesses.size()>1:
			var area:=Signs.box(groups[i].strokes)
			Fx.text(self,str(i+1),area.position+Vector2(-14,2),20,15,Color("8a1a10"))
	for stroke in current: brush_line(self,stroke,INKED.lerp(Color("7a1410"),1.0 if blood else 0.0))
	if burning>0:
		var fire:=Props.art("slip_burning")
		var n:=clampi(int((.9-burning)/.9*4),0,3)
		draw_texture_rect_region(fire,SHEET.grow(20),Rect2(n*32,0,32,64),Color(1,1,1,.9))
	if stamped>0: draw_texture_rect(Props.art("talisman_seal"),Rect2(630,500-60*maxf(0,stamped-.8)*5,110,110),false)
	_draw_panel(signs)
	Fx.text(self,"Beast blood" if blood else "Ink",Vector2(STONE.position.x,STONE.end.y+2),STONE.size.x,16,Color("ff9a80") if blood else Fx.PALE,HORIZONTAL_ALIGNMENT_CENTER)
	if blood: draw_circle(Vector2(1012,180),52,Color(.55,.05,.05,.55))
	if pages>=0: _draw_pages()
	else: Fx.text(self,"Click the book, or B",Vector2(20,566),250,16,Fx.PALE,HORIZONTAL_ALIGNMENT_CENTER)
	Fx.text(self,"Left mouse  Draw       Right mouse  Wipe the last sign       Enter  Finish       T or Esc  Leave",Vector2(20,708),770,15,Color(Fx.PALE,.8))
	if message_time>0:
		draw_rect(Rect2(300,24,600,36),Color("120c0ae0"))
		Fx.text(self,message,Vector2(310,49),580,18,Fx.GOLD,HORIZONTAL_ALIGNMENT_CENTER)
	draw_texture_rect(Props.art("talisman_brush"),Rect2(mouse-Vector2(1,95),Vector2(48,96)),false)

func _draw_panel(signs:Array):
	draw_rect(PANEL,Color("150f0de6"))
	draw_rect(PANEL,Color("a98a55"),false,2)
	var at:=PANEL.position
	Fx.text(self,"The game reads" if not groups.is_empty() else "Draw a form and an element",at+Vector2(12,24),360,17,Fx.GOLD)
	for i in groups.size():
		var y:=at.y+34+i*27
		if i>=8: break
		Fx.text(self,str(i+1),Vector2(at.x+12,y+19),20,15,Fx.DIM)
		for k in mini(3,groups[i].guesses.size()):
			var guess:Array=groups[i].guesses[k]
			var chosen:bool=groups[i].pick==k
			var box:=Rect2(at.x+34+k*105,y,101,24)
			draw_rect(box,Color("4a3b22") if chosen else Color("211a17"))
			if chosen: draw_rect(box,Fx.GOLD if guess[1]>=Talismans.READABLE else Color("c05040"),false,1)
			Fx.text(self,"%s %d%%"%[guess[0],roundi(guess[1]*100)] if guess[0]!="More" else "One more",box.position+Vector2(6,18),92,15,Fx.PALE if chosen else Fx.DIM)
		Fx.text(self,"×",Vector2(at.x+354,y+19),20,18,Color("d07060"))
	var y:=at.y+266
	draw_line(Vector2(at.x+12,y),Vector2(at.x+372,y),Color("5a4636"),1)
	var tal:Dictionary=Talismans.compose(signs) if not groups.is_empty() else {}
	if tal.has("error"): Fx.text(self,tal.error+". The paper would burn.",Vector2(at.x+12,y+26),360,16,Color("e08a72"))
	elif not tal.is_empty():
		Fx.text(self,tal.name,Vector2(at.x+12,y+26),360,18,Talismans.colour(tal))
		var what:PackedStringArray=[Signs.ABOUT[tal.form][1]]
		Fx.text(self,", ".join(what),Vector2(at.x+12,y+48),360,15,Fx.PALE)
		Fx.text(self,"Strength %d%%%s"%[roundi(tal.strength*(125 if blood else 100)),"   ·   wild: it will not fly straight" if tal.wild else ""],Vector2(at.x+12,y+70),280,15,Fx.CYAN)
	if not groups.is_empty():
		var why:=missing(groups.size())
		Fx.text(self,"Debug: everything is free" if free_play() else "%d qi, 1 paper, 1 ink"%cost(),Vector2(at.x+12,y+94),280,15,Fx.PALE)
		if why!="": Fx.text(self,why,Vector2(at.x+12,y+118),284,14,Color("e08a72"))
	draw_texture_rect(Props.art("talisman_seal"),SEAL,false,Color.WHITE if not groups.is_empty() else Color(1,1,1,.35))
	Fx.text(self,"Finish",Vector2(SEAL.position.x-6,SEAL.position.y-4),76,14,Fx.GOLD,HORIZONTAL_ALIGNMENT_CENTER)

func _cell(i:int) -> Rect2:
	return Rect2(PAGES.position.x+12+i%3*124,PAGES.position.y+54+i/3*128,120,124)

func _sign_at(p:Vector2) -> String:
	var names:Array=Signs.ABOUT.keys()
	for i in names.size(): if _cell(i).has_point(p): return names[i]
	return ""

static var number_spots:={}

## Where the number of each stroke stands: close to the start of the stroke,
## but on free paper, not on a line or on another number.
static func numbers(name:String) -> Array:
	if number_spots.has(name): return number_spots[name]
	var spots:=[]
	for stroke in Signs.strokes(name):
		var best:=Vector2.ZERO
		var best_worth:=-INF
		for i in range(0,stroke.size(),2):
			for k in 12:
				var p:Vector2=stroke[i]+Vector2.from_angle(k*TAU/12)*.125
				var free:=.12
				for other in Signs.strokes(name):
					for q in other: free=minf(free,p.distance_to(q))
				for taken in spots: free=minf(free,p.distance_to(taken)*.6)
				var worth:float=free-.03*i/stroke.size()
				if worth>best_worth:
					best_worth=worth
					best=p
		spots.append(best)
	number_spots[name]=spots
	return spots

func _draw_pages():
	draw_rect(PAGES,Color("ecdcb2"))
	draw_rect(PAGES,Color("243a63"),false,6)
	var at:=PAGES.position
	for tab in 2:
		Fx.text(self,["The signs","Your talismans"][tab],at+Vector2(20+tab*170,30),160,20,Color("7a1a10") if pages==tab else Color("8a7a5a"))
	Fx.text(self,"×",Vector2(PAGES.end.x-32,at.y+31),24,24,Color("7a1a10"))
	draw_line(at+Vector2(14,42),Vector2(PAGES.end.x-14,at.y+42),Color("a08a5a"),1)
	if pages==0:
		var names:Array=Signs.ABOUT.keys()
		for i in names.size():
			var name:String=names[i]
			var box:=_cell(i)
			if name==hover: draw_rect(box,Color("dcc68c"))
			Fx.text(self,name if knows(name) else "?",box.position+Vector2(4,18),112,16,[Color("7a1a10"),Color("1d4a78"),Color("3a5a24")][Signs.ABOUT[name][0]],HORIZONTAL_ALIGNMENT_CENTER)
			if not knows(name): continue
			var area:=Rect2(box.position+Vector2(26,30),Vector2(68,68))
			var number:=1
			for stroke in Signs.strokes(name):
				var line:PackedVector2Array=Transform2D(0,area.size,0,area.position)*stroke
				draw_polyline(line,INKED,3)
				if name!="More": Fx.text(self,str(number),area.position+numbers(name)[number-1]*area.size+Vector2(-4,5),20,12,Color("c02818"))
				number+=1
			Fx.text(self,Signs.ABOUT[name][1],box.position+Vector2(2,119),118,12,Color("5a4a34"),HORIZONTAL_ALIGNMENT_CENTER,8)
		var words:="Hover over a sign to see how to draw it."
		if hover!="" and knows(hover): words=Signs.ABOUT[hover][2]
		elif not has(Talismans.PRIMER): words="The Talisman Primer shows every sign. Booksellers sell it."
		Fx.text(self,words,Vector2(at.x+14,PAGES.end.y-24),366,15,Color("4a3a24"),HORIZONTAL_ALIGNMENT_CENTER)
		return
	if talismans.made.is_empty(): Fx.text(self,"Nothing yet. Finish a talisman and it is kept here.",at+Vector2(20,90),350,16,Color("5a4a34"))
	for n in range(top,mini(talismans.made.size(),top+6)):
		var tal:Dictionary=talismans.made[n]
		var y:=at.y+54+(n-top)*92
		thumbnail(self,tal,Rect2(at.x+18,y,52,82))
		Fx.text(self,tal.name,Vector2(at.x+82,y+22),200,17,Color("4a1a10"))
		Fx.text(self,"%d left   ·   strength %d%%"%[tal.count,roundi(tal.strength*100)],Vector2(at.x+82,y+45),206,14,Color("5a4a34"))
		Fx.text(self,"Copy: "+("free" if free_play() else "%d qi, 1 paper, 1 ink"%Talismans.price(tal.signs,magic.max_qi())),Vector2(at.x+82,y+66),206,14,Color("5a4a34"))
		var box:=Rect2(PAGES.end.x-92,y+24,72,32)
		draw_rect(box,Color("7a1a10"))
		Fx.text(self,"Copy",box.position+Vector2(0,22),72,16,Color("f4e6c0"),HORIZONTAL_ALIGNMENT_CENTER)
