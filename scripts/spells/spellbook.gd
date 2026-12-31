extends Control
const Style:=preload("res://scripts/desk_style.gd")
const Book=preload("res://scripts/spells/catalog.gd")
const Fx=preload("res://scripts/spells/spell_fx.gd")
const GOLD=Color("f2c37a")
const PALE=Color("f4ebd8")
const DIM=Style.MUTED
const RED=Color("e08a72")
const JADE=Color("72e4c2")
var book:=Book.new()
const LINE_H:=21.0
var lines:Array=Book.menu_lines()   # categories, with headings between them
var school:=0                       # the category shown
var id:=1
var previous_mouse:Input.MouseMode
var note:=""

func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	book.restore()
	hide()

func open():
	previous_mouse=Input.mouse_mode
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	note=""
	show()
	queue_redraw()

func select_school(index:int):
	school=posmod(index,Book.CATEGORIES.size())
	id=Book.CATEGORIES[school][2][0]
	note=""

func bind_slot(slot:int):
	if not (book.debug or book.known.has(id)):
		note="Learn this technique first."
		return
	note="Equipped in slot %d."%(slot+1) if book.equip(id,slot) else "Could not save changes."

func handle(event:InputEvent):
	var list:Array=Book.CATEGORIES[school][2]
	var key:=0
	if event is InputEventMouseButton and event.pressed:
		var p:Vector2=event.position*Vector2(1200,720)/size
		if event.button_index==MOUSE_BUTTON_WHEEL_UP: key=KEY_UP
		elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN: key=KEY_DOWN
		elif event.button_index==MOUSE_BUTTON_LEFT:
			if p.y>=140 and p.y<140+lines.size()*LINE_H and p.x<330:
				var pick=lines[int((p.y-140)/LINE_H)]
				if pick is int: select_school(pick)
			elif p.y>=146 and p.y<596 and p.x>=330 and p.x<745:
				id=list[mini(list.size()-1,int((p.y-146)/30))]
				note=""
			elif p.y>=602 and p.y<652: bind_slot(clampi(int((p.x-40)/124.5),0,8))
			elif p.x>760 and p.y>=443 and p.y<=486: key=KEY_ENTER
			elif p.x>760 and p.y>=490 and p.y<=536: key=KEY_L
			elif p.y<90 and p.x>1060: key=KEY_ESCAPE
	elif event is InputEventKey and event.pressed and not event.echo:
		key=event.physical_keycode
	else: return
	match key:
		KEY_B,KEY_ESCAPE:
			hide()
			Input.mouse_mode=previous_mouse
		KEY_LEFT,KEY_RIGHT: select_school(school+(1 if key==KEY_RIGHT else -1))
		KEY_UP,KEY_DOWN:
			id=list[posmod(list.find(id)+(1 if key==KEY_DOWN else -1),list.size())]
			note=""
		KEY_ENTER,KEY_KP_ENTER:
			if not book.allowed(id): note="Reach %s first."%Book.realm_name(id)
			else: note="Technique learned." if book.learn(id) else "Could not save changes."
		KEY_L:
			for n in Book.all():
				if book.allowed(n): book.known[n]=true
			note="Learned everything your realm allows." if book.save() else "Could not save changes."
		KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9: bind_slot(key-KEY_1)
		KEY_R:
			book.slots=[1,0,0,0,0,0,0,0,0]
			book.ready=1
			note="Quick keys cleared." if book.save() else "Could not save changes."
	queue_redraw()

func line(s:String,x:int,y:int,px:int,col:Color=PALE,width:=390):
	var font:=ThemeDB.fallback_font
	while px>11 and font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>width: px-=1
	draw_string(font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,width,px,col)

func _draw():
	draw_set_transform(Vector2.ZERO,0,size/Vector2(1200,720))
	Style.desk(self)
	Style.panel(self,Rect2(22,20,1156,680))
	Style.panel(self,Rect2(34,98,299,494),Style.INDIGO)
	Style.page(self,Rect2(750,94,412,498))
	draw_line(Vector2(346,137),Vector2(733,137),Style.GOLD)
	Style.title(self,Rect2(39,29,400,66),"Technique archive",29)
	line("DEBUG    /    %d of %d learned"%[book.known.size(),Book.all().size()],473,74,18,JADE)
	line("B   Close",1070,72,17,DIM)
	line("CATEGORIES",52,127,16,DIM)
	line("TECHNIQUES",353,127,16,DIM)
	line("DETAILS",774,133,16,Style.FADED)
	for i in lines.size():
		var y:=140+i*LINE_H
		if lines[i] is String:
			line(lines[i],53,int(y)+17,12,Style.GOLD,200)
			continue
		var g:Array=Book.CATEGORIES[lines[i]]
		if school==lines[i]: Style.selected(self,Rect2(44,y,280,LINE_H-1))
		line(g[0],60,int(y)+17,16,g[1] if school==lines[i] else Color(g[1],.7),200)
		var owned:int=g[2].filter(func(n): return book.known.has(n)).size()
		line("%d / %d"%[owned,g[2].size()],270,int(y)+16,13,JADE if owned==g[2].size() else DIM,50)
	var group:Array=Book.CATEGORIES[school]
	var list:Array=group[2]
	for i in list.size():
		var n:int=list[i]
		var y:=146+i*30
		if n==id: Style.selected(self,Rect2(340,y,396,29))
		var slot:=book.slots.find(n)
		line(str(slot+1) if slot>=0 else ("+" if book.known.has(n) else "·"),352,y+21,18,JADE)
		line(Book.DATA[n][0],381,y+21,18,GOLD if n==id else (PALE if book.known.has(n) and book.allowed(n) else DIM),240)
		if not book.allowed(n): line(Book.realm_name(n),632,y+20,13,RED,100)
	var entry:Array=Book.DATA[id]
	line(entry[0],774,183,26,Style.RED,370)
	line("Learned" if book.known.has(id) else "Unlearned",774,222,18,Style.JADE if book.known.has(id) else Style.FADED)
	line("8% to 100% of your qi" if id==Book.PALM else "%d qi     /     %.2f s cooldown"%[entry[3],entry[4]],774,266,20,Style.INK)
	line("Realm:  "+Book.realm_name(id),774,294,18,Style.JADE if book.allowed(id) else Style.RED)
	draw_multiline_string(ThemeDB.fallback_font,Vector2(774,332),Book.EFFECTS[entry[2]],HORIZONTAL_ALIGNMENT_LEFT,357,19,-1,Style.FADED)
	for i in 2:
		draw_rect(Rect2(770,443+49*i,374,41),Style.RED if i==0 else Style.INDIGO)
		line("Enter     Learn selected" if i==0 else "L           Learn all for your realm",790,470+49*i,18,PALE)
	line(note,774,560,17,Style.RED,358)
	for i in Book.SLOTS:
		var x:=40+i*124.5
		draw_rect(Rect2(x,602,120,48),Style.INDIGO)
		line(str(i+1),int(x)+7,632,15,JADE,14)
		if book.slots[i]>0: Fx.label(self,Book.DATA[book.slots[i]][0],Vector2(x+22,608),94,JADE)
	line("← →   Category       ↑ ↓   Technique       1 – 9   Put on quick key       R   Clear quick keys       Esc   Close",52,685,17,DIM,1090)
