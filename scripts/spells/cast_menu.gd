extends Control
const Style:=preload("res://scripts/desk_style.gd")
## Time stands still while this is open. Choosing a spell readies it, and F
## casts it in the world or the arena.
const Book=preload("res://scripts/spells/catalog.gd")
const Fx=preload("res://scripts/spells/spell_fx.gd")
const ROWS:=13
const ROW_H:=32
const LIST:=Rect2(318,142,470,ROWS*ROW_H)
const Desk:=preload("res://scripts/talismans/desk.gd")
const SCHOOLS:=Rect2(96,142,206,16*28)
var TALISMANS:=Book.SCHOOLS.size()   # stands after the last school. Talismans have ids below 0.
var book:Book
var caster            # anything with qi and timers; may be null
var school:=-1        # -1 lists every school
var ids:Array=[]
var at:=0
var top:=0
var note:=""
var previous_mouse:Input.MouseMode

func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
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
		if school>=0 and Book.DATA[book.ready][1]!=school: school=-1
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
	if of!=TALISMANS: return book.choices(of)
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
	# Skip schools without a learned spell.
	for i in Book.SCHOOLS.size()+2:
		school=wrapi(school+step,-1,TALISMANS+1)
		if not choices(school).is_empty(): break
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
					elif SCHOOLS.has_point(p):
						var pick:=int((p.y-SCHOOLS.position.y)/28)-1
						if not choices(pick).is_empty():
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

