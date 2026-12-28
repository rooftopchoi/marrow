class_name Art
## Every texture, model and shared material. All of it is made here at startup; there are no image or model files.
const N := 256
const INK := Pal.INK
const BONE := Pal.BONE
const BON2 := Pal.BON2
const YEL := Pal.YEL
const YEL2 := Pal.YEL2
const WOOD := Pal.WOOD
const IRON := Pal.IRON
const WAX := Pal.WAX
const FLAME := Pal.FLAME
const PULP := Pal.PULP
static var noise: ImageTexture
static var toon: ShaderMaterial      # figures and loose things: always visible
static var scene: ShaderMaterial     # scenery: the same, but only where a lamp reaches
static var ground: ShaderMaterial
static var pen: ShaderMaterial        # the line round everything; main.gd puts it in front of the camera
static var cache := {}
static var rng := RandomNumberGenerator.new()
static var turn := 0                 # which candle-head comes next

static func build() -> void:
	if toon:
		return
	rng.seed = 31
	var f := FastNoiseLite.new()
	f.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	f.frequency = 0.022
	f.seed = 3
	f.fractal_octaves = 4
	var im := f.get_seamless_image(N, N)
	im.convert(Image.FORMAT_L8)
	im.generate_mipmaps()
	noise = ImageTexture.create_from_image(im)
	toon = _shader("toon")
	scene = _shader("toon")
	scene.set_shader_parameter("world", 1.0)
	ground = _shader("floor")
	pen = _shader("pen")
	pen.render_priority = -100

static func _shader(n: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % n)
	m.set_shader_parameter("noise_t", noise)
	return m

static func _once(key: String, f: Callable) -> Variant:
	if not cache.has(key):
		cache[key] = f.call()
	return cache[key]

static func hero() -> Dictionary:
	return _once("hero", func() -> Dictionary: return Kit.smooth_all(_hero(), 50.0))

static func foe(kind: String) -> Dictionary:
	if kind == "thug": # four parishes of candle-head
		turn = (turn + 1) % 4
		var v := turn
		return _once("thug%d" % v, func() -> Dictionary: return Kit.smooth_all(_thug(v), 50.0))
	return _once(kind, func() -> Dictionary: return Kit.smooth_all({"gunner": _gunner, "brute": _brute, "boss": _boss, "clot": _clot, "heart": _heart, "artery": _artery}[kind].call(), 50.0))

## The skeleton that fits this figure. The Left Hand has fingers where the others have limbs, and some have neither.
static func rig(kind: String) -> Rig:
	return HandRig.new() if kind == "boss" else (LumpRig.new() if kind in ["clot", "heart", "artery"] else Rig.new())

## A flame standing at the origin of wherever the kit is.
static func flame(k: Kit, s := 1.0) -> void:
	k.mat(FLAME, 0, 1, 1.0).rev([Vector2(0, 0), Vector2(0.075 * s, 0.06 * s), Vector2(0.06 * s, 0.16 * s), Vector2(0, 0.34 * s)], 7, Kit.one(FLAME))

static func candle(k: Kit, p: Vector3, h: float, s := 1.0) -> void:
	k.at(p).mat(WAX, 0, 1).cyl(0.095 * s, 0, h, 8, 0.015)
	k.at(p + Vector3(0, h, 0))
	flame(k, s)
	k.home()

# ================================================================== the cast
## THE GRAVEDIGGER: yellow oilskins, a hat like a lid, a spade, and a lantern for a fist.
static func _hero() -> Dictionary:
	var d := {}
	var k := Kit.new()
	k.mat(YEL, 0, 1)
	k.skirt(0.14, 0.24, -0.46, 0.44, YEL, YEL2, 6, 0.03, 36, 0.05)
	d.hips = k.mesh(toon)
	k = Kit.new() # oilskin coat
	k.mat(YEL, 0, 1).rev([Vector2(0.25, -0.02), Vector2(0.29, 0.22), Vector2(0.33, 0.42), Vector2(0.25, 0.58), Vector2(0.12, 0.64)], 18, Kit.one(YEL))
	k.mat(INK, 0, 1).at(Vector3(0, 0.05, 0)).hoop(0.265, 0.04, 20, 6)
	k.mat(YEL2, 0, 1).home().rev([Vector2(0.17, 0.64), Vector2(0.36, 0.52), Vector2(0.45, 0.34), Vector2(0.41, 0.33)], 18, Kit.one(YEL2)) # shoulder cape
	k.mat(INK, 0, 1)
	for y: float in [0.16, 0.28]:
		k.ball(Vector3(0.05, y, -0.30), 0.032, 8)
	k.tube([Vector3(-0.24, 0.44, -0.24), Vector3(-0.02, 0.28, -0.33), Vector3(0.20, 0.08, -0.25)], [0.028, 0.028, 0.028], 6)
	d.torso = k.mesh(toon)
	k = Kit.new() # all shadow and two eyes, under a very large hat
	k.mat(INK, 0, 1).orb(Vector3(0, 0.15, -0.02), Vector3(0.20, 0.21, 0.20), Kit.one(INK), 16, 10)
	k.mat(Pal.CREAM, 0, 1, 1.0)
	for s: float in [-1.0, 1.0]:
		k.blob(Vector3(s * 0.075, 0.15, -0.215), Vector3(0.036, 0.055, 0.03), 8, 6)
	k.at(Vector3(0, 0.25, 0), Vector3(7, 0, 4)).mat(YEL, 0, 1)
	k.rev([Vector2(0.60, -0.09), Vector2(0.57, -0.03), Vector2(0.42, 0.02), Vector2(0.285, 0.05)], 26, func(_u: float, i: float) -> Color: return YEL2 if int(i) == 0 else YEL)
	k.rev([Vector2(0.60, -0.09), Vector2(0.24, 0.0)], 26, Kit.one(YEL2))
	k.mat(INK, 0, 1).rev([Vector2(0.292, 0.05), Vector2(0.285, 0.13)], 22, Kit.one(INK))
	k.mat(YEL, 0, 1).rev([Vector2(0.278, 0.13), Vector2(0.26, 0.26), Vector2(0.17, 0.35), Vector2(0, 0.37)], 22, Kit.one(YEL))
	k.home()
	d.head = k.mesh(toon)
	for s in 2:
		k = Kit.new()
		k.mat(YEL, 0, 1)
		k.limb(0.38, 0.12, 0.12, 0.12, YEL, 12)
		d["ar" if s else "al"] = k.mesh(toon)
		k = Kit.new()
		k.mat(YEL, 0, 1).rev([Vector2(0.05, 0.05), Vector2(0.115, 0.0), Vector2(0.125, -0.12), Vector2(0.16, -0.30), Vector2(0.13, -0.31)], 14, func(_u: float, i: float) -> Color: return YEL2 if int(i) > 1 else YEL)
		k.mat(INK, 0, 1).ball(Vector3(0, -0.39, 0), 0.10, 12)
		if s == 0: # the counter hand carries the lantern
			k.at(Vector3(0, -0.50, -0.02), Vector3(90, 0, 0))
			k.mat(IRON, 0, 1).at(Vector3(0, -0.52, 0), Vector3(90, 0, 0)).hoop(0.10, 0.018, 14, 5)
			k.at(Vector3(0, -0.98, 0)).mat(FLAME, 0, 1, 1.0).cyl(0.105, 0.06, 0.30, 10, 0.0)
			k.mat(IRON, 0, 1).cyl(0.15, 0.0, 0.07, 10, 0.01)
			k.lathe([Vector2(0.17, 0.29), Vector2(0.12, 0.37), Vector2(0.0, 0.41)], 10)
			k.cyl(0.17, 0.27, 0.30, 10, 0.0)
			for i in 4:
				k.box(Vector3(cos(TAU * i / 4) * 0.115, 0.18, sin(TAU * i / 4) * 0.115), Vector3(0.028, 0.24, 0.028), 0.0)
			k.home()
		d["fr" if s else "fl"] = k.mesh(toon)
	k = Kit.new()
	k.mat(Color("4a2a22"), 0, 1)
	k.limb(0.46, 0.13, 0.13, 0.11, Color("4a2a22"), 12)
	d.lr = k.mesh(toon)
	d.ll = d.lr
	k = Kit.new() # boots
	k.mat(INK, 0, 1).rev([Vector2(0.06, 0.06), Vector2(0.15, 0.02), Vector2(0.125, -0.10), Vector2(0.115, -0.38)], 12, Kit.one(INK))
	k.box(Vector3(0, -0.40, -0.07), Vector3(0.19, 0.14, 0.38), 0.03)
	k.mat(IRON, 0, 1).box(Vector3(0, -0.465, -0.07), Vector3(0.21, 0.035, 0.40), 0.0)
	d.sr = k.mesh(toon)
	d.sl = d.sr
	d.w = blade(0)
	d.dims = {hip = 0.92, spine = 0.68, sh = 0.36, up = 0.36, fore = 0.42, thigh = 0.44, legx = 0.12, sy = 0.50}
	return d

