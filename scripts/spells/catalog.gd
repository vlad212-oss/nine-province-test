extends RefCounted
## Stable IDs match docs/spell-names-v0.1.md. Values are prototype combat tuning.
const SCHOOLS = [
	["Palm & Fist",1,15,Color("88dcff")],
	["Sword Qi",16,25,Color("b3cfff")],
	["Fire",26,33,Color("ff753e")],
	["Water & Ice",34,41,Color("75efff")],
	["Wood & Poison",42,49,Color("84dd73")],
	["Earth & Metal",50,57,Color("ffc35b")],
	["Wind & Lightning",58,65,Color("c9a2ff")],
	["Movement / Qinggong",66,73,Color("61e6d5")],
	["Healing & Support",74,80,Color("f7aeda")],
	["Seals, Talismans & Formations",81,88,Color("ffe198")],
	["Soul & Mind",89,95,Color("b89aff")],
	["Demonic / Forbidden",96,103,Color("ff4869")],
	["Celestial / Ascension-tier",104,111,Color("ffe9a6")],
	["Everyday / Utility",112,120,Color("b9d8bd")],
]
## How the menus sort spells: name, colour, spells. The schools above are older
## and wider. They still decide realms, tribulations and the sign in the ball of qi.
const CATEGORIES = [
	["Palm & Fist",Color("88dcff"),[1,4,5,6,7,8,9,10,11,12,13,14,15]],
	["Sword",Color("b3cfff"),[16,17,18,19,20,21,22,23,24,25]],
	["Movement",Color("61e6d5"),[66,67,68,69,70,71,72,73]],
	["Fire",Color("ff753e"),[26,27,28,29,30,31,32,33]],
	["Water",Color("4fb4ff"),[34,35,36]],
	["Ice",Color("bdf3ff"),[37,38,39,40,41]],
	["Wood",Color("84dd73"),[42,43,44,45,49]],
	["Poison",Color("c58bff"),[46,47,48]],
	["Earth",Color("d9a35c"),[50,51,54,55,57]],
	["Metal",Color("ffd76a"),[52,53,56]],
	["Wind",Color("a9f0cf"),[58,59,60]],
	["Lightning",Color("f3ec6b"),[61,62,63,64,65]],
	["Healing",Color("f7aeda"),[74,75,76,77,78,79,80]],
	["Seals & Talismans",Color("ffe198"),[81,82,83,84,85,86,87,88]],
	["Soul & Mind",Color("b89aff"),[89,90,91,92,93,94,95]],
	["Demonic",Color("ff4869"),[96,97,98,99,100,101,102,103]],
	["Celestial",Color("ffe9a6"),[104,105,106,107,108,109,110,111]],
	["Everyday",Color("b9d8bd"),[112,113,114,115,116,117,118,119,120]],
]
## Headings in the menus: name -> its first category.
const GROUPS = {"MARTIAL ARTS":0,"ELEMENTS":3,"ARTS":12}
# Name, school, effect, qi cost, cooldown, power, speed, hit radius.
const DATA = [null,
	["Qi Palm", 0, "palm", 8, 0.45, 18, 26, 0.95], # 1, see palm() for how it grows
	null, # 2 and 3 are now part of the Qi Palm. Saves use these numbers, so they stay empty.
	null, # 3
	["Iron Palm", 0, "push", 16, 0.9, 28, 28, 1.11], # 4
	["Cotton Palm", 0, "ward", 19, 4.14, 33, 27, 1.16], # 5
	["Mountain-Splitting Palm", 0, "burst", 21, 1.14, 35, 27, 1.21], # 6
	["River-Diverting Palm", 0, "purge", 24, 1.26, 40, 26, 1.26], # 7
	["Buddha's Five Fingers", 0, "fan", 26, 1.38, 43, 26, 1.31], # 8
	["Tathagata Palm", 0, "burst", 28, 1.49, 46, 26, 1.37], # 9
	["Empty Fist", 0, "bolt", 31, 1.61, 50, 25, 1.42], # 10
	["Hundred-Step Fist", 0, "bolt", 33, 1.73, 53, 25, 1.47], # 11
	["Heart-Shattering Fist", 0, "stun", 36, 1.85, 57, 24, 1.52], # 12
	["Dragon-Tiger Fist", 0, "fan", 38, 1.96, 60, 24, 1.58], # 13
	["Drunken Fist Qi", 0, "blink", 41, 6.71, 64, 23, 1.63], # 14
	["Thousand Hands Guanyin", 0, "fan", 43, 2.2, 67, 23, 1.68], # 15
	["Sword Qi Thread", 1, "bolt", 9, 0.55, 18, 30, 0.95], # 16
	["Flying Sword", 1, "hunt", 13, 0.73, 24, 29, 1.03], # 17
	["Sword Light Split", 1, "fan", 17, 0.92, 30, 29, 1.11], # 18
	["Ten Thousand Swords Return to Origin", 1, "fan", 20, 1.1, 34, 28, 1.19], # 19
	["Azure Crane Sword Song", 1, "hunt", 24, 1.28, 40, 27, 1.27], # 20
	["Falling Leaf Sword", 1, "fan", 28, 1.47, 46, 27, 1.36], # 21
	["Heart Sword", 1, "stun", 32, 1.65, 51, 26, 1.44], # 22
	["Sword Domain", 1, "nova", 35, 1.83, 56, 25, 1.52], # 23
	["One Sword Breaks Ten Thousand Laws", 1, "purge", 39, 2.02, 62, 25, 1.6], # 24
	["Nameless Sword", 1, "bolt", 43, 2.2, 67, 24, 1.68], # 25
	["Ember Palm", 2, "burn", 9, 0.55, 18, 31, 0.95], # 26
	["Fireball Talisman", 2, "burst", 14, 0.79, 25, 30, 1.05], # 27
	["Flame Serpent", 2, "burnfan", 19, 1.02, 33, 29, 1.16], # 28
	["Vermilion Bird Wings", 2, "haste", 24, 4.71, 40, 28, 1.26], # 29
	["Nine Suns True Fire", 2, "nova", 28, 1.49, 46, 28, 1.37], # 30
	["Phoenix Rebirth Flame", 2, "rebirth", 60, 19, 53, 27, 1.47], # 31
	["Burning Heaven Furnace", 2, "burnnova", 38, 1.96, 60, 26, 1.58], # 32
	["Ashes to Ashes", 2, "burn", 43, 2.2, 67, 25, 1.68], # 33
	["Water Arrow", 3, "bolt", 9, 0.55, 18, 32, 0.95], # 34
	["Mist Step Veil", 3, "blink", 14, 3.57, 25, 31, 1.05], # 35
	["River Dragon Coil", 3, "root", 19, 1.02, 33, 30, 1.16], # 36
	["Frost Palm", 3, "freeze", 24, 1.26, 40, 29, 1.26], # 37
	["Thousand Ice Needles", 3, "fan", 28, 1.49, 46, 29, 1.37], # 38
	["Frozen River Seal", 3, "freeze", 33, 1.73, 53, 28, 1.47], # 39
	["Black Tortoise Shell", 3, "ward", 38, 6.43, 60, 27, 1.58], # 40
	["Absolute Zero Domain", 3, "frostnova", 43, 2.2, 67, 26, 1.68], # 41
	["Vine Snare", 4, "root", 9, 0.55, 18, 29, 0.95], # 42
	["Thorn Rain", 4, "fan", 14, 0.79, 25, 28, 1.05], # 43
	["Healing Spring Palm", 4, "heal", 19, 4.14, 33, 27, 1.16], # 44
	["Hundred Flowers Bloom", 4, "bloom", 24, 4.71, 40, 26, 1.26], # 45
	["Poison Mist Palm", 4, "venom", 28, 1.49, 46, 26, 1.37], # 46
	["Five Poisons Heart Sutra", 4, "venom", 33, 1.73, 53, 25, 1.47], # 47
	["Withering Touch", 4, "drain", 38, 1.96, 60, 24, 1.58], # 48
	["World Tree Roots", 4, "roots", 43, 2.2, 67, 23, 1.68], # 49
	["Stone Skin", 5, "ward", 9, 3.0, 18, 30, 0.95], # 50
	["Earth Spike", 5, "burst", 14, 0.79, 25, 29, 1.05], # 51
	["Iron Shirt", 5, "ward", 19, 4.14, 33, 28, 1.16], # 52
	["Golden Bell Cover", 5, "reflect", 24, 4.71, 40, 27, 1.26], # 53
	["Mountain Press", 5, "stun", 28, 1.49, 46, 27, 1.37], # 54
	["Earthquake Stomp", 5, "nova", 33, 1.73, 53, 26, 1.47], # 55
	["Adamantine Body", 5, "ward", 38, 6.43, 60, 25, 1.58], # 56
	["City-Wall Palm", 5, "push", 43, 2.2, 67, 24, 1.68], # 57
	["Wind Blade", 6, "bolt", 9, 0.55, 18, 31, 0.95], # 58
	["Gale Palm", 6, "push", 14, 0.79, 25, 30, 1.05], # 59
	["Tornado Step", 6, "blink", 19, 4.14, 33, 29, 1.16], # 60
	["Thunder Palm", 6, "chain", 24, 1.26, 40, 28, 1.26], # 61
	["Lightning Step", 6, "blink", 28, 5.29, 46, 28, 1.37], # 62
	["Heavenly Tribulation Lightning", 6, "chain", 33, 1.73, 53, 27, 1.47], # 63
	["Purple Lightning Divine Eye", 6, "stun", 38, 1.96, 60, 26, 1.58], # 64
	["Storm Domain", 6, "nova", 43, 2.2, 67, 25, 1.68], # 65
	["Light Body Technique", 7, "haste", 9, 3.0, 18, 32, 0.95], # 66
	["Grass-Floating Step", 7, "leap", 14, 3.57, 25, 31, 1.05], # 67
	["Water-Walking Step", 7, "haste", 19, 4.14, 33, 30, 1.16], # 68
	["Cloud Ladder", 7, "leap", 24, 4.71, 40, 29, 1.26], # 69
	["Phantom Step", 7, "blink", 28, 5.29, 46, 29, 1.37], # 70
	["Shrinking Earth", 7, "blink", 33, 5.86, 53, 28, 1.47], # 71
	["Instant Transmission", 7, "blink", 38, 6.43, 60, 27, 1.58], # 72
	["Void Walk", 7, "phase", 43, 7.0, 67, 26, 1.68], # 73
	["Qi Transfusion", 8, "focus", 0, 9, 18, 29, 0.95], # 74
	["Bone-Setting Palm", 8, "heal", 15, 3.67, 27, 28, 1.07], # 75
	["Purifying Light", 8, "cleanse", 20, 4.33, 34, 27, 1.19], # 76
	["Spring Rain Revival", 8, "bloom", 26, 5.0, 43, 26, 1.31], # 77
	["Nine Needles of Resurrection", 8, "rebirth", 60, 19, 51, 25, 1.44], # 78
	["Life-Extending Palm", 8, "heal", 37, 6.33, 59, 24, 1.56], # 79
	["Rebirth Nirvana", 8, "rebirth", 60, 19, 67, 23, 1.68], # 80
	["Immobilize Talisman", 9, "root", 9, 0.55, 18, 30, 0.95], # 81
	["Explosive Talisman", 9, "burst", 14, 0.79, 25, 29, 1.05], # 82
	["Spirit-Sealing Talisman", 9, "stun", 19, 1.02, 33, 28, 1.16], # 83
	["Eight Trigrams Formation", 9, "ward", 24, 4.71, 40, 27, 1.26], # 84
	["Five Elements Lock", 9, "roots", 28, 1.49, 46, 27, 1.37], # 85
	["Heaven-Sealing Formation", 9, "purge", 33, 1.73, 53, 26, 1.47], # 86
	["Soul-Binding Chain", 9, "root", 38, 1.96, 60, 25, 1.58], # 87
	["Karma Seal", 9, "reflect", 43, 7.0, 67, 24, 1.68], # 88
	["Soul Shock", 10, "stun", 9, 0.55, 18, 31, 0.95], # 89
	["Dream Invasion", 10, "root", 15, 0.82, 27, 30, 1.07], # 90
	["Memory Erasure Palm", 10, "stun", 20, 1.1, 34, 29, 1.19], # 91
	["Heart Demon Illusion", 10, "decoy", 26, 5.0, 43, 28, 1.31], # 92
	["Soul Search", 10, "mark", 32, 1.65, 51, 27, 1.44], # 93
	["Heavenly Eye", 10, "sight", 37, 6.33, 59, 26, 1.56], # 94
	["Past-Life Vision", 10, "slow", 43, 7.0, 67, 25, 1.68], # 95
	["Blood Burning Art", 11, "fury", 9, 3.0, 18, 32, 0.95], # 96
	["Corpse Puppet Control", 11, "decoy", 14, 3.57, 25, 31, 1.05], # 97
	["Soul Devouring", 11, "drain", 19, 1.02, 33, 30, 1.16], # 98
	["Heavenly Demon Disintegration", 11, "sacrifice", 24, 1.26, 40, 29, 1.26], # 99
	["Borrowed Blood Sutra", 11, "drain", 28, 1.49, 46, 29, 1.37], # 100
	["Stolen Names Curse", 11, "venom", 33, 1.73, 53, 28, 1.47], # 101
	["Returning Dead Ledger", 11, "rebirth", 60, 19, 60, 27, 1.58], # 102
	["Unjust Heaven Palm", 11, "burst", 43, 2.2, 67, 26, 1.68], # 103
	["Starlight Palm", 12, "bolt", 23, 0.55, 38, 29, 0.95], # 104
	["Moon-Kissed Soul Rose Bloom", 12, "bloom", 28, 3.57, 46, 28, 1.05], # 105
	["Celestial Meridian Awakening", 12, "focus", 0, 9, 53, 27, 1.16], # 106
	["Nine Heavens Thunder", 12, "chain", 38, 1.26, 60, 26, 1.26], # 107
	["Ascension Gate Opening", 12, "nova", 42, 1.49, 66, 26, 1.37], # 108
	["Heaven's Audit", 12, "purge", 47, 1.73, 73, 25, 1.47], # 109
	["Breaking the Sky", 12, "burst", 52, 1.96, 80, 24, 1.58], # 110
	["Beyond the Nine Heavens", 12, "nova", 57, 2.2, 88, 23, 1.68], # 111
	["Dust-Cleaning Art", 13, "clean", 9, 3.0, 18, 30, 0.95], # 112
	["Fire-Lighting Finger", 13, "burn", 13, 0.76, 24, 29, 1.04], # 113
	["Water-Condensing Palm", 13, "focus", 0, 9, 31, 28, 1.13], # 114
	["Voice Transmission", 13, "decoy", 22, 4.5, 37, 28, 1.22], # 115
	["Night Vision Eyes", 13, "sight", 26, 5.0, 43, 27, 1.31], # 116
	["Breath-Holding Art", 13, "focus", 0, 9, 48, 26, 1.41], # 117
	["Weight-Reducing Talisman", 13, "haste", 34, 6.0, 54, 26, 1.5], # 118
	["Spirit Beast Taming Whistle", 13, "decoy", 39, 6.5, 62, 25, 1.59], # 119
	["Drunkard's Sobering Palm", 13, "cleanse", 43, 7.0, 67, 24, 1.68], # 120
]

