extends RefCounted
## Every item in the game: name -> [picture, list price, kind, what to draw].
## Pictures live in assets/items/<picture>.png. Shops pay 60% of the list price.
const LIST := {
	# Shop goods
	"Iron jian":["iron_jian",34,"ware","Straight double-edged iron sword"],
	"Whetstone":["whetstone",4,"ware","Grey sharpening stone"],
	"Travel robe":["travel_robe",18,"ware","Folded plain robe"],
	"Silk sash":["silk_sash",9,"ware","Rolled silk belt"],
	"Bronze mirror":["bronze_mirror",15,"ware","Round bronze hand mirror"],
	"Old pendant":["old_pendant",22,"ware","Worn jade pendant on a cord"],
	"Ginseng":["ginseng",12,"ware","Ginseng root"],
	"Herbal salve":["herbal_salve",6,"ware","Small open salve jar"],
	"Cloud tea":["cloud_tea",5,"ware","Packet of green tea leaves"],
	"Jasmine cakes":["jasmine_cakes",3,"ware","Small round pastries"],
	"Brush set":["brush_set",8,"ware","Calligraphy brushes"],
	"Sword manual":["sword_manual",32,"ware","Thread-bound book with a sword on the cover"],
	"Horn bow":["horn_bow",28,"ware","Curved composite bow"],
	"Arrow bundle":["arrow_bundle",5,"ware","Tied bundle of arrows"],
	"Celadon bowl":["celadon_bowl",7,"ware","Pale green glazed bowl"],
	"Glazed vase":["glazed_vase",16,"ware","Tall glazed vase"],
	"Sesame bun":["sesame_bun",2,"ware","Round bun with sesame seeds"],
	"Lotus cake":["lotus_cake",4,"ware","Flower-shaped cake"],
	"Jade ring":["jade_ring",38,"ware","Green jade ring"],
	"Pearl comb":["pearl_comb",23,"ware","Hair comb with pearls"],
	"Paper lantern":["paper_lantern",6,"ware","Red paper lantern"],
	"Lamp oil":["lamp_oil",3,"ware","Small oil flask"],
	"Hemp rope":["hemp_rope",7,"ware","Coiled rope"],
	"Travel pack":["travel_pack",14,"ware","Cloth backpack"],
	# One material per beast, in the order of the beast list
	"Jade antler":["jade_antler",14,"bone","Antler with glowing jade tips"],
	"Moon fox pelt":["moon_fox_pelt",16,"pelt","Pale blue-white fox fur"],
	"Reef shell plate":["reef_shell_plate",15,"bone","Dark green piece of turtle shell"],
	"Jade python scales":["jade_python_scales",20,"bone","Handful of green and yellow scales"],
	"Ironback hide":["ironback_hide",15,"pelt","Thick black and white hide"],
	"Mirage fox tail":["mirage_fox_tail",16,"pelt","Orange fox tail with a bright tip"],
	"Steppe wolf pelt":["steppe_wolf_pelt",12,"pelt","Grey wolf fur"],
	"White tiger pelt":["white_tiger_pelt",24,"pelt","White fur with black stripes"],
	"Ironhide tusk":["ironhide_tusk",9,"bone","Curved boar tusk"],
	# One beast core per realm above Mortal
	"Body Tempering core":["core_body_tempering",10,"core","Dull, cloudy crystal"],
	"Qi Condensation core":["core_qi_condensation",25,"core","Crystal with mist swirling inside"],
	"Foundation core":["core_foundation",60,"core","Solid, evenly cut crystal"],
	"Golden core":["core_golden",140,"core","Round golden crystal"],
	"Nascent Soul core":["core_nascent_soul",320,"core","Crystal with a tiny figure inside"],
	"Mahayana core":["core_mahayana",700,"core","Bright crystal with a ring of light"],
	"Ascension core":["core_ascension",1600,"core","Blazing white and gold crystal"],
}
const MATERIALS := ["Jade antler","Moon fox pelt","Reef shell plate","Jade python scales","Ironback hide","Mirage fox tail","Steppe wolf pelt","White tiger pelt","Ironhide tusk"]
const CORES := ["","Body Tempering core","Qi Condensation core","Foundation core","Golden core","Nascent Soul core","Mahayana core","Ascension core"]
const KINDS := {"ware":"Goods","pelt":"Pelt","bone":"Bone and scale","core":"Beast core"}
const FOLDER := "res://assets/items/"
static var pictures := {}

static func price(item:String) -> int:
	return LIST[item][1]

static func resale(item:String) -> int:
	return floori(LIST[item][1]*.6)

static func kind(item:String) -> String:
	return LIST[item][2]

## A missing picture shows the question mark instead of stopping the game.
## Pictures are kept: a canvas does not hold on to what it draws, so a freshly
## loaded one would be gone again before it reaches the screen.
static func picture(item:String) -> Texture2D:
	if not pictures.has(item):
		var path:String = FOLDER+LIST[item][0]+".png"
		pictures[item]=load(path if ResourceLoader.exists(path) else FOLDER+"missing.png")
	return pictures[item]

## Draws a picture of any size into a box, keeping pixels sharp and square.
static func draw_picture(ui:CanvasItem,item:String,box:Rect2):
	var art:=picture(item)
	var area:=Vector2(art.get_size())
	area*=minf(box.size.x/area.x,box.size.y/area.y)
	ui.draw_texture_rect(art,Rect2(box.get_center()-area*.5,area),false)