func _draw():
	if book==null: return
	draw_set_transform(Vector2.ZERO,0,size/Vector2(1200,720))
	Style.desk(self)
	Style.panel(self,Rect2(74,39,1052,592))
	Style.panel(self,Rect2(87,107,223,491),Style.INDIGO)
	Style.page(self,Rect2(806,108,308,470))
	draw_line(Vector2(322,137),Vector2(787,137),Style.GOLD)
	Style.title(self,Rect2(90,45,345,60),"Choose a spell",26)
	Fx.text(self,"Debug (F3)     ·     all %d spells"%ids.size() if book.debug and school<0 else ("Debug (F3)" if book.debug else "Time stands still     ·     %d learned"%book.known.size()),Vector2(700,94),404,17,Fx.CYAN,HORIZONTAL_ALIGNMENT_RIGHT)
	Fx.text(self,"SCHOOL",Vector2(104,130),180,14,Style.MUTED)
	for i in range(-1,TALISMANS+1):
		var y:=SCHOOLS.position.y+(i+1)*28
		var tint:Color=Fx.PALE if i<0 else (Fx.GOLD if i==TALISMANS else Book.SCHOOLS[i][3])
		if i==school: Style.selected(self,Rect2(SCHOOLS.position.x,y,SCHOOLS.size.x,27))
		var some:=not choices(i).is_empty()
		Fx.text(self,"All schools" if i<0 else ("Your talismans" if i==TALISMANS else Book.SCHOOLS[i][0]),Vector2(104,y+19),190,16,tint if some else Color(Style.MUTED,.4))
	Fx.text(self,"SPELL",Vector2(330,130),180,14,Style.MUTED)
	Fx.text(self,"LEFT" if school==TALISMANS else "QI",Vector2(700,130),70,14,Style.MUTED,HORIZONTAL_ALIGNMENT_RIGHT)
	for n in range(top,mini(ids.size(),top+ROWS)):
		var id:int=ids[n]
		var y:=LIST.position.y+(n-top)*ROW_H
		if n==at: Style.selected(self,Rect2(LIST.position.x,y,LIST.size.x,ROW_H-1))
		if id<0:
			var tal:Dictionary=talismans().made[-1-id]
			draw_rect(Rect2(LIST.position.x,y+5,4,ROW_H-11),talismans().colour(tal))
			Fx.text(self,tal.name,Vector2(354,y+22),330,18,Fx.GOLD if talismans().armed==-1-id else (Fx.PALE if tal.count>0 else Style.MUTED))
			Fx.text(self,str(tal.count),Vector2(700,y+22),70,17,Fx.PALE if tal.count>0 else Color("e08a72"),HORIZONTAL_ALIGNMENT_RIGHT)
			continue
		var row:Array=Book.DATA[id]
		draw_rect(Rect2(LIST.position.x,y+5,4,ROW_H-11),Book.SCHOOLS[row[1]][3])
		var cost:=Book.cost(id,caster.max_qi() if caster!=null else 100.0)
		var usable:bool=book.allowed(id) and (caster==null or (caster.timers[id]<=0 and caster.qi>=cost))
		var slot:=book.slots.find(id)
		if slot>=0: Fx.text(self,str(slot+1),Vector2(332,y+22),16,15,Fx.CYAN)
		Fx.text(self,row[0],Vector2(354,y+22),330,18,Fx.GOLD if id==book.ready else (Fx.PALE if usable else Style.MUTED))
		var cooling:bool=caster!=null and caster.timers[id]>0
		Fx.text(self,"%.1f s"%caster.timers[id] if cooling else (str(cost)+("+" if id==Book.PALM else "")),Vector2(700,y+22),70,17,Fx.PALE if usable else Color("e08a72"),HORIZONTAL_ALIGNMENT_RIGHT)
	if ids.size()>ROWS:
		var part:=float(ROWS)/ids.size()
		draw_rect(Rect2(792,LIST.position.y,5,LIST.size.y),Color("56402e"))
		draw_rect(Rect2(792,LIST.position.y+LIST.size.y*top/ids.size(),5,LIST.size.y*part),Style.MUTED)
	if not ids.is_empty() and ids[at]<0:
		var tal:Dictionary=talismans().made[-1-ids[at]]
		Fx.text(self,tal.name,Vector2(822,172),274,22,Style.RED)
		Desk.thumbnail(self,tal,Rect2(822,196,120,186))
		Fx.text(self,Desk.Signs.ABOUT[tal.form][1],Vector2(822,412),280,16,Style.INK)
		Fx.text(self,"%d left     ·     strength %d%%"%[tal.count,roundi(tal.strength*100)],Vector2(822,438),280,16,Style.JADE)
		Fx.text(self,"Click or Enter    Ready it, then F",Vector2(822,472),280,16,Style.RED)
		Fx.text(self,"Make copies at the desk (T)",Vector2(822,498),280,16,Style.FADED)
		Fx.text(self,note,Vector2(822,530),280,16,Style.JADE)
	elif not ids.is_empty():
		var row:Array=Book.DATA[ids[at]]
		Fx.text(self,row[0],Vector2(822,172),280,24,Style.RED)
		Fx.text(self,Book.SCHOOLS[row[1]][0],Vector2(822,200),280,15,Style.FADED)
		Fx.text(self,"8% to 100% of your qi" if ids[at]==Book.PALM else "%d qi     ·     %.1f s cooldown"%[row[3],row[4]],Vector2(822,240),280,17,Style.INK)
		draw_multiline_string(ThemeDB.fallback_font,Vector2(822,282),Book.EFFECTS[row[2]],HORIZONTAL_ALIGNMENT_LEFT,280,18,-1,Style.INK)
		Fx.text(self,"Realm:  "+Book.realm_name(ids[at]),Vector2(822,372),280,17,Style.INK if book.allowed(ids[at]) else Style.RED)
		if caster!=null: Fx.text(self,"You have %d qi"%int(caster.qi),Vector2(822,400),280,17,Style.JADE)
		Fx.text(self,"Click or Enter    Ready this spell",Vector2(822,446),280,16,Style.RED)
		Fx.text(self,"1 – 9    Put on a quick key",Vector2(822,474),280,16,Style.FADED)
		Fx.text(self,note,Vector2(822,520),280,16,Style.JADE)
	Fx.text(self,"↑ ↓  Spell       ← →  School       Q or Esc  Back       To learn more spells, close this and press B",Vector2(98,617),1006,16,Style.MUTED)
	Style.panel(self,Rect2(51,636,1098,65))
	Fx.quick_bar(self,book,caster,650)
