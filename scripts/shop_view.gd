extends Control
## The shop counter. market.gd owns the goods, the money and the keys.
const Items:=preload("res://scripts/items.gd")
const Fx:=preload("res://scripts/spells/spell_fx.gd")
const ROWS:=7
var market
var message:=""

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST

func _draw():
	if market==null or market.active<0: return
	draw_set_transform(Vector2.ZERO,0,size/Vector2(1200,720))
	draw_rect(Rect2(190,120,820,470),Color("211819fa"))
	draw_rect(Rect2(190,120,820,470),Color("c29858"),false,2)
	var trade:Array=market.TRADES[market.active]
	draw_rect(Rect2(190,120,820,8),Color(trade[1]))
	Fx.text(self,trade[0],Vector2(214,168),420,28,Color("ffe4ac"))
	Fx.text(self,Items.Money.text(market.copper),Vector2(560,166),426,20,Color("ffd98a"),HORIZONTAL_ALIGNMENT_RIGHT)
	for column in [["YOU HAVE",424,70],["BUY",498,88],["SELL",594,90]]:
		Fx.text(self,column[0],Vector2(column[1],200),column[2],13,Fx.DIM,HORIZONTAL_ALIGNMENT_RIGHT)
	var goods:Array=market.wares()
	var sold:int=market.stock(market.active).size()
	var top:=clampi(market.cursor-ROWS/2,0,maxi(0,goods.size()-ROWS))
	for i in range(top,mini(goods.size(),top+ROWS)):
		var item:String=goods[i]
		var y:=210+(i-top)*46
		if i==market.cursor: draw_rect(Rect2(206,y,488,44),Color("4a3524"))
		Items.draw_picture(self,item,Rect2(214,y+4,36,36))
		var owned:int=market.bag.get(item,0)
		Fx.text(self,item,Vector2(262,y+28),220,18,Fx.PALE)
		Fx.text(self,str(owned) if owned>0 else "–",Vector2(424,y+28),70,17,Fx.PALE if owned>0 else Fx.DIM,HORIZONTAL_ALIGNMENT_RIGHT)
		Fx.text(self,Items.Money.short(Items.price(item)) if i<sold else "–",Vector2(498,y+28),88,17,Fx.PALE if i<sold else Fx.DIM,HORIZONTAL_ALIGNMENT_RIGHT)
		Fx.text(self,Items.Money.short(Items.resale(item)),Vector2(594,y+28),90,17,Fx.PALE if owned>0 else Fx.DIM,HORIZONTAL_ALIGNMENT_RIGHT)
	if goods.size()>ROWS: Fx.text(self,"%d / %d"%[market.cursor+1,goods.size()],Vector2(482,548),200,14,Fx.DIM,HORIZONTAL_ALIGNMENT_RIGHT)
	var chosen:String=goods[market.cursor]
	draw_rect(Rect2(760,206,192,192),Color("15100f"))
	Items.draw_picture(self,chosen,Rect2(776,222,160,160))
	Fx.text(self,chosen,Vector2(716,430),280,20,Color("ffe4ac"),HORIZONTAL_ALIGNMENT_CENTER)
	Fx.text(self,Items.KINDS[Items.kind(chosen)],Vector2(716,454),280,15,Fx.DIM,HORIZONTAL_ALIGNMENT_CENTER)
	Fx.text(self,"Could not save your bag!" if not market.saved else (message if message!="" else market.greeting()),Vector2(716,500),280,16,Fx.CYAN,HORIZONTAL_ALIGNMENT_CENTER)
	Fx.text(self,"↑ ↓  Select        B  Buy        S  Sell        Esc  Leave",Vector2(214,574),780,16,Fx.DIM)