## CANDLE-HEAD: townsfolk who stayed for the vigil.
static func _thug(v: int) -> Dictionary:
	var d := {}
	var cl: Color = Pal.CLOTH[v]
	var dark := Color("3f2b2a")
	var k := Kit.new()
	k.mat(cl, 0, 1)
	k.skirt(0.14, 0.16, -0.40, 0.33, cl, cl.darkened(0.22), 7, 0.0, 28, 0.08)
	k.mat(BON2, 0, 1).at(Vector3(0, 0.12, 0)).hoop(0.18, 0.035, 14, 6)
	k.home()
	d.hips = k.mesh(toon)
	k = Kit.new()
	k.mat(cl, 0, 1).rev([Vector2(0.17, 0.0), Vector2(0.20, 0.2), Vector2(0.25, 0.36), Vector2(0.19, 0.47), Vector2(0.07, 0.50)], 14, Kit.one(cl))
	if v == 2: # a hump
		k.blob(Vector3(0, 0.36, 0.20), Vector3(0.24, 0.22, 0.20), 12, 8)
	if v == 1: # a bone at the collar
		k.mat(BONE, 0, 1).tube([Vector3(-0.17, 0.44, -0.16), Vector3(0.17, 0.42, -0.18)], [0.035, 0.035], 7)
	d.torso = k.mesh(toon)
	k = Kit.new() # skull with a candle burning down on it
	k.mat(BONE, 0, 1).orb(Vector3(0, 0.18, 0.0), Vector3(0.235, 0.245, 0.25), Kit.one(BONE), 18, 12)
	k.orb(Vector3(0, 0.05, -0.12), Vector3(0.15, 0.13, 0.15), Kit.one(BONE), 14, 8)
	k.mat(INK, 0, 1)
	for s: float in [-1.0, 1.0]:
		k.orb(Vector3(s * 0.098, 0.17, -0.205), Vector3(0.068, 0.078, 0.06), Kit.one(INK), 10, 8)
	k.orb(Vector3(0, 0.075, -0.255), Vector3(0.028, 0.04, 0.03), Kit.one(INK), 8, 6)
	for i in 3:
		k.box(Vector3((i - 1) * 0.055, -0.035, -0.245), Vector3(0.014, 0.075, 0.05), 0.0)
	k.mat(WAX, 0, 1).rev([Vector2(0.0, 0.33), Vector2(0.23, 0.33), Vector2(0.20, 0.40), Vector2(0.15, 0.445), Vector2(0, 0.45)], 14, Kit.one(WAX))
	for q: Vector2 in [Vector2(0.17, -0.12), Vector2(-0.20, 0.02), Vector2(0.05, 0.20)]: # drips
		k.tube([Vector3(q.x, 0.38, q.y), Vector3(q.x * 1.14, 0.26, q.y * 1.14), Vector3(q.x * 1.16, 0.17, q.y * 1.16)], [0.045, 0.04, 0.05], 7)
	for c: Vector3 in [[Vector3(0, 0, 0.26)], [Vector3(0.08, 0, 0.18), Vector3(-0.08, 0.04, 0.32)], [Vector3(0, 0, 0.42)], [Vector3(0.07, 0.08, 0.17), Vector3(-0.08, 0.05, 0.28), Vector3(0.02, -0.09, 0.13)]][v]:
		candle(k, Vector3(c.x, 0.43, c.y), c.z, 0.78)
	d.head = k.mesh(toon)
	for s in 2:
		k = Kit.new()
		k.mat(cl, 0, 1)
		k.limb(0.34, 0.085, 0.09, 0.115, cl, 10)
		d["ar" if s else "al"] = k.mesh(toon)
		k = Kit.new()
		k.mat(BON2, 0, 1)
		k.limb(0.34, 0.05, 0.05, 0.042, BON2, 9)
		k.mat(BONE, 0, 1).ball(Vector3(0, -0.37, 0), 0.075, 10)
		d["fr" if s else "fl"] = k.mesh(toon)
	k = Kit.new()
	k.mat(dark, 0, 1)
	k.limb(0.40, 0.085, 0.08, 0.06, dark, 9)
	d.lr = k.mesh(toon)
	d.ll = d.lr
	k = Kit.new()
	k.mat(BON2, 0, 1)
	k.limb(0.36, 0.06, 0.055, 0.05, BON2, 9)
	k.mat(dark, 0, 1).box(Vector3(0, -0.37, -0.05), Vector3(0.14, 0.09, 0.27), 0.02)
	d.sr = k.mesh(toon)
	d.sl = d.sr
	k = Kit.new()
	k.mat(WOOD, 0, 1).tube([Vector3(0, 0, 0.35), Vector3(0, 0, -0.96)], [0.035, 0.035], 8)
	if v % 2: # mallet with a spike
		k.at(Vector3(0, 0, -0.90)).mat(IRON, 0, 1).box(Vector3.ZERO, Vector3(0.22, 0.34, 0.24), 0.02)
		k.horn(Vector3(0, 0.12, 0), Vector3(0, 0.30, 0), Vector3(0, 0.52, -0.05), 0.09, 6, 2)
		k.mat(BON2, 0, 1).box(Vector3(0, -0.19, 0), Vector3(0.25, 0.05, 0.27), 0.0)
	else: # pick
		k.at(Vector3(0, 0, -0.90)).mat(Color("b9b2ab"), 0, 1).tube([Vector3(0, 0.60, 0.20), Vector3(0, 0.34, 0.04), Vector3(0, 0, -0.03), Vector3(0, -0.34, 0.04), Vector3(0, -0.60, 0.20)], [0.02, 0.055, 0.085, 0.055, 0.02], 7)
		k.mat(IRON, 0, 1).box(Vector3(0, 0, -0.02), Vector3(0.13, 0.16, 0.16), 0.02)
	k.home()
	d.w = k.mesh(toon)
	d.dims = {hip = 0.82, spine = 0.50, sh = 0.23, up = 0.34, fore = 0.34, thigh = 0.40, legx = 0.09, sy = 0.42}
	return d

