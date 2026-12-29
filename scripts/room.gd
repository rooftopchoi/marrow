class_name Room
extends Node3D
## The places, and the light in them. Nothing in the town can be seen until a lamp reaches it, and a lamp wakes when
## the digger comes near and stays awake. SOLIDS is part of the rules (where nobody can walk), so scenery is built to
## fit it and never the other way round.
const R := 9.5
const SOLIDS := {
	"street": [[-7.0772, -5.4332, 0.95], [-6.4, -6.3, 0.95], [-5.7228, -7.1668, 0.95], [3.8, -7.6, 0.45], [-7.9, 4.6, 0.45], [7.6, -6.2, 0.95],
		[-1.5727, -8.5872, 0.3304], [-3.0430, -8.4913, 0.4783], [-7.8039, -1.7556, 0.3375], [-3.0956, -8.58, 0.4685]],
	"square": [[6.6673, -6.9339, 0.95], [5.6, -7.2, 0.95], [4.5327, -7.4661, 0.95], [-7.4, -4.6, 0.45], [-1.0, -8.0, 0.45], [-6.7, 6.8, 0.95],
		[-7.858, 2.5245, 0.4212], [5.9372, -8.234, 0.3456]],
	"jaw": [[-8.0, -8.0, 0.9], [-8.3, 5.8, 0.9], [6.2, -8.3, 0.9], [-8.1, -4.6, 0.75], [-8.1, -3.0, 0.75], [-8.1, -1.4, 0.75],
		[-4.6, -8.2, 0.75], [-2.8, -8.2, 0.75], [-1.0, -8.2, 0.75]],
	"gullet": [[-7.6, -7.6, 1.75], [-2.2, -8.4, 0.45], [-8.4, -1.6, 0.45], [2.6, -8.3, 0.85], [-8.3, 3.0, 0.85], [7.4, -7.0, 0.95], [-7.0, 7.6, 0.95]],
	"heart": [],               # the heart brings its own
	"yard": [[-7.0790, -5.0943, 0.34], [-5.0943, -7.0790, 0.34], [-7.8149, -5.0090, 0.44], [-5.0090, -7.8149, 0.44], [-8.5530, -5.1182, 0.44], [-5.1182, -8.5530, 0.44],
		[-9.8995, -4.6669, 1.0], [-4.6669, -9.8995, 1.0], [-6.9296, -0.4243, 0.45], [-0.4243, -6.9296, 0.45], [-7.9196, -3.2527, 0.55], [-3.2527, -7.9196, 0.55]],
	# the hollow tooth; the counter and who stands behind it; four lamps; the fire and the two at it, and one by himself
	"town": [[-4.525, -4.525, 2.5], [-6.081, 3.394, 0.62], [-5.445, 2.758, 0.62], [-4.808, 2.121, 0.62], [-6.152, 2.051, 0.85],
		[-5.374, -0.849, 0.3], [-0.849, -5.374, 0.3], [-5.091, 7.920, 0.3], [7.920, -5.091, 0.3],
		[2.263, -5.374, 0.55], [2.687, -6.505, 0.4], [1.131, -5.940, 0.4], [-7.071, -0.849, 0.4], [-6.930, 1.273, 0.9],
		[1.768, 8.839, 0.3], [8.839, 1.768, 0.3]],
	"title": [],
}
const MOUTH := 10.2               # how far away from the middle of the yard the open mouth is, straight up the screen
const GATE := [Vector3(-6.2933, 0, -6.2933), 0.95]   # nobody walks in while the teeth are shut
const MAX := 16                   # lamps the shaders know about
const NEAR := 9.6                 # how close the digger must be to wake one
const SEE := 1.3                  # how much further everything shines, the lantern too, than the reach it was built with
const INK := Pal.INK
const BONE := Pal.BONE
const BON2 := Pal.BON2
const ROOF := Pal.ROOF
const WOOD := Pal.WOOD
const IRON := Pal.IRON
const FLAME := Pal.FLAME
var theme := "street"
var rng := RandomNumberGenerator.new()
var solids: Array = []     # [Vector3, radius]
var k: Kit
var see := SEE             # 1.0 where the light belongs to a picture: the title and the opening
var lamps: Array = []      # [position, reach, lit 0..1, flame mesh or null, awake]
var flashes: Array = []    # [position, reach, age, life]
var vigils: Array = []     # the only lights left while the big lamps are out
var hush_t := 0.0
var hush_k := 0.0
var t := 0.0
var all := false
var maw: Node3D            # the head in the yard: all of it but the lower jaw
var maw_to := 0.0          # how high it is going
var figures: Array[Rig] = []  # those who stand in the title picture, breathing

func build(th: String, sd: int) -> void:
	theme = th
	if th == "title":
		see = 1.0
	rng.seed = sd * 77 + 31
	for s: Array in SOLIDS[th]:
		solids.append([Vector3(s[0], 0, s[1]), s[2]])
	Art.ground.set_shader_parameter("mode", {"street": 0, "square": 1, "jaw": 2, "title": 3, "gullet": 4, "heart": 5, "yard": 1, "town": 6}[th])
	still(not th in ["title", "town"])
	_sun()
	k = Kit.new()
	if th == "title":
		_title()
		flood()
	else:
		var f := Kit.new()
		f.mat(Color.WHITE, 0, 1).poly([Vector3(-34, 0, -34), Vector3(34, 0, -34), Vector3(34, 0, 34), Vector3(-34, 0, 34)], Vector3.UP, Color.WHITE)
		_mi(f.mesh(Art.ground))
		call("_" + th)
		_litter()
	_mi(Kit.smooth(k.mesh(Art.scene), 42.0))
	_process(0.0)

## The quiet ground: a place to fight in is dark and flat, so that only what moves, what is red and what is blue stands out.
## The town and the opening keep their warm floor.
func still(on: bool) -> void:
	for m: ShaderMaterial in [Art.scene, Art.ground, Art.toon]:
		m.set_shader_parameter("quiet", 1.0 if on else 0.0)
	if G.hero and is_instance_valid(G.hero):
		G.hero.rig.param("quiet", 1.0 if on else 0.0) # he has paint of his own, and outlives the room

func _mi(m: Mesh, p := Vector3.ZERO, yaw := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.position = p
	mi.rotation.y = yaw
	add_child(mi)
	return mi

func _sun() -> void: # there is no sun: this one light only decides which side of things is black
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 112, 0) if theme != "title" else Vector3(-40, 96, 0)
	sun.light_energy = 1.0 # a lit surface shows exactly its own colour
	sun.shadow_enabled = true
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		sun.shadow_bias = 0.35 # the normals point at the sun there (see lamp.gdshaderinc), so the other bias does nothing
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 62
	add_child(sun)
	for m: ShaderMaterial in [Art.scene, Art.ground, Art.toon]:
		m.set_shader_parameter("sun", sun.basis.z)
	if G.hero and is_instance_valid(G.hero):
		G.hero.rig.param("sun", sun.basis.z)

# ------------------------------------------------------------------ light
## Every lamp at once.
func flood() -> void:
	all = true
	for l in lamps:
		l[4] = true
		l[2] = 1.0

## A blow lights the street for a moment.
func flash(p: Vector3, r: float, life := 0.22) -> void:
	flashes.append([p + Vector3(0, 0.8, 0), r, 0.0, life])
	if flashes.size() > 4:
		flashes.pop_front()

## Puts the lamps out for a while, all but these.
func hush(at: Array, r: float, secs: float) -> void:
	vigils = at.map(func(p: Vector3) -> Vector4: return Vector4(p.x, 1.2, p.z, r * 1.9))
	hush_t = secs

func wake() -> void:
	hush_t = 0.0

