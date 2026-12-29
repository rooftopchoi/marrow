class_name Fx
extends Node3D
## Everything that moves for a moment: ink, bone white and one colour. Nothing glows or fades, but a hard blow lights the street.
class Pool:
	var mm: MultiMesh
	var mat: ShaderMaterial
	var i := 0
	var cap := 0

const ZONES := [3, 4, 5, 9, 11, 12, 13]  # what is about to hurt; see ground.gdshader
var now := 1.0
var spk: Pool
var puf: Pool
var chk: Pool
var live: Array = []        # [node, t, life, grow, basis]
var spikes: Array = []
var stains: Array = []
var mats := {}
var spare := {}             # used materials, by name, for the next one
var arcs := {}
var plane := PlaneMesh.new()
var cyl := CylinderMesh.new()
var wind: MultiMeshInstance3D
var star_t := 0.0
var star_n := 0
var falls: Array = []

func _mat(n: String) -> ShaderMaterial:
	if not mats.has(n):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/%s.gdshader" % ("ground" if n == "mark" else n))
		m.render_priority = {"ground": 20, "mark": -10}.get(n, 0)
		if not n.begins_with("p_") and n != "wind":
			m.set_shader_parameter("noise_t", Art.noise)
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
	chk = _pool("p_chunk", _chip(), 500)
	plane.size = Vector2(2, 2)
	cyl.top_radius = 1.0
	cyl.bottom_radius = 1.0
	cyl.height = 1.0
	cyl.cap_top = false
	cyl.cap_bottom = false
	cyl.radial_segments = 20
	cyl.rings = 1
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = 60
	mm.custom_aabb = AABB(Vector3(-60, -5, -60), Vector3(120, 60, 120))
	for i in 60:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(randf(), randf(), randf(), randf()))
	wind = MultiMeshInstance3D.new()
	wind.multimesh = mm
	wind.material_override = _mat("wind")
	wind.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wind)

## A splinter of bone.
func _chip() -> Mesh:
	var k := Kit.new()
	k.mat(Color.WHITE, 0, 1).box(Vector3.ZERO, Vector3(0.62, 0.5, 0.95), 0.10, Vector2(0.7, 0.85))
	return k.mesh(null)

func _emit(p: Pool, pos: Vector3, vel: Vector3, col: Color, s0: float, s1: float, life: float, drag := 0.0, grav := 0.0, stretch := 0.0) -> void:
	var i := p.i
	p.i = (i + 1) % p.cap
	p.mm.set_instance_transform(i, Transform3D(Basis(Vector3(s0, life, drag), Vector3(grav, stretch, s1), Vector3.BACK), pos))
	p.mm.set_instance_color(i, col)
	p.mm.set_instance_custom_data(i, Color(vel.x, vel.y, vel.z, now))

static func rdir() -> Vector3:
	return Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized()

func sparks(pos: Vector3, col: Color, count := 10, speed := 9.0, dir := Vector3.UP, spread := 1.0, size := 0.06, life := 0.4) -> void:
	for i in ceili(count * 0.25):
		var v := (dir + rdir() * spread).normalized() * speed * randf_range(0.35, 1.25)
		_emit(spk, pos, v, col, size * randf_range(1.5, 2.6), 0.03, life * randf_range(0.5, 1.2), 3.0, 16.0, 0.045)

## Where a blow lands: a white star in black splinters. One swing through a crowd shows a few, not one per foe.
func star(pos: Vector3, col: Color, r := 1.0) -> void:
	if now - star_t > 0.07:
		star_t = now
		star_n = 0
	star_n += 1
	if star_n > 4:
		return
	r *= 1.30 - 0.14 * star_n
	light(pos, 3.4 + r * 2.0)
	var b := G.cam.global_basis
	_holy(3, Transform3D(Basis(b.x, b.z, -b.y) * Basis(Vector3.UP, randf() * TAU) * Basis.from_scale(Vector3.ONE * r), pos + b.z * 0.9), col, 0.14 + 0.04 * r)

## Smoke, thrown outwards.
func puffs(pos: Vector3, col: Color, count := 5, size := 1.0, life := 0.6, speed := 2.0) -> void:
	for i in count:
		var o := rdir()
		_emit(puf, pos + o * size * 0.25, Vector3(o.x * speed, absf(o.y) * speed * 0.9 + 0.5, o.z * speed), col, size * randf_range(0.6, 1.0), size * randf_range(1.0, 1.5), life * randf_range(0.7, 1.2), 3.0, -1.0)