## The Qi Palm takes part of your qi for a tap, and all of it when held.
const PALM:=1
const TAP:=.08         # share of your full qi
const CHARGE_TIME:=2.0 # seconds to pour in everything

static func cost(id:int,pool:float) -> int:
	return roundi(pool*TAP) if id==PALM else DATA[id][3]

## How a palm turns out when `spent` of a full `pool` went into it. The share
## sets its strength. The amount of qi sets its width and range in metres, so
## higher realms throw bigger palms farther.
static func palm(spent:float,pool:float) -> Dictionary:
	var size:=clampf((spent/pool-TAP)/(1-TAP),0,1)
	var growth:=sqrt(maxf(0,spent-8)/92)   # 0 for 8 qi, 1 for 100, 2.5 for 600
	var distance:=20+40*growth
	var speed:=maxf(24,distance/2.6)
	return {"size":size,"power":roundi(lerpf(18,200,size)),"reach":.95+1.2*growth,"range":distance,"speed":speed,"life":distance/speed,"wait":lerpf(.45,.9,size)}

## Every spell there is, or those of one school.
static func all(school:=-1) -> Array:
	return range(1,DATA.size()).filter(func(id): return DATA[id]!=null and (school<0 or DATA[id][1]==school))

static var category_of_spell:={}