func _process(dt: float) -> void:
	t += dt
	for r in figures:
		r.update(dt, 0.0)
	if maw and maw.position.y != maw_to:
		var up := maw_to > 1.0
		maw.position.y = move_toward(maw.position.y, maw_to, dt * (2.1 if up else 15.0))
		maw.rotation.z = 0.006 * sin(t * 60.0) if up and maw.position.y != maw_to else 0.0
		if maw.position.y == maw_to:
			G.main.shake(0.35 if up else 0.9)
			G.sfx.play("clang" if up else "boom", -4.0)
	hush_t = maxf(0, hush_t - dt)
	hush_k = move_toward(hush_k, 1.0 if hush_t > 0 else 0.0, dt * 2.6)
	var hero: Vector3 = G.hero.position if G.hero and is_instance_valid(G.hero) and G.hero.is_inside_tree() else Vector3(0, -50, 0)
	var out := PackedVector4Array()
	if hero.y > -10.0:
		out.append(Vector4(hero.x + 0.3, 1.6, hero.z + 0.3, lerpf(6.6 * see, 5.4, hush_k) + 0.12 * sin(t * 7.0))) # lights out is as dark as ever
	else:
		out.append(Vector4(0.6, 2.0, 0.6, 7.6 + 0.10 * sin(t * 6.0)))                    # nobody to carry the lantern: the gallery hangs one up
	for v: Vector4 in vigils:
		if hush_k > 0.01:
			out.append(Vector4(v.x, v.y, v.z, v.w * hush_k))
	for f: Array in flashes:
		f[2] += dt
		out.append(Vector4(f[0].x, f[0].y, f[0].z, f[1] * (1.0 - pow(clampf(f[2] / f[3], 0, 1), 3.0))))
	flashes = flashes.filter(func(f): return f[2] < f[3])
	for i in lamps.size():
		var l: Array = lamps[i]
		var due: bool = G.flat(l[0] - hero).length() < NEAR if not theme in ["jaw", "heart"] else t > 0.9 + i * 0.22      # a boss's room lights itself for the occasion
		if not l[4] and due:
			l[4] = true
			if t > 1.0 and l[3]:
				G.fx.sparks(l[0], Pal.HOT, 9, 5.0, Vector3.UP, 1.0, 0.07, 0.5)
				G.sfx.play("glint", -20.0)
		l[2] = move_toward(l[2], 1.0 if l[4] else 0.0, dt * 2.2)
		if l[3]:
			l[3].visible = l[2] > 0.3 and hush_k < 0.6
		if l[2] > 0.01:
			var k_ := 1.0 - pow(1.0 - l[2], 3.0)                                        # leaps up, then settles
			out.append(Vector4(l[0].x, l[0].y, l[0].z, l[1] * see * k_ * (1.0 - 0.94 * hush_k) * (1.0 + 0.015 * sin(t * 6.0 + i * 2.1))))
	out.resize(MAX)
	for m: ShaderMaterial in [Art.scene, Art.ground, Art.pen]:
		m.set_shader_parameter("lamps", out)

func push_out(p: Vector3, r: float) -> Vector3:
	for s in solids:
		var o := G.flat(p - s[0])
		var m: float = s[1] + r
		if o.length() < m:
			p += (o.normalized() if o.length() > 0.01 else Vector3.RIGHT) * (m - o.length())
	return Vector3(clampf(p.x, -R + 0.4, R + 0.6), p.y, clampf(p.z, -R + 0.4, R + 0.6))

## Which way to walk from p to go d-wards: straight, or along the side of whatever is in the way.
func around(p: Vector3, d: Vector3, r: float) -> Vector3:
	var n := d.normalized()
	for s in solids:
		var o := G.flat(s[0] - p)
		if o.length() > s[1] + r + 0.12 or n.dot(o) <= 0:
			continue
		var i := o.normalized()
		var side := Vector3(-i.z, 0, i.x)
		n = side if n.dot(side) >= 0 else -side
	return n

func _light(p: Vector3, reach: float, awake := false) -> void:
	lamps.append([p, reach, 1.0 if awake else 0.0, null, awake])

# ------------------------------------------------------------------ things to build with
## Street lamp. The glass hangs on the side the viewer is on.
func _lamp(p: Vector3, reach := 6.8, awake := false, h := 2.6) -> void:
	k.at(p).mat(IRON, 0, 1).cyl(0.24, 0, 0.22, 8, 0.02).cyl(0.17, 0.2, 0.5, 8, 0.03)
	k.tube([Vector3(0, 0.4, 0), Vector3(0, h, 0)], [0.09, 0.065], 8)
	k.tube([Vector3(0, h - 0.1, 0), Vector3(0.05, h + 0.28, 0.05), Vector3(0.28, h + 0.38, 0.28), Vector3(0.46, h + 0.10, 0.46)], [0.05, 0.05, 0.05, 0.04], 6)
	k.ball(Vector3(0, h + 0.02, 0), 0.11, 9)
	var g := Vector3(0.46, h - 0.78, 0.46)
	k.at(p + g, Vector3(0, 45, 0))
	k.lathe([Vector2(0.29, 0.66), Vector2(0.15, 0.80), Vector2(0.0, 0.88)], 4, false)
	k.box(Vector3(0, 0.02, 0), Vector3(0.40, 0.08, 0.40), 0.0)
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		k.tube([Vector3(q.x * 0.17, 0.03, q.y * 0.17), Vector3(q.x * 0.21, 0.66, q.y * 0.21)], [0.025, 0.025], 4)
	k.home()
	var glass: Mesh = Art._once("glass", func() -> Mesh:
		var b := Kit.new()
		b.mat(FLAME, 0, 1, 1.0).box(Vector3(0, 0.35, 0), Vector3(0.33, 0.60, 0.33), 0.0, Vector2(1.2, 1.2))
		return b.mesh(Art.toon))
	var mi := _mi(glass, p + g, PI * 0.25)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = awake
	lamps.append([p + g + Vector3(0, 0.25, 0), reach, 1.0 if awake else 0.0, mi, awake])

## Candles somebody lit and did not come back for. A little light of its own if `reach` says so.
func _candles(p: Vector3, n: int, r: float, reach := 0.0, awake := false) -> void:
	for i in n:
		var a := i * 2.4
		var q := r * sqrt((i + 0.5) / n)
		Art.candle(k, p + Vector3(cos(a) * q, 0, sin(a) * q), rng.randf_range(0.14, 0.85) * (1.2 - 0.5 * q / maxf(r, 0.01)), 1.1)
	if reach > 0:
		_light(p + Vector3(0, 1.1, 0), reach, awake)

## A house cut out of a tooth. yaw 0 puts the door toward +Z.
func _house(p: Vector3, yaw: float, w: float, h: float, chimney := false, reach := 0.0) -> void:
	var c: Color = [BONE, Color("e2d0a8"), Color("f1e6cc")][rng.randi() % 3]
	k.at(p, Vector3(0, yaw, 0)).mat(c, 0, 1)
	k.rev([Vector2(w * 0.55, 0), Vector2(w * 0.47, h * 0.10), Vector2(w * 0.49, h * 0.5), Vector2(w * 0.56, h * 0.78), Vector2(w * 0.51, h * 0.95), Vector2(w * 0.3, h * 1.0), Vector2(0, h * 0.95)], 14, Kit.one(c))
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		k.blob(Vector3(q.x * w * 0.26, h * 0.95, q.y * w * 0.26), Vector3(w * 0.24, h * 0.17, w * 0.24), 12, 7)
	var f := w * 0.47
	k.mat(WOOD, 0, 1).box(Vector3(0, 0.66, f), Vector3(0.88, 1.36, 0.36), 0.0)
	k.mat(INK, 0, 1).box(Vector3(0, 0.62, f + 0.02), Vector3(0.62, 1.20, 0.36), 0.0)
	k.mat(ROOF, 0, 1).at(p + Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0, 1.62, f + 0.30), Vector3(18, yaw, 0)).box(Vector3.ZERO, Vector3(1.60, 0.12, 0.90), 0.0)
	for i in 5:
		k.mat(ROOF if i % 2 else BON2, 0, 1).box(Vector3(-0.64 + i * 0.32, -0.10, 0.46), Vector3(0.30, 0.22, 0.05), 0.0)
	k.at(p, Vector3(0, yaw, 0))
	for s: float in [-1.0, 1.0]:
		k.mat(IRON, 0, 1).box(Vector3(s * w * 0.29, 2.05, w * 0.40), Vector3(0.50, 0.62, 0.30), 0.0)
		k.mat(FLAME, 0, 1, 1.0).box(Vector3(s * w * 0.29, 2.05, w * 0.41), Vector3(0.36, 0.48, 0.31), 0.0)
		k.mat(IRON, 0, 1, 1.0).box(Vector3(s * w * 0.29, 2.05, w * 0.415), Vector3(0.05, 0.48, 0.32), 0.0)
	k.mat(FLAME, 0, 1, 1.0).box(Vector3(w * 0.50, h * 0.55, 0), Vector3(0.16, 0.5, 0.36), 0.0)
	k.mat(INK, 0, 1)                                                                                # a crack
	k.tube([Vector3(-w * 0.30, h * 0.92, w * 0.42), Vector3(-w * 0.20, h * 0.78, w * 0.52), Vector3(-w * 0.27, h * 0.66, w * 0.47)], [0.02, 0.05, 0.015], 5)
	if chimney:
		k.mat(Color("8a4a3c"), 0, 1).cyl(0.27, h * 0.9, h * 0.95 + 1.1, 9, 0.0)
		k.mat(IRON, 0, 1).cyl(0.35, h * 0.95 + 1.05, h * 0.95 + 1.2, 9, 0.0)
	k.home()
	if reach > 0:
		_light(p + Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0, 1.7, f + 1.0), reach)