## Bone dust kicked up from the ground.
func dust(pos: Vector3, count := 3, size := 0.5, col := Pal.DUST) -> void:
	for i in ceili(count * 0.7):
		var o := rdir()
		_emit(puf, pos + Vector3(o.x * 0.2, 0.1, o.z * 0.2), Vector3(o.x * 1.8, randf_range(0.3, 1.0), o.z * 1.8), col, size * 0.6, size * 1.2, randf_range(0.35, 0.6), 3.0)

func chunks(pos: Vector3, col: Color, count := 6, speed := 6.0, size := 0.15) -> void:
	for i in count:
		var o := (rdir() * 0.9 + Vector3.UP).normalized()
		_emit(chk, pos, Vector3(o.x, absf(o.y) + 0.3, o.z) * speed * randf_range(0.4, 1.1), col, size * randf_range(0.5, 1.5), 0, randf_range(1.0, 2.4), 0, 20.0)

func inward(pos: Vector3, col: Color, count := 12, radius := 3.0, life := 0.35) -> void:
	for i in count:
		var o := rdir()
		_emit(spk, pos + o * radius, -o * radius / life, col, 0.13, 0.08, life, 0, 0, 0.05)

## Every effect has a material of its own, and hands it on when it is over. (Instance uniforms would be simpler, see Rig.param.)
func paint(n: String) -> ShaderMaterial:
	return spare[n].pop_back() if spare.get(n, []).size() else _mat(n).duplicate()

static func put(m: MeshInstance3D, n: String, v: Variant) -> void:
	(m.material_override as ShaderMaterial).set_shader_parameter(n, v)

func _shape(mesh: Mesh, mat: String, xf: Transform3D, col: Color, life: float, grow := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = paint(mat)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.global_transform = xf
	put(m, "tint", Vector4(col.r, col.g, col.b, col.a))
	put(m, "prog", 0.0)
	if mat == "slash":
		put(m, "fly", 0.0)
	live.append([m, 0.0, life, grow, xf.basis, mat])
	return m

func ground(kind: int, pos: Vector3, r: float, col: Color, life: float, yaw := 0.0, arg := 0.0, len2 := 0.0) -> MeshInstance3D:
	var y := 0.05 if kind == 13 else 0.03 + randf() * 0.02 + (0.03 if kind in ZONES else 0.0)
	var b := Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(r, 1, len2 if len2 > 0 else r))
	# danger zones live on "ground", which draws after everything else; our own marks go under them
	var m := _shape(plane, "ground" if kind in ZONES or kind == 7 else "mark", Transform3D(b, Vector3(pos.x, y, pos.z)), Color(col, randf()), life)
	put(m, "kind", kind)
	put(m, "arg", arg)
	return m

## A blow is also a lamp, for a moment.
func light(pos: Vector3, r: float, life := 0.2) -> void:
	if G.room:
		G.room.flash(pos, r, life)

func ring(pos: Vector3, col: Color, r := 3.0, life := 0.4) -> void:
	ground(0, pos, r, col, life, 0.0, minf(1.0, 3.2 / r))

func crack(pos: Vector3, col: Color, r := 2.0, life := 2.6) -> void:
	ground(1, pos, r, col, life * 0.25)

func puddle(pos: Vector3, r: float, col := Pal.DRY) -> void:
	var m := ground(6, pos, r * 0.8, col, 1e9, randf() * TAU)
	stains.append(m)
	if stains.size() > 70:
		var o = stains.pop_front()
		if is_instance_valid(o):
			o.queue_free()

## Nobody here has any blood left. What comes out is ink.
func spill(pos: Vector3, dir: Vector3, n := 8, force := 1.0) -> void:
	for i in ceili(n * 0.2):
		var v := (dir + rdir() * 0.8 + Vector3.UP * 0.5) * randf_range(2, 7) * force
		_emit(spk, pos, v, Pal.INK if i % 3 else Pal.CREAM, randf_range(0.12, 0.24), 0.08, randf_range(0.35, 0.7), 1.0, 18.0, 0.02)
	if n > 6:
		chunks(pos, Pal.STONE, 2, 5.0 * force, 0.14)
	if randf() < 0.4:
		puddle(G.flat(pos) + dir * randf_range(0.2, 1.4) * force, randf_range(0.35, 0.8))

