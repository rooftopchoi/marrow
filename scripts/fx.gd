class_name Fx
extends Node3D
## Sprite-style VFX: hard edges and flat colour bands, no soft gradients.
class Pool:
	var mm: MultiMesh
	var mat: ShaderMaterial
	var i := 0
	var cap := 0

var now := 1.0
var spk: Pool
var puf: Pool
var chk: Pool
var live: Array = []        # [node, t, life, grow, basis]
var spikes: Array = []
var stains: Array = []
var mats := {}
var lights: Array[OmniLight3D] = []
var li := 0
var arcs := {}
var plane := PlaneMesh.new()
var cyl := CylinderMesh.new()
var rain: MultiMeshInstance3D
var star_t := 0.0
var star_n := 0
var falls: Array = []

func _mat(n: String) -> ShaderMaterial:
	if not mats.has(n):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/%s.gdshader" % ("ground" if n == "mark" else n))
		m.render_priority = {"ground": 20, "mark": -10}.get(n, 0)
		if n != "p_spark" and n != "p_chunk" and n != "rain":
			m.set_shader_parameter("noise_t", Art.noise)
		if n in ["ground", "mark"]:
			m.set_shader_parameter("cells_t", Art.cells)
		mats[n] = m
	return mats[n]

func _pool(sh: String, mesh: Mesh, cap: int) -> Pool:
	var p := Pool.new()
	p.mat = _mat(sh)
	p.cap = cap
	p.mm = MultiMesh.new()
	p.mm.transform_format = MultiMesh.TRANSFORM_3D
	p.mm.use_colors = true
	p.mm.use_custom_data = true
	p.mm.mesh = mesh
	p.mm.instance_count = cap
	p.mm.custom_aabb = AABB(Vector3(-60, -5, -60), Vector3(120, 60, 120))
	for i in cap:
		p.mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO))
		p.mm.set_instance_custom_data(i, Color(0, 0, 0, -99))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = p.mm
	mi.material_override = p.mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return p

func _ready() -> void:
	var q := QuadMesh.new()
	puf = _pool("p_puff", q, 500)
	spk = _pool("p_spark", q, 2200)
	var bx := BoxMesh.new()
	chk = _pool("p_chunk", bx, 500)
	plane.size = Vector2(2, 2)
	cyl.top_radius = 1.0
	cyl.bottom_radius = 1.0
	cyl.height = 1.0
	cyl.cap_top = false
	cyl.cap_bottom = false
	cyl.radial_segments = 20
	cyl.rings = 1
	for i in 7:
		var l := OmniLight3D.new()
		l.visible = false
		l.omni_attenuation = 0.8
		add_child(l)
		lights.append(l)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = 420
	mm.custom_aabb = AABB(Vector3(-60, -5, -60), Vector3(120, 60, 120))
	for i in 420:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(randf(), randf(), randf(), randf()))
	rain = MultiMeshInstance3D.new()
	rain.multimesh = mm
	rain.material_override = _mat("rain")
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)

func weather(embers: bool) -> void:
	rain.multimesh.visible_instance_count = 110 if embers else 420
	_mat("rain").set_shader_parameter("embers", 1.0 if embers else 0.0)

func _emit(p: Pool, pos: Vector3, vel: Vector3, col: Color, s0: float, s1: float, life: float, drag := 0.0, grav := 0.0, stretch := 0.0) -> void:
	var i := p.i
	p.i = (i + 1) % p.cap
	p.mm.set_instance_transform(i, Transform3D(Basis(Vector3(s0, life, drag), Vector3(grav, stretch, s1), Vector3.BACK), pos))
	p.mm.set_instance_color(i, col)
	p.mm.set_instance_custom_data(i, Color(vel.x, vel.y, vel.z, now))

static func rdir() -> Vector3:
	return Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized()

func sparks(pos: Vector3, col: Color, count := 10, speed := 9.0, dir := Vector3.UP, spread := 1.0, size := 0.06, life := 0.4) -> void:
	for i in count:
		var v := (dir + rdir() * spread).normalized() * speed * randf_range(0.35, 1.25)
		_emit(spk, pos, v, col, size * randf_range(0.7, 1.4), 0.02, life * randf_range(0.5, 1.2), 3.0, 16.0, 0.04)

func star(pos: Vector3, col: Color, r := 1.0) -> void:
	# impact flash: a fat dot plus radial needles, like an arcade hit-spark.
	# One swing through a crowd shows a few, not one per foe.
	if now - star_t > 0.07:
		star_t = now
		star_n = 0
	star_n += 1
	if star_n > 4:
		return
	r *= 1.0 - 0.13 * star_n
	_emit(spk, pos, Vector3.ZERO, Color(1.4, 1.35, 1.2), r * 0.75, r * 0.2, 0.09)
	for i in 7:
		var a := i * TAU / 7.0 + randf() * 0.5
		var d: Vector3 = G.cam.global_basis.x * cos(a) + G.cam.global_basis.y * sin(a)
		_emit(spk, pos + d * r * 0.2, d * r * randf_range(5, 10), col, 0.09 * r, 0.03, 0.13, 6.0, 0, 0.09)