## One rib of the thing the town was built in, springing from the ground at `a` and leaning over toward `b`.
func _rib(a: Vector3, b: Vector3, h: float, r := 0.42) -> void:
	k.home().mat(BONE, 0, 1)
	var pts := []
	var rad := []
	for i in 15:
		var u := i / 14.0
		pts.append(a.lerp(b, 1.0 - pow(1.0 - u, 0.62) if u < 1 else 1.0) + Vector3(0, sin(u * PI * 0.62) * h - 0.3, 0))
		rad.append(r * (1.0 - 0.72 * pow(u, 1.5)))
	k.tube(pts, rad, 12)
	k.mat(BON2, 0, 1).blob(a, Vector3(r * 2.0, r * 1.5, r * 2.0), 12, 7)

func _vertebra(p: Vector3, yaw: float, s := 1.0) -> void:
	k.at(p, Vector3(rng.randf_range(-6, 6), yaw, rng.randf_range(-5, 5)), Vector3.ONE * s).mat(BONE, 0, 1)
	k.rev([Vector2(0.62, -0.1), Vector2(0.52, 0.30), Vector2(0.56, 0.62), Vector2(0.64, 0.80), Vector2(0.44, 0.84), Vector2(0, 0.80)], 14, Kit.one(BONE))
	k.mat(INK, 0, 1).cyl(0.20, 0.82, 0.855, 10, 0.0)
	k.mat(BON2, 0, 1)
	for sd: float in [-1.0, 1.0]:
		k.horn(Vector3(sd * 0.45, 0.40, 0), Vector3(sd * 0.85, 0.52, 0.05), Vector3(sd * 1.02, 0.36, 0.18), 0.17, 8, 4)
	k.horn(Vector3(0, 0.55, -0.40), Vector3(0, 1.15, -0.62), Vector3(0, 1.45, -1.05), 0.20, 8, 5)
	k.home()

func _grave(p: Vector3, yaw: float, s := 1.0) -> void:
	k.at(p, Vector3(rng.randf_range(-7, 7), yaw, rng.randf_range(-9, 9)), Vector3.ONE * s).mat(Pal.STONEC, 0, 1)
	k.slab([Vector2(-0.36, -0.2), Vector2(0.36, -0.2), Vector2(0.36, 0.82), Vector2(0.22, 1.04), Vector2(0, 1.12), Vector2(-0.22, 1.04), Vector2(-0.36, 0.82)], 0.20, Color("7d736c"))
	k.mat(INK, 0, 1).box(Vector3(0, 0.62, 0), Vector3(0.10, 0.56, 0.22), 0.0)
	k.box(Vector3(0, 0.70, 0), Vector3(0.36, 0.10, 0.22), 0.0)
	k.home()

func _fence(a: Vector3, b: Vector3) -> void:
	var n := maxi(2, roundi(a.distance_to(b) / 0.42))
	k.home().mat(IRON, 0, 1)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		k.tube([p, p + Vector3(0, 1.0, 0)], [0.035, 0.03], 4)
		k.horn(p + Vector3(0, 0.98, 0), p + Vector3(0, 1.08, 0), p + Vector3(0, 1.24, 0), 0.07, 5, 1)
	for y: float in [0.28, 0.82]:
		k.tube([a + Vector3(0, y, 0), b + Vector3(0, y, 0)], [0.03, 0.03], 4)

func _urn(p: Vector3, s: float) -> void:
	k.at(p, Vector3(0, rng.randf() * 90, 0), Vector3.ONE * s).mat(Color("a5603f"), 0, 1)
	k.rev([Vector2(0.22, 0), Vector2(0.40, 0.30), Vector2(0.42, 0.62), Vector2(0.24, 0.92), Vector2(0.20, 1.04), Vector2(0.29, 1.14), Vector2(0.0, 1.10)], 14, func(_u: float, i: float) -> Color: return BON2 if int(i) == 2 else Color("a5603f"))
	k.home()

## Where they bring it up in buckets.
func _well(p: Vector3) -> void:
	k.at(p).mat(BON2, 0, 1)
	for i in 9:
		var a := TAU * i / 9
		k.at(p + Vector3(cos(a) * 0.72, 0, sin(a) * 0.72), Vector3(0, -rad_to_deg(a), rng.randf_range(-4, 4))).box(Vector3(0, 0.33, 0), Vector3(0.34, 0.72 + rng.randf() * 0.10, 0.50), 0.05)
	k.at(p).mat(Pal.PULP, 0, 1).cyl(0.62, 0.0, 0.42, 16, 0.0)
	k.mat(WOOD, 0, 1)
	for s: float in [-1.0, 1.0]:
		k.tube([Vector3(s * 0.62, 0.4, -s * 0.62), Vector3(s * 0.56, 2.0, -s * 0.56)], [0.075, 0.065], 7)
	k.tube([Vector3(0.70, 1.95, -0.70), Vector3(-0.70, 1.95, 0.70)], [0.09, 0.09], 8)
	k.mat(IRON, 0, 1).tube([Vector3(0, 1.95, 0), Vector3(0, 0.95, 0)], [0.022, 0.022], 4)
	k.mat(WOOD, 0, 1).rev([Vector2(0, 0.62), Vector2(0.17, 0.62), Vector2(0.22, 0.95), Vector2(0.18, 0.95), Vector2(0, 0.8)], 10, Kit.one(WOOD))
	k.home()

## The cart that takes them to the edge of town.
func _cart(p: Vector3, yaw: float) -> void:
	k.at(p, Vector3(0, yaw, 0)).mat(WOOD, 0, 1)
	k.box(Vector3(0, 0.74, 0), Vector3(3.2, 0.14, 1.30), 0.0)
	for sd: float in [-1.0, 1.0]:
		k.box(Vector3(0, 0.98, sd * 0.62), Vector3(3.2, 0.34, 0.08), 0.0)
		for x: float in [-0.95, 0.95]:
			k.at(p + Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(x, 0.55, sd * 0.78), Vector3(90, yaw, 0)).mat(IRON, 0, 1).hoop(0.50, 0.06, 20, 6)
			k.mat(BON2, 0, 1).cyl(0.13, -0.09, 0.09, 8, 0.0)
			for i in 6:
				var a := TAU * i / 6
				k.tube([Vector3.ZERO, Vector3(cos(a) * 0.48, 0, sin(a) * 0.48)], [0.045, 0.035], 5)
			k.at(p, Vector3(0, yaw, 0)).mat(WOOD, 0, 1)
	k.at(p + Vector3(0, 1.0, 0), Vector3(0, yaw + 5, 0))                                               # what is on it
	k.mat(ROOF, 0, 1).slab([Vector2(-1.25, 0), Vector2(1.25, 0), Vector2(1.05, 0.52), Vector2(-1.05, 0.52)], 0.92, Color("642222"))
	k.mat(BONE, 0, 1).box(Vector3(0.25, 0.53, 0), Vector3(1.10, 0.05, 0.14), 0.0)
	k.box(Vector3(0.50, 0.53, 0), Vector3(0.14, 0.05, 0.52), 0.0)
	k.home()

