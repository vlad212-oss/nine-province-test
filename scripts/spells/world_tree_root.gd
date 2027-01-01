extends MultiMeshInstance3D
## One hooked root. Local +X points towards the centre of the spell.
## Share the textured block across all casts, with one batch per root.
static var block:BoxMesh
var spans:Array[Transform3D]=[]
const STARTS:=[0.0,.07,.15,.23,.31,.14,.23,.0]
const GROW:=.14

func build(height:float,variant:int):
	if block==null:
		var bark:=StandardMaterial3D.new()
		bark.albedo_texture=preload("res://assets/biomes/nanling/timber.png")
		bark.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
		bark.vertex_color_use_as_albedo=true
		bark.roughness=1.0
		block=BoxMesh.new()
		block.material=bark
	multimesh=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.use_colors=true
	multimesh.mesh=block
	multimesh.instance_count=STARTS.size()
	var bend:=.13*sin(variant*2.4)
	var side:=1.0 if variant%2==0 else -1.0
	var base:=Vector3(0,-.10,0)
	var knee:=Vector3(-.09,.24,bend)
	var elbow:=Vector3(.06,.49,bend*.5)
	var crown:=Vector3(.03,.78,-bend)
	var hook:=Vector3(.22,.96,-bend)
	var fork:=Vector3(-.17,.61,side*.18)
	_span(base,knee,.34,Color("947767"))
	_span(knee,elbow,.28,Color("cca57d"))
	_span(elbow,crown,.21,Color("eac998"))
	_span(crown,hook,.14,Color("ccca83"))
	_span(hook,Vector3(.39,.91,-bend*.5),.075,Color("a8dd79"))
	_span(knee,fork,.15,Color("c2a673"))
	_span(fork,Vector3(-.13,.77,side*.24),.075,Color("a8dd79"))
	_span(base,Vector3(.38,.045,side*.12),.20,Color("89755d"))
	scale=Vector3.ONE*height
	hide()

func _span(a:Vector3,b:Vector3,width:float,tint:Color):
	var axis:=(b-a).normalized()
	var across:=axis.cross(Vector3.BACK).normalized()
	# Extend both ends into the neighbouring blocks to close the outside of bends.
	var basis:=Basis(across*width,b-a+axis*width*.38,across.cross(axis)*width*.86)
	multimesh.set_instance_color(spans.size(),tint)
	spans.append(Transform3D(basis,a-axis*width*.19))

func pose(age:float,left:float):
	show()
	var t:=minf(age,left*1.6)
	for i in spans.size():
		var part:=spans[i]
		var amount:=smoothstep(STARTS[i],STARTS[i]+GROW,t)
		part.basis.y*=maxf(.0001,amount)
		if amount==0.0: part.origin=Vector3.DOWN
		part.origin+=part.basis.y*.5
		multimesh.set_instance_transform(i,part)
