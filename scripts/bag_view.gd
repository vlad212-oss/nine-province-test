extends Control
const Style:=preload("res://scripts/desk_style.gd")
## What you carry. The world stands still while it is open.
const Items:=preload("res://scripts/items.gd")
const Fx:=preload("res://scripts/spells/spell_fx.gd")
const COLUMNS:=7
const ROWS:=4
var market
var at:=0

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	hide()

## Cores first, then the rest by value.
func contents() -> Array:
	var list:Array=market.bag.keys()
	list.sort_custom(func(a,b):
		var core_a:=Items.kind(a)=="core"
		if core_a!=(Items.kind(b)=="core"): return core_a
		return a<b if Items.price(a)==Items.price(b) else Items.price(a)>Items.price(b))
	return list

func open():
	at=0
	show()
	queue_redraw()

func handle(event:InputEvent):
	if not event is InputEventKey or not event.pressed: return
	var last:=maxi(0,contents().size()-1)
	match event.physical_keycode:
		KEY_I,KEY_ESCAPE:
			if not event.echo: hide()
		KEY_LEFT,KEY_A: at=maxi(0,at-1)
		KEY_RIGHT,KEY_D: at=mini(last,at+1)
		KEY_UP,KEY_W: at=at-COLUMNS if at>=COLUMNS else at
		KEY_DOWN,KEY_S: at=mini(last,at+COLUMNS)
	queue_redraw()

func _draw():
	if market==null: return
	draw_set_transform(Vector2.ZERO,0,size/Vector2(1200,720))
	Style.desk(self)
	Style.panel(self,Rect2(164,90,872,518))
	var list:=contents()
	if not list.is_empty(): Style.page(self,Rect2(728,158,296,386))
	draw_line(Vector2(196,158),Vector2(716,158),Style.GOLD)
	Style.title(self,Rect2(180,98,256,58),"Your bag",24)
	Fx.text(self,Items.Money.text(market.copper),Vector2(500,146),504,20,Color("ffd98a"),HORIZONTAL_ALIGNMENT_RIGHT)
	var first:=maxi(0,at/COLUMNS-ROWS+1)*COLUMNS
	for i in COLUMNS*ROWS:
		var box:=Rect2(196+i%COLUMNS*76,176+i/COLUMNS*84,70,78)
		draw_rect(box,Style.INDIGO if first+i==at and at<list.size() else Color("100c0b"))
		var n:=first+i
		if n<list.size():
			Items.draw_picture(self,list[n],Rect2(box.position+Vector2(11,6),Vector2(48,48)))
			Fx.text(self,"×%d"%market.bag[list[n]],box.position+Vector2(4,72),62,14,Fx.PALE,HORIZONTAL_ALIGNMENT_RIGHT)
		draw_rect(box,Fx.GOLD if n==at and n<list.size() else Color("785738"),false,2 if n==at else 1)
	if list.is_empty():
		Fx.text(self,"Nothing yet. Beaten beasts drop materials and cores.",Vector2(196,540),520,17,Style.MUTED)
	else:
		var item:String=list[at]
		Style.specimen(self,Rect2(784,176,192,192))
		Items.draw_picture(self,item,Rect2(800,192,160,160))
		Fx.text(self,item,Vector2(740,402),272,20,Style.INK,HORIZONTAL_ALIGNMENT_CENTER)
		Fx.text(self,Items.KINDS[Items.kind(item)],Vector2(740,426),272,15,Style.FADED,HORIZONTAL_ALIGNMENT_CENTER)
		Fx.text(self,"Shops pay "+Items.Money.short(Items.resale(item))+" each",Vector2(740,462),272,16,Style.JADE,HORIZONTAL_ALIGNMENT_CENTER)
		Fx.text(self,market.buyers(item),Vector2(740,488),272,15,Style.FADED,HORIZONTAL_ALIGNMENT_CENTER)
	Fx.text(self,"Arrow keys  Select        I or Esc  Close",Vector2(196,580),700,16,Style.MUTED)
