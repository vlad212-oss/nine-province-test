extends RefCounted
## Drawing shared by the open world and the spirit arena. Every canvas is laid
## out as 1200 x 720. zoom turns camera pixels into that size.
const Book=preload("res://scripts/spells/catalog.gd")
const PALE:=Color("eee7ce")
const GOLD:=Color("ffc26b")
const DIM:=Color("8fa3a4")
const CYAN:=Color("72f5da")

static func spark(ui,p:Vector2,r:float,col:Color):
	ui.draw_circle(p,r*2.7,Color(col,.10))
	ui.draw_circle(p,r*1.6,Color(col,.21))
	ui.draw_circle(p,r,col)

static func text(ui,s:String,p:Vector2,width:float,px:int,col:Color,align:=HORIZONTAL_ALIGNMENT_LEFT,smallest:=11):
	var font:=ThemeDB.fallback_font
	while px>smallest and font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>width: px-=1
	ui.draw_string(font,p,s,align,width,px,col)

## Nine quick keys. The readied spell is lit; cooling spells drain downwards.
static func quick_bar(ui,book,caster,y:float):
	for i in book.SLOTS:
		var box:=Rect2(66+i*119,y,115,36)
		var id:int=book.slots[i]
		var ready:bool=id>0 and id==book.ready
		ui.draw_rect(box,Color("24454acc") if ready else Color("0b1a25bb"))
		if id>0 and caster!=null and caster.timers[id]>0:
			var left:=clampf(caster.timers[id]/Book.DATA[id][4],0,1)
			ui.draw_rect(Rect2(box.position,Vector2(box.size.x,box.size.y*left)),Color("4a2230aa"))
		ui.draw_rect(box,GOLD if ready else Color("5d7376"),false,2 if ready else 1)
		text(ui,str(i+1),box.position+Vector2(6,23),14,14,GOLD if ready else DIM)
		if id>0: label(ui,Book.DATA[id][0],box.position+Vector2(20,0),92,Color("8a5a50") if not book.allowed(id) else (PALE if ready else DIM))

## A name in a quick key box: one line, or two smaller ones if it is long.
static func label(ui,s:String,p:Vector2,width:float,col:Color):
	var font:=ThemeDB.fallback_font
	if font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x<=width or not s.contains(" "):
		text(ui,s,p+Vector2(0,23),width,13,col)
		return
	var words:=s.split(" ")
	var cut:=1
	var best:=INF
	for i in range(1,words.size()):
		var longest:=maxi(" ".join(words.slice(0,i)).length()," ".join(words.slice(i)).length())
		if longest<best:
			best=longest
			cut=i
	text(ui," ".join(words.slice(0,cut)),p+Vector2(0,16),width,12,col,HORIZONTAL_ALIGNMENT_LEFT,8)
	text(ui," ".join(words.slice(cut)),p+Vector2(0,30),width,12,col,HORIZONTAL_ALIGNMENT_LEFT,8)

## What you see while holding F: the palm grows and a ring fills up.
static func charge(ui,spent:float,pool:float,time:float):
	var size:float=Book.palm(spent,pool).size
	hand(ui,Vector2(600,492),lerpf(12,34,size)+size*1.5*sin(time*18),size,time)
	ui.draw_arc(Vector2(600,360),24,-PI/2,-PI/2+TAU*size,64,GOLD if size>=1 else CYAN,4,true)

## Everything below is drawn on an fx_canvas, inside the 3D world.
static func shot(canvas,time:float,pr:Dictionary):
	if pr.skill==Book.PALM: palm(canvas,time,pr)
	else: spell(canvas,time,pr)

## The flash where a spell lands. age runs from 0 to 1.
static func burst(canvas,pos:Vector3,age:float,col:Color,strength:float):
	if canvas.camera.is_position_behind(pos): return
	canvas.at(pos,.35)
	var p:Vector2=canvas.spot(pos)
	var reach:=clampf(420*strength/maxf(1,canvas.camera.position.distance_to(pos)),8,150)
	canvas.draw_arc(p,reach*(.3+age),0,TAU,40,Color(col,1-age),4)
	canvas.draw_circle(p,reach*.45*(1-age),Color(col,.4*(1-age)))

static func decoy(canvas,pos:Vector3):
	if canvas.camera.is_position_behind(pos): return
	canvas.at(pos)
	spark(canvas,canvas.spot(pos),clampf(160/maxf(1,canvas.camera.position.distance_to(pos)),5,40),CYAN)

