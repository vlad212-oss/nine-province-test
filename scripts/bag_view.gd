extends Control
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
	draw_rect(Rect2(0,0,1200,720),Color("07101a99"))
	draw_rect(Rect2(170,100,860,500),Color("211819fa"))
	draw_rect(Rect2(170,100,860,500),Color("c29858"),false,2)
	Fx.text(self,"Your bag",Vector2(196,148),300,28,Color("ffe4ac"))
	Fx.text(self,Items.Money.text(market.copper),Vector2(500,146),504,20,Color("ffd98a"),HORIZONTAL_ALIGNMENT_RIGHT)
	var list:=contents()
	var first:=maxi(0,at/COLUMNS-ROWS+1)*COLUMNS
	for i in COLUMNS*ROWS:
		var box:=Rect2(196+i%COLUMNS*76,176+i/COLUMNS*84,70,78)
		draw_rect(box,Color("15100f"))
		var n:=first+i
		if n<list.size():
			Items.draw_picture(self,list[n],Rect2(box.position+Vector2(11,6),Vector2(48,48)))
			Fx.text(self,"×%d"%market.bag[list[n]],box.position+Vector2(4,72),62,14,Fx.PALE,HORIZONTAL_ALIGNMENT_RIGHT)
		draw_rect(box,Fx.GOLD if n==at and n<list.size() else Color("5a4636"),false,2 if n==at else 1)
	if list.is_empty():
		Fx.text(self,"Nothing yet. Beaten beasts drop materials and cores.",Vector2(196,540),520,17,Fx.DIM)
	else:
		var item:String=list[at]
		draw_rect(Rect2(784,176,192,192),Color("15100f"))
		Items.draw_picture(self,item,Rect2(800,192,160,160))
		Fx.text(self,item,Vector2(742,402),276,20,Color("ffe4ac"),HORIZONTAL_ALIGNMENT_CENTER)
		Fx.text(self,Items.KINDS[Items.kind(item)],Vector2(742,426),276,15,Fx.DIM,HORIZONTAL_ALIGNMENT_CENTER)
		Fx.text(self,"Shops pay "+Items.Money.short(Items.resale(item))+" each",Vector2(742,462),276,16,Fx.CYAN,HORIZONTAL_ALIGNMENT_CENTER)
		Fx.text(self,market.buyers(item),Vector2(742,488),276,15,Fx.DIM,HORIZONTAL_ALIGNMENT_CENTER)
	Fx.text(self,"Arrow keys  Select        I or Esc  Close",Vector2(196,580),700,16,Fx.DIM)