## THE BELLOWS NUN: a rib-cage crossbow under a tall bone wimple.
static func _gunner() -> Dictionary:
	var d := {}
	var robe := Color("4b3845")
	var rust: Color = Pal.CLOTH[0]
	var k := Kit.new()
	k.mat(robe, 0, 1)
	k.skirt(0.16, 0.20, -0.82, 0.50, robe, rust, 8, 0.0, 34, 0.06)
	d.hips = k.mesh(toon)
	k = Kit.new()
	k.mat(robe, 0, 1).rev([Vector2(0.20, 0.0), Vector2(0.22, 0.25), Vector2(0.25, 0.42), Vector2(0.10, 0.60)], 14, Kit.one(robe))
	k.mat(BONE, 0, 1).rev([Vector2(0.13, 0.58), Vector2(0.27, 0.48), Vector2(0.30, 0.36), Vector2(0.27, 0.36)], 16, Kit.one(BONE)) # collar
	k.mat(FLAME, 0, 1, 1.0).box(Vector3(0, 0.22, -0.235), Vector3(0.05, 0.20, 0.03), 0.0)
	k.box(Vector3(0, 0.26, -0.235), Vector3(0.14, 0.05, 0.03), 0.0)
	d.torso = k.mesh(toon)
	k = Kit.new() # long skull, and two great wings of starched bone
	k.mat(BONE, 0, 1).orb(Vector3(0, 0.17, 0.0), Vector3(0.18, 0.235, 0.20), Kit.one(BONE), 16, 12)
	k.mat(INK, 0, 1)
	for s: float in [-1.0, 1.0]:
		k.orb(Vector3(s * 0.075, 0.18, -0.165), Vector3(0.05, 0.075, 0.05), Kit.one(INK), 9, 8)
	k.box(Vector3(0, 0.02, -0.18), Vector3(0.10, 0.02, 0.04), 0.0)
	k.mat(Color("f1e6cc"), 0, 1).rev([Vector2(0.21, 0.30), Vector2(0.23, 0.42), Vector2(0, 0.46)], 14, Kit.one(Color("f1e6cc")))
	for s: float in [-1.0, 1.0]:
		k.at(Vector3(s * 0.12, 0, 0), Vector3(0, 90, s * -9)).slab([Vector2(0.10, 0.36), Vector2(0.20, 0.62), Vector2(-0.22, 1.24), Vector2(-0.52, 1.02), Vector2(-0.34, 0.40), Vector2(-0.16, 0.24)], 0.055, BON2)
	k.home().mat(rust, 0, 1).box(Vector3(0, 0.40, 0.0), Vector3(0.34, 0.06, 0.40), 0.0)
	d.head = k.mesh(toon)
	for s in 2:
		k = Kit.new()
		k.mat(robe, 0, 1)
		k.limb(0.34, 0.09, 0.10, 0.13, robe, 10)
		d["ar" if s else "al"] = k.mesh(toon)
		k = Kit.new()
		k.mat(robe, 0, 1).rev([Vector2(0.10, 0.04), Vector2(0.13, -0.08), Vector2(0.17, -0.18), Vector2(0.10, -0.18)], 12, func(_u: float, i: float) -> Color: return rust if int(i) == 1 else robe)
		k.mat(BON2, 0, 1).limb(0.34, 0.045, 0.045, 0.04, BON2, 8)
		k.mat(BONE, 0, 1).ball(Vector3(0, -0.36, 0), 0.065, 9)
		d["fr" if s else "fl"] = k.mesh(toon)
	k = Kit.new()
	k.mat(INK, 0, 1)
	k.limb(0.44, 0.06, 0.06, 0.05, INK, 8)
	d.lr = k.mesh(toon)
	d.ll = d.lr
	k = Kit.new()
	k.mat(INK, 0, 1)
	k.limb(0.42, 0.05, 0.05, 0.04, INK, 8)
	k.box(Vector3(0, -0.41, -0.06), Vector3(0.13, 0.08, 0.28), 0.02)
	d.sr = k.mesh(toon)
	d.sl = d.sr
	k = Kit.new() # a crossbow somebody used to breathe with
	k.mat(WOOD, 0, 1).box(Vector3(0, 0, -0.35), Vector3(0.10, 0.12, 1.55), 0.02)
	k.mat(BONE, 0, 1)
	for i in 4:
		var w := 0.66 - i * 0.10
		var pts := []
		for q in 9:
			var a := lerpf(-1.25, 1.25, q / 8.0)
			pts.append(Vector3(sin(a) * w, 0.09, -0.42 - i * 0.22 + (1.0 - cos(a)) * w * 0.8))
		k.tube(pts, [0.02, 0.035, 0.042, 0.045, 0.045, 0.045, 0.042, 0.035, 0.02], 6)
	k.mat(IRON, 0, 1).box(Vector3(0, 0.02, -1.14), Vector3(0.15, 0.17, 0.12), 0.01)
	k.mat(FLAME, 0, 1, 1.0).ball(Vector3(0, 0.09, -1.24), 0.085, 9)
	d.w = k.mesh(toon)
	d.dims = {hip = 0.90, spine = 0.58, sh = 0.24, up = 0.34, fore = 0.34, thigh = 0.44, legx = 0.10, sy = 0.46}
	return d

static func _chain(k: Kit, a: Vector3, b: Vector3, n: int, r: float) -> void:
	for i in n:
		k.at(a.lerp(b, (i + 0.5) / n), Vector3(90, 90 * (i % 2), 0), Vector3(1.0, 1.0, 1.35)).mat(IRON, 0, 1).hoop(r, r * 0.42, 12, 6)
	k.home()

## THE MOLAR: pulled itself out, and has not forgiven anybody.
static func _brute() -> Dictionary:
	var d := {}
	var k := Kit.new()
	k.mat(BON2, 0, 1).rev([Vector2(0, -0.22), Vector2(0.36, -0.16), Vector2(0.56, 0.06), Vector2(0.60, 0.22)], 16, Kit.one(BON2))
	d.hips = k.mesh(toon)
	k = Kit.new()
	k.mat(BONE, 0, 1).at(Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 0.88))
	k.rev([Vector2(0.58, 0.0), Vector2(0.76, 0.26), Vector2(0.86, 0.66), Vector2(0.88, 1.02), Vector2(0.78, 1.30), Vector2(0.42, 1.38), Vector2(0, 1.30)], 22, Kit.one(BONE))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			k.blob(Vector3(x * 0.44, 1.30, z * 0.44), Vector3(0.42, 0.36, 0.42), 14, 8)
	k.home().mat(YEL, 0, 1).blob(Vector3(-0.44, 1.36, 0.39), Vector3(0.36, 0.34, 0.33), 12, 8)            # one gold filling
	k.mat(INK, 0, 1).orb(Vector3(0, 0.92, -0.60), Vector3(0.56, 0.27, 0.24), Kit.one(INK), 20, 10)       # the hollow it looks out of
	k.mat(FLAME, 0, 1, 1.0)
	for s: float in [-1.0, 1.0]:
		k.at(Vector3(s * 0.21, 0.95, -0.825), Vector3(0, 0, s * 16)).blob(Vector3.ZERO, Vector3(0.115, 0.075, 0.04), 10, 6)
	k.home().mat(INK, 0, 1)
	k.tube([Vector3(0.30, 1.42, -0.62), Vector3(0.52, 1.22, -0.70), Vector3(0.40, 1.06, -0.74)], [0.02, 0.035, 0.03], 5)      # a crack
	k.tube([Vector3(-0.62, 0.62, -0.48), Vector3(-0.52, 0.42, -0.52), Vector3(-0.60, 0.24, -0.38)], [0.03, 0.03, 0.012], 5)
	k.mat(BON2, 0, 1)
	for s: float in [-1.0, 1.0]:
		k.ball(Vector3(s * 0.80, 0.80, 0), 0.22, 12)
	d.torso = k.mesh(toon)
	k = Kit.new() # the pulp, and a candle somebody left in it
	k.mat(PULP, 0, 1).blob(Vector3(0, 0.38, 0), Vector3(0.42, 0.16, 0.38), 16, 8)
	candle(k, Vector3(0.10, 0.48, 0.05), 0.30, 1.1)
	candle(k, Vector3(-0.12, 0.48, 0.14), 0.18, 1.0)
	d.head = k.mesh(toon)
	for s in 2:
		k = Kit.new()
		_chain(k, Vector3(0, 0.04, 0), Vector3(0, -0.46, 0), 3, 0.115)
		d["ar" if s else "al"] = k.mesh(toon)
		k = Kit.new()
		_chain(k, Vector3(0, -0.02, 0), Vector3(0, -0.40, 0), 2, 0.12)
		k.mat(IRON, 0, 1).ball(Vector3(0, -0.52, 0), 0.23 if s else 0.30, 14)
		if s == 0:
			for i in 6:
				var a := TAU * i / 6
				k.horn(Vector3(cos(a) * 0.24, -0.55, sin(a) * 0.24), Vector3(cos(a) * 0.36, -0.57, sin(a) * 0.36), Vector3(cos(a) * 0.48, -0.60, sin(a) * 0.48), 0.09, 6, 2)
		d["fr" if s else "fl"] = k.mesh(toon)
	k = Kit.new() # roots for legs
	k.mat(BON2, 0, 1).rev([Vector2(0, 0.12), Vector2(0.24, 0.06), Vector2(0.23, -0.18), Vector2(0.17, -0.42)], 12, Kit.one(BON2))
	d.lr = k.mesh(toon)
	d.ll = d.lr
	k = Kit.new()
	k.mat(BON2, 0, 1).rev([Vector2(0, 0.06), Vector2(0.18, 0.02), Vector2(0.14, -0.20), Vector2(0.10, -0.34)], 12, Kit.one(BON2))
	k.horn(Vector3(0, -0.28, 0.02), Vector3(0, -0.36, -0.14), Vector3(0, -0.38, -0.40), 0.15, 8, 4)
	d.sr = k.mesh(toon)
	d.sl = d.sr
	k = Kit.new() # somebody's gravestone, on a stick
	k.mat(IRON, 0, 1).tube([Vector3(0, 0, 0.30), Vector3(0, 0, -1.0)], [0.07, 0.07], 8)
	k.at(Vector3(0, 0, -0.74), Vector3(-90, 0, 0)).mat(Pal.STONEC, 0, 1)
	k.slab([Vector2(-0.44, 0), Vector2(0.44, 0), Vector2(0.44, 0.72), Vector2(0.30, 0.98), Vector2(0, 1.08), Vector2(-0.30, 0.98), Vector2(-0.44, 0.72)], 0.36, Color("7d736c"))
	k.mat(INK, 0, 1).box(Vector3(0, 0.56, 0), Vector3(0.12, 0.62, 0.38), 0.0)
	k.box(Vector3(0, 0.66, 0), Vector3(0.42, 0.12, 0.38), 0.0)
	k.mat(IRON, 0, 1).box(Vector3(0, 0.10, 0), Vector3(0.96, 0.12, 0.42), 0.0)
	k.home()
	d.w = k.mesh(toon)
	d.dims = {hip = 0.78, spine = 0.98, sh = 0.80, up = 0.48, fore = 0.50, thigh = 0.40, legx = 0.28, sy = 0.80}
	return d

