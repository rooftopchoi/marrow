class_name Rig
extends Node3D
## One skeleton for every humanoid. Poses are sparse dictionaries of joint euler angles;
## sampling is quantised to STEP fps so motion reads as drawn frames, not tweening. Rules never read a pose.
const JOINTS := ["hips", "torso", "head", "ar", "fr", "w", "al", "fl", "lr", "sr", "ll", "sl"]
const STEP := 14.0
const POSES := {
	# --- shared stances ("p" = hip offset)
	"hero_idle": {p = Vector3(0, -0.09, 0), torso = Vector3(-15, 22, 0), head = Vector3(20, -20, 0), ar = Vector3(-12, 0, 24), fr = Vector3(18, 0, 0), w = Vector3(-154, 0, 0), al = Vector3(28, 0, -22), fl = Vector3(56, 0, 0), lr = Vector3(-16, 0, 13), sr = Vector3(-18, 0, 0), ll = Vector3(30, 0, -13), sl = Vector3(-40, 0, 0)},
	"hero_run": {p = Vector3(0, -0.07, -0.03), torso = Vector3(-22, -12, 0), head = Vector3(16, 10, 0), ar = Vector3(40, 0, 20), fr = Vector3(112, 0, 0), w = Vector3(-213, 127, -35), al = Vector3(6, 0, -22), fl = Vector3(44, 0, 0)}, # the hammer over his right shoulder; the legs are not posed
	"thug_idle": {p = Vector3(0, -0.10, 0), torso = Vector3(-38, 10, 0), head = Vector3(30, -8, 6), ar = Vector3(34, 0, 18), fr = Vector3(30, 0, 0), w = Vector3(-48, 0, 0), al = Vector3(48, 0, -12), fl = Vector3(40, 0, 0), lr = Vector3(22, 0, 6), sr = Vector3(-42, 0, 0), ll = Vector3(8, 0, -6), sl = Vector3(-38, 0, 0)},
	"gunner_idle": {torso = Vector3(-6, -25, 0), head = Vector3(0, 22, 0), ar = Vector3(30, 10, 6), fr = Vector3(62, 0, 0), w = Vector3(-66, 24, 0), al = Vector3(48, -28, 0), fl = Vector3(50, 0, 0), lr = Vector3(-8, 0, 6), ll = Vector3(12, 0, -6), sl = Vector3(-10, 0, 0)},
	"brute_idle": {p = Vector3(0, -0.04, 0), torso = Vector3(-10, 8, 0), head = Vector3(6, -8, 8), ar = Vector3(12, 0, 26), fr = Vector3(28, 0, 0), w = Vector3(-62, 0, 0), al = Vector3(14, 0, -26), fl = Vector3(36, 0, 0), lr = Vector3(4, 0, 10), sr = Vector3(-14, 0, 0), ll = Vector3(12, 0, -10), sl = Vector3(-20, 0, 0)},
	"boss_idle": {torso = Vector3(-12, 10, 0), head = Vector3(6, -8, 0), ar = Vector3(24, 0, 22), fr = Vector3(58, 0, 0), w = Vector3(8, 0, 0), al = Vector3(22, 0, -20), fl = Vector3(50, 0, 0), lr = Vector3(-8, 0, 4), ll = Vector3(10, 0, -4)},
	# --- hammer work. w.z = 90 turns the face of it toward the ground
	"a1w": {p = Vector3(0, -0.08, 0.06), torso = Vector3(-4, -58, 0), head = Vector3(0, 46, 0), ar = Vector3(86, -74, 0), fr = Vector3(14, 0, 0), w = Vector3(-84, 0, 0), al = Vector3(50, 0, -34), fl = Vector3(70, 0, 0), lr = Vector3(-22, 0, 8), sr = Vector3(-10, 0, 0), ll = Vector3(36, 0, -8), sl = Vector3(-42, 0, 0)},
	"a1s": {p = Vector3(0, -0.20, -0.16), torso = Vector3(-20, 62, 0), head = Vector3(4, -46, 0), ar = Vector3(80, 62, 0), fr = Vector3(4, 0, 0), w = Vector3(-88, 0, 0), al = Vector3(-34, 0, -38), fl = Vector3(30, 0, 0), lr = Vector3(48, 0, 8), sr = Vector3(-50, 0, 0), ll = Vector3(-30, 0, -10), sl = Vector3(-14, 0, 0)},
	"a2s": {p = Vector3(0, -0.20, -0.16), torso = Vector3(-14, -66, 0), head = Vector3(2, 48, 0), ar = Vector3(92, -72, 0), fr = Vector3(4, 0, 0), w = Vector3(-88, 0, 0), al = Vector3(46, 0, -20), fl = Vector3(80, 0, 0), lr = Vector3(-30, 0, 10), sr = Vector3(-14, 0, 0), ll = Vector3(48, 0, -8), sl = Vector3(-50, 0, 0)},
	"a3w": {p = Vector3(0, 0.10, 0.10), torso = Vector3(20, -14, 0), head = Vector3(-14, 10, 0), ar = Vector3(196, 0, 6), fr = Vector3(24, 0, 0), w = Vector3(-50, 0, 90), al = Vector3(180, 24, 0), fl = Vector3(40, 0, 0), lr = Vector3(-26, 0, 8), sr = Vector3(-20, 0, 0), ll = Vector3(30, 0, -8), sl = Vector3(-50, 0, 0)},
	"a3s": {p = Vector3(0, -0.34, -0.22), torso = Vector3(-52, 10, 0), head = Vector3(34, -8, 0), ar = Vector3(74, 6, 0), fr = Vector3(4, 0, 0), w = Vector3(-27, 0, 90), al = Vector3(66, -20, 0), fl = Vector3(20, 0, 0), lr = Vector3(-36, 0, 10), sr = Vector3(-30, 0, 0), ll = Vector3(66, 0, -10), sl = Vector3(-72, 0, 0)},
	"sendw": {p = Vector3(0, -0.32, 0.10), torso = Vector3(-34, -78, 0), head = Vector3(24, 66, 0), ar = Vector3(62, -84, 0), fr = Vector3(18, 0, 0), w = Vector3(-90, 0, 0), al = Vector3(60, 0, -20), fl = Vector3(80, 0, 0), lr = Vector3(-34, 0, 10), sr = Vector3(-40, 0, 0), ll = Vector3(70, 0, -8), sl = Vector3(-78, 0, 0)},
	"sends": {p = Vector3(0, -0.36, -0.24), torso = Vector3(-34, 82, 0), head = Vector3(20, -60, 0), ar = Vector3(82, 78, 0), fr = Vector3(0, 0, 0), w = Vector3(-90, 0, 0), al = Vector3(-60, 0, -40), fl = Vector3(10, 0, 0), lr = Vector3(74, 0, 6), sr = Vector3(-70, 0, 0), ll = Vector3(-56, 0, -8), sl = Vector3(-10, 0, 0)},
	"punchw": {p = Vector3(0, -0.24, 0.12), torso = Vector3(-14, 66, 0), head = Vector3(4, -54, 0), ar = Vector3(-30, 0, 24), fr = Vector3(20, 0, 0), w = Vector3(-140, 0, 0), al = Vector3(30, 40, -30), fl = Vector3(120, 0, 0), lr = Vector3(34, 0, 8), sr = Vector3(-50, 0, 0), ll = Vector3(-24, 0, -10), sl = Vector3(-24, 0, 0)},
	"punchs": {p = Vector3(0, -0.20, -0.36), torso = Vector3(-22, -74, 0), head = Vector3(6, 62, 0), ar = Vector3(-54, 0, 34), fr = Vector3(10, 0, 0), w = Vector3(-130, 0, 0), al = Vector3(96, 62, 0), fl = Vector3(0, 0, 0), lr = Vector3(-46, 0, 8), sr = Vector3(-12, 0, 0), ll = Vector3(58, 0, -8), sl = Vector3(-56, 0, 0)},
	"spin": {p = Vector3(0, -0.18, 0), torso = Vector3(-10, -20, 8), head = Vector3(6, 20, 0), ar = Vector3(84, -66, 0), fr = Vector3(4, 0, 0), w = Vector3(-90, 0, 0), al = Vector3(80, 60, 0), fl = Vector3(20, 0, 0), lr = Vector3(10, 0, 22), sr = Vector3(-34, 0, 0), ll = Vector3(16, 0, -22), sl = Vector3(-40, 0, 0)},
	"raise": {p = Vector3(0, 0.04, 0), torso = Vector3(12, 0, 0), head = Vector3(18, 0, 0), ar = Vector3(176, 0, 4), fr = Vector3(4, 0, 0), w = Vector3(-90, 0, 90), al = Vector3(-24, 0, -40), fl = Vector3(24, 0, 0), lr = Vector3(-10, 0, 14), ll = Vector3(12, 0, -14)},
	"dash": {p = Vector3(0, -0.36, -0.1), torso = Vector3(-56, 14, 0), head = Vector3(46, 0, 0), ar = Vector3(-62, 0, 14), fr = Vector3(6, 0, 0), w = Vector3(-116, 0, 0), al = Vector3(-40, 0, -24), fl = Vector3(30, 0, 0), lr = Vector3(76, 0, 4), sr = Vector3(-84, 0, 0), ll = Vector3(-38, 0, -4), sl = Vector3(-30, 0, 0)},
	"leapw": {p = Vector3(0, 0.06, 0), torso = Vector3(18, -10, 0), head = Vector3(-22, 8, 0), ar = Vector3(188, 0, 8), fr = Vector3(34, 0, 0), w = Vector3(-46, 0, 90), al = Vector3(176, 22, 0), fl = Vector3(44, 0, 0), lr = Vector3(74, 0, 6), sr = Vector3(-104, 0, 0), ll = Vector3(22, 0, -8), sl = Vector3(-96, 0, 0)},
	"leaps": {p = Vector3(0, 0, 0), torso = Vector3(-30, 0, 0), head = Vector3(24, 0, 0), ar = Vector3(124, 4, 0), fr = Vector3(14, 0, 0), w = Vector3(-105, 0, 90), al = Vector3(118, -20, 0), fl = Vector3(20, 0, 0), lr = Vector3(48, 0, 8), sr = Vector3(-62, 0, 0), ll = Vector3(-18, 0, -8), sl = Vector3(-54, 0, 0)},
	"plant": {p = Vector3(0, -0.44, 0.02), torso = Vector3(-24, 0, 0), head = Vector3(6, 0, 0), ar = Vector3(78, 10, 0), fr = Vector3(18, 0, 0), w = Vector3(-93, 0, 90), al = Vector3(76, -24, 0), fl = Vector3(22, 0, 0), lr = Vector3(80, 0, 14), sr = Vector3(-92, 0, 0), ll = Vector3(-6, 0, -12), sl = Vector3(-88, 0, 0)},
	"quake": {p = Vector3(0, -0.52, -0.10), torso = Vector3(-52, 0, 0), head = Vector3(40, 0, 0), ar = Vector3(64, 12, 0), fr = Vector3(20, 0, 0), w = Vector3(-38, 0, 90), al = Vector3(62, -26, 0), fl = Vector3(26, 0, 0), lr = Vector3(84, 0, 20), sr = Vector3(-84, 0, 0), ll = Vector3(-14, 0, -20), sl = Vector3(-80, 0, 0)},
	"drink": {torso = Vector3(10, 0, 0), head = Vector3(26, 0, 0), ar = Vector3(-14, 0, 18), w = Vector3(-160, 0, 0), al = Vector3(120, -30, 0), fl = Vector3(110, 0, 0), lr = Vector3(-8, 0, 8), ll = Vector3(14, 0, -8), sl = Vector3(-10, 0, 0)},
	# --- foes
	"clubw": {p = Vector3(0, 0.02, 0.10), torso = Vector3(8, -42, 0), head = Vector3(4, 36, 0), ar = Vector3(188, 0, 10), fr = Vector3(42, 0, 0), w = Vector3(-60, 0, 0), al = Vector3(70, 0, -40), fl = Vector3(30, 0, 0), lr = Vector3(-20, 0, 8), sr = Vector3(-10, 0, 0), ll = Vector3(26, 0, -8), sl = Vector3(-34, 0, 0)},
	"clubs": {p = Vector3(0, -0.24, -0.20), torso = Vector3(-62, 34, 0), head = Vector3(44, -20, 0), ar = Vector3(76, 14, 0), fr = Vector3(4, 0, 0), w = Vector3(-58, 0, 0), al = Vector3(-30, 0, -30), fl = Vector3(20, 0, 0), lr = Vector3(52, 0, 8), sr = Vector3(-60, 0, 0), ll = Vector3(-24, 0, -8), sl = Vector3(-30, 0, 0)},
	"aim": {torso = Vector3(-8, -52, 0), head = Vector3(0, 48, -8), ar = Vector3(84, 36, 0), fr = Vector3(10, 0, 0), w = Vector3(-94, 0, 0), al = Vector3(78, 62, 0), fl = Vector3(14, 0, 0), lr = Vector3(-18, 0, 8), ll = Vector3(26, 0, -8), sl = Vector3(-24, 0, 0)},
	"recoil": {p = Vector3(0, 0, 0.12), torso = Vector3(16, -52, 0), head = Vector3(-8, 48, 0), ar = Vector3(108, 36, 0), fr = Vector3(14, 0, 0), w = Vector3(-94, 0, 0), al = Vector3(100, 62, 0), fl = Vector3(14, 0, 0), lr = Vector3(-26, 0, 8), ll = Vector3(20, 0, -8), sl = Vector3(-10, 0, 0)},
	"chargew": {p = Vector3(0, -0.24, 0.16), torso = Vector3(-44, -20, 0), head = Vector3(38, 16, 0), ar = Vector3(-46, 0, 34), fr = Vector3(30, 0, 0), w = Vector3(-60, 0, 0), al = Vector3(-30, 0, -40), fl = Vector3(60, 0, 0), lr = Vector3(-30, 0, 8), sr = Vector3(-20, 0, 0), ll = Vector3(52, 0, -8), sl = Vector3(-70, 0, 0)},
	"charges": {p = Vector3(0, -0.16, -0.2), torso = Vector3(-58, 30, 0), head = Vector3(46, -20, 0), ar = Vector3(96, 10, 10), fr = Vector3(10, 0, 0), w = Vector3(-60, 0, 0), al = Vector3(100, 0, -10), fl = Vector3(10, 0, 0), lr = Vector3(56, 0, 4), sr = Vector3(-60, 0, 0), ll = Vector3(-40, 0, -4), sl = Vector3(-20, 0, 0)},
	"toll": {p = Vector3(0, -0.10, 0), torso = Vector3(18, 0, 0), head = Vector3(22, 0, 0), ar = Vector3(168, 0, 26), fr = Vector3(20, 0, 0), w = Vector3(-30, 0, 0), al = Vector3(168, 0, -26), fl = Vector3(20, 0, 0), lr = Vector3(20, 0, 10), sr = Vector3(-30, 0, 0), ll = Vector3(20, 0, -10), sl = Vector3(-30, 0, 0)},
	"kneel": {p = Vector3(0, -0.52, 0), torso = Vector3(-46, 8, 6), head = Vector3(-26, 10, 14), ar = Vector3(38, 0, 16), fr = Vector3(20, 0, 0), w = Vector3(-40, 0, 0), al = Vector3(52, 0, -10), fl = Vector3(6, 0, 0), lr = Vector3(82, 0, 6), sr = Vector3(-96, 0, 0), ll = Vector3(-4, 0, -8), sl = Vector3(-92, 0, 0)},
	"hurt": {p = Vector3(0, -0.04, 0.16), hips = Vector3(12, 0, 0), torso = Vector3(26, 24, 8), head = Vector3(30, 0, -14), ar = Vector3(50, 0, 60), fr = Vector3(40, 0, 0), w = Vector3(-30, 0, 0), al = Vector3(60, 0, -60), fl = Vector3(50, 0, 0), lr = Vector3(30, 0, 8), sr = Vector3(-20, 0, 0), ll = Vector3(-6, 0, -8), sl = Vector3(-30, 0, 0)},
	"air": {p = Vector3(0, -0.10, 0), hips = Vector3(70, 0, 0), torso = Vector3(30, 0, 10), head = Vector3(34, 0, 0), ar = Vector3(130, 0, 60), fr = Vector3(20, 0, 0), w = Vector3(-20, 0, 0), al = Vector3(110, 0, -70), fl = Vector3(30, 0, 0), lr = Vector3(50, 0, 14), sr = Vector3(-50, 0, 0), ll = Vector3(16, 0, -14), sl = Vector3(-20, 0, 0)},
	"flat": {p = Vector3(0, -0.62, 0), hips = Vector3(88, 0, 0), torso = Vector3(4, 0, 6), head = Vector3(6, 30, 0), ar = Vector3(20, 0, 84), fr = Vector3(10, 0, 0), w = Vector3(-90, 0, 0), al = Vector3(10, 0, -70), fl = Vector3(30, 0, 0), lr = Vector3(4, 0, 14), sr = Vector3(-10, 0, 0), ll = Vector3(24, 0, -8), sl = Vector3(-40, 0, 0)},
}
## [time, pose]; the clip ends at the last key.
const CLIPS := {
	"slash1": [[0.05, "a1w"], [0.13, "a1s"], [0.34, "a1s"]],
	"slash2": [[0.04, "a1s"], [0.12, "a2s"], [0.33, "a2s"]],
	"slash3": [[0.13, "a3w"], [0.21, "a3s"], [0.52, "a3s"]],
	"send": [[0.08, "sendw"], [0.15, "sends"], [0.40, "sends"]],
	"send2": [[0.05, "sends"], [0.13, "a2s"], [0.40, "a2s"]],
	"grave": [[0.20, "a3w"], [0.28, "a3s"], [0.66, "a3s"]],
	"punch": [[0.06, "punchw"], [0.13, "punchs"], [0.42, "punchs"]],
	"spin": [[0.08, "spin"], [1.7, "spin"]],
	"raise": [[0.18, "raise"], [1.05, "raise"]],
	"dash": [[0.04, "dash"], [0.24, "dash"]],
	"drink": [[0.14, "drink"], [0.55, "drink"]],
	"leap": [[0.09, "leapw"], [0.24, "leapw"], [0.36, "leaps"], [0.60, "leaps"]],
	"plant": [[0.03, "plant"], [30.0, "plant"]],
	"land": [[0.03, "plant"], [0.24, "plant"]],
	"quake": [[0.03, "quake"], [0.42, "quake"], [0.62, "plant"]],
	"club": [[0.30, "clubw"], [0.52, "clubw"], [0.60, "clubs"], [0.95, "clubs"]],
	"shoot": [[0.25, "aim"], [0.86, "aim"], [0.90, "recoil"], [1.2, "aim"]],
	"slam": [[0.45, "a3w"], [0.95, "a3w"], [1.04, "a3s"], [1.7, "a3s"]],
	"sweep": [[0.40, "a1w"], [0.90, "a1w"], [1.00, "a1s"], [1.6, "a1s"]],
	"charge": [[0.30, "chargew"], [1.0, "chargew"], [1.06, "charges"], [1.9, "charges"]],
	"toll": [[0.4, "toll"], [1.2, "toll"], [1.32, "a3s"], [1.9, "a3s"]],
	"channel": [[0.5, "toll"], [30.0, "toll"]],
	"kneel": [[0.18, "kneel"], [30.0, "kneel"]],
	"hurt": [[0.03, "hurt"], [0.24, "hurt"]],
	"air": [[0.05, "air"], [9.0, "air"]],
	"flat": [[0.05, "flat"], [30.0, "flat"]],
}
var j := {}
var mis: Array[MeshInstance3D] = []
var paint: ShaderMaterial     # its own copy of Art.toon, from the first time something changes on it
var painted := {}
var root := Node3D.new()
var idle := "hero_idle"
var hip := 1.0
var pose: Array[Vector3] = []
var from: Array[Vector3] = []
var clip: Array = []
var ct := 0.0
var speed := 1.0
var step := 0.0
var tick := 0.0
var run := 0.0
var stride := 40.0
var runs := ""               # how the upper body is held at a run; "": as it stands
var seedt := 0.0

