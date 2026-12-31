extends Control
## Time stands still while this is open. Choosing a spell readies it, and F
## casts it in the world or the arena.
const Book=preload("res://scripts/spells/catalog.gd")
const Fx=preload("res://scripts/spells/spell_fx.gd")
const Art=preload("res://scripts/spells/qi_art.gd")
const Props=preload("res://scripts/spells/spell_props.gd")
const ROWS:=15
const ROW_H:=30
const LIST:=Rect2(318,132,470,ROWS*ROW_H)
const Desk:=preload("res://scripts/talismans/desk.gd")
const LINE_H:=21
const SIDE:=Vector2(92,110)     # where the categories start
const PICTURE:=Rect2(822,424,280,146)
var TALISMANS:=Book.CATEGORIES.size()   # a category of its own. Talismans have ids below 0.
## The left side: -1 is every spell, a text is a heading.
var lines:Array=[-1,TALISMANS]+Book.menu_lines()
var book:Book
var caster            # anything with qi and timers; may be null
var school:=-1        # the category shown, -1 lists every spell
var ids:Array=[]
var at:=0
var top:=0
var note:=""
var previous_mouse:Input.MouseMode

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	hide()

func open(new_book:Book,new_caster):
	book=new_book
	caster=new_caster
	previous_mouse=Input.mouse_mode
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	note=""
	var pile=talismans()
	if pile!=null and pile.armed>=0:
		school=TALISMANS
		fill()
		move_to(pile.armed)
	else:
		if school>=0 and Book.category_of(book.ready)!=school: school=-1
		fill()
		move_to(maxi(0,ids.find(book.ready)))
	show()

func close():
	hide()
	book.save()
	Input.mouse_mode=previous_mouse

## Your talismans, or null in the spirit arena.
func talismans():
	return caster.paper.book if caster!=null and "paper" in caster else null

func choices(of:int) -> Array:
	if of!=TALISMANS: return book.sorted(of)
	var pile=talismans()
	return [] if pile==null else range(pile.made.size()).map(func(i): return -1-i)

func fill():
	ids=choices(school)
	at=0
	top=0
	queue_redraw()

func move_to(index:int):
	if ids.is_empty(): return
	note=""
	at=clampi(index,0,ids.size()-1)
	top=clampi(top,maxi(0,at-ROWS+1),at)
	queue_redraw()

func scroll(step:int):
	top=clampi(top+step,0,maxi(0,ids.size()-ROWS))
	at=clampi(at,top,mini(ids.size()-1,top+ROWS-1)) if not ids.is_empty() else 0
	queue_redraw()

func change_school(step:int):
	# In the order of the left side, past headings and categories without a spell.
	var line:=lines.find(school)
	for i in lines.size():
		line=posmod(line+step,lines.size())
		if lines[line] is int and not choices(lines[line]).is_empty(): break
	school=lines[line]
	fill()

func ready_spell():
	if ids.is_empty(): return
	var pile=talismans()
	if ids[at]<0:
		pile.armed=-1-ids[at]
		close()
		return
	if not book.allowed(ids[at]):
		note="Reach %s first"%Book.realm_name(ids[at])
		queue_redraw()
		return
	book.ready=ids[at]
	if pile!=null: pile.armed=-1
	close()

func handle(event:InputEvent):
	if event is InputEventMouse:
		var p:Vector2=event.position*Vector2(1200,720)/size
		var row:=top+int((p.y-LIST.position.y)/ROW_H)
		var over:=LIST.has_point(p) and row<ids.size()
		if event is InputEventMouseMotion:
			if over and row!=at: move_to(row)
		elif event.pressed:
			match event.button_index:
				MOUSE_BUTTON_WHEEL_UP: scroll(-1)
				MOUSE_BUTTON_WHEEL_DOWN: scroll(1)
				MOUSE_BUTTON_RIGHT: close()
				MOUSE_BUTTON_LEFT:
					if over:
						at=row
						ready_spell()
					elif Rect2(SIDE,Vector2(212,lines.size()*LINE_H)).has_point(p):
						var pick=lines[int((p.y-SIDE.y)/LINE_H)]
						if pick is int and not choices(pick).is_empty():
							school=pick
							fill()
		return
	if not event is InputEventKey or not event.pressed: return
	var key:int=event.physical_keycode
	if event.echo and key not in [KEY_UP,KEY_DOWN,KEY_W,KEY_S]: return
	match key:
		KEY_Q,KEY_ESCAPE,KEY_BACKSPACE: close()
		KEY_UP,KEY_W: move_to(posmod(at-1,maxi(1,ids.size())))
		KEY_DOWN,KEY_S: move_to((at+1)%maxi(1,ids.size()))
		KEY_PAGEUP: move_to(at-ROWS)
		KEY_PAGEDOWN: move_to(at+ROWS)
		KEY_LEFT,KEY_A: change_school(-1)
		KEY_RIGHT,KEY_D: change_school(1)
		KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_F: ready_spell()
		KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9:
			if not ids.is_empty() and ids[at]<0:
				note="Talismans cannot go on a quick key yet"
				queue_redraw()
			elif not ids.is_empty():
				note="%s is on key %d"%[Book.DATA[ids[at]][0],key-KEY_1+1] if book.equip(ids[at],key-KEY_1) else "Could not save"
				queue_redraw()