## THE LEFT HAND of the thing the town is dug out of. HandRig puts it together.
static func _boss() -> Dictionary:
	var fl: Color = Pal.FLESH
	var vein: Color = Pal.VEIN
	var gold := Color("f0b62e")
	var d := {}
	var k := Kit.new()
	k.at(Vector3.ZERO, Vector3(12, 0, 0)).mat(fl, 0, 1).blob(Vector3(0, 0.1, 0.2), Vector3(1.50, 0.78, 1.70), 24, 14)
	for q: Array in [[0.95, 0.05, -1.05, 0.50], [0.30, 0.10, -1.25, 0.52], [-0.40, 0.08, -1.20, 0.50], [-1.05, 0.02, -1.00, 0.46]]: # knuckles
		k.blob(Vector3(q[0], q[1], q[2]), Vector3(q[3] * 0.95, q[3], q[3]), 14, 10)
	k.mat(vein, 0, 1)
	for i in 4:
		k.tube([Vector3(0.95 - i * 0.65, 0.47, -1.05), Vector3(0.62 - i * 0.42, 0.86, -0.15), Vector3(0.30 - i * 0.20, 0.86, 0.85)], [0.05, 0.075, 0.05], 7)
	k.home().mat(fl, 0, 1).tube([Vector3(0, 0.25, 1.30), Vector3(0, 0.95, 2.10), Vector3(0, 2.0, 2.52)], [1.0, 0.92, 0.86], 20)
	k.mat(gold, 0, 1).tube([Vector3(0, 1.28, 2.29), Vector3(0, 1.72, 2.46)], [1.02, 0.98], 22)                    # a bangle
	k.mat(INK, 0, 1).tube([Vector3(0, 1.44, 2.35), Vector3(0, 1.56, 2.40)], [1.035, 1.03], 22)
	k.mat(Pal.NAIL, 0, 1).tube([Vector3(0, 1.80, 2.42), Vector3(0, 2.75, 2.70)], [0.95, 1.36], 20)
	k.at(Vector3(0, 2.75, 2.70), Vector3(-16, 0, 0))
	for i in 12:                                                                                                    # where it was bitten off
		var b := Basis(Vector3.UP, TAU * i / 12.0)
		var l := 0.55 + (i % 3) * 0.20
		for sd: float in [-1.0, 1.0]:
			k.mat(Color("f1e6cc"), 0, 1).poly([b * Vector3(sd * 0.34, 0.02, 1.18), b * Vector3(sd * 0.36, 0.06, 1.78), b * Vector3(sd * 0.28, -l, 1.90), b * Vector3(sd * 0.30, -0.5, 1.28)], b * Vector3(sd, 0, 0), k.col)
		k.poly([b * Vector3(-0.34, 0.02, 1.18), b * Vector3(0.34, 0.02, 1.18), b * Vector3(0.36, 0.06, 1.78), b * Vector3(-0.36, 0.06, 1.78)], Vector3.UP, k.col)
		k.poly([b * Vector3(-0.36, 0.06, 1.78), b * Vector3(0.36, 0.06, 1.78), b * Vector3(0.28, -l, 1.90), b * Vector3(-0.28, -l, 1.90)], b * Vector3.BACK, k.col)
	k.mat(PULP, 0, 1).cyl(1.30, -0.16, -0.02, 22, 0.0)
	k.mat(Color("7a1f22"), 0, 1).cyl(0.92, -0.02, 0.0, 20, 0.0)
	k.mat(BONE, 0, 1).cyl(0.40, -0.02, 0.22, 12, 0.03)
	k.mat(INK, 0, 1).cyl(0.17, 0.215, 0.235, 10, 0.0)
	k.home()
	d.palm = k.mesh(toon)
	k = Kit.new() # the eye on the back of it
	k.at(Vector3.ZERO, Vector3(18, 0, 0)).mat(Color("fff8e6"), 0, 1).blob(Vector3.ZERO, Vector3(0.72, 0.42, 0.72), 22, 12)
	k.mat(vein, 0, 1).hoop(0.74, 0.13, 26, 8)
	k.home()
	d.eye = k.mesh(toon)
	k = Kit.new()
	k.mat(Pal.RED, 0, 1, 1.0).blob(Vector3(0, 0.27, 0), Vector3(0.36, 0.17, 0.36), 18, 8)
	k.mat(INK, 0, 1).blob(Vector3(0, 0.38, 0), Vector3(0.15, 0.10, 0.20), 12, 7)
	d.iris = k.mesh(toon)
	for kind in 2:                                                                                                  # finger bones, thumb bones
		var w := 1.12 if kind else 1.0
		for s in 3:
			for ring in (2 if s == 0 and kind == 0 else 1):
				k = Kit.new()
				var r0: float = [0.42, 0.36, 0.31][s] * w
				var r1: float = [0.36, 0.31, 0.20][s]
				k.mat(fl, 0, 1).tube([Vector3.ZERO, Vector3(0, 0.03, -0.5), Vector3(0, 0, -1.0)], [r0, (r0 + r1) * 0.52, r1], 14)
				k.blob(Vector3(0, 0, -1.0), Vector3.ONE * r1 * 1.06, 12, 8)
				if s < 2:
					k.mat(vein, 0, 1)                                                                               # wrinkles over the joint
					for q in 2:
						k.tube([Vector3(-r1 * 0.75, r1 * 0.62, -0.93 + q * 0.12), Vector3(0, r1 * 1.03, -0.95 + q * 0.12), Vector3(r1 * 0.75, r1 * 0.62, -0.93 + q * 0.12)], [0.012, 0.03, 0.012], 5)
				else:
					k.at(Vector3(0, 0.10, -0.92), Vector3(-10, 0, 0)).mat(Pal.NAIL, 0, 1).slab([Vector2(-0.17, -0.10), Vector2(0.17, -0.10), Vector2(0.19, 0.1), Vector2(-0.19, 0.1)], 0.42)
					k.home().horn(Vector3(0, 0.06, -1.0), Vector3(0, 0.02, -1.35), Vector3(0, -0.14, -1.62), 0.17, 7, 3)
				if ring:                                                                                            # rings
					k.at(Vector3(0, 0, -0.55), Vector3(90, 0, 0)).mat(gold, 0, 1).cyl(r0 * 1.12, -0.12, 0.12, 16, 0.02)
					k.home().mat([PULP, Color("4d7a4a")][0], 0, 1).blob(Vector3(0, r0 * 1.10, -0.55), Vector3(0.20, 0.17, 0.20), 10, 7)
				d["f%d%d%d" % [kind, s, ring]] = k.mesh(toon)
	d.dims = {hip = 1.0}
	return d