func shatter(pos: Vector3, r := 1.0) -> void:
	chunks(pos, Pal.BONE, int(8 * r), 8.0, 0.24 * r)
	chunks(pos, Pal.WAX, int(4 * r), 7.0, 0.17 * r)
	chunks(pos, Pal.CLOTH[randi() % 4], int(4 * r), 7.0, 0.20 * r)
	chunks(pos, Pal.PULP, int(2 * r), 7.0, 0.16 * r)
	puffs(pos, Pal.INK, int(3 * r), 0.6 * r, 0.35, 2.5)
	spill(pos, Vector3.UP * 0.6, int(14 * r), 1.3)
	puddle(G.flat(pos), 1.2 * r)

## The lights go out for three seconds, except round these places. The danger drawing asks where they are.
func vigil(at: Array, r: float) -> void:
	G.room.hush(at, r, 3.0)
	var v := PackedVector4Array()
	for p: Vector3 in at:
		v.append(Vector4(p.x, p.z, r, 0))
	_mat("ground").set_shader_parameter("safe", v)
	spare.erase("ground")
	for e in live:
		if is_instance_valid(e[0]) and e[5] == "ground":
			put(e[0], "safe", v)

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

## A cut that flies. Whoever sends it moves the node; it wears thin at the end of its life. r: half its width.
func crescent(pos: Vector3, yaw: float, col: Color, r: float, life: float, flip := false) -> MeshInstance3D:
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, 0.16 if not flip else PI - 0.16)
	var m := _shape(_arc_mesh(150, 0.42), "slash", Transform3D(b * Basis.from_scale(Vector3.ONE * r), pos + Vector3(0, 0.75, 0)), col, life)
	put(m, "fly", 1.0)
	return m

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

## The lantern thrown open, standing upright.
func halo(pos: Vector3, yaw: float, col: Color, r := 1.8, life := 0.32) -> void:
	light(pos, 7.0, life)
	_holy(0, Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI * 0.30) * Basis.from_scale(Vector3(r, 1, r) * 1.65), pos + G.cam.global_basis.z * 1.5), col, life)

## The hammer going round at waist height. The caller moves it.
func whirl(pos: Vector3, col: Color, r: float, life: float) -> MeshInstance3D:
	return _holy(1, Transform3D(Basis.from_scale(Vector3(r, 1, r)), pos), col, life)

func _holy(kind: int, xf: Transform3D, col: Color, life: float) -> MeshInstance3D:
	var m := _shape(plane, "holy", xf, Color(col, randf()), life)
	put(m, "kind", kind)
	put(m, "arg", 0.0)
	return m

## A line scored in the ground from a to b.
func furrow(a: Vector3, b: Vector3, col: Color, r := 1.0, life := 1.8) -> void:
	ground(10, (a + b) * 0.5, r, col, life, G.yaw_of(b - a), 0.5, a.distance_to(b) * 0.5)

## A headstone that drops, stands, and sinks.
func fall(pos: Vector3, yaw: float, s: float, drop: float, life: float) -> void:
	var m := MeshInstance3D.new()
	m.mesh = Art.stone()
	add_child(m)
	m.rotation.y = yaw
	m.scale = Vector3.ONE * s
	m.position = pos + Vector3(0, 40, 0)
	falls.append([m, 0.0, drop, life, pos])

func beam(pos: Vector3, col: Color, r := 1.0, h := 20.0, life := 0.4) -> void:
	if r > 1.0:
		light(pos, 14.0, life)
	_shape(cyl, "beam", Transform3D(Basis.from_scale(Vector3(r, h, r)), pos + Vector3(0, h * 0.5, 0)), col, life)