## How many spells of a category you know, "3 / 8", or your talismans.
func count(of:int) -> String:
	if of==TALISMANS: return str(choices(of).size())
	if of<0: return "%d / %d"%[book.sorted().size(),Book.all().size()]
	return "%d / %d"%[book.sorted(of).size(),Book.CATEGORIES[of][2].size()]

func _draw():
	if book==null: return
	draw_set_transform(Vector2.ZERO,0,size/Vector2(1200,720))
	draw_rect(Rect2(0,0,1200,720),Color("07101a99"))
	draw_rect(Rect2(76,40,1048,586),Color("0d1b25f5"))
	draw_rect(Rect2(76,40,1048,586),Color("a98a55"),false,2)
	draw_line(Vector2(310,104),Vector2(310,590),Color("a98a5555"),1)
	draw_line(Vector2(806,104),Vector2(806,590),Color("a98a5555"),1)
	Fx.text(self,"Choose a spell",Vector2(98,82),400,30,Fx.GOLD)
	Fx.text(self,"Debug (F3): every spell is open" if book.debug else "Time stands still",Vector2(700,80),404,17,Fx.CYAN,HORIZONTAL_ALIGNMENT_RIGHT)
	_draw_side()
	_draw_list()
	if not ids.is_empty():
		if ids[at]<0: _draw_talisman(talismans().made[-1-ids[at]])
		else: _draw_spell(ids[at])
	Fx.text(self,"↑ ↓  Spell      ← →  Category      Enter or click  Ready it, F casts it      1 – 9  Quick key      Q  Back (then B to learn more)",Vector2(98,614),1006,15,Fx.DIM)
	draw_rect(Rect2(0,632,1200,88),Color("0a151e"))
	Fx.quick_bar(self,book,caster,650)

func _draw_side():
	for i in lines.size():
		var y:=SIDE.y+i*LINE_H
		if lines[i] is String:
			Fx.text(self,lines[i],Vector2(100,y+17),190,11,Color("a98a55"))
			continue
		var of:int=lines[i]
		var some:=not choices(of).is_empty()
		var tint:Color=Fx.PALE if of<0 else (Fx.GOLD if of==TALISMANS else Book.CATEGORIES[of][1])
		if of==school:
			draw_rect(Rect2(SIDE.x,y,212,LINE_H-1),Color("284546"))
			draw_rect(Rect2(SIDE.x,y,3,LINE_H-1),tint)
		Fx.text(self,"All spells" if of<0 else ("Your talismans" if of==TALISMANS else Book.CATEGORIES[of][0]),Vector2(102,y+16),140,15,tint if some else Color(Fx.DIM,.45))
		Fx.text(self,count(of),Vector2(238,y+15),60,12,Fx.DIM if some else Color(Fx.DIM,.35),HORIZONTAL_ALIGNMENT_RIGHT)

