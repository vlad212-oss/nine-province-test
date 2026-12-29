extends Node3D
## Things beaten beasts leave on the ground. Walk over them to pick them up.
const Items:=preload("res://scripts/items.gd")
const REACH:=2.2
const LIFETIME:=240.0
var pieces:Array=[]         # [item, node, age, ground height, amount]

## What a beast gives: its own material, more at higher realms, and a core.
func contents(beast) -> Array:
	# Guardians have unique bodies and drop a realm core instead of a
	# material belonging to their shared combat archetype.
	if beast.icon>=0: return [Items.CORES[beast.realm]]
	var found:=[]
	for i in 1+beast.realm/3: found.append(Items.MATERIALS[beast.species])
	if beast.realm>0: found.append(Items.CORES[beast.realm])
	return found

## Lays the pieces side by side in front of the beast, where the player sees them.
func spill(g,beast):
	var amounts:={}
	for item in contents(beast): amounts[item]=amounts.get(item,0)+1
	var spot:=Vector2(beast.spot.x,beast.spot.z)
	var front:=spot.direction_to(Vector2(g.player_pos.x,g.player_pos.z))
	if front==Vector2.ZERO: front=Vector2.DOWN
	var i:=0
	for item in amounts:
		var p:Vector2=spot+front*(.5+.5*beast.body_scale)+front.orthogonal()*(i-(amounts.size()-1)*.5)*1.5
		drop(item,Vector3(p.x,g.walk_height(p.x,p.y),p.y),amounts[item])
		i+=1

func drop(item:String,at:Vector3,amount:=1):
	var sprite:=Sprite3D.new()
	sprite.texture=Items.picture(item)
	sprite.pixel_size=.6/sprite.texture.get_height()
	sprite.billboard=BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.position=at+Vector3.UP*.45
	add_child(sprite)
	var label:=Label3D.new()
	label.text=item if amount==1 else "%s ×%d"%[item,amount]
	label.position.y=.55
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size=28
	label.pixel_size=.005
	label.modulate=Color("ffd98a") if Items.kind(item)=="core" else Color("e8e0cc")
	label.visibility_range_end=9
	sprite.add_child(label)
	pieces.append([item,sprite,0.0,at.y,amount])

## Returns what was picked up in this step, as item -> amount.
func tick(dt:float,feet:Vector3,can_take:bool) -> Dictionary:
	var taken:={}
	for i in range(pieces.size()-1,-1,-1):
		var piece:Array=pieces[i]
		piece[2]+=dt
		var node:Sprite3D=piece[1]
		node.position.y=piece[3]+.45+.06*sin(piece[2]*3)
		var gone:bool=piece[2]>LIFETIME
		# A short wait, so you see what fell before it is in your bag.
		if can_take and piece[2]>.6 and Vector2(node.position.x-feet.x,node.position.z-feet.z).length()<REACH and absf(piece[3]-feet.y)<2.5:
			taken[piece[0]]=taken.get(piece[0],0)+piece[4]
			gone=true
		if gone:
			node.queue_free()
			pieces.remove_at(i)
	return taken