## THE CLOT: a lump of what used to be going round, with two eyes and one thought.
static func _clot() -> Dictionary:
	var d := {}
	var dark := Color("6a1a1c")
	var k := Kit.new()
	k.mat(PULP, 0, 1).blob(Vector3(0, 0.40, 0), Vector3(0.50, 0.44, 0.48), 18, 12)
	for q: Array in [[0.30, 0.62, 0.10, 0.24], [-0.32, 0.50, 0.14, 0.26], [0.06, 0.74, 0.18, 0.22], [-0.16, 0.24, -0.34, 0.20], [0.34, 0.20, -0.22, 0.22], [0.0, 0.18, 0.36, 0.26]]:
		k.blob(Vector3(q[0], q[1], q[2]), Vector3.ONE * q[3], 12, 8)
	k.mat(dark, 0, 1)
	k.tube([Vector3(-0.42, 0.66, -0.10), Vector3(-0.08, 0.90, -0.02), Vector3(0.34, 0.74, -0.16)], [0.03, 0.055, 0.03], 6)
	k.tube([Vector3(0.10, 0.92, 0.16), Vector3(0.40, 0.60, 0.32), Vector3(0.46, 0.26, 0.16)], [0.03, 0.05, 0.02], 6)
	k.mat(INK, 0, 1)
	for s: float in [-1.0, 1.0]:
		k.orb(Vector3(s * 0.17, 0.48, -0.42), Vector3(0.115, 0.13, 0.09), Kit.one(INK), 12, 8)
	k.mat(FLAME, 0, 1, 1.0)
	for s: float in [-1.0, 1.0]:
		k.blob(Vector3(s * 0.16, 0.49, -0.50), Vector3(0.05, 0.065, 0.03), 8, 6)
	k.mat(BONE, 0, 1)                                                                                               # what it has picked up on the way
	k.horn(Vector3(0.22, 0.70, 0.10), Vector3(0.34, 0.98, 0.10), Vector3(0.30, 1.16, 0.0), 0.06, 7, 4)
	k.horn(Vector3(-0.30, 0.62, 0.20), Vector3(-0.52, 0.82, 0.26), Vector3(-0.66, 0.84, 0.18), 0.055, 7, 4)
	d.body = k.mesh(toon)
	d.dims = {parts = [["body", Vector3.ZERO, 0.0, 0.10]], own = 0.9, hops = true}
	return d

## An artery, rooted where it stands. Local -Z is where the heart hangs, Heart.ROOTS metres away.
static func _artery() -> Dictionary:
	var d := {}
	var pale := Color("c2564a")
	var k := Kit.new()                                                                                              # the knot: this is what gets cut
	k.mat(Pal.NAIL, 0, 1).rev([Vector2(1.02, 0.0), Vector2(0.86, 0.16), Vector2(0.62, 0.34), Vector2(0.50, 0.5)], 18, Kit.one(Pal.NAIL))
	k.mat(pale, 0, 1).blob(Vector3(0, 0.78, 0), Vector3(0.66, 0.60, 0.66), 18, 12)
	k.mat(Pal.STEEL, 0, 1)
	for i in 5:                                                                                                     # somebody tried to nail it shut
		var a := TAU * i / 5.0 + 0.4
		k.tube([Vector3(cos(a) * 0.50, 0.84, sin(a) * 0.50), Vector3(cos(a) * 0.92, 1.06, sin(a) * 0.92)], [0.045, 0.045], 6)
		k.at(Vector3(cos(a) * 0.94, 1.07, sin(a) * 0.94)).ball(Vector3.ZERO, 0.095, 8)
		k.home()
	k.mat(BONE, 0, 1)
	for i in 8:
		var a := TAU * i / 8.0
		k.horn(Vector3(cos(a) * 0.92, -0.05, sin(a) * 0.92), Vector3(cos(a) * 1.10, 0.22, sin(a) * 1.10), Vector3(cos(a) * 0.92, 0.48, sin(a) * 0.92), 0.13, 7, 4)
	d.knot = k.mesh(toon)
	var parts := [["knot", Vector3.ZERO, 0.30, 0.10]]
	var bow := func(u: float) -> Vector3: return Vector3(0, 0.95 + sin(u * PI * 0.62) * 2.35, -u * (Heart.ROOTS - 0.9))
	for i in 6:                                                                                                     # the tube, in lengths, so that a beat can be seen going down it
		k = Kit.new()
		var m: Vector3 = bow.call((i + 0.5) / 6.0)
		var pts := []
		var rad := []
		for q in 5:
			pts.append(bow.call((i - 0.04 + q * 0.27) / 6.0) - m)
			rad.append(0.30 + 0.03 * i)
		k.mat(PULP if i % 2 else Color("8a2420"), 0, 1).tube(pts, rad, 14)
		k.mat(Pal.NAIL, 0, 1).tube([pts[1].lerp(pts[2], 0.3), pts[2]], [0.335 + 0.03 * i, 0.335 + 0.03 * i], 14)
		d["t%d" % i] = k.mesh(toon)
		parts.append(["t%d" % i, m, 0.25 - i * 0.04, 0.34])
	d.dims = {parts = parts, own = 1.35}
	return d

## Where the outside of the heart is, this far round and this high up.
static func _skin(a: float, y: float) -> Vector3:
	var o := Vector3(cos(a), 0, sin(a))
	var c := Vector3(0.156 * y, y, 0)                                                                                # it leans
	var prof := [[0.0, 0.55], [0.62, 1.12], [1.32, 1.48], [1.95, 1.52], [2.50, 1.22], [2.78, 0.60]]
	var r := 0.5
	for i in prof.size() - 1:
		if y >= prof[i][0] and y <= prof[i + 1][0]:
			r = lerpf(prof[i][1], prof[i + 1][1], (y - prof[i][0]) / (prof[i + 1][0] - prof[i][0]))
	var s := Vector3(1.06, 1.12, 1.10)                                                                              # the smaller half in front, see _heart
	var u := (c - Vector3(0.66, 1.62, -0.34)) / s
	var w := o / s
	var h := pow(u.dot(w), 2) - w.length_squared() * (u.length_squared() - 1.0)
	if h > 0:
		r = maxf(r, (-u.dot(w) + sqrt(h)) / w.length_squared())
	return c + o * (r + 0.02)