static func category_of(id:int) -> int:
	if category_of_spell.is_empty():
		for i in CATEGORIES.size():
			for spell in CATEGORIES[i][2]: category_of_spell[spell]=i
	return category_of_spell[id]

## The lines of a menu's left side: a heading as text, or the number of a category.
static func menu_lines() -> Array:
	var lines:=[]
	for i in CATEGORIES.size():
		var heading=GROUPS.find_key(i)
		if heading!=null: lines.append(heading)
		lines.append(i)
	return lines

## The spells you can choose from in one category, or in all of them in menu order.
func sorted(category:=-1) -> Array:
	var ids:=[]
	for i in CATEGORIES.size():
		if category in [-1,i]: ids+=CATEGORIES[i][2].filter(func(id): return debug or known.has(id))
	return ids

const EFFECTS = {
	"palm":"Tap F for a quick palm. Hold F to pour in qi, and release a bigger, stronger one that flies farther.",
	"bolt":"A focused shot along the crosshair.",
	"push":"A heavy hit knocks the target back.",
	"ward":"Block incoming hits for a short time.",
	"burst":"Explodes on impact, hitting nearby spirits.",
	"purge":"Scatter enemy bolts and strike nearby foes.",
	"fan":"Fire five shots in a spreading arc.",
	"stun":"Interrupt and stun the target on impact.",
	"blink":"Blink forward through danger.",
	"hunt":"A guided blade turns toward the nearest spirit.",
	"nova":"Strike every enemy within 12 metres.",
	"burn":"Hit a spirit and set it ablaze.",
	"burnfan":"Spread five burning projectiles.",
	"haste":"Increase running speed for six seconds.",
	"rebirth":"Survive one lethal hit within 15 seconds.",
	"burnnova":"Ignite every spirit within 12 metres.",
	"root":"Bind a target in place and stop its attack.",
	"freeze":"Freeze a spirit and interrupt its attack.",
	"frostnova":"Freeze nearby spirits in a 12 m radius.",
	"heal":"Recover lost spirit points.",
	"bloom":"Heal and send a damaging pulse outward.",
	"venom":"Poison the target for six seconds.",
	"drain":"Restore one spirit point on a direct hit.",
	"roots":"Bind every spirit within 12 metres.",
	"reflect":"Turn incoming bolts into counterattacks.",
	"chain":"Lightning jumps from the target to nearby foes.",
	"leap":"Launch into a high, protected jump.",
	"phase":"Dash forward with extended protection.",
	"focus":"Restore 35 qi immediately.",
	"cleanse":"Dispel hostile bolts and restore one spirit.",
	"decoy":"Distract enemies with a spirit double.",
	"mark":"Expose the target to stronger follow-up hits.",
	"sight":"Reveal enemies and boost damage for six seconds.",
	"slow":"Slow enemies and their bolts for five seconds.",
	"fury":"Spend one spirit to empower attacks for eight seconds.",
	"sacrifice":"Spend one spirit for a powerful blast.",
	"clean":"Sweep away all incoming projectiles."
}

