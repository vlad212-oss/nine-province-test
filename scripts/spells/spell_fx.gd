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

const Art=preload("res://scripts/spells/qi_art.gd")

static func detail(pr:Dictionary)->float:
	return pr.get("size",0.0) if pr.skill==Book.PALM else Art.level(Book.DATA[pr.skill][3])

static func charge(ui,spent:float,pool:float,time:float):
	var q:float=Book.palm(spent,pool).size
	Art.core(ui,Vector2(600,492),lerpf(16,39,q),0,Book.SCHOOLS[0][3],q,time,false)
	for i in ceili(32*q):
		Art.dot_pixel(ui,Vector2(600,360)+Vector2.from_angle(-PI/2+i*TAU/32)*24,2.4,GOLD if q>=1 else CYAN,q)

static func release_flash(ui,left:float,id:int,q:float):
	var c:Color=Book.SCHOOLS[Book.DATA[id][1]][3]
	var age:=1.0-left/.36
	var r:=20+age*220
	var p:=Vector2(600,360)
	Art.ring(ui,p,r,4,Color(c,left*2),q)
	for j in 4:
		var pos:=p+Vector2.from_angle(j*PI*.5+PI*.25+age*q)*r
		Art.glyph(ui,Book.DATA[id][1],pos,15+8*q,Color(c,left*2.7),q,age)

static func shot(canvas,time:float,pr:Dictionary):
	var camera:Camera3D=canvas.camera
	if camera.is_position_behind(pr.pos): return
	var q:=detail(pr)
	var school:int=Book.DATA[pr.skill][1]
	var tint:Color=Book.SCHOOLS[school][3]
	var dist:=maxf(1.2,camera.global_position.distance_to(pr.pos))
	var r:=clampf(190*(1+q)/dist,6,78)
	if pr.skill==Book.PALM: r=clampf(245*pr.reach/dist,7,175)
	for j in pr.trail.size():
		var at:Vector3=pr.trail[j]
		if camera.is_position_behind(at): continue
		canvas.at(at)
		var tail:Vector2=canvas.spot(at)
		var f:float=1.0-float(j)/pr.trail.size()
		if pr.has("art"):   # a thin trail, so the sprite in front stays clear
			if j>1: Art.dot_pixel(canvas,tail,r*.16*f,Color(tint,.5*f),q)
		elif q<.53:
			Art.dot_pixel(canvas,tail,r*.25*f,Color(tint,.44*f),q)
		else:
			canvas.draw_circle(tail,r*.48*f,Color(tint,.24*f))
			for side in [-1,1]:
				var wisp:Vector2=Vector2.from_angle(time*7-j*.8)*side*r*.68*f
				canvas.draw_circle(tail+wisp,1+r*.06*f,Color(tint.lightened(.5),.7*f))
	if pr.has("art"): return   # a sprite flies here instead
	canvas.at(pr.pos)
	Art.core(canvas,canvas.spot(pr.pos),r,school,tint,q,time,true)

static func burst(canvas,pos:Vector3,age:float,col:Color,strength:float,q:float):
	if canvas.camera.is_position_behind(pos): return
	canvas.at(pos,.35)
	var p:Vector2=canvas.spot(pos)
	var r:=clampf(420*strength/maxf(1,canvas.camera.global_position.distance_to(pos)),8,150)
	Art.ring(canvas,p,r*(.3+age),4,Color(col,1-age),q)
	if q>=.53:
		canvas.draw_circle(p,r*.5*(1-age),Color(col,.5*(1-age)))
		for front in [false,true]: canvas.orbit(p,r*(.4+age),age*3,1.1,col,front)
	for j in 8+int(q*13):
		var ray:=Vector2.from_angle(j*2.4)*r*age*(1.15+.45*sin(j*4.0))
		Art.dot_pixel(canvas,p+ray,r*.07*(1-age),Color(col.lightened(.4),1-age),q)

static func decoy(canvas,pos:Vector3,id:int,time:float):
	if canvas.camera.is_position_behind(pos): return
	canvas.at(pos)
	var school:int=Book.DATA[id][1]
	var r:=clampf(180/maxf(1,canvas.camera.global_position.distance_to(pos)),9,40)
	Art.core(canvas,canvas.spot(pos),r,school,Book.SCHOOLS[school][3],Art.level(Book.DATA[id][3]),time,true)

## A personal spell (ward, heal, movement) has no travelling projectile.
static func mantle(canvas,left:float,id:int,q:float):
	if left<=0 or q<.53: return
	var camera:Camera3D=canvas.camera
	canvas.at(camera.global_position-camera.global_basis.z*1.6)
	var age:=1.0-left/.36
	var colour:Color=Book.SCHOOLS[Book.DATA[id][1]][3]
	for front in [false,true]:
		canvas.orbit(Vector2(600,360),40+age*134,age*2,1.05,colour,front)