func _draw_list():
	var title:String="All spells" if school<0 else ("Your talismans" if school==TALISMANS else Book.CATEGORIES[school][0])
	Fx.text(self,title.to_upper(),Vector2(330,122),260,13,Fx.DIM)
	Fx.text(self,"LEFT" if school==TALISMANS else "QI",Vector2(700,122),70,13,Fx.DIM,HORIZONTAL_ALIGNMENT_RIGHT)
	for n in range(top,mini(ids.size(),top+ROWS)):
		var id:int=ids[n]
		var y:=LIST.position.y+(n-top)*ROW_H
		if n==at: draw_rect(Rect2(LIST.position.x,y,LIST.size.x,ROW_H-1),Color("40392a"))
		if id<0:
			var tal:Dictionary=talismans().made[-1-id]
			draw_rect(Rect2(LIST.position.x,y+4,4,ROW_H-9),talismans().colour(tal))
			Fx.text(self,tal.name,Vector2(354,y+21),330,17,Fx.GOLD if talismans().armed==-1-id else (Fx.PALE if tal.count>0 else Fx.DIM))
			Fx.text(self,str(tal.count),Vector2(700,y+21),70,16,Fx.PALE if tal.count>0 else Color("e08a72"),HORIZONTAL_ALIGNMENT_RIGHT)
			continue
		var kind:Array=Book.CATEGORIES[Book.category_of(id)]
		draw_rect(Rect2(LIST.position.x,y+4,4,ROW_H-9),kind[1])
		var cost:=Book.cost(id,caster.max_qi() if caster!=null else 100.0)
		var usable:bool=book.allowed(id) and (caster==null or (caster.timers[id]<=0 and caster.qi>=cost))
		var slot:=book.slots.find(id)
		if slot>=0: Fx.text(self,str(slot+1),Vector2(332,y+21),16,15,Fx.CYAN)
		Fx.text(self,Book.DATA[id][0],Vector2(354,y+21),240 if school<0 else 330,17,Fx.GOLD if id==book.ready else (Fx.PALE if usable else Fx.DIM))
		if school<0: Fx.text(self,kind[0],Vector2(594,y+20),116,12,Color(kind[1],.75),HORIZONTAL_ALIGNMENT_RIGHT)
		var cooling:bool=caster!=null and caster.timers[id]>0
		Fx.text(self,"%.1f s"%caster.timers[id] if cooling else (str(cost)+("+" if id==Book.PALM else "")),Vector2(712,y+21),58,16,Fx.PALE if usable else Color("e08a72"),HORIZONTAL_ALIGNMENT_RIGHT)
	if ids.size()>ROWS:
		var part:=float(ROWS)/ids.size()
		draw_rect(Rect2(794,LIST.position.y,5,LIST.size.y),Color("22343c"))
		draw_rect(Rect2(794,LIST.position.y+LIST.size.y*top/ids.size(),5,LIST.size.y*part),Fx.DIM)

func _draw_talisman(tal:Dictionary):
	Fx.text(self,tal.name,Vector2(822,140),280,22,talismans().colour(tal))
	Desk.thumbnail(self,tal,Rect2(822,164,120,186))
	Fx.text(self,Desk.Signs.ABOUT[tal.form][1],Vector2(822,380),280,16,Fx.PALE)
	Fx.text(self,"%d left     ·     strength %d%%"%[tal.count,roundi(tal.strength*100)],Vector2(822,406),280,16,Fx.CYAN)
	Fx.text(self,"Make copies at the desk (T)",Vector2(822,432),280,16,Fx.DIM)
	Fx.text(self,note,Vector2(822,464),280,16,Fx.CYAN)

func _draw_spell(id:int):
	var row:Array=Book.DATA[id]
	var kind:Array=Book.CATEGORIES[Book.category_of(id)]
	Fx.text(self,row[0],Vector2(822,140),280,24,kind[1])
	Fx.text(self,kind[0],Vector2(822,166),280,15,Fx.DIM)
	Fx.text(self,"8% to 100% of your qi" if id==Book.PALM else "%d qi     ·     %.1f s cooldown"%[row[3],row[4]],Vector2(822,204),280,17,Fx.PALE)
	Fx.text(self,"Realm:  "+Book.realm_name(id),Vector2(822,230),280,17,Fx.PALE if book.allowed(id) else Color("e08a72"))
	if caster!=null: Fx.text(self,"You have %d qi"%int(caster.qi),Vector2(822,256),280,17,Fx.CYAN)
	draw_multiline_string(ThemeDB.fallback_font,Vector2(822,296),Book.EFFECTS[row[2]],HORIZONTAL_ALIGNMENT_LEFT,280,18,-1,Fx.PALE)
	Fx.text(self,note,Vector2(822,408),280,16,Fx.CYAN)
	draw_rect(PICTURE,Color("071017"))
	draw_rect(PICTURE,Color(kind[1],.35),false,1)
	var file:=Props.picture(id)
	if file=="":
		# No painted sprite: the ball of qi it throws.
		Art.core(self,PICTURE.get_center(),34,row[1],kind[1],Art.level(row[3]),0,false)
		return
	var pic:Texture2D=Props.art(file)
	var frames:int=Props.FRAMES.get(file,1)
	var cut:=Vector2(float(pic.get_width())/frames,pic.get_height())
	# The last frame shows opening things open.
	var frame:=frames-1 if file in ["white_lotus","soul_rose","sky_gate","black_book","purple_eye","vine"] else 0
	var room:=PICTURE.size-Vector2(24,16)
	var shown:=cut*minf(minf(room.x/cut.x,room.y/cut.y),4)
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	draw_texture_rect_region(pic,Rect2(PICTURE.get_center()-shown*.5,shown),Rect2(Vector2(frame*cut.x,0),cut))