const REALMS=preload("res://scripts/cultivation/trials.gd").REALMS
## Realm of the first and last spell of each school. The rest lie in between.
const REALM_SPAN=[[0,5],[1,6],[1,6],[1,6],[1,6],[1,6],[1,6],[1,6],[1,6],[1,6],[2,6],[1,6],[5,7],[0,2]]
## Spells that do not follow the span: id -> realm.
const REALM_OF={1:0}
var path=null   # your cultivation; without one, nothing is locked

static func realm_of(id:int) -> int:
	if REALM_OF.has(id): return REALM_OF[id]
	var school:int=DATA[id][1]
	var span:Array=REALM_SPAN[school]
	var part:float=float(id-SCHOOLS[school][1])/(SCHOOLS[school][2]-SCHOOLS[school][1])
	return roundi(lerpf(span[0],span[1],part))

static func realm_name(id:int) -> String:
	return REALMS[realm_of(id)]

## Whether your realm is high enough to learn and cast a spell.
func allowed(id:int) -> bool:
	return debug or path==null or path.realm>=realm_of(id)

## For trying spells out: all of them are open, and nothing is saved.
var debug:=false
var kept:=[]   # your own spells, quick keys and readied spell meanwhile

func set_debug(on:bool):
	if on==debug: return
	debug=on
	if on: kept=[known.duplicate(),slots.duplicate(),ready]
	else:
		known=kept[0]
		slots=kept[1]
		ready=kept[2]

