extends RefCounted
const Money := preload("res://scripts/money.gd")
## Every item in the game: name -> [picture, list price in copper, kind, what to draw].
## Pictures live in assets/items/<picture>.png. Shops pay 60% of the list price.
const LIST := {
	# Shop goods
	"Iron jian":["iron_jian",700,"ware","Straight double-edged iron sword"],
	"Whetstone":["whetstone",40,"ware","Grey sharpening stone"],
	"Travel robe":["travel_robe",350,"ware","Folded plain robe"],
	"Silk sash":["silk_sash",900,"ware","Rolled silk belt"],
	"Bronze mirror":["bronze_mirror",500,"ware","Round bronze hand mirror"],
	"Old pendant":["old_pendant",2_500,"ware","Worn jade pendant on a cord"],
	"Ginseng":["ginseng",3_000,"ware","Ginseng root"],
	"Herbal salve":["herbal_salve",120,"ware","Small open salve jar"],
	"Cloud tea":["cloud_tea",40,"ware","Packet of green tea leaves"],
	"Jasmine cakes":["jasmine_cakes",8,"ware","Small round pastries"],
	"Brush set":["brush_set",150,"ware","Calligraphy brushes"],
	"Sword manual":["sword_manual",1_500,"ware","Thread-bound book with a sword on the cover"],
	"Horn bow":["horn_bow",900,"ware","Curved composite bow"],
	"Arrow bundle":["arrow_bundle",60,"ware","Tied bundle of arrows"],
	"Celadon bowl":["celadon_bowl",200,"ware","Pale green glazed bowl"],
	"Glazed vase":["glazed_vase",1_200,"ware","Tall glazed vase"],
	"Sesame bun":["sesame_bun",3,"ware","Round bun with sesame seeds"],
	"Lotus cake":["lotus_cake",6,"ware","Flower-shaped cake"],
	"Jade ring":["jade_ring",6_000,"ware","Green jade ring"],
	"Pearl comb":["pearl_comb",4_500,"ware","Hair comb with pearls"],
	"Paper lantern":["paper_lantern",30,"ware","Red paper lantern"],
	"Lamp oil":["lamp_oil",15,"ware","Small oil flask"],
	"Hemp rope":["hemp_rope",50,"ware","Coiled rope"],
	"Travel pack":["travel_pack",250,"ware","Cloth backpack"],
	# For making talismans, see scripts/talismans
	"Talisman Primer":["talisman_primer",500,"ware","Thin thread-bound book with a yellow slip on the cover"],
	"Talisman paper":["talisman_paper",20,"ware","Small stack of yellow slips"],
	"Talisman ink":["talisman_ink",60,"ware","Ink stone with black ink"],
	"Beast blood ink":["beast_blood_ink",2*Money.SILVER,"ware","Small jar of dark red ink"],
	# One material per beast, in the order of the beast list
	"Jade antler":["jade_antler",4_000,"bone","Antler with glowing jade tips"],
	"Moon fox pelt":["moon_fox_pelt",5_000,"pelt","Pale blue-white fox fur"],
	"Reef shell plate":["reef_shell_plate",4_500,"bone","Dark green piece of turtle shell"],
	"Jade python scales":["jade_python_scales",8_000,"bone","Handful of green and yellow scales"],
	"Ironback hide":["ironback_hide",5_000,"pelt","Thick black and white hide"],
	"Mirage fox tail":["mirage_fox_tail",5_000,"pelt","Orange fox tail with a bright tip"],
	"Steppe wolf pelt":["steppe_wolf_pelt",2_500,"pelt","Grey wolf fur"],
	"White tiger pelt":["white_tiger_pelt",15_000,"pelt","White fur with black stripes"],
	"Ironhide tusk":["ironhide_tusk",1_500,"bone","Curved boar tusk"],
	# One beast core per realm above Mortal
	"Body Tempering core":["core_body_tempering",5*Money.SILVER,"core","Dull, cloudy crystal"],
	"Qi Condensation core":["core_qi_condensation",30*Money.SILVER,"core","Crystal with mist swirling inside"],
	"Foundation core":["core_foundation",3*Money.GOLD,"core","Solid, evenly cut crystal"],
	"Golden core":["core_golden",60*Money.GOLD,"core","Round golden crystal"],
	"Nascent Soul core":["core_nascent_soul",8*Money.LOW,"core","Crystal with a tiny figure inside"],
	"Mahayana core":["core_mahayana",2*Money.MIDDLE,"core","Bright crystal with a ring of light"],
	"Ascension core":["core_ascension",Money.HIGH,"core","Blazing white and gold crystal"],
}
const MATERIALS := ["Jade antler","Moon fox pelt","Reef shell plate","Jade python scales","Ironback hide","Mirage fox tail","Steppe wolf pelt","White tiger pelt","Ironhide tusk"]
const CORES := ["","Body Tempering core","Qi Condensation core","Foundation core","Golden core","Nascent Soul core","Mahayana core","Ascension core"]
const KINDS := {"ware":"Goods","pelt":"Pelt","bone":"Bone and scale","core":"Beast core"}
const FOLDER := "res://assets/items/"
static var pictures := {}

static func price(item:String) -> int:
	return LIST[item][1]

static func resale(item:String) -> int:
	return LIST[item][1]*3/5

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