## A tooth still in the jaw.
func _tooth(p: Vector3, r: float, h: float, yaw: float, c := BONE, molar := true) -> void:
	k.at(p, Vector3(0, yaw, 0)).mat(Color("8f3c3a"), 0, 1).rev([Vector2(r * 1.22, 0), Vector2(r * 1.16, 0.20), Vector2(r * 0.90, 0.34)], 16, Kit.one(Color("8f3c3a")))   # gum
	if molar:
		k.mat(c, 0, 1).rev([Vector2(r * 0.86, 0.1), Vector2(r * 0.92, h * 0.55), Vector2(r * 1.0, h * 0.85), Vector2(r * 0.8, h), Vector2(0, h * 0.95)], 16, Kit.one(c))
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			k.blob(Vector3(q.x * r * 0.46, h * 0.95, q.y * r * 0.46), Vector3(r * 0.44, r * 0.34, r * 0.44), 10, 6)
	else:
		k.mat(c, 0, 1).box(Vector3(0, h * 0.5, 0), Vector3(r * 1.7, h, r * 1.15), 0.14, Vector2(1.10, 0.55))
	k.home()

## The head everybody lives in the shadow of. Local +Z looks at the viewer; it is about 14 wide and 16 high.
func _skull(p: Vector3, s: float) -> void:
	var a := func(q := Vector3.ZERO, e := Vector3.ZERO) -> void:
		var b := Basis(Vector3.UP, PI * 0.25)
		var r := b * Basis.from_euler(e * PI / 180.0)
		k.xf = Transform3D(r * Basis.from_scale(Vector3.ONE * s), p + b * q * s)
	a.call()
	k.mat(BONE, 0, 1).blob(Vector3(0, 9.6, -2.6), Vector3(7.2, 6.6, 7.4), 40, 24)
	k.blob(Vector3(0, 6.6, 1.4), Vector3(5.7, 3.4, 4.4), 32, 18)
	for q: float in [-1.0, 1.0]:
		k.mat(BON2, 0, 1).tube([Vector3(q * 6.5, 6.4, -1.4), Vector3(q * 6.35, 5.7, 0.6), Vector3(q * 5.6, 5.0, 2.8), Vector3(q * 3.7, 4.4, 5.0)], [0.85, 0.85, 0.78, 0.70], 14)
		k.mat(BONE, 0, 1).tube([Vector3(q * 0.55, 8.35, 5.3), Vector3(q * 1.5, 9.25, 5.25), Vector3(q * 2.8, 9.65, 4.8), Vector3(q * 4.0, 9.35, 4.1), Vector3(q * 5.0, 8.8, 3.1)], [0.50, 0.78, 0.90, 0.78, 0.50], 14)
		k.blob(Vector3(q * 3.1, 4.7, 4.6), Vector3(1.3, 0.95, 1.3), 16, 10)
		a.call(Vector3(q * 2.72, 7.05, 4.55), Vector3(-18, 0, q * -14))
		k.mat(INK, 0, 1).orb(Vector3.ZERO, Vector3(1.75, 1.5, 1.25), Kit.one(INK), 28, 16)
		a.call()
	k.mat(BONE, 0, 1).box(Vector3(0, 3.5, 3.4), Vector3(6.4, 3.6, 5.2), 0.3, Vector2(0.86, 0.86))
	a.call(Vector3(0, 4.15, 5.95), Vector3(-14, 0, 0))
	k.mat(INK, 0, 1).slab([Vector2(-0.85, -0.7), Vector2(-0.95, 0), Vector2(0, 1.9), Vector2(0.95, 0), Vector2(0.85, -0.7), Vector2(0, -0.3)], 0.7)
	for i in range(-4, 5):
		var g := i / 4.0 * 1.05
		a.call(Vector3(sin(g) * 3.5, 1.75, 3.0 + cos(g) * 3.6), Vector3(0, rad_to_deg(g), 0))
		k.mat(Pal.YEL if i == 2 else Color("f6eed6"), 0, 1).box(Vector3.ZERO, Vector3(0.76, 1.75 - absf(i) * 0.08, 0.62), 0.06, Vector2(1.12, 1.1))
	a.call()
	k.mat(INK, 0, 1)
	k.tube([Vector3(-3.2, 14.9, 1.7), Vector3(-2.2, 14.0, 3.2), Vector3(-2.8, 12.7, 4.35), Vector3(-1.7, 11.5, 4.8)], [0.06, 0.13, 0.12, 0.05], 5)
	k.tube([Vector3(-2.5, 13.4, 3.8), Vector3(-1.1, 13.0, 4.15)], [0.10, 0.04], 5)
	k.home()

## The lower jaw, lying on the ground, and black behind it. Three teeth are out in front: that is the door.
func _mandible(p: Vector3, s: float) -> void:
	var b := Basis(Vector3.UP, PI * 0.25)
	var put := func(q := Vector3.ZERO, turn := 0.0) -> void:
		k.xf = Transform3D(b * Basis(Vector3.UP, turn) * Basis.from_scale(Vector3.ONE * s), p + b * q * s)
	put.call()
	k.mat(INK, 0, 1).box(Vector3(0, 0.0, 0.6), Vector3(5.6, 0.10, 9.4), 0.0)
	k.box(Vector3(0, 3.0, -3.4), Vector3(8.4, 8.0, 0.5), 0.0)
	for q: float in [-1.0, 1.0]:
		put.call()
		var pts := []
		for g: float in [0.46, 0.66, 0.86, 1.05]:
			pts.append(Vector3(q * sin(g) * 3.5, 0.30, 3.0 + cos(g) * 3.6))
		pts.append_array([Vector3(q * 3.9, 0.55, 2.6), Vector3(q * 4.6, 1.3, 0.6), Vector3(q * 5.0, 2.6, -1.4)])
		k.mat(BON2, 0, 1).tube(pts, [0.50, 0.62, 0.66, 0.68, 0.72, 0.72, 0.60], 12)
		k.blob(pts[0], Vector3(0.56, 0.50, 0.56), 12, 8)
		for i in 3:
			var g := (i + 2) / 4.0 * 1.05 * q
			put.call(Vector3(sin(g) * 3.5, 1.05, 3.0 + cos(g) * 3.6), g)
			k.mat(Color("f6eed6"), 0, 1).box(Vector3.ZERO, Vector3(0.80, 1.45 - i * 0.12, 0.66), 0.06, Vector2(0.84, 0.86))
	k.home()

## Small bones, all the way out to where nobody has looked.
func _litter() -> void:
	for i in 46:
		var p := Vector3(rng.randf_range(-15, 17), 0, rng.randf_range(-15, 17))
		if absf(p.x) < 9.2 and absf(p.z) < 9.2 or p.x < -11.0 or p.z < -11.0:
			continue
		if i % 5 == 0:
			_grave(p, 45 + rng.randf_range(-22, 22), rng.randf_range(0.8, 1.1))
		elif i % 5 == 1:
			k.home().mat(BONE, 0, 1).horn(p - Vector3(0, 0.1, 0), p + Vector3(0.1, 0.9, 0), p + Vector3(0.7, 1.3, 0.2), 0.16, 7, 5)
		else:
			var s := rng.randf_range(0.10, 0.26)
			k.at(p, Vector3(0, rng.randf() * 360, 0)).mat(BON2, 0, 1).blob(Vector3(0, s * 0.3, 0), Vector3(s, s * 0.7, s * 0.8), 9, 5)
	k.home()