## The spells to choose from: learned ones, or every one when debugging.
func choices(school:=-1) -> Array:
	return all(school) if debug else learned(school)

var known:Dictionary={1:true}
const SLOTS:=9
var slots:Array=[1,0,0,0,0,0,0,0,0]   # quick keys, 0 is empty
var ready:=1                          # the spell F will cast
var file:="user://nine_provinces_spells.cfg"

func restore():
	var cfg:=ConfigFile.new()
	if cfg.load(file)!=OK: return
	var unlocked=cfg.get_value("spells","known",[])
	if unlocked is Array:
		for id in unlocked:
			if id is int and id>0 and id<DATA.size() and DATA[id]!=null: known[id]=true
	var equipped=cfg.get_value("spells","slots",[])
	if equipped is Array and not equipped.is_empty():
		# Older saves have three slots. Skip anything unknown or repeated.
		slots.fill(0)
		for i in mini(SLOTS,equipped.size()):
			var id=equipped[i]
			if id is int and id in [2,3]: id=PALM   # the old palms
			if id is int and known.has(id) and not slots.has(id): slots[i]=id
	var chosen=cfg.get_value("spells","ready",slots[0])
	ready=chosen if chosen is int and known.has(chosen) else 1

func save() -> bool:
	if debug: return true
	var cfg:=ConfigFile.new()
	cfg.set_value("spells","known",known.keys())
	cfg.set_value("spells","slots",slots)
	cfg.set_value("spells","ready",ready)
	return cfg.save(file)==OK

# Teachers, books and realm changes can all call this without the debug UI.
func learn(id:int) -> bool:
	if id<=0 or id>=DATA.size() or DATA[id]==null or not allowed(id): return false
	known[id]=true
	return save()

func equip(id:int,slot:int) -> bool:
	if not (debug or known.has(id)) or slot<0 or slot>=SLOTS: return false
	var previous:=slots.find(id)
	if previous>=0: slots[previous]=slots[slot]
	slots[slot]=id
	ready=id
	return save()

func select(slot:int):
	if slots[slot]>0: ready=slots[slot]

## Next filled quick key, for the mouse wheel. Every spell when debugging.
func cycle(step:int):
	if debug:
		var every:=all()
		ready=every[posmod(every.find(ready)+step,every.size())]
		return
	var at:=slots.find(ready)
	for i in SLOTS:
		at=posmod(at+step,SLOTS)
		if slots[at]>0:
			ready=slots[at]
			return

## Learned spells in catalog order, or one school of them.
func learned(school:=-1) -> Array:
	var ids:=known.keys().filter(func(id): return school<0 or DATA[id][1]==school)
	ids.sort()
	return ids