## A ring of real candles.
func candles(pos: Vector3, life: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Art.vigil()
	add_child(m)
	m.position = pos
	m.rotation.y = randf() * TAU
	live.append([m, 0.0, life, 0.0, m.basis, ""])
	return m

## One heartbeat going out along the ground, open at `gap` (a yaw). The caller moves it with wave_at().
## Until it goes it is drawn scratched, like any danger that has not landed yet.
func wave(pos: Vector3, gap: float, life: float, gone := true) -> MeshInstance3D:
	var m := ground(12, pos, 1.0, Pal.DANGER, life, gap, 0.5)
	put(m, "tint", Vector4(1, 1, 1, 1.0 if gone else 0.0))
	return m

## Everywhere a heartbeat is about to go, and not the gap. It stays as it is until the ring has gone over it: arg is how far that is.
func flood(pos: Vector3, gap: float, life: float, r: float) -> MeshInstance3D:
	return ground(13, pos, r, Pal.DANGER, life, gap)

func wave_at(m: MeshInstance3D, r: float, wide: float) -> void:
	m.scale = Vector3(r, 1, r)
	put(m, "arg", clampf(1.0 - wide / r, 0.0, 1.0))

## Returns [node, age, life, place]. Whoever wants it gone early moves the age past the life.
func spike(pos: Vector3, yaw: float, s: float, life := 0.9) -> void:
	var m := MeshInstance3D.new()
	m.mesh = Art.spike()
	add_child(m)
	m.position = pos - Vector3(0, 2, 0)
	m.rotation = Vector3(randf_range(-0.2, 0.2), yaw + randf_range(-0.4, 0.4), randf_range(-0.2, 0.2))
	m.scale = Vector3.ONE * s
	spikes.append([m, 0.0, life, pos])

## A slab of the ground thrown up, leaning the way yaw points.
func heave(pos: Vector3, yaw: float, s: float, life := 0.7) -> void:
	var m := MeshInstance3D.new()
	m.mesh = Art.heave()
	add_child(m)
	m.position = pos - Vector3(0, 2, 0)
	m.rotation = Vector3(randf_range(-0.75, -0.45), yaw + randf_range(-0.25, 0.25), randf_range(-0.2, 0.2))
	m.scale = Vector3.ONE * s
	spikes.append([m, 0.0, life, pos])

func boom(pos: Vector3, r: float, col := Pal.HOT) -> void:
	var p := pos + Vector3(0, 0.4, 0)
	light(pos, r * 3.6, 0.35)
	puffs(p, Pal.DUST, 7, r * 0.75, 0.55, r * 1.7)
	star(p + Vector3(0, 0.3, 0), col, r * 0.85)
	sparks(p, col, 10, r * 6.0, Vector3.UP * 0.6, 1.0, 0.08, 0.5)
	chunks(p, Pal.STONE, 7, 8.0, 0.24)
	ring(pos, col, r * 1.35, 0.35)
	crack(pos, col, r * 1.0)

## A browser translates a shader when it is first drawn, and stands still for up to two seconds while it does. So everything a fight
## is going to need is drawn once behind the loading picture, too small to see.
func warm() -> void:
	var l := CanvasLayer.new()
	add_child(l)
	for n: String in ["mark", "ground", "slash", "holy", "beam"]:
		var m := MeshInstance3D.new()
		m.mesh = plane
		m.material_override = _mat(n)
		m.scale = Vector3.ONE * 0.001
		m.extra_cull_margin = 16000
		l.add_child(m)
	for n: String in ["altar", "held", "plate", "shock"]:
		var r := ColorRect.new()
		r.size = Vector2.ONE
		r.material = ShaderMaterial.new()
		r.material.shader = load("res://shaders/%s.gdshader" % n)
		l.add_child(r)
	for i in 4:
		await get_tree().process_frame
	l.queue_free()

func _process(dt: float) -> void:
	now += dt
	for p: Pool in [spk, puf, chk]:
		p.mat.set_shader_parameter("now", now)
	if G.cam:
		_mat("wind").set_shader_parameter("center", G.main.focus)
		_mat("wind").set_shader_parameter("hero", G.hero.position)
	for i in range(live.size() - 1, -1, -1):
		var e: Array = live[i]
		if not is_instance_valid(e[0]):
			live.remove_at(i)
			continue
		if e[2] > 1e8:
			if e[1] < 1.0:
				e[1] += dt
				put(e[0], "prog", e[1])
			else:
				live.remove_at(i)
			continue
		e[1] += dt
		var p: float = e[1] / e[2]
		if p >= 1.0:
			if e[5] != "":
				spare.get_or_add(e[5], []).append(e[0].material_override)
			e[0].queue_free()
			live.remove_at(i)
			continue
		if e[5] != "":
			put(e[0], "prog", p)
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