## Models are drawn at different sizes; this brings each to the size the rules expect.
static func size(kind: String) -> float:
	return {"thug": 0.92, "gunner": 0.94, "brute": 0.92, "boss": 0.50}.get(kind, 1.0)

func setup(d: Dictionary, idle_pose: String) -> void:
	idle = idle_pose
	seedt = randf() * 10.0
	var m: Dictionary = d.dims
	hip = m.hip
	add_child(root)
	var at := {
		"hips": [root, Vector3(0, m.hip, 0)], "torso": ["hips", Vector3(0, 0.10, 0)], "head": ["torso", Vector3(0, m.spine, -0.02)],
		"ar": ["torso", Vector3(m.sh, m.sy, 0)], "fr": ["ar", Vector3(0, -m.up, 0)], "w": ["fr", Vector3(0, -m.fore, 0)],
		"al": ["torso", Vector3(-m.sh, m.sy, 0)], "fl": ["al", Vector3(0, -m.up, 0)],
		"lr": ["hips", Vector3(m.legx, -0.02, 0)], "sr": ["lr", Vector3(0, -m.thigh, 0)],
		"ll": ["hips", Vector3(-m.legx, -0.02, 0)], "sl": ["ll", Vector3(0, -m.thigh, 0)],
	}
	for n: String in JOINTS:
		var mi := MeshInstance3D.new()
		mi.mesh = d.get(n)
		mi.position = at[n][1]
		(root if n == "hips" else j[at[n][0]]).add_child(mi)
		j[n] = mi
		mis.append(mi)
	pose = arr(idle)
	from = pose.duplicate()
	_apply(pose)

