class_name HandRig
extends Rig
## The Left Hand. Same clip names and timings as every other rig, so the rules cannot tell the difference;
## here a pose is where the palm is and how far each finger is bent.
## y palm height, z push (minus is forward), p pitch, w yaw, r roll, s spread; i index and middle, o ring and little, t thumb: bend per joint, up is plus.
const HAND := {
	"idle": {y = 2.05, p = 0.10, s = 1.0, i = [0.14, -1.12, -0.50], o = [0.10, -1.12, -0.46], t = [0.05, -0.95, -0.60]},
	"raise": {y = 2.75, z = 0.3, p = 0.62, s = 1.25, i = [0.62, -0.18, -0.12], o = [0.40, -0.80, -0.70], t = [0.35, -0.40, -0.40]},
	"toll": {y = 3.05, z = 0.5, p = 0.85, s = 1.45, i = [0.55, -0.10, -0.10], o = [0.55, -0.15, -0.12], t = [0.30, -0.20, -0.15]},
	"a3w": {y = 3.00, z = 0.7, p = 0.72, s = 1.10, i = [0.75, -0.30, -0.20], o = [0.70, -0.35, -0.25], t = [0.50, -0.40, -0.30]},
	"a3s": {y = 0.85, z = -0.7, p = -0.10, s = 1.50, i = [0.10, -0.14, -0.10], o = [0.10, -0.14, -0.10], t = [0.15, -0.10, -0.10]},
	"a1w": {y = 2.20, z = 0.2, p = 0.25, w = -0.95, r = -0.40, s = 1.20, i = [0.35, -0.35, -0.25], o = [0.30, -0.45, -0.30], t = [0.10, -0.70, -0.50]},
	"a1s": {y = 1.55, z = -0.5, p = 0.0, w = 0.95, r = 0.28, s = 1.30, i = [0.05, -0.22, -0.16], o = [0.05, -0.25, -0.20], t = [0.05, -0.50, -0.30]},
	"a2s": {y = 1.55, z = -0.5, p = 0.0, w = -0.95, r = -0.28, s = 1.30, i = [0.05, -0.22, -0.16], o = [0.05, -0.25, -0.20], t = [0.05, -0.50, -0.30]},
	"chargew": {y = 1.70, z = 1.0, p = 0.30, s = 0.55, i = [0.25, -1.55, -1.35], o = [0.10, -1.65, -1.40], t = [-0.20, -1.10, -0.90]},
	"charges": {y = 1.50, z = -0.9, p = 0.02, s = 0.45, i = [0.06, -0.08, -0.05], o = [-0.15, -1.60, -1.40], t = [-0.20, -1.00, -0.90]},
	"kneel": {y = 0.95, z = 0.0, p = -0.16, r = 0.26, s = 1.55, i = [0.45, -0.75, -0.30], o = [0.30, -0.60, -0.30], t = [0.25, -0.50, -0.30]},
	"hurt": {y = 2.35, z = 0.5, p = 0.42, r = -0.15, s = 1.35, i = [0.55, -0.60, -0.60], o = [0.50, -0.70, -0.60], t = [0.30, -0.80, -0.50]},
	"flat": {y = 0.70, z = 0.0, p = -0.05, r = 0.12, s = 1.60, i = [0.12, -0.20, -0.10], o = [0.10, -0.22, -0.10], t = [0.15, -0.20, -0.10]},
}
## Where each finger starts, how it splays, its length, and whether it is the thumb.
const ROOT := [[1.0, 0.05, -1.35, 0.90, 0.95, 0], [0.32, 0.12, -1.60, 0.30, 1.08, 0], [-0.42, 0.10, -1.55, -0.25, 1.05, 0], [-1.10, 0.0, -1.30, -0.80, 0.90, 0], [1.42, -0.30, 0.45, 1.90, 0.88, 1]]
const SEG := [1.25, 1.10, 0.85]
var palm := MeshInstance3D.new()
var iris := MeshInstance3D.new()
var bones: Array = []          # five fingers of three joints
var now: PackedFloat32Array
var was: PackedFloat32Array

func setup(d: Dictionary, _idle: String) -> void:
	idle = "idle"
	seedt = randf() * 10.0
	add_child(root)
	palm.mesh = d.palm
	root.add_child(palm)
	mis.append(palm)
	var eye := MeshInstance3D.new()
	eye.mesh = d.eye
	eye.position = Vector3(0.1, 0.86, -0.18)
	palm.add_child(eye)
	mis.append(eye)
	iris.mesh = d.iris
	eye.add_child(iris)
	mis.append(iris)
	for i in 5:
		var f: Array = ROOT[i]
		var chain := []
		var at: Node3D = palm
		for s in 3:
			var g := Node3D.new()
			g.position = Vector3(f[0], f[1], f[2]) if s == 0 else Vector3(0, 0, -SEG[s - 1] * f[4])
			at.add_child(g)
			var m := MeshInstance3D.new()
			m.mesh = d["f%d%d%d" % [f[5], s, 1 if s == 0 and i in [1, 3] else 0]]
			m.scale = Vector3(1, 1, SEG[s] * f[4])
			g.add_child(m)
			mis.append(m)
			chain.append(g)
			at = g
		bones.append(chain)
	j = {"head": palm, "w": palm, "hips": palm}
	now = _of("idle")
	was = now.duplicate()
	_place(now)

func _of(n: String) -> PackedFloat32Array:
	var d: Dictionary = HAND.get(n, HAND.hurt)
	var o := PackedFloat32Array([d.y, d.get("z", 0.0), d.p, d.get("w", 0.0), d.get("r", 0.0), d.s])
	for a in [d.i, d.o, d.t]:
		o.append_array(PackedFloat32Array(a))
	return o

func play(c: String, sp := 1.0) -> void:
	clip = CLIPS[c]
	ct = 0.0
	speed = sp
	was = now.duplicate()
	tick = 1.0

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
		var a := was
		var t0 := 0.0
		for k: Array in clip:
			var b := _of(k[1])
			if ct <= k[0]:
				var f := 1.0 - pow(1.0 - clampf((ct - t0) / maxf(k[0] - t0, 0.001), 0, 1), 2.6)
				for i in now.size():
					now[i] = lerpf(a[i], b[i], f)
				break
			a = b
			t0 = k[0]
	else:
		var b := _of("idle")
		b[0] += sin(seedt * 2.2) * 0.05 + absf(sin(step * 0.5)) * 0.10 * run
		b[2] += 0.10 * run
		for i in now.size():
			now[i] = lerpf(now[i], b[i], 0.55)
	_place(now)

func _place(q: PackedFloat32Array) -> void:
	palm.position = Vector3(0, q[0], q[1])
	palm.rotation = Vector3(q[2], q[3], q[4])
	for i in 5:
		var o := 6 if i < 2 else (9 if i < 4 else 12)
		# fingers drum when it waits and climb over each other when it walks
		var w := sin(seedt * 5.0 + i * 1.7) * 0.05
		var s := step * 0.75 + i * 2.5
		var up := maxf(0.0, sin(s)) * run
		for n in 3:
			var g: Node3D = bones[i][n]
			g.rotation.x = q[o + n] + w + up * [0.55, -0.25, 0.10][n]
			if n == 0:
				g.rotation.y = -ROOT[i][3] * (0.75 if i == 4 else 0.55) * q[5] + cos(s) * 0.16 * run
	iris.position = Vector3(sin(seedt * 1.3) * 0.10, 0, -0.10 + sin(seedt * 0.9) * 0.06)