func fire(pos: Vector3, col: Color, count := 5, size := 1.0, life := 0.6, speed := 2.0) -> void:
	for i in count:
		var o := rdir()
		_emit(puf, pos + o * size * 0.25, Vector3(o.x * speed, absf(o.y) * speed * 0.9 + 0.5, o.z * speed), Color(col, 1.0), size * randf_range(0.6, 1.0), size * randf_range(1.2, 1.9), life * randf_range(0.7, 1.2), 3.0, -1.0)

func flame(pos: Vector3, size: float) -> void:
	_emit(puf, pos + Vector3(randf_range(-0.12, 0.12), 0, randf_range(-0.12, 0.12)), Vector3(0, randf_range(1.2, 2.2), 0), Color(0.95, 0.32, 0.05, 1), size, size * 0.4, randf_range(0.35, 0.6), 0.5)
	if randf() < 0.3:
		_emit(spk, pos, Vector3(randf_range(-0.6, 0.6), randf_range(2, 4), randf_range(-0.6, 0.6)), Color(1.2, 0.6, 0.1), 0.05, 0.03, 0.9, 0.8, -0.5)

func dust(pos: Vector3, count := 3, size := 0.5, col := Color(0.12, 0.11, 0.14)) -> void:
	for i in count:
		var o := rdir()
		_emit(puf, pos + Vector3(o.x * 0.2, 0.1, o.z * 0.2), Vector3(o.x * 1.8, randf_range(0.3, 1.0), o.z * 1.8), Color(col, 0.0), size * 0.6, size * 1.5, randf_range(0.35, 0.6), 3.0)

func chunks(pos: Vector3, col: Color, count := 6, speed := 6.0, size := 0.15) -> void:
	for i in count:
		var o := (rdir() * 0.9 + Vector3.UP).normalized()
		_emit(chk, pos, Vector3(o.x, absf(o.y) + 0.3, o.z) * speed * randf_range(0.4, 1.1), col, size * randf_range(0.5, 1.5), 0, randf_range(1.0, 2.4), 0, 20.0)

func inward(pos: Vector3, col: Color, count := 12, radius := 3.0, life := 0.35) -> void:
	for i in count:
		var o := rdir()
		_emit(spk, pos + o * radius, -o * radius / life, col, 0.07, 0.04, life, 0, 0, 0.05)

func _shape(mesh: Mesh, mat: String, xf: Transform3D, col: Color, life: float, grow := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = _mat(mat)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.global_transform = xf
	m.set_instance_shader_parameter("tint", Vector4(col.r, col.g, col.b, col.a))
	m.set_instance_shader_parameter("prog", 0.0)
	live.append([m, 0.0, life, grow, xf.basis])
	return m

func ground(kind: int, pos: Vector3, r: float, col: Color, life: float, yaw := 0.0, arg := 0.0, len2 := 0.0) -> MeshInstance3D:
	var y := 0.03 + randf() * 0.02 + (0.03 if kind in [3, 4, 5, 9] else 0.0)
	var b := Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(r, 1, len2 if len2 > 0 else r))
	# danger zones live on "ground", which draws after everything else; our own marks go under them
	var m := _shape(plane, "ground" if kind in [3, 4, 5, 7, 9] else "mark", Transform3D(b, Vector3(pos.x, y, pos.z)), Color(col, randf()), life)
	m.set_instance_shader_parameter("kind", kind)
	m.set_instance_shader_parameter("arg", arg)
	return m

func ring(pos: Vector3, col: Color, r := 3.0, life := 0.4) -> void:
	ground(0, pos, r, col, life, 0.0, minf(1.0, 3.2 / r))

func crack(pos: Vector3, col: Color, r := 2.0, life := 2.6) -> void:
	ground(1, pos, r, col, life)

func stain(pos: Vector3, r: float, col := Color(0.20, 0.010, 0.018)) -> void:
	var m := ground(6, pos, r, col, 1e9, randf() * TAU)
	stains.append(m)
	if stains.size() > 70:
		var o = stains.pop_front()
		if is_instance_valid(o):
			o.queue_free()

func blood(pos: Vector3, dir: Vector3, n := 8, force := 1.0) -> void:
	for i in n:
		var v := (dir + rdir() * 0.8 + Vector3.UP * 0.5) * randf_range(2, 7) * force
		_emit(spk, pos, v, Color(0.50, 0.012, 0.03), randf_range(0.05, 0.13), 0.05, randf_range(0.35, 0.7), 1.0, 18.0, 0.03)
	if randf() < 0.5:
		stain(G.flat(pos) + dir * randf_range(0.2, 1.4) * force, randf_range(0.35, 0.9))

