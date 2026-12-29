extends CanvasLayer

# Name, awning, two wares and their silver prices.
const TRADES := [
	["Blacksmith","ad3826","Iron jian",34,"Whetstone",4],
	["Clothing Shop","864c84","Travel robe",18,"Silk sash",9],
	["Pawnshop","896323","Bronze mirror",15,"Old pendant",22],
	["Apothecary","38785a","Ginseng",12,"Herbal salve",6],
	["Tea House","638339","Cloud tea",5,"Jasmine cakes",3],
	["Bookseller","395784","Brush set",8,"Sword manual",32],
	["Bowyer","865038","Horn bow",28,"Arrow bundle",5],
	["Pottery","b35e39","Celadon bowl",7,"Glazed vase",16],
	["Bakery","c38232","Sesame bun",2,"Lotus cake",4],
	["Jeweler","287b77","Jade ring",38,"Pearl comb",23],
	["Lantern Shop","bc353b","Paper lantern",6,"Lamp oil",3],
	["Outfitter","495e75","Hemp rope",7,"Travel pack",14]
]
var sites:Array=[]
var silver:=100
var bag:Dictionary={}
var prices:Dictionary={}
var active:=-1
var cursor:=0
var prompt:=Label.new()
var panel:=PanelContainer.new()
var menu:=Label.new()
var signs:Array=[]

func _ready():
	layer=5
	for trade in TRADES:
		for i in [2,4]: prices[trade[i]]=trade[i+1]
	add_child(prompt)
	prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.position+=Vector2(-220,-86)
	prompt.custom_minimum_size.x=440
	prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_constant_override("outline_size",6)
	prompt.modulate=Color("ffe3a2")
	add_child(panel)
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("211819fa")
	style.border_color=Color("c29858")
	style.set_border_width_all(2)
	style.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel",style)
	panel.add_child(menu)
	menu.modulate=Color("ffe4ac")
	menu.add_theme_font_size_override("font_size",17)
	panel.hide()
	for i in 32:
		var sign:=Label3D.new()
		sign.font_size=42
		sign.pixel_size=.007
		sign.outline_size=5
		sign.modulate=Color("ffe19b")
		sign.double_sided=false
		sign.hide()
		get_parent().world.add_child(sign)
		signs.append(sign)

func nearby(pos:Vector3) -> int:
	for site in sites:
		if pos.distance_squared_to(site[2])<16: return site[0]
	return -1

func refresh(pos:Vector3,player:bool):
	var index:=0
	for site in sites:
		var tr:Transform3D=site[1]
		if tr.origin.distance_squared_to(pos)>95*95: continue
		var sign:Label3D=signs[index]
		sign.text=TRADES[site[0]][0]
		sign.transform=tr.translated_local(Vector3(0,3.83,3.23))
		sign.show()
		index+=1
		if index==signs.size(): break
	for i in range(index,signs.size()): signs[i].hide()
	var trade:=nearby(pos) if player else -1
	prompt.text=("E   ·   "+TRADES[trade][0]) if trade>=0 else ""

func wares() -> Array:
	var row:Array=TRADES[active]
	var list:=[row[2],row[4]]
	if active==2:
		for item in bag:
			if item not in list: list.append(item)
	return list

func exchange(buy:bool) -> String:
	var item:String=wares()[cursor]
	var cost:int=prices[item]
	if buy:
		if cursor>=2: return "This item is accepted for resale only."
		if silver<cost: return "Not enough silver."
		silver-=cost
		bag[item]=bag.get(item,0)+1
		return "Bought "+item
	if bag.get(item,0)==0: return "You have none to sell."
	silver+=floori(cost*.6)
	bag[item]-=1
	if bag[item]==0: bag.erase(item)
	cursor=mini(cursor,wares().size()-1)
	return "Sold "+item

func draw_menu(message:String=""):
	var items:=wares()
	var lines:=PackedStringArray()
	lines.append("%s     ·     %d silver" % [TRADES[active][0],silver])
	lines.append("")
	for i in range(maxi(0,cursor-2),mini(items.size(),maxi(0,cursor-2)+5)):
		var name_:String=items[i]
		var price:int=prices[name_]
		var buy:=str(price) if i<2 else "—"
		lines.append("%s %s    ×%d     Buy %s   Sell %d" % ["▶" if i==cursor else "   ",name_,bag.get(name_,0),buy,floori(price*.6)])
	lines.append("")
	lines.append(message if message!="" else ("We buy goods from every shop." if active==2 else "Select a good to trade."))
	lines.append("↑ ↓ Select     B Buy     S Sell     Esc Leave")
	menu.text="\n".join(lines)
	panel.reset_size()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_MINSIZE)

func handle(event:InputEvent,pos:Vector3) -> bool:
	if not event is InputEventKey or not event.pressed or event.echo: return active>=0
	var key:int=event.physical_keycode
	if active<0:
		if key!=KEY_E: return false
		active=nearby(pos)
		if active<0: return false
		cursor=0
		panel.show()
		prompt.hide()
		draw_menu()
		return true
	var message:=""
	match key:
		KEY_ESCAPE,KEY_E:
			active=-1
			panel.hide()
			prompt.show()
			return true
		KEY_UP: cursor=posmod(cursor-1,wares().size())
		KEY_DOWN: cursor=(cursor+1)%wares().size()
		KEY_B: message=exchange(true)
		KEY_S: message=exchange(false)
	draw_menu(message)
	return true