static func arr(n: String) -> Array[Vector3]:
	var d: Dictionary = POSES[n]
	var o: Array[Vector3] = [d.get("p", Vector3.ZERO)]
	for k: String in JOINTS:
		o.append(d.get(k, Vector3.ZERO))
	return o

func play(c: String, sp := 1.0) -> void:
	clip = CLIPS[c]
	ct = 0.0
	speed = sp
	from = pose.duplicate()
	tick = 1.0

func stop() -> void:
	clip = []

func busy() -> bool:
	return not clip.is_empty()

## Not with instance uniforms: a browser has room for 256 of them in the whole scene, and four figures are enough to fill that.
func param(n: String, v: Variant) -> void:
	if painted.get(n) == v:
		return
	painted[n] = v
	if paint == null:
		paint = Art.toon.duplicate()
		for m in mis:
			m.material_override = paint
	paint.set_shader_parameter(n, v)

func update(dt: float, moving: float, rate := 11.0) -> void:
	run = move_toward(run, moving, dt * 9.0)
	step += dt * rate
	seedt += dt
	tick += dt
	if not clip.is_empty():
		ct += dt * speed
		if ct >= clip[-1][0]:
			clip = []
	if tick < 1.0 / STEP:
		return
	tick = 0.0
	if not clip.is_empty():
		var a: Array[Vector3] = from
		var t0 := 0.0
		for k: Array in clip:
			var b := arr(k[1])
			if ct <= k[0]:
				var f := 1.0 - pow(1.0 - clampf((ct - t0) / maxf(k[0] - t0, 0.001), 0, 1), 2.6)
				for i in 13:
					pose[i] = a[i].lerp(b[i], f)
				break
			a = b
			t0 = k[0]
	elif runs != "":
		_march()
	else:
		var tgt := arr(idle)
		var s := sin(step)
		var br := sin(seedt * 2.6)
		tgt[0].y += br * 0.018 * (1 - run) + absf(cos(step)) * 0.09 * run
		tgt[2] += Vector3(-16 * run + br * 1.6, s * 10 * run, s * 3 * run)
		tgt[3] += Vector3(12 * run, 0, 0)
		tgt[9] = tgt[9].lerp(Vector3(s * stride + 8, 0, 3), run)
		tgt[10] = tgt[10].lerp(Vector3(-22 - maxf(0, -cos(step)) * 62, 0, 0), run)
		tgt[11] = tgt[11].lerp(Vector3(-s * stride + 8, 0, -3), run)
		tgt[12] = tgt[12].lerp(Vector3(-22 - maxf(0, cos(step)) * 62, 0, 0), run)
		tgt[7] += Vector3(s * 34 * run, 0, 0)
		tgt[4] += Vector3(-s * 9 * run, 0, 0)
		for i in 13:
			pose[i] = pose[i].lerp(tgt[i], 0.6)
	_apply(pose)