func gib(pos: Vector3, r := 1.0) -> void:
	chunks(pos, Color(0.32, 0.02, 0.03, 0.2), int(9 * r), 8.0, 0.15 * r)
	chunks(pos, Color(0.55, 0.47, 0.36, 0.1), int(5 * r), 7.0, 0.11 * r)
	for i in int(5 * r):
		var o := rdir()
		_emit(puf, pos + o * 0.2, o * 2.5, Color(0.34, 0.012, 0.025, 0.0), 0.5 * r, 1.1 * r, randf_range(0.2, 0.4), 4.0)
	blood(pos, Vector3.UP * 0.6, int(16 * r), 1.3)
	stain(G.flat(pos), 1.3 * r)

func _arc_mesh(deg: int, inner: float) -> ArrayMesh:
	var key := "%d_%.2f" % [deg, inner]
	if arcs.has(key):
		return arcs[key]
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var steps := maxi(8, deg / 9)
	for i in steps + 1:
		var f := float(i) / steps
		var a := deg_to_rad(deg * 0.5 - deg * f) # right to left
		var d := Vector3(sin(a), 0, -cos(a))
		var pinch := pow(absf(f * 2.0 - 1.0), 2.5) if deg < 300 else 0.0
		v.append(d * lerpf(inner, 0.95, pinch))
		v.append(d)
		uv.append(Vector2(f, 0))
		uv.append(Vector2(f, 1))
		if i < steps:
			var b := i * 2
			idx.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	arcs[key] = m
	return m

func slash(pos: Vector3, yaw: float, col: Color, r := 2.5, deg := 180, life := 0.22, tilt := 0.0, inner := 0.45, flip := false) -> void:
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, tilt + (PI if flip else 0.0))
	_shape(_arc_mesh(deg, inner), "slash", Transform3D(b * Basis.from_scale(Vector3.ONE * r), pos), col, life, 0.10)

## Vertical crescent, for overhead chops.
func chop(pos: Vector3, yaw: float, col: Color, r := 2.4, life := 0.24) -> void:
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, PI * 0.5)
	_shape(_arc_mesh(190, 0.5), "slash", Transform3D(b * Basis.from_scale(Vector3.ONE * r), pos), col, life, 0.08)

## One straight tear from a to b, `w` metres to each side.
func rip(a: Vector3, b: Vector3, col: Color, w := 0.9, life := 0.3) -> void:
	var d := b - a
	if d.length() < 0.1:
		return
	var z := -d.normalized()
	var side := (G.cam.global_basis.z if absf(z.y) > 0.3 else Vector3.UP).cross(z).normalized()
	_holy(2, Transform3D(Basis(side * w, z.cross(side), z * d.length() * 0.5), (a + b) * 0.5), col, life)

## A short tear across a foe, facing the camera.
func cut(pos: Vector3, col: Color, l := 1.4, life := 0.22) -> void:
	var a := randf_range(-0.9, 0.9) + (PI if randf() < 0.5 else 0.0)
	var b := G.cam.global_basis
	var d := (b.x * cos(a) + b.y * sin(a)) * l
	_holy(2, Transform3D(Basis(b.z.cross(-d.normalized()) * l * 0.20, b.z, -d), pos + b.z * 0.8), col, life)

## A halo of nails stamped forward, standing upright.
func halo(pos: Vector3, yaw: float, col: Color, r := 1.8, life := 0.32) -> void:
	_holy(0, Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI * 0.36) * Basis.from_scale(Vector3(r, 1, r)), pos), col, life)

## A spinning saw at waist height. The caller moves it.
func saw(pos: Vector3, col: Color, r: float, life: float) -> MeshInstance3D:
	return _holy(1, Transform3D(Basis.from_scale(Vector3(r, 1, r)), pos), col, life)

func _holy(kind: int, xf: Transform3D, col: Color, life: float) -> MeshInstance3D:
	var m := _shape(plane, "holy", xf, Color(col, randf()), life)
	m.set_instance_shader_parameter("kind", kind)
	m.set_instance_shader_parameter("arg", 0.0)
	return m

## A molten line in the ground from a to b that cools to a scar.
func furrow(a: Vector3, b: Vector3, col: Color, r := 1.0, life := 1.8) -> void:
	ground(10, (a + b) * 0.5, r, col, life, G.yaw_of(b - a), 0.5, a.distance_to(b) * 0.5)

