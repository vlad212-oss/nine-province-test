extends Node
## Leaves the graphics card about a tenth of every frame free. When drawing takes
## longer than that, only the 3D world gets less sharp; menus do not.
const FRAME:=1000.0/60.0     # ms for one frame at 60 FPS
const LIMIT:=FRAME*.9        # get less sharp above this
const ROOM:=FRAME*.8         # get sharper only if it would stay below this
const LEAST:=.5              # never blurrier than half resolution
const STEP:=.05
const SAMPLE:=.5             # seconds measured at a time
const REST:=120              # samples to leave it alone when it does not help

var sharp:=1.0               # share of the window's resolution, .5 to 1
var ms:=0.0                  # what the last sample took
var busy:=0
var calm:=0
var wasted:=0
var rest:=0
var before:=0.0              # ms just before the last step down, 0 if checked
var gpu:=0.0
var whole:=0.0
var frames:=0

func _ready():
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(),true)

func _process(delta:float):
	gpu+=RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	whole+=delta
	frames+=1
	if whole<SAMPLE: return
	# A single long frame means loading or a minimised window, not a slow card.
	if frames>=2:
		ms=gpu/frames
		if ms<=0:
			# This driver cannot time the card, so go by missed frames alone.
			var each:=whole*1000/frames
			ms=each if each>FRAME*1.1 else FRAME*.85
		var was:=sharp
		decide(ms)
		if sharp!=was: get_viewport().scaling_3d_scale=sharp
	gpu=0
	whole=0
	frames=0

## One measured sample in, a new sharpness out.
func decide(took:float):
	if rest>0:
		rest-=1
		return
	if before>0:
		# Fewer pixels did not help twice: something else is slow, so stay sharp.
		wasted=wasted+1 if took>before*.95 else 0
		before=0
		if wasted>=2:
			wasted=0
			busy=0
			sharp=1
			rest=REST
			return
	busy=busy+1 if took>LIMIT else 0
	calm=calm+1 if took*pow((sharp+STEP)/sharp,2)<ROOM else 0
	if busy>=2 and sharp>LEAST:
		var wanted:=floorf(sharp*sqrt(ROOM/took)/STEP+.001)*STEP
		sharp=clampf(minf(wanted,sharp-STEP),maxf(sharp-.2,LEAST),1)
		before=took
		busy=0
		calm=0
	elif calm>=6 and sharp<1:
		sharp=minf(sharp+STEP,1)
		calm=0

func text() -> String:
	return "GPU %d%%\n3D %d%%"%[roundi(ms/FRAME*100),roundi(sharp*100)]