## A run with something heavy on the shoulder: low, leaning into it, rolling from foot to foot, and the weight comes down a moment after he does.
func _march() -> void:
	var tgt := arr(idle)
	var held := arr(runs)
	for i in 9:
		tgt[i] = tgt[i].lerp(held[i], run)
	var s := sin(step)
	var up := absf(cos(step))
	var late := absf(cos(step - 0.7))
	tgt[0].y += sin(seedt * 2.6) * 0.018 * (1 - run) + up * 0.12 * run
	tgt[1] += Vector3(0, s * 12, s * 5) * run
	tgt[2] += Vector3(up * 5, -s * 15, -s * 7) * run
	tgt[3] += Vector3(-up * 4, s * 5, s * 3) * run
	tgt[4] += Vector3(late * 5, 0, 0) * run
	tgt[6] += Vector3(late * 6, 0, 0) * run
	tgt[7] += Vector3(s * 46, 0, -absf(s) * 8) * run
	tgt[8] += Vector3(maxf(0, s) * 26, 0, 0) * run
	tgt[9] = tgt[9].lerp(Vector3(s * stride + 14, 0, 4), run)
	tgt[10] = tgt[10].lerp(Vector3(-20 - maxf(0, -cos(step)) * 78, 0, 0), run)
	tgt[11] = tgt[11].lerp(Vector3(-s * stride + 14, 0, -4), run)
	tgt[12] = tgt[12].lerp(Vector3(-20 - maxf(0, cos(step)) * 78, 0, 0), run)
	for i in 13:
		pose[i] = pose[i].lerp(tgt[i], 0.6)

func _apply(p: Array[Vector3]) -> void:
	j.hips.position = Vector3(0, hip, 0) + p[0] * hip
	for i in 12:
		j[JOINTS[i]].rotation_degrees = p[i + 1]
