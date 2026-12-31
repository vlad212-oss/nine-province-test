extends RefCounted
## Your talismans: what a drawing means, what it costs, and the ones you made.
const Signs:=preload("res://scripts/talismans/signs.gd")
const Save:=preload("res://scripts/safe_save.gd")
const PAPER:="Talisman paper"
const INK:="Talisman ink"
const BLOOD:="Beast blood ink"
const PRIMER:="Talisman Primer"
const QI_EACH:=.10       # share of your full qi for each sign
const READABLE:=.45      # below this a sign is only a scribble
const PERFECT:=.85
const POWER:={"Fire":34,"Water":26,"Wood":24,"Earth":46}
const COLOURS:={"Fire":Color("ff8a3c"),"Water":Color("59bdf5"),"Wood":Color("7fd06b"),"Earth":Color("dcb872")}
const SHAPES:={"Line":"arrow","Fan":"fan","Circle":"ring","Wall":"wall","Trap":"trap"}
var made:Array=[]        # {name, form, elements, more, longer, strength, wild, drawing, count}
var found:={}         # signs you have drawn right, sign -> true
var armed:=-1            # the one F will use, -1 for a spell
var file:="user://nine_provinces_talismans.cfg"
var saved:=true

## Reads a list of [sign name, match] into a talisman. "error" says why not.
static func compose(signs:Array) -> Dictionary:
	var form:=""
	var elements:=[]
	var more:=0
	var longer:=false
	var wild:=false
	var sum:=0.0
	var counted:=0
	for sign in signs:
		var role:int=Signs.ABOUT[sign[0]][0]
		if sign[1]<READABLE:
			wild=true
			continue
		if role==Signs.Role.FORM and form=="": form=sign[0]
		elif role==Signs.Role.ELEMENT and elements.size()<2 and sign[0] not in elements: elements.append(sign[0])
		elif sign[0]=="More": more=mini(5,more+1)
		elif sign[0]=="Longer": longer=true
		else:
			wild=true   # a second form or a third element confuses the spell
			continue
		if sign[0]!="More":
			sum+=clampf(remap(sign[1],READABLE,PERFECT,.5,1),.5,1)
			counted+=1
	if form=="" or elements.is_empty():
		return {"error":"No form can be read" if form=="" else "No element can be read"}
	var strength:=sum/counted
	return {"name":title(form,elements,more,longer),"form":form,"elements":elements,"more":more,"longer":longer,"strength":strength,"wild":wild,"signs":signs.size()}

static func title(form:String,elements:Array,more:int,longer:bool) -> String:
	var words:="Long " if longer else ""
	words+=" and ".join(elements).to_lower()+" "+SHAPES[form]
	if more>0: words+=" ×%d"%(more+1)
	return words.substr(0,1).to_upper()+words.substr(1)

static func price(signs:int,full_qi:float) -> int:
	return roundi(full_qi*QI_EACH*signs)

## How many signs a realm can hold together. Mortals cannot make talismans.
static func limit(realm:int) -> int:
	return realm+1 if realm>0 else 0

static func colour(talisman:Dictionary) -> Color:
	return COLOURS[talisman.elements[0]]

## The same spell with the same name goes on one pile, with the better drawing.
func add(talisman:Dictionary) -> int:
	for i in made.size():
		var t:Dictionary=made[i]
		if t.name==talisman.name and t.form==talisman.form and t.elements==talisman.elements and t.more==talisman.more and t.longer==talisman.longer and t.wild==talisman.wild:
			t.count+=1
			if talisman.strength>t.strength:
				t.strength=talisman.strength
				t.drawing=talisman.drawing
			store()
			return i
	talisman.count=1
	made.append(talisman)
	store()
	return made.size()-1

func ready() -> Dictionary:
	return made[armed] if armed>=0 and armed<made.size() else {}

func store():
	var cfg:=ConfigFile.new()
	cfg.set_value("talismans","made",made)
	cfg.set_value("talismans","found",found.keys())
	saved=Save.write(cfg,file)

func restore():
	made.clear()
	armed=-1
	var cfg:=Save.read(file,"talismans","made")
	if cfg==null: return
	var list=cfg.get_value("talismans","made")
	if not list is Array: return
	for sign in cfg.get_value("talismans","found",[]):
		if Signs.ABOUT.has(sign): found[sign]=true
	for t in list:
		# Skip anything a newer or broken save may hold.
		if not t is Dictionary or not t.has_all(["name","form","elements","more","longer","strength","wild","signs","drawing","count"]): continue
		if t.form in SHAPES and not t.elements.is_empty() and t.elements.all(func(e): return POWER.has(e)): made.append(t)