# ------------------------------------------------------------------ the places
## RIB STREET. The ribs were here first; the houses were cut from what fell out of the mouth.
func _street() -> void:
	for i in 3:
		_vertebra(Vector3([-7.0772, -6.4, -5.7228][i], 0, [-5.4332, -6.3, -7.1668][i]), 52, 0.98)
	_lamp(Vector3(3.8, 0, -7.6), 7.4, true)
	_lamp(Vector3(-7.9, 0, 4.6), 7.4)
	_well(Vector3(7.6, 0, -6.2))
	_urn(Vector3(-3.05, 0, -8.52), 0.95)
	_urn(Vector3(-1.57, 0, -8.59), 0.72)
	_urn(Vector3(-7.80, 0, -1.76), 0.76)
	for i in 5: # what holds the sky up
		_rib(Vector3(-10.4, 0, -9.0 + i * 4.6), Vector3(-6.6, 0, -9.6 + i * 4.6), 7.0 - absf(i - 2) * 0.5)
	for i in 4:
		_rib(Vector3(-4.2 + i * 4.6, 0, -10.6), Vector3(-4.8 + i * 4.6, 0, -6.9), 6.8 - i * 0.4)
	for q: Array in [[-12.9, -6.4, 90, 3.6, 3.3], [-13.2, -1.6, 90, 4.2, 4.1], [-12.9, 3.2, 90, 3.6, 3.0], [-13.1, 8.2, 90, 4.0, 3.7]]:
		_house(Vector3(q[0], 0, q[1]), q[2], q[3], q[4], int(q[1]) % 2 == 0, 0.0)
	for q: Array in [[-6.8, -13.2, 0, 3.8, 3.5], [-1.9, -13.3, 0, 4.2, 4.2], [2.9, -13.0, 0, 3.5, 3.0], [7.6, -13.2, 0, 4.0, 3.8]]:
		_house(Vector3(q[0], 0, q[1]), q[2], q[3], q[4], int(q[0]) % 2 == 0, 0.0)
	_lamp(Vector3(-10.2, 0, -0.6), 6.4)
	_lamp(Vector3(-1.0, 0, -10.4), 6.4)
	_lamp(Vector3(10.8, 0, 3.2), 6.8)
	_lamp(Vector3(2.6, 0, 11.4), 6.8)
	_candles(Vector3(-8.9, 0, -8.7), 7, 0.7, 5.2)
	_candles(Vector3(9.8, 0, -8.6), 5, 0.5, 5.0)
	_fence(Vector3(5.4, 0, -10.2), Vector3(9.6, 0, -10.2))
	_fence(Vector3(-10.2, 0, 6.4), Vector3(-10.2, 0, 9.8))

## OUTSIDE THE TEETH. The lesson is held here. The head is shut until it is over.
func _yard() -> void:
	_mandible(at(0, 13.5), 0.8)
	var rest := k
	k = Kit.new()
	_skull(Vector3.ZERO, 0.8)
	maw = _mi(Kit.smooth(k.mesh(Art.scene), 42.0), at(0, 13.5))
	k = Kit.new()
	for q: float in [-1.0, 1.0]: # somebody is home, once it opens
		k.xf = Transform3D(Basis.from_scale(Vector3.ONE), Basis(Vector3.UP, PI * 0.25) * Vector3(q * 2.18, 4.7, 4.62))
		Art.flame(k, 4.2)
	var eyes := MeshInstance3D.new()
	eyes.name = "eyes"
	eyes.mesh = k.mesh(Art.toon)
	eyes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eyes.visible = false
	maw.add_child(eyes)
	k = rest
	_shut()
	maw.position.y = maw_to
	for q: float in [-1.0, 1.0]:
		_lamp(at(q * 4.6, 5.2), 7.4, true)
		_candles(at(q * 3.3, 7.9), 7, 0.5, 5.6, true)
		_lamp(at(q * 9.4, -1.4), 7.0)
		_grave(at(q * 6.9, 7.6), 45, 1.1)
		_grave(at(q * 8.2, 6.4), 45 + q * 12, 0.95)
		_grave(at(q * 9.6, 4.4), 45 - q * 9, 1.05)
	_candles(at(-9.6, -5.6), 5, 0.5, 5.0)
	_candles(at(9.9, -5.0), 5, 0.5, 5.0)
	for i in 3: # what is left of whoever lay down in front of it
		_rib(Vector3(-13.4, 0, 2.4 + i * 3.4), Vector3(-9.9, 0, 1.8 + i * 3.4), 5.6 - i * 0.4)
		_rib(Vector3(2.4 + i * 3.4, 0, -13.4), Vector3(1.8 + i * 3.4, 0, -9.9), 5.6 - i * 0.4)
	_fence(Vector3(10.9, 0, -8.6), Vector3(10.9, 0, -2.6))
	_fence(Vector3(-8.6, 0, 10.9), Vector3(-2.6, 0, 10.9))
	for i in 4:
		_vertebra(at(-1.5 + (i % 2) * 0.5, -12.6 - i * 1.5), 45, 1.2)

func _shut() -> void:
	maw_to = 0.30
	solids.append(GATE)

func open_maw() -> void:
	maw_to = 3.0
	solids.erase(GATE)
	maw.get_node("eyes").visible = true
	_light(at(0, MOUTH - 0.6, 1.0), 5.6, true)
	G.sfx.play("roar", -2.0)
	G.main.shake(0.6)
	for i in 5:
		G.fx.dust(at(-2.4 + i * 1.2, 8.4), 5, 1.0)

func shut_maw() -> void:
	maw_to = 0.30

## MOLAR SQUARE. Market day was the last thing anyone agreed on.
func _square() -> void:
	_cart(Vector3(5.6, 0, -7.2), 14)
	_lamp(Vector3(-7.4, 0, -4.6), 7.4, true)
	_lamp(Vector3(-1.0, 0, -8.0), 7.4)
	_well(Vector3(-6.7, 0, 6.8))
	_urn(Vector3(-7.86, 0, 2.52), 0.92)
	_urn(Vector3(5.94, 0, -8.5), 0.60)
	for q: Array in [[-13.0, -8.0, 90, 4.2, 4.0], [-13.4, -2.6, 90, 4.6, 5.0], [-13.0, 2.6, 90, 3.8, 3.4], [-13.2, 7.8, 90, 4.2, 4.2]]:
		_house(Vector3(q[0], 0, q[1]), q[2], q[3], q[4], int(q[1]) % 2 == 0, 0.0)
	for q: Array in [[-7.2, -13.2, 0, 4.4, 4.6], [-1.8, -13.0, 0, 3.9, 3.5], [3.4, -13.3, 0, 4.4, 4.4], [8.6, -13.0, 0, 3.8, 3.4]]:
		_house(Vector3(q[0], 0, q[1]), q[2], q[3], q[4], int(q[0]) % 2 != 0, 0.0)
	_fence(Vector3(1.6, 0, -9.9), Vector3(3.6, 0, -9.9))
	_fence(Vector3(-9.9, 0, -9.6), Vector3(-9.9, 0, -6.4))
	_candles(Vector3(-9.0, 0, -9.0), 9, 0.8, 5.6)
	_candles(Vector3(9.9, 0, -8.8), 6, 0.6, 5.2)
	_candles(Vector3(-9.8, 0, 4.6), 5, 0.5, 5.0)
	_lamp(Vector3(-10.0, 0, 0.2), 6.4)
	_lamp(Vector3(10.9, 0, 1.4), 7.0)
	_lamp(Vector3(1.0, 0, 11.2), 7.0)
	for i in 5:
		_grave(Vector3(-9.2 + (i % 3) * 0.95, 0, 9.4 + (i / 3) * 1.2), 45)

