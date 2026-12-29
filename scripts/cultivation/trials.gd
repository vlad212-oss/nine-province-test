extends RefCounted

enum Game { HAMMER, CHANNEL, STILL, CORE, ECHO, DOMAIN, STORM, STRIDE, FLOW, POUR, TWIN, MIRROR, RAIN }
const REALMS := ["Mortal","Body Tempering","Qi Condensation","Foundation Establishment","Golden Core","Nascent Soul","Mahayana","Ascension"]
const COUNTS := [1,9,9,4,3,4,4,1]
const MINORS := [-1,Game.STRIDE,Game.FLOW,Game.POUR,Game.TWIN,Game.MIRROR,Game.RAIN]
const TITLES := ["Iron marrow","Open the meridians","The still lake","Forge the sun","Echo of the self","The Great Vehicle","Nine thunderbolts","Rooted stance","Silk current","Pour the foundation","Twin furnaces","Heart demon","Shelter the ferry"]
const HELP := [
	"Strike SPACE as the moving bead crosses the jade band.",
	"Use arrow keys to trace the whole route from left to right.",
	"Hold SPACE to lift the water. Release to sink. Stay inside the band.",
	"Press SPACE when the gold spark passes through the jade arc.",
	"Memorize the seals. When they vanish, repeat them with arrow keys.",
	"Turn the shield with LEFT / RIGHT to catch each incoming pulse.",
	"Read the bolt's arrow. Press that key as it enters the jade ring.",
	"Alternate LEFT and RIGHT, following the lit foot before time runs out.",
	"Follow the changing arrow. Keep the current moving before time runs out.",
	"Hold SPACE to fill the vessel. Release inside the jade band.",
	"Press SPACE when the two orbiting sparks meet.",
	"Press the arrow OPPOSITE the seal shown by your reflection.",
	"Move the canopy with LEFT / RIGHT to catch the falling embers."
]
const GOALS := [6,10,7,7,7,9,9,14,12,6,6,11,9]
const ARROWS := [KEY_UP,KEY_RIGHT,KEY_DOWN,KEY_LEFT]
var kind:int
var goal:int
var score:=0
var lives:=2
var elapsed:=0.0
var limit:=30.0
var phase:=0.0
var speed:=1.0
var target:=0.5
var gauge:=0.0
var held:=false
var left:=false
var right:=false
var sequence:Array[int]=[]
var reveal:=0.0
var cooldown:=0.0
var hit:=0.0
var rng:=RandomNumberGenerator.new()

static func stage_name(realm:int,stage:int) -> String:
	if COUNTS[realm]==1: return REALMS[realm]
	if realm<=2: return "%s   ·   Layer %d" % [REALMS[realm],stage+1]
	var names:=["Cracked","Whole","Radiant"] if realm==4 else ["Early","Middle","Late","Perfect"]
	return REALMS[realm]+"   ·   "+names[stage]

func start(id:int,stage:int):
	kind=id
	rng.randomize()
	var minor:=id>=Game.STRIDE
	goal=GOALS[id]+(stage if minor else 0)
	speed=1.0+(.055*stage if minor else 0.0)
	limit=21.0
	if kind in [Game.STRIDE,Game.FLOW,Game.MIRROR]: limit=goal*(.79 if kind==Game.MIRROR else .59)/speed
	if kind==Game.ECHO: reveal=3.0
	if kind==Game.CHANNEL: limit=5.8
	if kind==Game.ECHO: limit=6.0
	for i in goal:
		var next:=rng.randi_range(0,3)
		if kind==Game.STRIDE: next=3 if i%2==0 else 1
		elif i>0 and next==sequence[-1]: next=(next+1)%4
		sequence.append(next)
	if kind in [Game.DOMAIN,Game.STORM,Game.RAIN]: new_wave()
	if kind==Game.CORE: target=PI*.5
	if kind==Game.TWIN: target=PI
	if kind==Game.POUR: target=.67

func new_wave():
	phase=0
	if kind==Game.DOMAIN: target=rng.randf_range(-PI,PI)
	elif kind==Game.RAIN: target=rng.randf_range(-1,1)
	else: target=float(rng.randi_range(0,3))

func success() -> bool:
	return score>=goal

func finished() -> bool:
	return success() or lives<=0 or elapsed>=limit

func mark(ok:bool):
	if ok: score+=1
	else: lives-=1
	hit=.24 if ok else -.24

func expected() -> int:
	if kind==Game.STORM: return ARROWS[int(target)]
	return ARROWS[(sequence[score]+(2 if kind==Game.MIRROR else 0))%4]

func key(code:int,down:bool):
	if finished(): return
	if code==KEY_LEFT: left=down
	if code==KEY_RIGHT: right=down
	if code==KEY_SPACE:
		if kind==Game.POUR and held and not down:
			mark(absf(gauge-target)<.068)
			gauge=0
			target=rng.randf_range(.35,.84)
		held=down
	if not down or reveal>0 or cooldown>0 or finished(): return
	if kind in [Game.CHANNEL,Game.ECHO,Game.STRIDE,Game.FLOW,Game.MIRROR] and code in ARROWS:
		mark(code==expected())
		if kind==Game.STRIDE: cooldown=.13
	elif kind==Game.STORM and code in ARROWS:
		mark(code==expected() and phase>=.73 and phase<=.88)
		new_wave()
	elif code==KEY_SPACE:
		match kind:
			Game.HAMMER:
				mark(absf(gauge-target)<.073)
				target=.75 if target<.5 else .25
				cooldown=.22
			Game.CORE:
				mark(absf(angle_difference(phase,target))<.265)
				target=fposmod(target+rng.randf_range(1.7,4.2),TAU)
				cooldown=.25
			Game.TWIN:
				mark(absf(angle_difference(phase,target))<.32)
				cooldown=.48

# Key releases go to another screen while this one is paused.
func release_keys():
	left=false
	right=false
	held=false

func tick(dt:float):
	if finished(): return
	hit=move_toward(hit,0,dt)
	cooldown=maxf(0,cooldown-dt)
	if reveal>0:
		reveal=maxf(0,reveal-dt)
		return
	elapsed+=dt
	var steer:=int(right)-int(left)
	match kind:
		Game.HAMMER: gauge=.5-.5*cos(elapsed*4.25)
		Game.STILL:
			target=.5+.23*sin(elapsed*1.85)
			gauge=clampf(gauge+dt*(.53 if held else -.39),0,1)
			if absf(gauge-target)<.085:
				phase+=dt
				score=int(phase)
		Game.POUR:
			if held: gauge=minf(1,gauge+dt*.96*speed)
		Game.CORE: phase=fposmod(phase+dt*(2.4+score*.2),TAU)
		Game.TWIN:
			phase=fposmod(phase+dt*2.15*speed,TAU)
			target=fposmod(target-dt*1.7*speed,TAU)
		Game.DOMAIN,Game.STORM,Game.RAIN:
			phase+=dt*speed*(.81 if kind==Game.RAIN else .77)
			if kind==Game.DOMAIN: gauge=wrapf(gauge+dt*steer*3.55,-PI,PI)
			if kind==Game.RAIN: gauge=clampf(gauge+dt*steer*1.95,-1,1)
			if phase>=1:
				if kind==Game.DOMAIN: mark(absf(angle_difference(gauge,target))<.34)
				elif kind==Game.RAIN: mark(absf(gauge-target)<.18)
				else: mark(false)
				new_wave()