## A great sword that drops point first, stands, and sinks.
func fall(pos: Vector3, yaw: float, s: float, drop: float, life: float) -> void:
	var m := MeshInstance3D.new()
	m.mesh = Art.great_sword()
	add_child(m)
	m.rotation.y = yaw
	m.scale = Vector3.ONE * s
	m.position = pos + Vector3(0, 40, 0)
	falls.append([m, 0.0, drop, life, pos])

func beam(pos: Vector3, col: Color, r := 1.0, h := 20.0, life := 0.4) -> void:
	_shape(cyl, "beam", Transform3D(Basis.from_scale(Vector3(r, h, r)), pos + Vector3(0, h * 0.5, 0)), col, life)

func spike(pos: Vector3, yaw: float, s: float, life := 0.9) -> void:
	var m := MeshInstance3D.new()
	m.mesh = Art.spike()
	add_child(m)
	m.position = pos - Vector3(0, 2, 0)
	m.rotation = Vector3(randf_range(-0.2, 0.2), yaw + randf_range(-0.4, 0.4), randf_range(-0.2, 0.2))
	m.scale = Vector3.ONE * s
	spikes.append([m, 0.0, life, pos])

func ghost(src: Node3D, col: Color, life := 0.22) -> void:
	pass

func light(pos: Vector3, col: Color, e := 4.0, r := 6.0, life := 0.2) -> void:
	var l := lights[li]
	li = (li + 1) % lights.size()
	l.position = pos
	l.light_color = col
	l.omni_range = r
	l.visible = true
	l.set_meta("e", e)
	l.set_meta("t", 1.0)
	l.set_meta("s", 1.0 / life)

func boom(pos: Vector3, r: float, col := Color(0.95, 0.30, 0.04)) -> void:
	var p := pos + Vector3(0, 0.4, 0)
	fire(p, col, 9, r * 0.85, 0.62, r * 1.7)
	sparks(p, Color(1.3, 0.8, 0.2), 16, r * 7.0, Vector3.UP * 0.6, 1.0, 0.08, 0.5)
	chunks(p, Color(0.10, 0.085, 0.11, 0.0), 8, 8.0, 0.18)
	ring(pos, Color(col.r * 1.2, col.g * 1.4, col.b), r * 1.35, 0.35)
	crack(pos, col * 1.2, r * 1.0)
	light(p + Vector3(0, 0.8, 0), col, 6.0, r * 2.8, 0.25)

func _process(dt: float) -> void:
	now += dt
	for p: Pool in [spk, puf, chk]:
		p.mat.set_shader_parameter("now", now)
	if G.cam:
		_mat("rain").set_shader_parameter("center", G.main.focus)
	for i in range(live.size() - 1, -1, -1):
		var e: Array = live[i]
		if not is_instance_valid(e[0]):
			live.remove_at(i)
			continue
		if e[2] > 1e8:
			if e[1] < 1.0:
				e[1] += dt
				e[0].set_instance_shader_parameter("prog", e[1])
			else:
				live.remove_at(i)
			continue
		e[1] += dt
		var p: float = e[1] / e[2]
		if p >= 1.0:
			e[0].queue_free()
			live.remove_at(i)
			continue
		e[0].set_instance_shader_parameter("prog", p)
		if e[3] > 0.0:
			e[0].basis = e[4] * Basis.from_scale(Vector3.ONE * (1.0 + e[3] * p))
	for i in range(spikes.size() - 1, -1, -1):
		var s: Array = spikes[i]
		s[1] += dt
		var up := minf(s[1] / 0.07, 1.0)
		var down := clampf((s[1] - s[2]) / 0.2, 0, 1)
		s[0].position = s[3] + Vector3(0, -2.0 * (1.0 - up) - 2.4 * down * down, 0)
		if down >= 1.0:
			s[0].queue_free()
			spikes.remove_at(i)
	for i in range(falls.size() - 1, -1, -1):
		var f: Array = falls[i]
		f[1] += dt
		var k := minf(f[1] / f[2], 1.0)
		var sink := clampf((f[1] - f[2] - f[3]) / 0.35, 0, 1)
		f[0].position = f[4] + Vector3(0, 15.0 * (1.0 - k * k) - 9.0 * sink * sink, 0)
		if sink >= 1.0:
			f[0].queue_free()
			falls.remove_at(i)
	for l in lights:
		if l.visible:
			var t: float = l.get_meta("t") - dt * l.get_meta("s")
			l.set_meta("t", t)
			l.light_energy = l.get_meta("e") * maxf(t, 0)
			l.visible = t > 0

func clear() -> void:
	for e in live:
		if is_instance_valid(e[0]):
			e[0].queue_free()
	for s in stains:
		if is_instance_valid(s):
			s.queue_free()
	for f in falls:
		f[0].queue_free()
	falls.clear()
	live.clear()
	stains.clear()
