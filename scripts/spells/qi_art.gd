extends RefCounted
## Eleven-pixel silhouettes. Each bit is one painted cell, left to right.
const MASKS:=[
	[32,168,170,170,170,171,254,766,510,252,120], # palm
	[1,3,7,14,28,312,240,96,240,264,512], # sword
	[16,24,56,120,250,510,1022,990,910,396,120], # flame
	[32,168,112,682,508,2047,508,682,112,168,32], # ice
	[3,31,127,254,494,476,440,368,224,384,512], # leaf
	[32,112,248,476,910,1799,910,476,248,112,32], # diamond
	[12,28,56,112,248,508,56,112,96,192,128], # lightning
	[0,14,17,1,1022,0,2044,4,36,24,0], # wind
	[0,32,112,112,1022,1022,1022,112,112,32,0], # recovery
	[508,260,372,292,508,292,428,292,260,476,260], # seal
	[0,0,112,396,626,1241,626,396,112,0,0], # eye
	[1025,1539,1799,910,476,248,112,168,292,32,32], # horns
	[32,32,112,248,508,2047,508,248,112,32,32], # star
	[32,32,112,112,248,476,398,390,454,252,120], # drop
]

static func level(cost:float)->float:
	return clampf((cost-9.0)/34.0,0,1)

static func grid(q:float)->float:
	return 3.0 if q<.24 else (2.0 if q<.53 else 1.0)

static func dot_pixel(ui,p:Vector2,r:float,col:Color,q:float):
	var step:=grid(q)
	var w:=maxf(step,snappedf(r*2,step))
	ui.draw_rect(Rect2((p-Vector2.ONE*w*.5).snapped(Vector2.ONE*step),Vector2.ONE*w),col)

## Draw continuous circular bands as integer spans, including the inside edge.
static func ring(ui,p:Vector2,r:float,width:float,c:Color,q:float):
	if q>=.53:
		ui.draw_arc(p,r,0,TAU,72,c,width,true)
		return
	var unit:=grid(q)
	var centre:=p.snapped(Vector2.ONE*unit)
	var outer:=maxi(1,roundi(r/unit))
	var inner:=maxi(0,outer-maxi(1,roundi(width/unit)))
	for j in range(-outer,outer):
		var yy:=(j+.5)*(j+.5)
		var x:=maxi(1,roundi(sqrt(outer*outer-yy)))
		var hole:=roundi(sqrt(maxf(0,inner*inner-yy)))
		var span:=maxi(1,x-hole)
		ui.draw_rect(Rect2(centre+Vector2(-x,j)*unit,Vector2(span,1)*unit),c)
		ui.draw_rect(Rect2(centre+Vector2(x-span,j)*unit,Vector2(span,1)*unit),c)

static func glyph(ui,school:int,p:Vector2,r:float,c:Color,q:float,time:float):
	var unit:=grid(q)
	var w:=maxf(unit,snappedf(r/5.5,unit))
	var start:=(p-Vector2.ONE*5.5*w).snapped(Vector2.ONE*unit)
	var rows:Array=MASKS[school]
	var pulse:=int(time*10)%14
	for y in 11:
		for x in 11:
			var bit:=1<<(10-x)
			if not (rows[y]&bit): continue
			var edge:bool=y==0 or (rows[y-1]&bit)==0
			var shade:=c.lightened(.52) if edge else c
			if y>6 and not edge: shade=c.darkened(.28)
			if (x+y+pulse)%14==0: shade=Color.WHITE
			ui.draw_rect(Rect2(start+Vector2(x,y)*w,Vector2.ONE*w),shade)

static func core(ui,p:Vector2,r:float,school:int,c:Color,q:float,time:float,world:bool):
	if q>=.53:
		for i in 4:
			ui.draw_circle(p,r*(1.55-i*.22),Color(c,.06+q*.035))
		# A shaded inner sphere with an offset highlight.
		for i in 6:
			ui.draw_circle(p-Vector2(.035,.045)*i*r,r*(.83-i*.092),Color(c.darkened(.72-i*.09),.8))
		if world:
			ui.orbit(p,1.3*r,time*1.6,1.08,c,false)
			if q>=.8: ui.orbit(p,1.52*r,-time*1.2,1.24,Color("ffe7a2"),false)
	elif q>=.24:
		ring(ui,p,r*1.2,3,Color(c,.57),q)
	glyph(ui,school,p,r,c,q,time)
	if world and q>=.53:
		ui.orbit(p,1.3*r,time*1.6,1.08,c,true)
		if q>=.8: ui.orbit(p,1.52*r,-time*1.2,1.24,Color("ffe7a2"),true)
	for i in int(q*11):
		var a:=time*2+i*2.4
		var v:=Vector2(cos(a),sin(a)*.67).rotated(time*.81)
		dot_pixel(ui,p+v*r*(1.4+.3*sin(time*4+i)),maxf(1.0,r*.055),c.lightened(.43),q)
