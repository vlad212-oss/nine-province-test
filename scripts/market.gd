extends CanvasLayer

const Items := preload("res://scripts/items.gd")
const Money := Items.Money
const Save := preload("res://scripts/safe_save.gd")
const SAVE_PATH := "user://nine_provinces_bag.cfg"
# Name, awning, two wares, the beast materials this shop takes, and more wares
# if it has any. Prices and pictures are in items.gd.
const TRADES := [
	["Blacksmith","ad3826","Iron jian","Whetstone",["bone"]],
	["Clothing Shop","864c84","Travel robe","Silk sash",["pelt"]],
	["Pawnshop","896323","Bronze mirror","Old pendant",[]],
	["Apothecary","38785a","Ginseng","Herbal salve",["core"],["Beast blood ink"]],
	["Tea House","638339","Cloud tea","Jasmine cakes",[]],
	["Bookseller","395784","Brush set","Sword manual",[],["Talisman Primer","Talisman paper","Talisman ink"]],
	["Bowyer","865038","Horn bow","Arrow bundle",[]],
	["Pottery","b35e39","Celadon bowl","Glazed vase",[]],
	["Bakery","c38232","Sesame bun","Lotus cake",[]],
	["Jeweler","287b77","Jade ring","Pearl comb",["core"]],
	["Lantern Shop","bc353b","Paper lantern","Lamp oil",[]],
	["Outfitter","495e75","Hemp rope","Travel pack",[]]
]
var sites:Array=[]
var copper:=2*Money.SILVER   # everything you own, counted in copper
var bag:Dictionary={}
var save_path:=SAVE_PATH
var saved:=true
var active:=-1
var cursor:=0
var prompt:=Label.new()
var panel:=preload("res://scripts/shop_view.gd").new()
var signs:Array=[]

## Money and bag, from an earlier session.
func restore():
	var cfg:=Save.read(save_path,"purse","copper")
	if cfg==null: return
	copper=maxi(0,int(cfg.get_value("purse","copper")))
	bag.clear()
	if not cfg.has_section("bag"): return
	for item in cfg.get_section_keys("bag"):
		var amount:=int(cfg.get_value("bag",item))
		if Items.LIST.has(item) and amount>0: bag[item]=amount

func store():
	var cfg:=ConfigFile.new()
	cfg.set_value("purse","copper",copper)
	for item in bag: cfg.set_value("bag",item,bag[item])
	saved=Save.write(cfg,save_path)

func _ready():
	layer=5
	restore()
	add_child(prompt)
	prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.position+=Vector2(-220,-86)
	prompt.custom_minimum_size.x=440
	prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_constant_override("outline_size",6)
	prompt.modulate=Color("ffe3a2")
	panel.market=self
	add_child(panel)
	panel.hide()
	for i in 32:
		var board:=Label3D.new()
		board.font_size=42
		board.pixel_size=.007
		board.outline_size=5
		board.modulate=Color("ffe19b")
		board.double_sided=false
		board.hide()
		get_parent().world.add_child(board)
		signs.append(board)

func nearby(pos:Vector3) -> int:
	for site in sites:
		if pos.distance_squared_to(site[2])<16: return site[0]
	return -1

func refresh(pos:Vector3,player:bool):
	var index:=0
	for site in sites:
		var pose:Transform3D=site[1]
		if pose.origin.distance_squared_to(pos)>95*95: continue
		var board:Label3D=signs[index]
		board.text=TRADES[site[0]][0]
		board.transform=pose.translated_local(Vector3(0,3.83,3.23))
		board.show()
		index+=1
		if index==signs.size(): break
	for i in range(index,signs.size()): signs[i].hide()
	var trade:=nearby(pos) if player else -1
	prompt.text=("E   ·   "+TRADES[trade][0]) if trade>=0 else ""

## What a shop sells. It comes first in the list of wares.
static func stock(trade:int) -> Array:
	var row:Array=TRADES[trade]
	return [row[2],row[3]]+(row[5] if row.size()>5 else [])

func wares() -> Array:
	var row:Array=TRADES[active]
	var list:=stock(active)
	# Pawnshops take anything, some shops take beast materials.
	for item in bag:
		if item not in list and (active==2 or Items.kind(item) in row[4]): list.append(item)
	return list

func exchange(buy:bool) -> String:
	var item:String=wares()[cursor]
	var cost:=Items.price(item)
	if buy:
		if cursor>=stock(active).size(): return "This item is accepted for resale only."
		if copper<cost: return "Not enough money."
		copper-=cost
		bag[item]=bag.get(item,0)+1
		store()
		return "Bought "+item
	if bag.get(item,0)==0: return "You have none to sell."
	copper+=Items.resale(item)
	bag[item]-=1
	if bag[item]==0: bag.erase(item)
	store()
	cursor=mini(cursor,wares().size()-1)
	return "Sold "+item

func collect(items:Dictionary):
	for item in items: bag[item]=bag.get(item,0)+items[item]
	if not items.is_empty(): store()

func greeting() -> String:
	if active==2: return "We buy goods from every shop."
	var wanted:=PackedStringArray()
	for kind in TRADES[active][4]: wanted.append({"bone":"bones and scales","pelt":"pelts","core":"beast cores"}[kind])
	return "Select a good to trade." if wanted.is_empty() else "We also buy "+" and ".join(wanted)+"."

## Which shops take an item, for the bag screen.
func buyers(item:String) -> String:
	var names:=PackedStringArray()
	for i in TRADES.size():
		var row:Array=TRADES[i]
		if i==2 or item in stock(i) or Items.kind(item) in row[4]: names.append(row[0])
	return ", ".join(names)

func draw_menu(message:String=""):
	panel.message=message
	panel.queue_redraw()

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
