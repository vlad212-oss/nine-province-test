extends SceneTree
## Offline sprite-sheet baker. Run from the project root after import.
const Beast=preload("res://assets/beasts/spirit_beast.gd")
const Titles=preload("res://scripts/cultivation/trials.gd").REALMS
const W=128
const H=88

# Fur and shell motifs in local sprite pixels.
func motif(k:int,x:int,y:int)->bool:
	match k:
		0: return (x+2*y)%13==0 and y%7<4 or (x-2*y)%13==0 and y%7>=4
		1: return absf(Vector2(x%13-6,y%12-6).length()-4)<.7 and x%13<8
		2: return abs(x%12-6)+abs(y%10-5)==5
		3: return (x+y)%11<2 or (x-y)%11==0
		4: return abs(x%12-6)==abs(y%12-6) and abs(x%12-6)<3
		5: return (y+roundi(2*sin(x*.6)))%8==0
		6: return (y-abs(x%14-7))%11==0
		7: return (x+int(y*.42))%9<2 and y%11<8
		_: return (x+int(y/4.0)*3)%9==0 or y%12==0

func _initialize():
	for k in 9:
		var sheet:Texture2D=Beast.SHEETS[k]
		var src:=sheet.get_image()
		src.convert(Image.FORMAT_RGBA8)
		var folder:="res://assets/beasts/realms/"+sheet.resource_path.get_file().get_basename()
		DirAccess.make_dir_recursive_absolute(folder)
		var ink:=Color(Beast.AURA[k])
		var frames:=[]
		for level in 8: frames.append(src.duplicate())
		for j in 8:
			for i in 16:
				var origin:=Vector2i(i*W,j*H)
				var bounds:=src.get_region(Rect2i(origin,Vector2i(W,H))).get_used_rect()
				var center:=bounds.get_center()
				for y in range(bounds.position.y,bounds.end.y):
					for x in range(bounds.position.x,bounds.end.x):
						var p:=origin+Vector2i(x,y)
						var c:=src.get_pixelv(p)
						if c.a==0: continue
						var border:=false
						for d in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
							var q:Vector2i=Vector2i(x,y)+d
							if not bounds.has_point(q) or src.get_pixelv(origin+q).a==0:
								border=true
								break
						var rune:=motif(k,x,y)
						var phase:=posmod(x+3*y+k,7)
						for level in range(1,8):
							var shade:=c.lerp(ink,.023*level)
							if border:
								shade=c.lerp(ink,.09*level if level<5 else .13*level)
							elif rune and phase<=level:
								shade=c.lerp(ink.lightened(.045*level),.36+.088*level)
							frames[level].set_pixelv(p,shade)
				if i>=12: continue
				for level in range(2,8):
					var out:Image=frames[level]
					var glow:=ink.lightened(level*.036)
					# Orbiting sparks leave space for the moving legs.
					for n in range(level-1):
						var dx:=(-1 if n%2 else 1)*(bounds.size.x/2+3+(n*3)%7)
						var dy:=-n*5+5+roundi(2*sin(i*.9+n))
						var a:=Vector2i(clampi(center.x+dx,2,125),clampi(center.y+dy,2,83))
						out.set_pixelv(origin+a,Color.WHITE)
						for d in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
							if level>=5 or d==Vector2i.DOWN: out.set_pixelv(origin+a+d,glow)
					if level<4: continue
					# A broken halo becomes a double celestial seal at Ascension.
					var cy:=maxi(6,bounds.position.y-5)
					for x in range(-level*2,level*2+1):
						var y:=roundi(3*sqrt(maxf(0,1-pow(float(x)/(level*2),2))))
						if level<6 and abs(x)<4: continue
						for sign_y in [-1,1]:
							var q:=Vector2i(center.x+x,cy+sign_y*y)
							out.set_pixelv(origin+q,glow if sign_y==1 else ink)
							if level==7: out.set_pixelv(origin+q+Vector2i.UP*2,Color.WHITE)
					if level>=5:
						for x in range(-3,4):
							for d in [-1,1]:
								out.set_pixelv(origin+Vector2i(center.x+x,cy+d*(3-absi(x))),Color.WHITE)
		for level in range(1,8):
			var path:String=folder+"/"+Titles[level].to_snake_case()+".png"
			if frames[level].save_png(path)!=OK: quit(1);return
		print(folder)
	quit()