## THE HEART. People have been leaving things in it for a very long time.
static func _heart() -> Dictionary:
	var d := {}
	var dark := Color("7a201d")
	var pale := Color("c2564a")
	var k := Kit.new()                                                                                              # the two big chambers, tip down in the ground
	k.at(Vector3(0, 0, 0), Vector3(0, 0, -9)).mat(PULP, 0, 1)
	k.rev([Vector2(0.0, -0.3), Vector2(0.55, 0.0), Vector2(1.12, 0.62), Vector2(1.48, 1.32), Vector2(1.52, 1.95), Vector2(1.22, 2.50), Vector2(0.60, 2.78), Vector2(0, 2.80)], 26, Kit.one(PULP))
	k.home().mat(Color("ab3a30"), 0, 1).blob(Vector3(0.66, 1.62, -0.34), Vector3(1.06, 1.12, 1.10), 20, 14)
	k.mat(dark, 0, 1)
	for v: Array in [                                                                                               # veins: [degrees round, height] with minus 90 in front, down over the outside
			[[-62, 2.45], [-50, 2.05], [-34, 1.65], [-30, 1.2], [-44, 0.75], [-60, 0.45]], [[-46, 1.95], [-26, 1.85], [-8, 1.5], [0, 1.0]], [[-32, 1.4], [-14, 1.1], [-16, 0.7]],
			[[-118, 2.45], [-130, 2.05], [-146, 1.65], [-142, 1.2], [-126, 0.8]], [[-134, 1.95], [-158, 1.8], [-174, 1.4], [-168, 0.95]], [[-145, 1.45], [-160, 1.1], [-156, 0.7]],
			[[40, 2.45], [52, 2.0], [44, 1.5], [58, 0.95]], [[110, 2.45], [98, 1.95], [112, 1.5], [104, 0.9]], [[50, 1.9], [72, 1.6], [80, 1.1]], [[152, 2.3], [146, 1.8], [160, 1.4], [150, 0.9]]]:
		var pts := []
		var rad := []
		for i in v.size() * 3 - 2:
			var a: Array = v[i / 3]
			var b: Array = v[mini(i / 3 + 1, v.size() - 1)]
			pts.append(_skin(deg_to_rad(lerpf(a[0], b[0], (i % 3) / 3.0)), lerpf(a[1], b[1], (i % 3) / 3.0)))
			rad.append(lerpf(0.10, 0.035, i / (v.size() * 3.0 - 3.0)))
		k.tube(pts, rad, 7)
	d.low = k.mesh(toon)
	k = Kit.new()                                                                                                   # the two small ones, and what goes out of the top
	k.mat(dark, 0, 1)
	k.blob(Vector3(0.92, 0.12, 0.10), Vector3(0.80, 0.66, 0.84), 18, 12)
	k.blob(Vector3(-0.94, 0.02, 0.16), Vector3(0.74, 0.60, 0.80), 18, 12)
	k.mat(pale, 0, 1).tube([Vector3(0.10, 0.0, 0.10), Vector3(0.10, 0.95, 0.12), Vector3(-0.36, 1.46, 0.20), Vector3(-0.96, 1.30, 0.34), Vector3(-1.16, 0.72, 0.52)], [0.52, 0.46, 0.44, 0.38, 0.34], 16)
	k.mat(Color("7f5a72"), 0, 1).tube([Vector3(0.48, 0.1, -0.30), Vector3(0.62, 0.92, -0.28), Vector3(1.10, 1.30, -0.10)], [0.40, 0.36, 0.34], 14)
	for q: Array in [[Vector3(1.02, 1.24, -0.13), Vector3(1.20, 1.37, -0.06), 0.42], [Vector3(-1.13, 0.80, 0.50), Vector3(-1.20, 0.60, 0.55), 0.41]]:  # cut ends, capped in bone
		k.mat(BONE, 0, 1).tube([q[0], q[1]], [q[2], q[2]], 14)
		k.mat(INK, 0, 1).blob(q[1], Vector3.ONE * q[2] * 0.66, 12, 8)
	k.mat(BONE, 0, 1).at(Vector3(0.10, 1.02, 0.12), Vector3(0, 0, 8)).hoop(0.50, 0.10, 22, 7)
	k.at(Vector3(-0.10, 1.62, 0.14))                                                                                # it has been on fire since before the town had a name
	flame(k, 4.4)
	k.at(Vector3(0.22, 1.42, 0.06), Vector3(0, 0, -16))
	flame(k, 2.6)
	k.at(Vector3(-0.46, 1.46, 0.20), Vector3(0, 0, 18))
	flame(k, 2.8)
	k.home()
	candle(k, Vector3(0.92, 0.70, 0.06), 0.34, 1.5)
	candle(k, Vector3(1.18, 0.56, 0.36), 0.20, 1.4)
	candle(k, Vector3(-0.98, 0.52, -0.22), 0.26, 1.4)
	d.top = k.mesh(toon)
	k = Kit.new()                                                                                                   # the wound in front: this is where it looks at you from
	k.at(Vector3(0, 0, 0), Vector3(8, 0, 0))
	k.mat(pale, 0, 1).blob(Vector3(0, 0, 0.10), Vector3(0.74, 0.86, 0.34), 20, 12)
	k.mat(INK, 0, 1).blob(Vector3(0, 0, -0.10), Vector3(0.60, 0.71, 0.30), 20, 12)
	k.mat(BONE, 0, 1).blob(Vector3(0, 0, -0.17), Vector3(0.52, 0.62, 0.30), 20, 12)                                  # the valve: three leaves that no longer quite meet
	k.mat(INK, 0, 1)
	for i in 3:
		var b := Basis(Vector3.BACK, TAU * i / 3.0)
		var pts := []
		for q in 5:
			var e: Vector3 = b * Vector3(0, -0.60 * q / 4.0, 0)
			pts.append(Vector3(e.x, e.y, -0.17 - 0.30 * sqrt(maxf(0.0, 1.0 - pow(e.x / 0.52, 2) - pow(e.y / 0.62, 2)))))
		k.tube(pts, [0.17, 0.12, 0.075, 0.05, 0.03], 8)
	k.mat(FLAME, 0, 1, 1.0).blob(Vector3(0, 0, -0.60), Vector3(0.085, 0.10, 0.06), 10, 7)
	d.wound = k.mesh(toon)
	k = Kit.new()                                                                                                   # a crown of thorns, worn low
	k.mat(IRON, 0, 1).at(Vector3.ZERO, Vector3(5, 0, -7)).hoop(1.60, 0.085, 34, 7)
	k.at(Vector3(0, 0.12, 0), Vector3(-6, 40, 6)).hoop(1.58, 0.065, 34, 6)
	k.home().mat(BONE, 0, 1)
	for i in 15:
		var a := TAU * i / 15.0
		if absf(angle_difference(a, -PI * 0.5)) < 0.40:                                                                # not across the wound
			continue
		var o := Vector3(cos(a), 0, sin(a))
		var y := 0.10 * sin(i * 2.3)
		k.horn(o * 1.56 + Vector3(0, y, 0), o * 1.92 + Vector3(0, y + 0.10, 0), o * 2.22 + Vector3(0, y + (0.34 if i % 2 else -0.14), 0), 0.12, 7, 4)
	d.thorns = k.mesh(toon)
	k = Kit.new()                                                                                                   # the cup of ribs it was set down in
	k.mat(BONE, 0, 1)
	for i in 11:
		var a := TAU * i / 11.0 + 0.2
		var o := Vector3(cos(a), 0, sin(a))
		k.horn(o * 1.15 + Vector3(0, -0.15, 0), o * 1.72 + Vector3(0, 0.30, 0), o * 1.46 + Vector3(0, 1.02 + 0.16 * (i % 3), 0), 0.20, 8, 6)
	k.mat(Pal.NAIL, 0, 1).rev([Vector2(1.52, 0.0), Vector2(1.34, 0.16), Vector2(0.9, 0.24)], 22, Kit.one(Pal.NAIL))
	d.cup = k.mesh(toon)
	d.dims = {parts = [["low", Vector3.ZERO, 0.12, 0.085], ["top", Vector3(0, 2.62, 0.10), 0.0, 0.075], ["wound", Vector3(-0.06, 1.62, -1.42), 0.14, 0.12], ["thorns", Vector3(0, 1.02, 0), 0.13, 0.04], ["cup", Vector3.ZERO, 0.0, 0.0]]}
	return d

## Which of its six looks a spade has: 0 as issued, then from +3, +5, +7, +9 and at +10.
static func tier(plus: int) -> int:
	return [0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 5][clampi(plus, 0, 10)]