static func palm(overlay,time:float,pr:Dictionary) -> void:
	var camera:Camera3D=overlay.camera
	var pos: Vector3 = pr["pos"]
	if camera.is_position_behind(pos):
		return
	var sk: float = 1.0 + 2.0 * pr["size"]
	var dist := maxf(1.2, camera.position.distance_to(pos))
	var base: float = 32.0 * pr["reach"]
	var r := clampf(base * 9.0 / dist, 7.0, 260.0)
	var sp:Vector2 = overlay.spot(pos)
	# smooth trail
	var trail: Array = pr["trail"]
	for i in trail.size():
		var tp: Vector3 = trail[i]
		if camera.is_position_behind(tp):
			continue
		overlay.at(tp)
		var tsp:Vector2 = overlay.spot(tp)
		var f := 1.0 - float(i) / float(maxi(1, trail.size()))
		overlay.draw_circle(tsp, r * 0.75 * f,
			Color(0.45, 0.8, 1.0, 0.16 * f * sk))
	overlay.at(pos)
	hand(overlay, sp, r, pr["size"], time)

## A glowing handprint. size runs from 0, a tap, to 1, all your qi.
static func hand(overlay, sp: Vector2, r: float, size: float, time: float) -> void:
	var scale_ui:Vector2=overlay.size/Vector2(1200,720)
	var sk := 1.0 + 2.0 * size
	# outer glow — larger with more qi
	for ring in 4:
		var rr := r * (1.9 - float(ring) * 0.32)
		overlay.draw_circle(sp, rr,
			Color(0.4, 0.78, 1.0, 0.05 + 0.035 * sk))
	# the palm itself: a glowing handprint, fingers up
	var palm_col := Color(0.82, 0.96, 1.0, 0.95)
	var core_col := Color(1.0, 1.0, 1.0, 0.98)
	# fingers: four long, thumb to the side
	var finger_len := [0.78, 1.0, 1.08, 0.92]
	for i in 4:
		var fx := sp.x + (float(i) - 1.5) * r * 0.34
		var top: float = sp.y - r * (0.55 + finger_len[i] * 0.75)
		overlay.draw_line(Vector2(fx, sp.y - r * 0.25), Vector2(fx, top),
			palm_col, r * 0.3, true)
		overlay.draw_circle(Vector2(fx, top), r * 0.15, palm_col)
	# thumb
	overlay.draw_line(sp + Vector2(-r * 0.42, r * 0.18),
		sp + Vector2(-r * 0.95, -r * 0.42), palm_col, r * 0.3, true)
	overlay.draw_circle(sp + Vector2(-r * 0.95, -r * 0.42), r * 0.15, palm_col)
	# palm pad
	overlay.draw_set_transform(sp*scale_ui, 0.0, scale_ui*Vector2(1.0, 1.18))
	overlay.draw_circle(Vector2.ZERO, r * 0.62, palm_col)
	overlay.draw_circle(Vector2.ZERO, r * 0.38, core_col)
	overlay.draw_set_transform(Vector2.ZERO, 0.0, scale_ui)
	# rotating qi rings for a charged palm
	if size >= .3:
		var rr := r * (1.45 + 0.12 * sin(time * 9.0))
		overlay.draw_arc(sp, rr, time * 2.6, time * 2.6 + TAU * 0.82, 64,
			Color(0.65, 0.92, 1.0, 0.85), 3.0 + sk, true)
	if size >= .8:
		var rr2 := r * 1.85
		overlay.draw_arc(sp, rr2, -time * 1.7, -time * 1.7 + TAU * 0.7, 72,
			Color(1.0, 0.9, 0.6, 0.8), 4.0, true)



static func spell(ui,time:float,pr:Dictionary) -> void:
	var camera:Camera3D=ui.camera
	if camera.is_position_behind(pr.pos): return
	var id:int=pr.skill
	var school:Array=Book.SCHOOLS[Book.DATA[id][1]]
	var tint:Color=school[3]
	var rank:float=float(id-school[1])/(school[2]-school[1])
	var grid:=lerpf(3,1,rank)
	var point:Vector2=ui.spot(pr.pos).snapped(Vector2.ONE*grid)
	var radius:=clampf(175*(1+rank)/maxf(1,camera.position.distance_to(pr.pos)),5,75)
	for j in pr.trail.size():
		if camera.is_position_behind(pr.trail[j]): continue
		ui.at(pr.trail[j])
		var tail:Vector2=ui.spot(pr.trail[j]).snapped(Vector2.ONE*grid)
		ui.draw_line(point,tail,Color(tint,.34),radius/(2+j))
		point=tail
	ui.at(pr.pos)
	point=ui.spot(pr.pos)
	spark(ui,point,radius*.48,tint)
	var count:=int(5+rank*34)
	ui.draw_arc(point,radius,time*4,time*4+TAU*.86,count,tint,3,rank>.4)
	if Book.DATA[id][1]==1:
		ui.draw_line(point-Vector2(radius*.8,radius),point+Vector2(radius*.8,radius),PALE,4)
	else:
		ui.draw_arc(point,radius*1.38,-time*5,-time*5+PI,count,Color(tint,.65),2)