## THE JAW. The head came to rest here with its mouth open, and the mouth is the arena.
func _jaw() -> void:
	_tooth(Vector3(-8.0, 0, -8.0), 0.98, 2.3, 45)
	_tooth(Vector3(-8.3, 0, 5.8), 0.96, 1.9, 90, Color("f1e6cc"))
	_tooth(Vector3(6.2, 0, -8.3), 0.96, 1.9, 0)
	for i in 3:
		_tooth(Vector3(-8.1, 0, -4.6 + i * 1.6), 0.78, [1.9, 1.5, 1.75][i], 90, [BONE, Color("f1e6cc"), Pal.YEL][i], i == 0)
		_tooth(Vector3(-4.6 + i * 1.8, 0, -8.2), 0.78, [1.8, 1.55, 1.2][i], 0, [Color("f1e6cc"), BONE, BONE][i], i == 0)
	for q: Array in [[-8.5, 1.0, 0.70, 0.7, 90], [-8.6, 3.3, 0.66, 1.2, 90], [1.2, -8.75, 0.70, 0.8, 0], [3.6, -8.7, 0.72, 1.4, 0]]: # stumps and strays, outside where anyone walks
		_tooth(Vector3(q[0] - (1.6 if q[4] == 90 else 0.0), 0, q[1] - (1.6 if q[4] == 0 else 0.0)), q[2], q[3], q[4], BON2, false)
	_skull(Vector3(-15.2, 0.0, -15.2), 0.74)
	for i in 5: # the way it came
		_vertebra(Vector3(-11.6 - i * 0.7, 0, 5.4 + i * 2.6), 100, 1.5)
	_candles(Vector3(-10.0, 0, -10.0), 15, 1.5, 8.6, true)
	_candles(Vector3(-10.2, 0, 8.2), 9, 0.9, 5.6)
	_candles(Vector3(9.4, 0, -9.6), 9, 0.9, 5.8)
	_lamp(Vector3(-10.6, 0, -2.2), 7.6, true)
	_lamp(Vector3(-2.2, 0, -10.6), 7.6, true)
	_lamp(Vector3(10.9, 0, 2.4), 7.6)
	_lamp(Vector3(2.4, 0, 10.9), 7.6)
	_candles(Vector3(10.6, 0, 10.0), 5, 0.6, 5.4)

## A boulder of something it could not keep down. Not a stone, whatever they tell you.
func _lump(p: Vector3, r: float, c := BON2) -> void:
	k.at(p, Vector3(rng.randf_range(-14, 14), rng.randf() * 360, 0)).mat(c, 0, 1).blob(Vector3(0, r * 0.62, 0), Vector3(r, r * 0.86, r * 0.92), 16, 10)
	for i in 4:
		var a := TAU * i / 4 + rng.randf()
		k.blob(Vector3(cos(a) * r * 0.62, r * (0.5 + 0.5 * rng.randf()), sin(a) * r * 0.62), Vector3.ONE * r * rng.randf_range(0.34, 0.5), 10, 6)
	k.home()

## The wall of the throat from a to b: folds of red hide, and a hoop of gristle wherever it was made to stretch.
func _throat(a: Vector3, b: Vector3, n: int, h: float) -> void:
	var out := Vector3(-1, 0, 0) if absf(a.x - b.x) < absf(a.z - b.z) else Vector3(0, 0, -1)
	var w := a.distance_to(b) / n
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n)
		var y := h * (0.92 + 0.10 * sin(i * 2.1))
		k.home().mat(Pal.ROOF if i % 2 else Color("8a332c"), 0, 1).blob(p + out * 1.7 + Vector3(0, y * 0.36, 0), Vector3(w * 0.74, y * 0.72, w * 0.74), 16, 10)
		k.mat(Color("64211f"), 0, 1).blob(p + out * 3.6 + Vector3(0, y * 0.8, 0), Vector3(w * 0.9, y * 0.7, w * 0.9), 14, 9)
		if i < n - 1:
			var q := a.lerp(b, (i + 1.0) / n)
			_rib(q + out * 0.2, q - out * 2.5, h * 0.92, 0.30)

## THE GULLET. Down past the teeth, where everything it ever swallowed is still waiting to be digested.
func _gullet() -> void:
	_throat(Vector3(-11.0, 0, -10.0), Vector3(-11.0, 0, 13.0), 7, 5.2)
	_throat(Vector3(-10.0, 0, -11.0), Vector3(13.0, 0, -11.0), 7, 5.2)
	k.home()
	_house(Vector3(-7.6, -1.30, -7.6), 45, 3.3, 3.5, true, 5.6)                                     # somebody was still in
	_lamp(Vector3(-2.2, 0, -8.4), 7.4, true)
	_lamp(Vector3(-8.4, 0, -1.6), 7.4)
	_lump(Vector3(2.6, 0, -8.3), 0.92)
	_lump(Vector3(-8.3, 0, 3.0), 0.92, Color("bfa277"))
	_lump(Vector3(7.4, 0, -7.0), 1.04)
	_lump(Vector3(-7.0, 0, 7.6), 1.04, Color("bfa277"))
	_cart(Vector3(11.4, -0.30, -4.6), 68)
	for i in 5:
		_grave(Vector3(-10.0 + (i % 2) * 0.9, 0, 5.2 + i * 0.95), 70, 0.95)
	_vertebra(Vector3(5.4, -0.2, -10.2), 20, 0.9)
	_candles(Vector3(4.6, 0, -9.7), 7, 0.6, 5.2)
	_candles(Vector3(-9.8, 0, 0.6), 7, 0.6, 5.2)
	_candles(Vector3(9.9, 0, -8.8), 6, 0.6, 5.2)
	_lamp(Vector3(10.9, 0, 2.2), 7.0)
	_lamp(Vector3(1.8, 0, 11.2), 7.0)

## THE FOURTH CHAMBER. The cage it was kept in, two lungs that gave up, and the people who came to listen.
func _heart() -> void:
	for i in 7:                                                                                     # the cage, open toward the viewer
		var a := deg_to_rad(225.0 + lerpf(-84.0, 84.0, i / 6.0))
		var o := Vector3(cos(a), 0, sin(a))
		_rib(Heart.SEAT + o * 11.2, Heart.SEAT + o * 7.4, 8.2 - absf(i - 3) * 0.6, 0.52)
	k.home().mat(Color("5a2a34"), 0, 1)                                                              # lungs
	for q: Array in [[Vector3(-16.0, 1.0, -4.0), Vector3(3.4, 5.6, 5.4)], [Vector3(-4.0, 1.0, -16.0), Vector3(5.4, 5.6, 3.4)]]:
		k.blob(q[0], q[1], 26, 16)
	for i in 6:                                                                                     # the spine
		_vertebra(Vector3(-12.2, -0.4 + i * 1.5, -12.2), 45, 1.9)
	for i in 9:                                                                                     # pews, more or less: they knelt here to listen
		var a := lerpf(0.10, 1.47, i / 8.0)
		_grave(Heart.SEAT + Vector3(cos(a), 0, sin(a)) * 12.4, 90 - rad_to_deg(a), 0.9)
	_candles(Vector3(-9.2, 0, -9.2), 15, 1.5, 6.6, true)
	_candles(Vector3(-9.6, 0, 2.2), 9, 0.9, 4.6)
	_candles(Vector3(2.2, 0, -9.6), 9, 0.9, 4.6)
	_candles(Vector3(9.8, 0, -5.0), 7, 0.7, 4.4)
	_candles(Vector3(-5.0, 0, 9.8), 7, 0.7, 4.4)
	_lamp(Vector3(10.9, 0, 3.0), 5.4)
	_lamp(Vector3(3.0, 0, 10.9), 5.4)
	_light(Heart.SEAT + Vector3(0, 3.4, 0), 6.4)                                                     # the flame on top of it. Every beat throws more, see Heart