## The spade, a little more of a mouth every time: teeth, then black iron on fire, then the blade splits into a jaw, then ribs and
## candles, then an eye (see eye()). Every plus is a notch in the handle. shut: the jaw is closed. FormArt draws the same weapon on paper.
static func blade(plus: int, shut := false) -> Mesh:
	shut = shut and tier(plus) >= 3
	return _once("blade%d%s" % [plus, shut], func() -> Mesh:
		var k := Kit.new()
		var look := tier(plus)
		var face: Color = Pal.STEEL if look < 2 else Color("4a4350")
		k.mat(WOOD if look < 2 else Color("2a1d26"), 0, 1).tube([Vector3(0, 0, 0.52), Vector3(0, 0, -1.05)], [0.045, 0.045], 9)
		k.mat(WOOD if look < 1 else Pal.YEL, 0, 1).tube([Vector3(-0.17, 0, 0.55), Vector3(0.17, 0, 0.55)], [0.05, 0.05], 8)
		k.mat(IRON, 0, 1).tube([Vector3(0, 0.01, -0.86), Vector3(0, 0.02, -1.25 if look < 3 else -1.10)], [0.075, 0.05], 8)
		k.mat(Pal.YEL, 0, 1)
		for i in plus:                                                                                              # notches
			k.box(Vector3(0, 0, 0.44 - i * 0.075), Vector3(0.11, 0.11, 0.032), 0.0)
		var w: float = [1.0, 1.10, 1.20, 1.24, 1.28, 1.32][look]
		var gape := 0.0 if look < 3 else (0.03 if shut else 0.27 + 0.04 * (look - 3))
		var hinge := Vector3(0, 0, -1.0)
		for s: float in [-1.0, 1.0]:                                                                                # two leaves, folded a little along the middle
			var leaf := Transform3D(Basis(Vector3.UP, -s * gape), hinge) * Transform3D(Basis.IDENTITY, -hinge)
			k.xf = leaf
			var b := Basis(Vector3.BACK, s * 0.20)
			var out := [Vector2(0, -0.98), Vector2(0.24, -0.98), Vector2(0.37, -1.10), Vector2(0.38, -1.66), Vector2(0.23, -2.02), Vector2(0, -2.26)]
			var lip := [Vector2(0.27, -1.04), Vector2(0.37, -1.10), Vector2(0.38, -1.66), Vector2(0.23, -2.02), Vector2(0, -2.26), Vector2(0, -2.14), Vector2(0.17, -1.95), Vector2(0.29, -1.63), Vector2(0.28, -1.14)]
			var tone := face if s < 0 else (Color("8d8791") if look < 2 else IRON)                                    # one leaf is always the darker one
			k.mat(tone, 0, 1)
			for sd: float in [-1.0, 1.0]:                                                                          # both sides: in play you mostly see the back
				k.poly(out.map(func(q: Vector2) -> Vector3: return b * Vector3(q.x * s * w, sd * 0.03, q.y)), Vector3(0, sd, 0), tone)
			for i in out.size() if look > 2 else out.size() - 1:                                                      # a split blade has an inner side too
				var p: Vector2 = out[i]
				var q: Vector2 = out[(i + 1) % out.size()]
				k.poly([b * Vector3(p.x * s * w, 0.03, p.y), b * Vector3(q.x * s * w, 0.03, q.y), b * Vector3(q.x * s * w, -0.03, q.y), b * Vector3(p.x * s * w, -0.03, p.y)], b * Vector3(s if i < out.size() - 1 else -s, 0, -0.2), tone.darkened(0.15))
			for i in 3:                                                                                             # sharpened rim
				var e: Color = [Pal.CREAM, Pal.YEL, FLAME][mini(look, 2)]
				var p0: Vector2 = lip[1 + i]
				var p1: Vector2 = lip[2 + i]
				var q0: Vector2 = lip[8 - i]
				var q1: Vector2 = lip[7 - i]
				k.mat(e, 0, 1, 1.0 if look > 1 else 0.0)
				for y: float in [-0.038, 0.038]:
					k.poly([p0, p1, q1, q0].map(func(q: Vector2) -> Vector3: return b * Vector3(q.x * s * w, y, q.y)), Vector3(0, y, 0), e)
			if look > 0:
				k.mat(BONE, 0, 1)
				for i in 4 if look < 3 else 5:                                                                       # teeth
					var z := -1.16 - i * 0.17
					var x := 0.36 if i < 4 else 0.29
					k.horn(b * Vector3(s * x * w, 0, z), b * Vector3(s * (x + 0.10) * w, 0, z - 0.02), b * Vector3(s * (x + 0.20 + 0.03 * look) * w, 0, z - 0.08), 0.065, 6, 2)
			if look > 1:                                                                                            # fire between the teeth
				for i in 3 if look < 3 else 2:
					var z: float = -1.25 - i * 0.25 if look < 3 else -1.42 - i * 0.42
					var x: float = [0.36, 0.37, 0.31][i] if look < 3 else [0.38, 0.27][i]
					_fire(k, leaf, b * Vector3(s * x * w, 0.0, z), Vector3(s * 0.8, 0.1, -0.85 - i * 0.2), [0.0, 0.0, 0.8, 0.8, 0.8, 0.9][look] * (1.0 + 0.25 * (i % 2)))
			if look > 2:                                                                                            # and more teeth inside the mouth
				k.xf = leaf
				k.mat(Pal.CREAM, 0, 1)
				for i in 5:
					var z := -1.34 - i * 0.18
					k.horn(b * Vector3(s * 0.01, 0, z), b * Vector3(-s * 0.06, 0, z - 0.01), b * Vector3(-s * (0.15 + 0.04 * (i % 2)), 0, z - 0.03), 0.065, 6, 2)
			if look > 3:                                                                                            # candles down the back
				for c: Array in [[0.38, -1.52, 0.20], [0.30, -1.88, 0.24], [0.13, -2.14, 0.18]]:
					var d := Vector3(s * 0.45, 0.12, -0.9).normalized()
					var at := b * Vector3(s * c[0] * w * 0.97, 0, c[1])
					k.xf = leaf * Transform3D(Basis(Quaternion(Vector3.UP, d)), at)
					k.mat(WAX, 0, 1).cyl(0.055, 0, c[2], 8, 0.01)
					_fire(k, leaf, at + d * c[2], d, 0.6)
		k.home()
		if look > 0:                                                                                                # red binding
			k.mat(Pal.ROOF, 0, 1).at(Vector3(0, 0, -0.68), Vector3(90, 0, 0)).cyl(0.075, -0.14, 0.14, 10, 0.0)
			k.home()
		if look == 2:                                                                                               # the lamp burning in it
			k.at(Vector3(0, 0, -1.52)).mat(FLAME, 0, 1, 1.0).cyl(0.13, -0.07, 0.07, 14, 0.0)
			k.mat(INK, 0, 1).box(Vector3.ZERO, Vector3(0.03, 0.16, 0.26), 0.0)
			k.home()
		if look > 2 and not shut:                                                                                   # the throat
			_fire(k, Transform3D.IDENTITY, Vector3(0, -0.02, -1.06), Vector3(0, -0.05, -1), 1.7)
			k.home()
		if look > 3:                                                                                                # a spine, and ribs round the hand
			k.mat(BONE, 0, 1)
			for i in 4:
				var z := -0.20 - i * 0.115
				k.box(Vector3(0, 0, z), Vector3(0.15, 0.13, 0.065), 0.02)
				if i % 2 == 0: continue
				for s: float in [-1.0, 1.0]:
					k.tube([Vector3(0, 0.02, z), Vector3(s * 0.20, 0.05, z - 0.06), Vector3(s * 0.31, 0.02, z + 0.06), Vector3(s * 0.25, -0.02, z + 0.22)], [0.045, 0.045, 0.04, 0.015], 7)
		if look > 4:                                                                                                # the socket
			k.at(EYE).mat(IRON, 0, 1).hoop(0.25, 0.075, 20, 7)
			k.mat(BONE, 0, 1)
			for i in 9:
				var o := Vector3(cos(TAU * i / 9), 0, sin(TAU * i / 9))
				k.horn(o * 0.29, o * 0.36, o * 0.44 + Vector3(0, 0.03, 0), 0.055, 6, 2)
			k.home()
		return Kit.smooth(k.mesh(toon), 35.0))

const EYE := Vector3(0, 0.02, -1.24)
## The eye in the jaw of a +10. It looks along -Z; the hero turns it.
static func eye() -> Mesh:
	return _once("eye", func() -> Mesh:
		var k := Kit.new()
		k.mat(Pal.CREAM, 0, 1, 1.0).ball(Vector3.ZERO, 0.21, 16)
		k.mat(INK, 0, 1).orb(Vector3(0, 0, -0.085), Vector3(0.155, 0.155, 0.135), Kit.one(INK), 16, 8)
		k.mat(Pal.YEL, 0, 1, 1.0).orb(Vector3(0, 0, -0.105), Vector3(0.125, 0.125, 0.125), Kit.one(Pal.YEL), 16, 8)
		k.mat(INK, 0, 1).orb(Vector3(0, 0, -0.125), Vector3(0.045, 0.115, 0.117), Kit.one(INK), 10, 8)
		return Kit.smooth(k.mesh(toon), 60.0))

