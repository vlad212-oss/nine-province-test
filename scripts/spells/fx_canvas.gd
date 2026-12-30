extends MeshInstance3D
## Lets spell effects be drawn like on a flat canvas, 1200 x 720, while they
## stand in the 3D world. Walls, hills and trees in front then hide them.
## Call begin(), then at() with the place of each effect, draw, and finish().
var size:=Vector2(1200,720)
var points:=PackedVector3Array()
var colours:=PackedColorArray()
var camera:Camera3D
var origin:=Vector3.ZERO
var right:=Vector3.RIGHT
var down:=Vector3.DOWN
var move:=Transform2D.IDENTITY

func _init():
	mesh=ArrayMesh.new()
	top_level=true
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.depth_draw_mode=BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.disable_fog=true
	mat.render_priority=10   # after water and mist, which are see-through too
	material_override=mat

func begin(view:Camera3D):
	camera=view
	points.clear()
	colours.clear()

## Puts the canvas at this place, facing the camera. `closer` brings it a bit
## nearer, so a flash on a wall is not half inside it.
func at(pos:Vector3,closer:=0.0):
	var depth:=maxf(camera.near*1.5,-(camera.global_transform.affine_inverse()*pos).z-closer)
	var view:=camera.get_viewport().get_visible_rect().size
	origin=camera.project_position(Vector2.ZERO,depth)
	right=(camera.project_position(Vector2(view.x,0),depth)-origin)/size.x
	down=(camera.project_position(Vector2(0,view.y),depth)-origin)/size.y

## Where a place in the world is on the canvas.
func spot(pos:Vector3) -> Vector2:
	return camera.unproject_position(pos)*size/camera.get_viewport().get_visible_rect().size

func finish():
	mesh.clear_surfaces()
	if points.is_empty(): return
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_COLOR]=colours
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)

func _corner(p:Vector2,col:Color):
	p=move*p
	points.append(origin+right*p.x+down*p.y)
	colours.append(col)

func _quad(a:Vector2,b:Vector2,c:Vector2,d:Vector2,col:Color):
	for p in [a,b,c,a,c,d]: _corner(p,col)

func draw_set_transform(pos:Vector2,turn:=0.0,grow:=Vector2.ONE):
	move=Transform2D(turn,grow,0,pos)

func draw_circle(p:Vector2,r:float,col:Color):
	var count:=clampi(int(r*.8),10,48)
	var last:=p+Vector2(r,0)
	for i in range(1,count+1):
		var next:=p+Vector2.from_angle(i*TAU/count)*r
		for q in [p,last,next]: _corner(q,col)
		last=next

func draw_line(a:Vector2,b:Vector2,col:Color,width:=1.0,_smooth:=false):
	var side:=a.direction_to(b).orthogonal()*width*.5
	_quad(a+side,b+side,b-side,a-side,col)

func draw_arc(p:Vector2,r:float,from:float,to:float,count:int,col:Color,width:=1.0,_smooth:=false):
	var last:=Vector2.from_angle(from)
	for i in range(1,count):
		var next:=Vector2.from_angle(lerpf(from,to,float(i)/(count-1)))
		_quad(p+last*(r+width*.5),p+next*(r+width*.5),p+next*(r-width*.5),p+last*(r-width*.5),col)
		last=next

func draw_rect(rect:Rect2,col:Color):
	var a:=rect.position
	var c:=rect.end
	_quad(a,Vector2(c.x,a.y),c,Vector2(a.x,c.y),col)

## The orbit lies in a tilted world-space plane. Split back and front
## halves so the transparent core can be drawn between them.
func orbit(p:Vector2,r:float,phase:float,tilt:float,tint:Color,front:bool):
	var start:=0.0 if front else PI
	var axis:=right*cos(phase)+down*sin(phase)
	var transverse:=down*cos(phase)-right*sin(phase)
	var toward:=camera.global_basis.z*right.length()
	var centre:=origin+right*p.x+down*p.y
	var last:=centre+axis*cos(start)*r
	var last_edge:=last+axis*cos(start)*2.5
	for i in range(1,33):
		var angle:=start+i*PI/32
		var radial:=axis*cos(angle)+(transverse*cos(tilt)+toward*sin(tilt))*sin(angle)
		var next:=centre+radial*r
		var edge:=next+radial*(2.5+1.6*sin(angle*3+phase*4))
		var glow:=tint.lerp(Color.WHITE,.55*pow(maxf(0.0,cos(angle-phase*2)),8))
		for point in [last,last_edge,edge,last,edge,next]:
			points.append(point)
			colours.append(Color(glow,.91 if front else .32))
		last=next
		last_edge=edge