## HOLLOW TOOTH. One tooth had gone bad all the way down, so they put a door in it and built a town in front. Every lamp here is lit: nothing gets in.
func _town() -> void:
	_hollow(at(0, 6.4))
	_stall(at(-5.8, 1.9))
	for q: Array in [[-3.2, 4.4], [3.2, 4.4], [-9.2, -2.0], [9.2, -2.0], [-5.0, -7.5], [5.0, -7.5]]:
		_lamp(at(q[0], q[1]), 7.6, true, 2.9)
	for q: Array in [[at(-3.2, 4.4, 2.9), at(-8.2, 6.6, 3.4)], [at(-3.2, 4.4, 2.9), at(-1.6, 6.2, 4.1)], [at(3.2, 4.4, 2.9), at(1.6, 6.2, 4.1)], [at(3.2, 4.4, 2.9), at(8.2, 6.6, 3.4)]]:
		_garland(q[0], q[1])
	_fire(at(5.4, 2.2))
	for q: Array in [[-12.6, 0.6, 78, 4.0, 3.7], [-13.4, 5.8, 90, 4.2, 4.3], [-12.6, -4.9, 66, 3.7, 3.2], [-10.6, -10.9, 45, 3.8, 4.4]]: # they stand round it with their doors to the square
		_house(Vector3(q[0], 0, q[1]), q[2], q[3], q[4], int(q[3] * 10) % 4 == 0, 0.0)
	for q: Array in [[0.6, -12.6, 12, 4.0, 3.8], [5.8, -13.4, 0, 4.2, 4.0], [-4.9, -12.6, 24, 3.7, 3.5], [10.6, -12.8, 0, 3.6, 3.3]]:
		_house(Vector3(q[0], 0, q[1]), q[2], q[3], q[4], int(q[3] * 10) % 4 == 2, 0.0)
	_light(at(-8.4, 7.4, 1.8), 6.0, true)
	_light(at(8.4, 7.4, 1.8), 6.0, true)
	_light(at(0, 1.4, 2.6), 7.6, true)
	_well(at(10.4, 4.2))
	_cart(at(-11.2, 3.4), 12)
	for q: Array in [[at(-7.5, 3.3), 0.9], [at(-7.9, 2.5), 0.66], [at(7.7, 3.7), 0.8]]:
		_urn(q[0], q[1])
	_candles(at(-1.9, 3.6), 7, 0.42, 5.0, true)
	_candles(at(1.9, 3.6), 7, 0.42)
	for i in 3: # it was the last of a row
		_tooth(at(-12.4 + i * 1.0, -7.2 - i * 1.5), 1.0, [2.6, 1.9, 2.2][i], 45, [BON2, BONE, BON2][i], i != 1)
		_tooth(at(12.4 - i * 1.0, -7.2 - i * 1.5), 1.0, [2.2, 2.5, 1.7][i], 45, [BONE, BON2, BONE][i], i != 2)
	_fence(at(-9.9, 5.4), at(-7.2, 6.6))
	_fence(at(7.2, 6.6), at(9.9, 5.4))

## The way down: a molar as big as a house, with a door in it. The heart over the door is how far it goes.
func _hollow(p: Vector3) -> void:
	var gum := Color("8f3c3a")
	k.at(p, Vector3(0, 45, 0)).mat(gum, 0, 1).rev([Vector2(2.75, 0), Vector2(2.68, 0.26), Vector2(2.35, 0.55), Vector2(2.0, 0.62)], 22, Kit.one(gum))
	k.mat(BONE, 0, 1).rev([Vector2(2.05, 0.2), Vector2(2.02, 1.0), Vector2(2.18, 2.4), Vector2(2.52, 3.5), Vector2(2.42, 4.2), Vector2(1.75, 4.45), Vector2(0, 4.2)], 22, Kit.one(BONE))
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		k.blob(Vector3(q.x * 1.12, 4.25, q.y * 1.12), Vector3(1.10, 0.86, 1.10), 16, 10)
	k.mat(INK, 0, 1)
	k.tube([Vector3(1.35, 4.5, 2.1), Vector3(1.05, 3.9, 2.32), Vector3(1.45, 3.3, 2.08), Vector3(1.30, 2.8, 1.92)], [0.03, 0.08, 0.07, 0.02], 5)
	k.tube([Vector3(1.45, 3.3, 2.08), Vector3(1.80, 3.0, 1.70)], [0.05, 0.02], 5)
	k.orb(Vector3(-1.7, 3.0, 1.45), Vector3(0.34, 0.42, 0.34), Kit.one(INK), 14, 10)                      # where it started
	k.mat(WOOD, 0, 1).box(Vector3(0, 1.32, 1.78), Vector3(2.0, 2.76, 0.86), 0.0)
	k.mat(INK, 0, 1).box(Vector3(0, 1.22, 1.82), Vector3(1.48, 2.50, 0.88), 0.0)
	k.mat(Color("4a1a1e"), 0, 1, 1.0)                                                                        # steps, going down into the dark
	for i in 3:
		k.box(Vector3(0, 0.62 - i * 0.24, 2.27), Vector3(1.36 - 0.10 * (2 - i), 0.07, 0.02), 0.0)
	for s: float in [-1.0, 1.0]:                                                                            # two ribs for a door frame
		k.mat(BON2, 0, 1).tube([Vector3(s * 1.12, 0, 2.36), Vector3(s * 1.28, 1.2, 2.40), Vector3(s * 1.05, 2.4, 2.44), Vector3(s * 0.45, 3.0, 2.50), Vector3(0, 3.12, 2.52)], [0.20, 0.17, 0.15, 0.13, 0.12], 9)
	k.mat(Pal.STONEC, 0, 1).box(Vector3(0, 0.09, 2.75), Vector3(2.3, 0.18, 0.95), 0.03).box(Vector3(0, 0.05, 3.25), Vector3(2.7, 0.10, 0.75), 0.03)
	k.home()
	var put := func(q: Vector3, tilt := 0.0) -> void:
		var b := Basis(Vector3.UP, PI * 0.25)
		k.xf = Transform3D(b * Basis(Vector3.BACK, tilt), p + b * q)
	put.call(Vector3(0, 3.60, 2.72))
	k.mat(WOOD, 0, 1).box(Vector3.ZERO, Vector3(1.50, 0.98, 0.12), 0.02)
	k.mat(Pal.PULP, 0, 1)
	put.call(Vector3(0, 3.60, 2.82))
	k.slab([Vector2(0, -0.40), Vector2(0.24, -0.16), Vector2(0.37, 0.06), Vector2(0.35, 0.25), Vector2(0.21, 0.35), Vector2(0.08, 0.30), Vector2(0, 0.17), Vector2(-0.08, 0.30), Vector2(-0.21, 0.35), Vector2(-0.35, 0.25), Vector2(-0.37, 0.06), Vector2(-0.24, -0.16)], 0.10, Pal.STAIN)
	k.home()

## MOTHER GUMS sells from here. A striped sheet over a counter, and whatever she has hangs from it.
func _stall(p: Vector3) -> void:
	var b := Basis(Vector3.UP, PI * 0.25)
	var put := func(q := Vector3.ZERO, e := Vector3.ZERO) -> void: k.xf = Transform3D(b * Basis.from_euler(e * PI / 180.0), p + b * q)
	put.call()
	k.mat(WOOD, 0, 1).box(Vector3(0, 0.46, 0), Vector3(3.1, 0.92, 0.78), 0.0)
	k.mat(BON2, 0, 1).box(Vector3(0, 0.97, 0), Vector3(3.4, 0.12, 1.02), 0.03)
	for i in 7:
		k.mat(Color("4a3527"), 0, 1).box(Vector3(-1.32 + i * 0.44, 0.45, 0.395), Vector3(0.05, 0.86, 0.02), 0.0)
	for q: Vector2 in [Vector2(-1.72, -0.50), Vector2(1.72, -0.50), Vector2(-1.72, -2.35), Vector2(1.72, -2.35)]:
		k.mat(BONE, 0, 1).tube([Vector3(q.x, 0, q.y), Vector3(q.x, 2.95 if q.y > -1 else 3.45, q.y)], [0.085, 0.07], 8)
		k.ball(Vector3(q.x, 3.02 if q.y > -1 else 3.52, q.y), 0.12, 9)
	put.call(Vector3(0, 3.24, -1.43), Vector3(15, 0, 0))                                                  # the sheet, in the green of old bottles
	for i in 9:
		var c := Pal.CLOTH[1] if i % 2 == 0 else Color("f1e6cc")
		k.mat(c, 0, 1).box(Vector3(-1.72 + i * 0.43, 0, 0), Vector3(0.43, 0.07, 2.10), 0.0)
		k.box(Vector3(-1.72 + i * 0.43, -0.17, 1.07), Vector3(0.40, 0.36, 0.05), 0.0, Vector2(1.0, 1.0))
	for i in 5:                                                                                             # wishbones on strings
		put.call(Vector3([-1.55, -1.18, 1.0, 1.32, 1.62][i], 2.36 - 0.12 * (i % 2), -0.42))
		k.mat(INK, 0, 1).tube([Vector3(0, 0.42, 0), Vector3(0, 0.08, 0)], [0.014, 0.014], 4)
		k.mat(BONE, 0, 1)
		for s: float in [-1.0, 1.0]:
			k.tube([Vector3(0, 0.08, 0), Vector3(s * 0.11, -0.06, 0), Vector3(s * 0.13, -0.27, 0)], [0.045, 0.038, 0.028], 6)
	for q: Array in [[-1.30, 0.30, Color("71754a"), 0.13], [-1.02, 0.40, Pal.YEL2, 0.10], [-0.78, 0.26, Color("86607e"), 0.12], [1.02, 0.34, Color("71754a"), 0.11], [1.32, 0.42, Pal.CLOTH[0], 0.12]]: # jars and bottles
		put.call(Vector3(q[0], 1.03, 0.10 + 0.12 * sin(q[0] * 9.0)))
		k.mat(q[2], 0, 1).rev([Vector2(q[3], 0), Vector2(q[3] * 1.1, q[1] * 0.7), Vector2(q[3] * 0.45, q[1] * 0.95), Vector2(q[3] * 0.45, q[1] * 1.25), Vector2(0, q[1] * 1.25)], 10, Kit.one(q[2]))
		k.mat(WOOD, 0, 1).cyl(q[3] * 0.42, q[1] * 1.22, q[1] * 1.42, 7, 0.0)
	put.call(Vector3(0.45, 1.03, 0.12))                                                                     # and the pot of grease
	k.mat(IRON, 0, 1).cyl(0.25, 0, 0.22, 12, 0.02)
	k.mat(Pal.YEL, 0, 1).blob(Vector3(0, 0.22, 0), Vector3(0.21, 0.12, 0.21), 12, 7)
	k.home()