## A flame at p, leaning along d, in the space of `from`.
static func _fire(k: Kit, from: Transform3D, p: Vector3, d: Vector3, s: float) -> void:
	k.xf = from * Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())), p)
	flame(k, s)

# ================================================================== things
## The coffer the Hand leaves behind: a jaw with a hinge.
static func chest_body() -> Mesh:
	return _once("chest", func() -> Mesh:
		var k := Kit.new()
		k.mat(Pal.ROOF, 0, 1).box(Vector3(0, 0.34, 0), Vector3(1.26, 0.54, 0.78), 0.02, Vector2(1.08, 1.08))
		for x: float in [-0.44, 0.44]:
			k.mat(IRON, 0, 1).box(Vector3(x, 0.34, 0), Vector3(0.15, 0.56, 0.81), 0.0, Vector2(1.08, 1.08))
		k.mat(Pal.YEL, 0, 1, 1.0).box(Vector3(0, 0.605, 0), Vector3(1.14, 0.04, 0.64), 0.0)
		for i in 20:
			var o := Vector3(0.96 * fposmod(sin(i * 12.99) * 437.58, 1.0) - 0.48, 0.64, 0.48 * fposmod(sin(i * 78.23) * 437.58, 1.0) - 0.24)
			k.mat([FLAME, BONE, YEL2, Pal.CREAM][i % 4], 0, 1).blob(o, Vector3(0.10, 0.06, 0.09) * (0.8 + 0.4 * fmod(i * 0.7, 1.0)), 9, 6)
		k.mat(IRON, 0, 1).box(Vector3(0, 0.07, 0), Vector3(1.40, 0.14, 0.92), 0.02)
		k.mat(BONE, 0, 1)
		for i in 9:                                                                                                 # lower teeth
			k.box(Vector3(-0.60 + i * 0.15, 0.66, -0.43), Vector3(0.125, 0.17 + 0.03 * (i % 2), 0.11), 0.02)
		for sd: float in [-1.0, 1.0]:
			for i in 4:
				k.box(Vector3(sd * 0.68, 0.65, -0.26 + i * 0.17), Vector3(0.11, 0.15, 0.14), 0.02)
		k.mat(IRON, 0, 1).at(Vector3(0, 0.34, -0.46), Vector3(-90, 0, 0)).cyl(0.17, -0.02, 0.04, 20, 0.01)
		k.mat(FLAME, 0, 1, 1.0).box(Vector3(0, 0.05, 0.0), Vector3(0.06, 0.03, 0.14), 0.0)
		k.cyl(0.055, 0.03, 0.06, 12, 0.0)
		k.home()
		return Kit.smooth(k.mesh(toon), 40.0))

static func chest_lid() -> Mesh:
	return _once("chest_lid", func() -> Mesh: # the origin is the hinge
		var k := Kit.new()
		var n := 8
		for i in n:                                                                                                 # the crown of a skull
			var a0 := PI * i / n
			var a1 := PI * (i + 1) / n
			var p0 := Vector3(0, 0.10 + sin(a0) * 0.44, -0.42 + cos(a0) * 0.50)
			var p1 := Vector3(0, 0.10 + sin(a1) * 0.44, -0.42 + cos(a1) * 0.50)
			var out := Vector3(0, sin((a0 + a1) * 0.5), cos((a0 + a1) * 0.5))
			for j in 5:
				var x0: float = [-0.70, -0.52, -0.36, 0.36, 0.52][j]
				var x1: float = [-0.52, -0.36, 0.36, 0.52, 0.70][j]
				var c := IRON if j in [1, 3] else BONE
				k.mat(c, 0, 1).poly([p0 + Vector3(x0, 0, 0), p0 + Vector3(x1, 0, 0), p1 + Vector3(x1, 0, 0), p1 + Vector3(x0, 0, 0)], out, c)
			for sd: float in [-1.0, 1.0]:
				k.mat(BON2, 0, 1).poly([Vector3(0.70 * sd, 0.10, -0.42), p0 + Vector3(0.70 * sd, 0, 0), p1 + Vector3(0.70 * sd, 0, 0)], Vector3(sd, 0, 0), BON2)
		k.mat(INK, 0, 1).poly([Vector3(-0.68, 0.10, -0.90), Vector3(0.68, 0.10, -0.90), Vector3(0.68, 0.10, 0.06), Vector3(-0.68, 0.10, 0.06)], Vector3(0, -1, 0), INK)
		for sd: float in [-1.0, 1.0]:
			k.orb(Vector3(sd * 0.22, 0.27, -0.83), Vector3(0.13, 0.11, 0.09), Kit.one(INK), 12, 8)                     # sockets
		k.mat(BONE, 0, 1)
		for i in 9:                                                                                                 # upper teeth
			k.box(Vector3(-0.60 + i * 0.15, 0.10, -0.90), Vector3(0.13, 0.12, 0.10), 0.02)
		return Kit.smooth(k.mesh(toon), 40.0))

## The end of Last Rites: a headstone with nobody's name on it yet. The origin is where it meets the ground.
static func stone() -> Mesh:
	return _once("stone", func() -> Mesh:
		var k := Kit.new()
		k.mat(Pal.STONEC, 0, 1).slab([Vector2(-0.62, -0.9), Vector2(0.62, -0.9), Vector2(0.62, 1.20), Vector2(0.44, 1.62), Vector2(0, 1.82), Vector2(-0.44, 1.62), Vector2(-0.62, 1.20)], 0.34, Color("7d736c"))
		k.mat(INK, 0, 1)
		for s: float in [-1.0, 1.0]:                                                                                 # a skull cut into both faces
			k.orb(Vector3(-0.15, 1.16, s * 0.17), Vector3(0.11, 0.13, 0.04), Kit.one(INK), 12, 8)
			k.orb(Vector3(0.15, 1.16, s * 0.17), Vector3(0.11, 0.13, 0.04), Kit.one(INK), 12, 8)
			k.at(Vector3(0, 0.90, s * 0.17)).slab([Vector2(-0.05, 0), Vector2(0.05, 0), Vector2(0, 0.12)], 0.03)
			k.home()
			for i in 4:
				k.box(Vector3(-0.15 + i * 0.10, 0.74, s * 0.17), Vector3(0.045, 0.13, 0.03), 0.0)
			k.box(Vector3(0, 0.42, s * 0.17), Vector3(0.80, 0.05, 0.03), 0.0)
			k.box(Vector3(0, 0.28, s * 0.17), Vector3(0.60, 0.05, 0.03), 0.0)
		k.mat(IRON, 0, 1).box(Vector3(0, 1.36 + 0.24, 0), Vector3(0.10, 0.02, 0.36), 0.0)
		return Kit.smooth(k.mesh(toon), 40.0))

## Bone Orchard: a rib coming up for air.
static func spike() -> Mesh:
	return _once("spike", func() -> Mesh:
		var k := Kit.new()
		k.mat(BONE, 0, 1)
		k.horn(Vector3(0, -0.1, 0), Vector3(0.10, 1.05, 0), Vector3(-0.30, 2.05, 0), 0.24, 9, 7)
		k.horn(Vector3(0.20, -0.1, 0.05), Vector3(0.52, 0.55, 0.05), Vector3(0.38, 1.30, 0.05), 0.16, 8, 6)
		k.horn(Vector3(-0.22, -0.1, -0.05), Vector3(-0.55, 0.45, -0.05), Vector3(-0.62, 1.02, -0.05), 0.14, 8, 6)
		k.mat(BON2, 0, 1).blob(Vector3(0, 0.05, 0), Vector3(0.42, 0.20, 0.30), 12, 7)
		return Kit.smooth(k.mesh(toon), 60.0))

## A ring of candles, two metres across: stand inside it.
static func vigil() -> Mesh:
	return _once("vigil", func() -> Mesh:
		var k := Kit.new()
		for i in 13:
			var a := TAU * i / 13.0
			candle(k, Vector3(cos(a), 0, sin(a)) * 2.0, 0.30 + (i * 37 % 10) * 0.055, 1.15)
		return Kit.smooth(k.mesh(toon), 50.0))
