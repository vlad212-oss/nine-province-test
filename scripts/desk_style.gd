extends RefCounted
## Desk furniture in the same 1200 x 720 coordinates as the talisman painter.
const WOOD := preload("res://assets/spells/talisman_desk.png")
const SCROLL := preload("res://assets/spells/sky_scroll.png")
const SEAL := preload("res://assets/spells/talisman_seal.png")
const INK := Color("321f19")
const FADED := Color("664b37")
const JADE := Color("175548")
const RED := Color("912e20")
const GOLD := Color("c29a59")
const MUTED := Color("cbb99d")
const INDIGO := Color("202e48")
const FULL := Rect2(0,0,1200,720)

static func desk(ui: Control):
	ui.draw_texture_rect(WOOD,FULL,false)
	ui.draw_rect(FULL,Color("1b0d0938"))

static func panel(ui: Control, box: Rect2, tone:=Color("180f0be6")):
	ui.draw_rect(Rect2(box.position+Vector2(5,7),box.size),Color("0c060884"))
	ui.draw_rect(box,tone)
	ui.draw_rect(box,GOLD,false,2)
	ui.draw_rect(box.grow(-5),Color(GOLD,.44),false,1)
	for x in [box.position.x+5,box.end.x-5]:
		for y in [box.position.y+5,box.end.y-5]:
			ui.draw_rect(Rect2(x-3,y-3,6,6),GOLD)

## Keep the cloud motifs at native size while stretching the blank paper.
static func page(ui: Control, box: Rect2):
	ui.draw_rect(Rect2(box.position+Vector2(4,5),box.size),Color("13070394"))
	ui.draw_rect(box,Color("f4e3bf"))
	var sx:=[29,100,412,483]
	var sy:=[19,47,49,77]
	var dx:=[box.position.x,box.position.x+71,box.end.x-71,box.end.x]
	var dy:=[box.position.y,box.position.y+28,box.end.y-28,box.end.y]
	for x in 3:
		for y in 3:
			var src:=Rect2(sx[x],sy[y],sx[x+1]-sx[x],sy[y+1]-sy[y])
			var dst:=Rect2(dx[x],dy[y],dx[x+1]-dx[x],dy[y+1]-dy[y])
			ui.draw_texture_rect_region(SCROLL,dst,src)
	ui.draw_rect(box,INDIGO,false,4)
	ui.draw_rect(box.grow(-7),Color("b57a43"),false,1)

static func selected(ui: Control, box: Rect2):
	ui.draw_rect(box,Color("614128"))
	ui.draw_rect(box,GOLD,false,1)
	ui.draw_rect(Rect2(box.position,Vector2(4,box.size.y)),Color("ffc26b"))

static func specimen(ui: Control, box: Rect2):
	ui.draw_rect(box,INDIGO)
	ui.draw_rect(box.grow(-4),GOLD,false,1)
	ui.draw_texture_rect(SEAL,Rect2(box.end-Vector2(20,33),Vector2(42,42)),false)

static func title(ui: Control, box: Rect2, caption: String, px: int):
	ui.draw_texture_rect(SCROLL,box,false)
	var font:=ThemeDB.fallback_font
	var width:=box.size.x-64
	while px>14 and font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>width:
		px-=1
	var baseline:=box.get_center().y+(font.get_ascent(px)-font.get_descent(px))*.5
	ui.draw_string(font,Vector2(box.position.x+32,baseline),caption,HORIZONTAL_ALIGNMENT_CENTER,width,px,INK)
