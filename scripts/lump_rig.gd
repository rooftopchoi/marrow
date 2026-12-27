class_name LumpRig
extends Rig
## The skeleton of things without bones: the heart, its arteries, clots. Same clip names and timings as every other rig.
## A model is a list of parts, each on its own pivot, and each a little later than the last when a beat goes through.
## h height, w width, p lean (minus is forward), up lift; k how hard it still beats.
const LUMP := {
	"idle": {h = 1.0, w = 1.0, k = 1.0},
	"breath": {h = 1.13, w = 1.22, p = 6.0, k = 0.15},
	"spent": {h = 0.90, w = 0.86, p = -5.0, k = 0.3},
	"lean": {h = 1.16, w = 1.10, p = 13.0, k = 0.1},
	"spit": {h = 0.88, w = 1.10, p = -17.0, k = 0.2},
	"still": {h = 0.90, w = 1.05, p = -6.0, k = 0.0},
	"full": {h = 1.35, w = 1.55, k = 0.6},
	"hurt": {h = 0.84, w = 1.14, p = 9.0, k = 0.4},
	"air": {h = 1.22, w = 0.80, p = 40.0, k = 0.0},
	"flat": {h = 0.42, w = 1.36, k = 0.0},
}
## The clips the rules ask for by name, told in these poses. Anything else plays as "hurt".
const MOVES := {
	"swell": [[0.80, "breath"], [0.95, "spent"], [1.15, "idle"]],
	"cough": [[0.30, "lean"], [1.24, "lean"], [1.32, "spit"], [1.9, "spit"]],
	"burst": [[0.80, "full"], [1.1, "full"]],
	"still": [[0.18, "still"], [30.0, "still"]],
	"kneel": [[0.18, "still"], [30.0, "still"]],
	"channel": [[0.5, "breath"], [30.0, "breath"]],
	"hurt": [[0.05, "hurt"], [0.24, "idle"]],
	"air": [[0.05, "air"], [9.0, "air"]],
	"flat": [[0.05, "flat"], [30.0, "flat"]],
}
var lags: Array[float] = []      # seconds after the beat
var kicks: Array[float] = []     # how much it swells
var since := 9.0                 # since the last beat
var own := 0.0                   # beats by itself this often; 0: somebody calls thump()
var hops := false
var at: PackedFloat32Array
var was: PackedFloat32Array

func setup(d: Dictionary, _idle: String) -> void:
	idle = "idle"
	seedt = randf() * 10.0
	add_child(root)
	own = d.dims.get("own", 0.0)
	hops = d.dims.get("hops", false)
	for q: Array in d.dims.parts:            # [name, pivot, lag, kick]
		var mi := MeshInstance3D.new()
		mi.mesh = d[q[0]]
		mi.position = q[1]
		root.add_child(mi)
		mis.append(mi)
		lags.append(q[2])
		kicks.append(q[3])
	j = {"head": mis[0], "w": mis[0], "hips": mis[0]}
	at = _of("idle")
	was = at.duplicate()
	_place()

func thump() -> void:
	since = 0.0

func _of(n: String) -> PackedFloat32Array:
	var d: Dictionary = LUMP.get(n, LUMP.hurt)
	return PackedFloat32Array([d.h, d.w, d.get("p", 0.0), d.k])

func play(c: String, sp := 1.0) -> void:
	clip = MOVES.get(c, MOVES.hurt)
	ct = 0.0
	speed = sp
	was = at.duplicate()
	tick = 1.0

func update(dt: float, moving: float, rate := 11.0) -> void:
	run = move_toward(run, moving, dt * 9.0)
	step += dt * rate
	seedt += dt
	tick += dt
	since += dt
	if own > 0 and since > own:
		since = 0.0
	if not clip.is_empty():
		ct += dt * speed
		if ct >= clip[-1][0]:
			clip = []
	if tick < 1.0 / STEP:
		return
	tick = 0.0
	if not clip.is_empty():
		var a := was
		var t0 := 0.0
		for k: Array in clip:
			var b := _of(k[1])
			if ct <= k[0]:
				var f := 1.0 - pow(1.0 - clampf((ct - t0) / maxf(k[0] - t0, 0.001), 0, 1), 2.6)
				for i in at.size():
					at[i] = lerpf(a[i], b[i], f)
				break
			a = b
			t0 = k[0]
	else:
		var b := _of("idle")
		for i in at.size():
			at[i] = lerpf(at[i], b[i], 0.55)
	_place()

## lub, and then dub.
static func beat(t: float) -> float:
	return maxf(0.0, 1.0 - absf(t - 0.07) / 0.10) + 0.6 * maxf(0.0, 1.0 - absf(t - 0.32) / 0.11)

func _place() -> void:
	var hop := absf(sin(step * 0.5)) * run if hops else 0.0
	root.position.y = hop * 0.28
	root.rotation_degrees.x = at[2]
	root.scale = Vector3(at[1] * (1.0 - 0.12 * hop), at[0] * (1.0 + 0.22 * hop), at[1] * (1.0 - 0.12 * hop))
	for i in mis.size():
		var b := beat(since - lags[i]) * kicks[i] * at[3]
		mis[i].scale = Vector3(1.0 + b, 1.0 + b * 0.55, 1.0 + b)