## A string of small lanterns from one place to another.
func _garland(a: Vector3, b: Vector3) -> void:
	var n := maxi(3, roundi(a.distance_to(b) / 0.85))
	var pts := []
	for i in n * 2 + 1:
		var u := i / (n * 2.0)
		pts.append(a.lerp(b, u) - Vector3(0, sin(u * PI) * 0.10 * a.distance_to(b), 0))
	k.home().mat(INK, 0, 1).tube(pts, pts.map(func(_p): return 0.022), 4)
	for i in range(1, n * 2, 2):
		k.at(pts[i] - Vector3(0, 0.16, 0), Vector3(0, 45, 0)).mat(IRON, 0, 1).box(Vector3(0, 0.13, 0), Vector3(0.12, 0.05, 0.12), 0.0)
		var c: Color = [FLAME, Color("fff0bf"), FLAME][i % 3]
		k.mat(c, 0, 1, 1.0).box(Vector3.ZERO, Vector3(0.17, 0.22, 0.17), 0.0, Vector2(0.8, 0.8))
	k.home()

## Something to stand round, in half a barrel of iron.
func _fire(p: Vector3) -> void:
	k.at(p).mat(IRON, 0, 1).rev([Vector2(0.34, 0), Vector2(0.42, 0.2), Vector2(0.56, 0.62), Vector2(0.60, 0.70), Vector2(0.50, 0.72), Vector2(0, 0.55)], 14, Kit.one(IRON))
	k.mat(BON2, 0, 1)
	for i in 4:
		var a := TAU * i / 4 + 0.4
		k.tube([Vector3(cos(a) * 0.42, 0.55, sin(a) * 0.42), Vector3(-cos(a) * 0.12, 0.98, -sin(a) * 0.12)], [0.07, 0.05], 6)
	k.home()
	for q: Vector2 in [Vector2(0, 0), Vector2(0.2, 0.1), Vector2(-0.17, 0.14), Vector2(0.02, -0.2)]:
		k.at(p + Vector3(q.x, 0.66, q.y))
		Art.flame(k, 2.5 if q == Vector2.ZERO else 1.6)
	k.home()
	_light(p + Vector3(0, 1.5, 0), 6.2, true)

# ------------------------------------------------------------------ title
## In the title the camera sits low. r: right on screen, f: away from the viewer.
static func at(r: float, f: float, y := 0.0) -> Vector3:
	return Vector3(r - f, y * sqrt(2.0), -r - f) * sqrt(0.5)

func _flat(pts: Array, f: float, c: Color) -> void:
	k.home().mat(c, 0, 1, 1.0).poly(pts.map(func(q: Vector2) -> Vector3: return at(q.x, f, q.y)), Vector3(1, 0, 1), c)

func _title() -> void:
	var f := Kit.new()
	f.mat(Color.WHITE, 0, 1).poly([at(-24, -26), at(24, -26), at(24, 14), at(-24, 14)], Vector3.UP, Color.WHITE)
	_mi(f.mesh(Art.ground))
	# a red sky in three bands, ruled with the pen, and a moon that has seen worse
	for b: Array in [[48.0, 12.0, Color("8f1c1a")], [47.9, -0.6, Color("701214")], [47.8, -3.4, Color("540d12")]]:
		for i in 24:
			var x0 := -14.0 + i * 1.2
			var y0: float = b[1] + sin(x0 * 0.7 + b[0] * 3.0) * 0.18
			var y1: float = b[1] + sin((x0 + 1.2) * 0.7 + b[0] * 3.0) * 0.18
			_flat([Vector2(x0, -16), Vector2(x0 + 1.2, -16), Vector2(x0 + 1.2, y1), Vector2(x0, y0)], b[0], b[2])
	for i in 90:
		var x := rng.randf_range(-11, 9)
		var y := rng.randf_range(-6.5, 3.0)
		var l := rng.randf_range(0.6, 3.2)
		_flat([Vector2(x, y), Vector2(x + l * 0.5, y - 0.016), Vector2(x + l, y), Vector2(x + l * 0.5, y + 0.016)], 47.0, Color("2e060a"))
	for m: Array in [[3.75, Color("b83224"), 46.6], [3.2, Color("eddcab"), 46.5]]:
		_flat(range(56).map(func(i: int) -> Vector2: return Vector2(6.3, -1.9) + Vector2(cos(TAU * i / 56), sin(TAU * i / 56)) * m[0]), m[2], m[1])
	# the town, asleep or worse, against the sky
	for i in 9:
		var r := -11.5 + i * 1.5
		var far := 17.0 + rng.randf() * 8.0
		if i % 3 == 1:
			_rib(at(r, far), at(r + 2.6, far - 0.5), 4.6, 0.34)
		else:
			_house(at(r, far), 45, rng.randf_range(2.2, 3.2), rng.randf_range(2.4, 3.8), i % 2 == 0)
	_skull(at(3.7, 10.5, -0.10), 0.505)
	for q: Array in [[-5.6, 5.0], [-2.2, 7.4], [-7.6, 2.0], [7.8, -1.0], [6.9, -2.6], [-3.6, 2.4]]:
		_grave(at(q[0], q[1]), 45, 0.9)
	_candles(at(0.9, 3.6), 9, 0.9, 5.4)
	_candles(at(5.8, 3.2), 11, 1.0, 5.4)
	_candles(at(-1.9, 0.2), 4, 0.4)
	_lamp(at(-2.6, 2.0), 5.0)
	_lamp(at(7.6, 5.0), 6.0)
	_light(at(2.9, 2.6, 3.2), 9.5)
	_light(at(1.2, 5.0, 7.6), 8.0)
	_figure("boss", at(5.0, 0.0), 0.42, "idle", 1.75 * Rig.size("boss") * 0.62)
	for q: Array in [[7.0, -2.2, -0.7], [2.5, 2.2, 0.3]]:
		_figure("thug", at(q[0], q[1]), q[2], "thug_idle", 0.92)

func _figure(kind: String, p: Vector3, turned: float, pose: String, s: float) -> void:
	var r := Art.rig(kind)
	add_child(r)
	r.setup(Art.foe(kind), pose)
	r.position = p
	r.rotation.y = PI * 1.25 + turned
	r.scale = Vector3.ONE * s
	r.update(1.0, 0)
	figures.append(r)
