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
	return _once(kind, func() -> Dictionary: return Kit.smooth_all({"gunner": _gunner, "brute": _brute, "boss": _boss, "clot": _clot, "heart": _heart, "artery": _artery, "dummy": _dummy}[kind].call(), 50.0))

## The skeleton that fits this figure. The Left Hand has fingers where the others have limbs, and some have neither.
static func rig(kind: String) -> Rig:
	if kind == "dummy":
		return PostRig.new()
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
## A closed sheet round the Y axis, for cloth and brims that are not round: f(turn 0..1 from the front, row) gives a point, c(turn, row) its colour.
## side: which way it looks. Vector3.ZERO: outwards.
static func _wrap(k: Kit, n: int, rows: int, f: Callable, c: Callable, side := Vector3.ZERO, from := 0.0, to := 1.0) -> void:
	for i in n:
		var u := lerpf(from, to, float(i) / n)
		var v := lerpf(from, to, float(i + 1) / n)
		for j in rows - 1:
			var a: Vector3 = f.call(u, j)
			var b: Vector3 = f.call(v, j)
			k.poly([a, b, f.call(v, j + 1), f.call(u, j + 1)], side if side != Vector3.ZERO else Vector3(a.x + b.x, 0.1, a.z + b.z), c.call((u + v) * 0.5, j))

## The point this far round from the front, at this distance.
static func _round(u: float, r: float, y: float, wide := 1.0) -> Vector3:
	return Vector3(sin(TAU * u) * r * wide, y, -cos(TAU * u) * r)

## THE GRAVEDIGGER: twenty years of holes, and it shows. Torn yellow oilskins over a back like a door, somebody's ribs strapped on for armour,
## a skull on one shoulder and iron on the other, a jawbone for a face, a spade on his back, a hammer, and a lantern for a fist.
const HIDE_ := Color("4a2a22")
const MUD := Color("8f6212")
const WRAP := [Color("d9c7a4"), Color("b39c72")]
const GLOVE := Color("2a1d20")
static func _hero() -> Dictionary:
	var d := {}
	var k := Kit.new() # what is left of the coat, open at the front
	k.mat(YEL, 0, 1)
	var hem := func(u: float) -> float: # long at the back, and no two strips alike
		return -0.44 - 0.13 * sin(PI * u) - 0.12 * absf(sin(u * 23.0)) + 0.07 * sin(u * 61.0)
	_wrap(k, 44, 5, func(u: float, j: int) -> Vector3:
		var f := j / 4.0
		var r := lerpf(0.29, 0.50, pow(f, 0.8)) + 0.045 * f * sin(u * TAU * 7.0)
		return _round(u, r, lerpf(0.14, hem.call(u), f), 1.12), func(u: float, j: int) -> Color: return MUD if j == 3 else (YEL2 if j == 2 and sin(u * 47.0) > 0.35 else YEL), Vector3.ZERO, 0.055, 0.945)
	k.mat(HIDE_, 0, 1).box(Vector3(0, -0.16, -0.27), Vector3(0.24, 0.42, 0.05), 0.02, Vector2(1.2, 1.0)) # apron
	k.mat(Color("8a7650"), 0, 1) # a coil of rope on the left hip
	for i in 3:
		k.at(Vector3(-0.37 - 0.025 * i, -0.06, 0.02 + 0.02 * i), Vector3(6, 8, 84 + i * 5)).hoop(0.125 - 0.012 * i, 0.026, 16, 5)
	k.home().mat(BONE, 0, 1).blob(Vector3(0.21, -0.10, -0.33), Vector3(0.080, 0.088, 0.080), 12, 8) # and somebody small on the right one
	k.box(Vector3(0.21, -0.185, -0.345), Vector3(0.085, 0.045, 0.07), 0.01)
	k.mat(INK, 0, 1)
	for s: float in [-1.0, 1.0]:
		k.blob(Vector3(0.21 + s * 0.032, -0.095, -0.402), Vector3(0.022, 0.026, 0.016), 7, 5)
	d.hips = k.mesh(toon)

	k = Kit.new() # a barrel of a man
	k.at(Vector3.ZERO, Vector3.ZERO, Vector3(1.20, 1, 1)).mat(YEL, 0, 1).rev([Vector2(0.27, -0.02), Vector2(0.30, 0.14), Vector2(0.365, 0.36), Vector2(0.33, 0.52), Vector2(0.16, 0.64)], 20, Kit.one(YEL))
	k.mat(HIDE_, 0, 1).rev([Vector2(0.300, 0.00), Vector2(0.318, 0.02), Vector2(0.322, 0.11), Vector2(0.305, 0.13)], 20, Kit.one(HIDE_)) # belt
	k.home().mat(IRON, 0, 1).box(Vector3(0, 0.065, -0.325), Vector3(0.17, 0.15, 0.05), 0.02)
	k.mat(BONE, 0, 1).box(Vector3(0, 0.062, -0.352), Vector3(0.028, 0.10, 0.02), 0.0).box(Vector3(0, 0.082, -0.352), Vector3(0.080, 0.026, 0.02), 0.0)
	k.mat(BONE, 0, 1).tube([Vector3(0, 0.47, -0.355), Vector3(0, 0.33, -0.395), Vector3(0, 0.18, -0.340)], [0.040, 0.036, 0.022], 7) # ribs, not his
	for i in 4:
		for s: float in [-1.0, 1.0]:
			var pts := []
			for q in 6:
				var u: float = s * (0.012 + q * 0.040)
				pts.append(_round(u, [0.385, 0.405, 0.400, 0.365][i], 0.475 - i * 0.082 - 0.010 * q * q * 0.35, 1.16))
			k.tube(pts, [0.030, 0.031, 0.030, 0.027, 0.022, 0.010], 6)
	_wrap(k, 40, 3, func(u: float, j: int) -> Vector3: # a mantle over the shoulders, torn along the edge
		return _round(u, [0.17, 0.37, 0.455][j], [0.655, 0.545, 0.36 - 0.075 * absf(sin(u * 27.0)) + 0.03 * sin(u * 71.0)][j], 1.20), func(_u: float, j: int) -> Color: return YEL if j == 0 else YEL2, Vector3.ZERO, 0.165, 0.835)
	_wrap(k, 26, 3, func(u: float, j: int) -> Vector3: # a collar that stands up round his neck
		var back := pow(sin(PI * u), 0.6)
		return _round(u, [0.185, 0.245, 0.315][j], [0.60, 0.68, 0.70 + 0.12 * back - 0.05 * absf(sin(u * 31.0))][j], 1.12), func(_u: float, j: int) -> Color: return HIDE_ if j == 0 else YEL2, Vector3.ZERO, 0.10, 0.90)
	# right shoulder: whoever that was. He looks where the digger looks
	k.at(Vector3(0.475, 0.565, -0.02), Vector3(-14, -24, -16))
	k.mat(BONE, 0, 1).blob(Vector3(0, 0.03, 0.02), Vector3(0.175, 0.155, 0.195), 16, 11)
	k.box(Vector3(0, -0.055, -0.135), Vector3(0.20, 0.085, 0.11), 0.02, Vector2(1.15, 1.0))
	k.mat(BON2, 0, 1).box(Vector3(0, 0.055, -0.158), Vector3(0.25, 0.045, 0.05), 0.015)
	k.mat(INK, 0, 1)
	for s: float in [-1.0, 1.0]:
		k.blob(Vector3(s * 0.070, 0.005, -0.168), Vector3(0.048, 0.045, 0.030), 9, 6)
	k.box(Vector3(0, -0.035, -0.190), Vector3(0.026, 0.040, 0.02), 0.0)
	for i in 4:
		k.box(Vector3(-0.060 + i * 0.040, -0.080, -0.190), Vector3(0.009, 0.050, 0.012), 0.0)
	k.mat(IRON, 0, 1)
	for i in 3: # nailed on
		k.horn(Vector3(0.03, 0.155 - i * 0.030, -0.06 + i * 0.095), Vector3(0.05, 0.22 - i * 0.02, -0.06 + i * 0.10), Vector3(0.10, 0.31 - i * 0.045, -0.05 + i * 0.11), 0.040, 7, 3)
	# left shoulder: three plates of old iron
	for i in 3:
		k.at(Vector3(-0.415 - i * 0.055, 0.60 - i * 0.080, 0.0), Vector3(0, 0, 24 + i * 15))
		k.mat([Color("6f6872"), Color("5b5560"), IRON][i], 0, 1).blob(Vector3.ZERO, Vector3(0.155 - i * 0.008, 0.110, 0.225 - i * 0.012), 14, 7, -0.05)
		k.mat(BON2, 0, 1)
		for s: float in [-1.0, 1.0]:
			k.ball(Vector3(-0.09, 0.055, s * 0.125), 0.020, 7)
	k.at(Vector3(-0.44, 0.66, 0.0), Vector3(0, 0, 22)).mat(Pal.STEEL, 0, 1).horn(Vector3(0, 0.02, 0), Vector3(-0.01, 0.10, 0), Vector3(-0.05, 0.21, 0), 0.050, 7, 3)
	k.home().mat(HIDE_, 0, 1) # the strap that holds all of it, and the spade behind it
	k.tube([Vector3(-0.34, 0.56, -0.20), Vector3(-0.10, 0.36, -0.43), Vector3(0.16, 0.16, -0.38), Vector3(0.34, 0.08, -0.14)], [0.034, 0.036, 0.036, 0.034], 6)
	k.mat(WOOD, 0, 1).tube([Vector3(-0.30, 0.74, 0.40), Vector3(0.20, -0.14, 0.44)], [0.034, 0.034], 8)
	k.tube([Vector3(-0.40, 0.70, 0.40), Vector3(-0.22, 0.80, 0.40)], [0.034, 0.034], 8)
	k.at(Vector3(0.315, -0.34, 0.455), Vector3(4, 0, 29.6)).mat(Pal.STONEC, 0, 1).slab([Vector2(-0.125, 0.18), Vector2(0.125, 0.18), Vector2(0.135, -0.06), Vector2(0.075, -0.20), Vector2(0, -0.25), Vector2(-0.075, -0.20), Vector2(-0.135, -0.06)], 0.035)
	k.mat(IRON, 0, 1).box(Vector3(0, 0.19, 0), Vector3(0.09, 0.16, 0.06), 0.01).box(Vector3(0, 0.02, 0.0), Vector3(0.030, 0.24, 0.055), 0.0)
	k.home()
	d.torso = k.mesh(toon)

	k = Kit.new() # the dark under the hat, two eyes that have had enough, and a jawbone strapped over the rest
	k.mat(INK, 0, 1).orb(Vector3(0, 0.14, -0.02), Vector3(0.205, 0.215, 0.205), Kit.one(INK), 16, 10)
	k.mat(HIDE_, 0, 1) # brows, down in the middle
	for s: float in [-1.0, 1.0]:
		k.at(Vector3(s * 0.090, 0.232, -0.222), Vector3(10, s * -20, s * 27)).box(Vector3.ZERO, Vector3(0.165, 0.044, 0.070), 0.015)
	k.mat(Pal.CREAM, 0, 1, 1.0)
	for s: float in [-1.0, 1.0]:
		k.at(Vector3(s * 0.090, 0.172, -0.218), Vector3(0, s * -22, s * 27)).blob(Vector3.ZERO, Vector3(0.070, 0.034, 0.030), 9, 6)
	k.home().mat(INK, 0, 1)
	_wrap(k, 14, 3, func(u: float, j: int) -> Vector3: return _round(u, [0.228, 0.243, 0.215][j], [0.095, 0.020, -0.075][j]), func(_u: float, _j: int) -> Color: return INK, Vector3.ZERO, -0.20, 0.20)
	for i in 9: # clenched, with the corners pulled down
		var u := (i - 4) * 0.040
		var sag := absf(u) * absf(u) * 2.0
		var a := rad_to_deg(-TAU * u)
		k.mat(Pal.CREAM if i in [2, 6] else BONE, 0, 1)
		var big := 1.35 if i in [2, 6] else 1.0
		k.at(_round(u, 0.247, 0.070 - sag), Vector3(0, a, 0)).box(Vector3.ZERO, Vector3(0.049, 0.054 * big, 0.034), 0.008, Vector2(1.0, 1.0))
		k.mat(BONE if i != 5 else YEL, 0, 1).at(_round(u, 0.243, 0.004 - sag), Vector3(0, a, 0)).box(Vector3.ZERO, Vector3(0.049, 0.054, 0.034), 0.008)
	k.home().mat(BON2, 0, 1) # the bone itself
	_wrap(k, 16, 4, func(u: float, j: int) -> Vector3:
		var sag := u * u * 2.0
		return _round(u, [0.236, 0.268, 0.252, 0.190][j], [-0.022, -0.045, -0.105, -0.125][j] - sag * (1.0 - j * 0.45) + absf(u) * 0.18 * (j / 3.0)), func(_u: float, j: int) -> Color: return BON2 if j < 2 else Color("a8926b"), Vector3.ZERO, -0.22, 0.22)
	for s: float in [-1.0, 1.0]: # up to the ears, and an iron ring that holds it
		k.mat(BON2, 0, 1).tube([_round(s * 0.215, 0.240, -0.085), _round(s * 0.250, 0.235, 0.05), _round(s * 0.265, 0.222, 0.17)], [0.045, 0.038, 0.030], 6)
		k.mat(IRON, 0, 1).ball(_round(s * 0.262, 0.240, 0.10), 0.036, 8)
	# the hat: turned up over the eyes, hanging at the back, and something has had a bite of it, so that one eye always shows
	var brim := func(u: float) -> float:
		var b := 1.0 - 0.27 * cos(TAU * u) + 0.030 * sin(u * TAU * 5.0 + 1.0)
		var bitten := absf(u - 0.075) / 0.065
		return 0.49 * b - (0.105 * sqrt(1.0 - bitten * bitten) * (0.80 + 0.20 * absf(cos(bitten * 5.0))) if bitten < 1.0 else 0.0)
	var sag_ := func(u: float) -> float: return 0.125 * cos(TAU * u) - 0.050 - 0.030 * cos(TAU * u * 2.0) + 0.022 * sin(u * TAU * 5.0 + 0.4)
	k.at(Vector3(0, 0.27, 0.01), Vector3(9, 0, 5))
	_wrap(k, 40, 4, func(u: float, j: int) -> Vector3: return _round(u, lerpf(0.255, brim.call(u), [0.0, 0.5, 0.93, 1.0][j]), lerpf(0.045, sag_.call(u), [0.0, 0.30, 0.90, 1.0][j])), func(_u: float, j: int) -> Color: return YEL2 if j == 2 else YEL, Vector3.UP)
	_wrap(k, 40, 2, func(u: float, j: int) -> Vector3: return _round(u, [brim.call(u), 0.21][j], [sag_.call(u) - 0.012, 0.0][j]), func(_u: float, _j: int) -> Color: return MUD, Vector3.DOWN)
	k.mat(HIDE_, 0, 1).rev([Vector2(0.283, 0.040), Vector2(0.278, 0.125)], 22, Kit.one(HIDE_))
	var crown := [Vector2(0.272, 0.125), Vector2(0.250, 0.26), Vector2(0.215, 0.345), Vector2(0.170, 0.372), Vector2(0.10, 0.320), Vector2(0, 0.300)] # and sat on, more than once
	k.mat(YEL, 0, 1).rev(crown, 20, func(_u: float, i: float) -> Color: return YEL2 if int(i) > 2 else YEL)
	k.mat(BONE, 0, 1) # teeth round the band
	for i in 9:
		var u := 0.20 + i * 0.075
		var q := _round(u, 0.284, 0.120)
		k.horn(q, q + Vector3(q.x * 0.06, -0.050, q.z * 0.06), q + Vector3(q.x * 0.02, -0.095, q.z * 0.02), 0.026, 6, 2)
	k.mat(Pal.CREAM, 0, 1).tube([Vector3(-0.37, 0.115, -0.150), Vector3(0.36, 0.205, -0.165)], [0.032, 0.032], 8) # a bone, straight through it
	for q: Vector3 in [Vector3(-0.39, 0.150, -0.150), Vector3(-0.40, 0.085, -0.150), Vector3(0.38, 0.240, -0.165), Vector3(0.39, 0.175, -0.165)]:
		k.ball(q, 0.050, 9)
	k.at(Vector3(0, 0.27, 0.01) + Vector3(0.10, 0.215, 0.235), Vector3(9 - 16, 24, 5)).mat(MUD, 0, 1).box(Vector3.ZERO, Vector3(0.16, 0.13, 0.03), 0.005) # mended
	k.mat(INK, 0, 1)
	for i in 3:
		k.box(Vector3(-0.055 + i * 0.055, 0.066, 0.012), Vector3(0.012, 0.040, 0.02), 0.0).box(Vector3(-0.055 + i * 0.055, -0.066, 0.012), Vector3(0.012, 0.040, 0.02), 0.0)
	k.home()
	d.head = k.mesh(toon)

	for s in 2:
		k = Kit.new() # sleeves rolled up over arms that have dug for twenty years
		k.mat(YEL, 0, 1).rev([Vector2(0, 0.06), Vector2(0.135, 0.04), Vector2(0.170, -0.06), Vector2(0.172, -0.18), Vector2(0.150, -0.27)], 14, Kit.one(YEL))
		k.mat(YEL2, 0, 1).rev([Vector2(0.150, -0.26), Vector2(0.182, -0.275), Vector2(0.185, -0.335), Vector2(0.140, -0.355)], 14, Kit.one(YEL2))
		k.mat(HIDE_, 0, 1).ball(Vector3(0, -0.36, 0), 0.118, 12)
		d["ar" if s else "al"] = k.mesh(toon)
		k = Kit.new() # bandages, a bracer with nails in it, and a glove
		k.mat(WRAP[0], 0, 1).rev([Vector2(0.095, 0.05), Vector2(0.128, 0.01), Vector2(0.143, -0.05), Vector2(0.142, -0.11), Vector2(0.130, -0.17), Vector2(0.118, -0.22)], 14, func(_u: float, i: float) -> Color: return WRAP[int(i) % 2])
		k.mat(IRON, 0, 1).rev([Vector2(0.118, -0.20), Vector2(0.146, -0.215), Vector2(0.138, -0.315), Vector2(0.110, -0.325)], 14, Kit.one(IRON))
		k.mat(Pal.STEEL, 0, 1)
		for i in 5:
			var q := Vector3(cos(TAU * i / 5.0) * 0.140, -0.265, sin(TAU * i / 5.0) * 0.140)
			k.horn(q, q * Vector3(1.22, 1, 1.22), q * Vector3(1.50, 1, 1.50) + Vector3(0, 0.012, 0), 0.026, 6, 2)
		k.mat(GLOVE, 0, 1).blob(Vector3(0, -0.40, -0.005), Vector3(0.125, 0.115, 0.130), 12, 8)
		k.mat(Color("6f6872"), 0, 1)
		for i in 4: # knuckles
			k.box(Vector3(-0.066 + i * 0.044, -0.455, -0.090), Vector3(0.038, 0.060, 0.050), 0.010)
		if s == 0: # the counter hand carries the lantern
			k.mat(IRON, 0, 1).at(Vector3(0, -0.54, 0), Vector3(90, 0, 0)).hoop(0.10, 0.020, 14, 5)
			k.at(Vector3(0, -1.00, 0)).mat(FLAME, 0, 1, 1.0).cyl(0.115, 0.06, 0.31, 10, 0.0)
			k.mat(IRON, 0, 1).cyl(0.165, 0.0, 0.07, 10, 0.01)
			k.lathe([Vector2(0.185, 0.30), Vector2(0.13, 0.39), Vector2(0.0, 0.43)], 10)
			k.cyl(0.185, 0.28, 0.31, 10, 0.0)
			for i in 4:
				k.box(Vector3(cos(TAU * i / 4) * 0.126, 0.18, sin(TAU * i / 4) * 0.126), Vector3(0.030, 0.25, 0.030), 0.0)
			k.home()
		d["fr" if s else "fl"] = k.mesh(toon)
	k = Kit.new()
	k.mat(HIDE_, 0, 1).limb(0.46, 0.165, 0.160, 0.130, HIDE_, 12)
	k.mat(Color("5b5560"), 0, 1).blob(Vector3(0, -0.43, -0.095), Vector3(0.105, 0.110, 0.075), 10, 7) # iron on the knee
	d.lr = k.mesh(toon)
	d.ll = d.lr
	k = Kit.new() # boots for standing in a hole
	k.mat(GLOVE, 0, 1).rev([Vector2(0.06, 0.06), Vector2(0.175, 0.03), Vector2(0.155, -0.08), Vector2(0.135, -0.38)], 12, Kit.one(GLOVE))
	k.mat(HIDE_, 0, 1).rev([Vector2(0.165, -0.02), Vector2(0.182, -0.03), Vector2(0.176, -0.09), Vector2(0.155, -0.10)], 12, Kit.one(HIDE_))
	k.mat(BON2, 0, 1).slab([Vector2(-0.075, -0.10), Vector2(0.075, -0.10), Vector2(0.055, -0.33), Vector2(0, -0.37), Vector2(-0.055, -0.33)], 0.04)
	k.at(Vector3(0, 0, -0.145)).mat(BONE, 0, 1).slab([Vector2(-0.080, -0.08), Vector2(0.080, -0.08), Vector2(0.056, -0.30), Vector2(0, -0.35), Vector2(-0.056, -0.30)], 0.05) # a shin in front of his shin
	k.home().mat(GLOVE, 0, 1).box(Vector3(0, -0.40, -0.07), Vector3(0.225, 0.15, 0.40), 0.03)
	k.mat(Color("6f6872"), 0, 1).box(Vector3(0, -0.395, -0.235), Vector3(0.235, 0.135, 0.13), 0.04)
	k.mat(IRON, 0, 1).box(Vector3(0, -0.468, -0.07), Vector3(0.245, 0.038, 0.43), 0.0)
	d.sr = k.mesh(toon)
	d.sl = d.sr
	d.w = hammer(0)
	d.dims = {hip = 0.92, spine = 0.66, sh = 0.43, up = 0.36, fore = 0.42, thigh = 0.44, legx = 0.145, sy = 0.50}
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

## THE TRAINING DUMMY: a sack of straw on a post, a face somebody sewed on, and a thigh bone to hit back with.
static func _dummy() -> Dictionary:
	var d := {}
	var sack := Color("b9a076")
	var straw := Color("cdb88f")
	var k := Kit.new()
	k.mat(WOOD, 0, 1).box(Vector3(0, 0.07, 0), Vector3(1.10, 0.14, 0.20), 0.02).box(Vector3(0, 0.09, 0), Vector3(0.20, 0.14, 1.10), 0.02)
	k.tube([Vector3(0, 0.1, 0), Vector3(0, 1.9, 0)], [0.10, 0.08], 7)
	k.tube([Vector3(-0.92, 1.30, 0), Vector3(0.90, 1.40, 0)], [0.075, 0.075], 7)
	k.mat(sack, 0, 1).rev([Vector2(0.10, 0.52), Vector2(0.38, 0.58), Vector2(0.50, 0.84), Vector2(0.46, 1.16), Vector2(0.33, 1.44), Vector2(0.12, 1.56)], 16, Kit.one(sack))
	k.blob(Vector3(0, 1.84, -0.02), Vector3(0.33, 0.36, 0.33), 18, 12)                                               # the head
	k.mat(Color("8d7650"), 0, 1)
	for q: Array in [[0.62, 0.43], [1.50, 0.23]]:                                                                    # tied shut
		k.at(Vector3(0, q[0], 0)).cyl(q[1], -0.035, 0.035, 14, 0.01)
	k.home().mat(Pal.CLOTH[1], 0, 1).at(Vector3(0.33, 0.86, -0.30), Vector3(0, -48, 8)).box(Vector3.ZERO, Vector3(0.24, 0.26, 0.10), 0.02)
	k.at(Vector3(0, 1.06, -0.47), Vector3(-84, 0, 0))                                                                # somebody painted a mark on it
	k.mat(WAX, 0, 1).cyl(0.27, -0.02, 0.035, 18, 0.005)
	k.mat(INK, 0, 1).cyl(0.19, 0.0, 0.050, 16, 0.004)
	k.mat(WAX, 0, 1).cyl(0.13, 0.0, 0.062, 14, 0.004)
	k.mat(INK, 0, 1).cyl(0.06, 0.0, 0.074, 10, 0.004)
	k.home().mat(INK, 0, 1)
	for s: float in [-1.0, 1.0]:                                                                                     # two crosses and a seam
		for q: float in [-1.0, 1.0]:
			k.tube([Vector3(s * 0.13 - 0.06, 1.92 - q * 0.06, -0.335), Vector3(s * 0.13 + 0.06, 1.92 + q * 0.06, -0.335)], [0.024, 0.024], 5)
	k.tube([Vector3(-0.17, 1.72, -0.315), Vector3(0, 1.69, -0.345), Vector3(0.17, 1.72, -0.315)], [0.018, 0.018, 0.018], 5)
	for i in 4:
		k.tube([Vector3(-0.12 + i * 0.08, 1.665, -0.34), Vector3(-0.12 + i * 0.08, 1.745, -0.33)], [0.014, 0.014], 4)
	k.mat(straw, 0, 1)
	for i in 7:                                                                                                      # it is coming out below
		var a := TAU * i / 7.0
		var o := Vector3(sin(a), 0, cos(a))
		k.horn(o * 0.20 + Vector3(0, 0.60, 0), o * 0.34 + Vector3(0, 0.44, 0), o * (0.40 + 0.06 * (i % 3)) + Vector3(0, 0.24, 0), 0.055, 5, 3)
	for s: float in [-1.0, 1.0]:                                                                                     # and at the wrists
		for i in 4:
			var a := TAU * i / 4.0
			k.horn(Vector3(s * 0.80, 1.35, 0), Vector3(s * 0.98, 1.35 + cos(a) * 0.07, sin(a) * 0.07), Vector3(s * 1.14, 1.34 + cos(a) * 0.15, sin(a) * 0.15), 0.05, 5, 3)
	k.mat(BONE, 0, 1).tube([Vector3(0.90, 1.10, -0.06), Vector3(0.96, 1.62, -0.12), Vector3(1.04, 2.22, -0.10)], [0.075, 0.065, 0.085], 9)
	for q: Vector3 in [Vector3(0.83, 1.05, -0.06), Vector3(0.96, 1.03, -0.05), Vector3(0.96, 2.30, -0.10), Vector3(1.13, 2.27, -0.09)]:
		k.blob(q, Vector3.ONE * 0.115, 10, 7)
	k.mat(IRON, 0, 1).at(Vector3(0.04, 2.10, 0.02), Vector3(6, 0, -13))                                               # a dead man's hat
	k.cyl(0.46, 0.0, 0.05, 18, 0.015).cyl(0.27, 0.04, 0.34, 16, 0.03)
	k.mat(Pal.CLOTH[2], 0, 1).cyl(0.285, 0.06, 0.14, 16, 0.005)
	d.body = k.home().mesh(toon)
	d.dims = {parts = [["body", Vector3.ZERO, 0.0, 0.0]]}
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

## Which of its six looks the hammer has: 0 as issued, then from +3, +5, +7, +9 and at +10.
static func tier(plus: int) -> int:
	return [0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 5][clampi(plus, 0, 10)]

## The sledgehammer, longer than he is and heavier, with an axe head on each side of the block. The head lies across the handle along local X;
## a pose rolls it by 90 degrees to come down on an edge.
## THE BITE: every plus is a notch in the handle, and every look a little more of a mouth. Teeth along gilt edges, then black iron on fire,
## then both axe heads split into jaws, then ribs and candles, then an eye in the block (see eye()). shut: the jaws are closed.
## FormArt draws the same weapon on paper: change both.
const HAMMER := 1.78                                                                                                 # from his hand to the middle of the head
static func hammer(plus: int, shut := false) -> Mesh:
	shut = shut and tier(plus) >= 3
	return _once("hammer%d%s" % [plus, shut], func() -> Mesh:
		var k := Kit.new()
		var look := tier(plus)
		var step := mini(look, 2)
		var body: Color = [Color("7d7880"), Color("7d7880"), Color("4a4350")][step]
		var edge: Color = [Pal.STEEL, Pal.YEL, FLAME][step]
		var band: Color = [IRON, Pal.YEL2, Color("241d24")][step]
		var big: float = [1.0, 1.06, 1.12, 1.16, 1.20, 1.24][look]
		var gape := 0.0 if look < 3 else (0.02 if shut else 0.36 + 0.03 * (look - 3))
		k.mat(WOOD if look < 2 else Color("2a1d26"), 0, 1).tube([Vector3(0, 0, 0.55), Vector3(0, 0, -0.5), Vector3(0, 0, -HAMMER)], [0.055, 0.052, 0.070], 9)
		k.mat(INK, 0, 1)
		for z: float in [0.44, 0.30, 0.16, 0.02, -0.12]:                                                                # the grip
			k.tube([Vector3(0, 0, z + 0.035), Vector3(0, 0, z - 0.035)], [0.066, 0.066], 9)
		k.mat(Pal.YEL, 0, 1)
		for i in plus:                                                                                                  # notches
			k.box(Vector3(0, 0, 0.47 - i * 0.066), Vector3(0.155, 0.155, 0.028), 0.0)
		k.mat(IRON if look < 1 else Pal.YEL2, 0, 1).ball(Vector3(0, 0, 0.58), 0.085, 10)
		k.mat(IRON, 0, 1).tube([Vector3(0, 0, -HAMMER + 0.62), Vector3(0, 0, -HAMMER + 0.30)], [0.080, 0.105], 9)       # iron up the neck
		if look > 0:                                                                                                    # red binding
			k.at(Vector3(0, 0, -1.00), Vector3(90, 0, 0)).mat(Pal.ROOF, 0, 1).cyl(0.090, -0.13, 0.13, 10, 0.0)
		k.at(Vector3(0, 0, -HAMMER), Vector3(0, 0, 90), Vector3.ONE * big)
		k.mat(body, 0, 1).lathe([Vector2(0.0, -0.27), Vector2(0.24, -0.27), Vector2(0.24, 0.27), Vector2(0.0, 0.27)], 8, false)   # the block, eight-sided
		k.mat(band, 0, 1).lathe([Vector2(0.24, -0.13), Vector2(0.275, -0.11), Vector2(0.275, 0.11), Vector2(0.24, 0.13)], 8, false)
		var head := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * big), Vector3(0, 0, -HAMMER))
		for s: float in [-1.0, 1.0]:
			if look < 3:
				_axe(k, head, s, 0, body, edge, look, false)
				continue
			for h: int in [-1, 1]:                                                                                      # each half swings on a hinge at the block
				var hinge := Vector3(s * 0.24, 0, 0)
				var half := head * Transform3D(Basis(Vector3.UP, -s * h * gape), hinge) * Transform3D(Basis.IDENTITY, -hinge)
				_axe(k, half, s, h, body if h < 0 else IRON, edge, look, shut)
			if not shut:                                                                                                # and there is fire in the throat
				_fire(k, head, Vector3(s * 0.26, 0, 0), Vector3(s, 0, 0), 1.5)
		k.home()
		if look < 5:
			k.mat(INK if look < 2 else FLAME, 0, 1, 0.0 if look < 2 else 1.0)                                           # a cross stamped on both flat sides
			for sd: float in [-1.0, 1.0]:
				var o := Vector3(0, 0.262 * sd * big, -HAMMER)
				k.box(o, Vector3(0.05, 0.03, 0.17), 0.0).box(o + Vector3(0, 0, -0.025), Vector3(0.12, 0.03, 0.045), 0.0)
		k.xf = head
		if look in [1, 2, 3]:                                                                                           # teeth, along the far side of the block
			k.mat(BONE, 0, 1)
			for x: float in [-0.21, -0.07, 0.07, 0.21]:
				k.horn(Vector3(x, 0, -0.18), Vector3(x, 0, -0.32), Vector3(x * 1.15, 0, -0.44 - 0.04 * look), 0.060, 6, 2)
		if look > 3:                                                                                                    # candles instead, a spine, and ribs round the hand
			for c: Array in [[-0.17, 0.20], [0.0, 0.28], [0.17, 0.18]]:
				_stub(k, head, Vector3(c[0], 0, -0.22), Vector3(c[0] * 0.9, 0, -1), c[1])
			k.home()
			k.mat(BONE, 0, 1)
			for i in 4:
				var z := -0.26 - i * 0.125
				k.box(Vector3(0, 0, z), Vector3(0.16, 0.14, 0.070), 0.02)
				if i % 2 == 0: continue
				for s: float in [-1.0, 1.0]:
					k.tube([Vector3(0, 0.02, z), Vector3(s * 0.22, 0.05, z - 0.06), Vector3(s * 0.34, 0.02, z + 0.06), Vector3(s * 0.27, -0.02, z + 0.24)], [0.045, 0.045, 0.04, 0.015], 7)
		if look > 4:                                                                                                    # the socket, open on both flat sides
			for sd: float in [-1.0, 1.0]:
				k.at(EYE + Vector3(0, sd * 0.262 * big, 0)).mat(IRON, 0, 1).hoop(0.255, 0.055, 20, 7)
				k.mat(BONE, 0, 1)
				for i in 9:
					var o := Vector3(cos(TAU * i / 9), 0, sin(TAU * i / 9))
					k.horn(o * 0.28, o * 0.34 + Vector3(0, sd * 0.03, 0), o * 0.41 + Vector3(0, sd * 0.09, 0), 0.050, 6, 2)
		k.home()
		return Kit.smooth(k.mesh(toon), 30.0))

## One axe head, growing out of the block towards s: a neck, a cheek that flares, and a ground edge in its own colour.
## h: 0 all of it, -1 or 1 only the half on that side, with teeth on the inside.
static func _axe(k: Kit, from: Transform3D, s: float, h: int, body: Color, edge: Color, look: int, shut: bool) -> void:
	const N := 8
	# how far out, how much further back at the horns, half the height, half the thickness
	const RINGS := [[0.20, 0.0, 0.135, 0.130], [0.34, 0.0, 0.150, 0.105], [0.46, 0.03, 0.280, 0.078], [0.58, 0.10, 0.460, 0.052], [0.74, 0.17, 0.580, 0.0]]
	var glow := 1.0 if look > 1 else 0.0
	var at := func(r: Array, i: int, side: float) -> Vector3:
		var t := i * 2.0 / N - 1.0
		return Vector3(s * (r[0] - r[1] * t * t), side * r[3], r[2] * t)
	var first := N / 2 if h > 0 else 0
	var last := N / 2 if h < 0 else N
	k.xf = from
	for j in RINGS.size() - 1:
		var rim := j == RINGS.size() - 2
		var c := edge if rim else body
		k.mat(c, 0, 1, glow if rim else 0.0)
		for i in range(first, last):
			for side: float in [-1.0, 1.0]:
				k.poly([at.call(RINGS[j], i, side), at.call(RINGS[j + 1], i, side), at.call(RINGS[j + 1], i + 1, side), at.call(RINGS[j], i + 1, side)], Vector3(0, side, 0), c)
		for i: int in [first, last]:
			k.poly([at.call(RINGS[j], i, -1.0), at.call(RINGS[j + 1], i, -1.0), at.call(RINGS[j + 1], i, 1.0), at.call(RINGS[j], i, 1.0)], Vector3(0, 0, 1.0 if i == last else -1.0), c)
	if look == 0:
		return
	var rim_at := func(t: float) -> Vector3: return Vector3(s * (0.74 - 0.17 * t * t), 0, 0.58 * t)
	var out_at := func(t: float) -> Vector3: return Vector3(s * 0.58, 0, 0.34 * t).normalized()
	k.mat(BONE, 0, 1)
	for t: float in [-0.90, -0.45, 0.0, 0.45, 0.90] if h == 0 else [h * 0.20, h * 0.56, h * 0.92]:                       # teeth along the edge
		var p: Vector3 = rim_at.call(t)
		var o: Vector3 = out_at.call(t)
		k.horn(p - o * 0.05, p + o * 0.07, p + o * (0.15 + 0.02 * look), 0.058, 6, 2)
	if h != 0:                                                                                                          # and inside the mouth
		k.mat(Pal.CREAM, 0, 1)
		for i in 4:
			var x := s * (0.38 + i * 0.105 + (0.05 if h > 0 else 0.0))
			k.horn(Vector3(x, 0, h * 0.03), Vector3(x, 0, -h * 0.06), Vector3(x + s * 0.02, 0, -h * (0.14 + 0.03 * (i % 2))), 0.050, 6, 2)
	if look > 1:                                                                                                        # fire between the teeth
		for t: float in [-0.68, -0.22, 0.22, 0.68] if h == 0 else [h * 0.38, h * 0.75]:
			_fire(k, from, rim_at.call(t), out_at.call(t) + Vector3(0, 0.12, -0.55), 0.95 + 0.25 * absf(t))
	if look > 3 and h < 0:
		_stub(k, from, Vector3(s * 0.45, 0, -0.26), Vector3(s * 0.1, 0, -1), 0.17)

const EYE := Vector3(0, 0, -HAMMER)
## The eye in the block of a +10. It looks along -Z; the hero turns it.
static func eye() -> Mesh:
	return _once("eye", func() -> Mesh:
		var k := Kit.new()
		k.at(Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 1.78)
		k.mat(Pal.CREAM, 0, 1, 1.0).ball(Vector3.ZERO, 0.21, 16)
		k.mat(INK, 0, 1).orb(Vector3(0, 0, -0.085), Vector3(0.155, 0.155, 0.135), Kit.one(INK), 16, 8)
		k.mat(Pal.YEL, 0, 1, 1.0).orb(Vector3(0, 0, -0.105), Vector3(0.125, 0.125, 0.125), Kit.one(Pal.YEL), 16, 8)
		k.mat(INK, 0, 1).orb(Vector3(0, 0, -0.125), Vector3(0.045, 0.115, 0.117), Kit.one(INK), 10, 8)
		k.home()
		return Kit.smooth(k.mesh(toon), 60.0))

## A flame at p, leaning along d, in the space of `from`.
static func _fire(k: Kit, from: Transform3D, p: Vector3, d: Vector3, s: float) -> void:
	k.xf = from * Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())), p)
	flame(k, s)
	k.xf = from

## A burnt-down candle, the same way.
static func _stub(k: Kit, from: Transform3D, p: Vector3, d: Vector3, h: float) -> void:
	k.xf = from * Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())), p)
	k.mat(WAX, 0, 1).cyl(0.058, -0.04, h, 8, 0.01)
	_fire(k, from, p + d.normalized() * h, d, 0.65)

# ================================================================== people who mean no harm. In one piece: they only breathe, see Town
## MOTHER GUMS, who keeps the shop. Everything she had went to the town, teeth first.
static func keeper() -> Mesh:
	return _once("keeper", func() -> Mesh:
		var k := Kit.new()
		var shawl: Color = Pal.CLOTH[2]
		var skin := Color("dcae8c")
		k.mat(shawl, 0, 1).skirt(1.30, 0.34, 0.0, 0.72, shawl, shawl.darkened(0.25), 9, 0.0, 36, 0.05)
		k.rev([Vector2(0.74, 0.55), Vector2(0.70, 0.92), Vector2(0.52, 1.26), Vector2(0.24, 1.42)], 18, Kit.one(shawl.lightened(0.10)))
		k.mat(Pal.WAX, 0, 1).box(Vector3(0, 0.52, -0.62), Vector3(0.62, 0.74, 0.10), 0.02)                              # apron
		for i in 4:                                                                                                  # what she sews on her shawl
			k.mat(BONE, 0, 1).horn(Vector3(-0.42 + i * 0.28, 1.06 - absf(i - 1.5) * 0.05, -0.50), Vector3(-0.42 + i * 0.28, 0.98, -0.60), Vector3(-0.42 + i * 0.28, 0.86, -0.60), 0.05, 6, 3)
		k.mat(skin, 0, 1).blob(Vector3(0, 1.72, -0.06), Vector3(0.44, 0.40, 0.40), 18, 12)
		k.blob(Vector3(0, 1.56, -0.20), Vector3(0.36, 0.24, 0.32), 16, 10)                                            # all jaw
		k.blob(Vector3(0, 1.74, -0.48), Vector3(0.11, 0.12, 0.14), 10, 7)                                             # and nose
		k.mat(Color("8f3c3a"), 0, 1).tube([Vector3(-0.27, 1.60, -0.40), Vector3(-0.14, 1.50, -0.50), Vector3(0, 1.47, -0.53), Vector3(0.14, 1.50, -0.50), Vector3(0.27, 1.60, -0.40)], [0.025, 0.055, 0.065, 0.055, 0.025], 7) # not a tooth in it
		for s: float in [-1.0, 1.0]:                                                                                 # spectacles
			k.at(Vector3(s * 0.175, 1.86, -0.40), Vector3(-80, 0, s * 6)).mat(INK, 0, 1).cyl(0.155, -0.02, 0.03, 16, 0.0)
			k.mat(FLAME, 0, 1, 1.0).cyl(0.115, 0.0, 0.045, 14, 0.0)
			k.mat(INK, 0, 1).cyl(0.04, 0.0, 0.06, 8, 0.0)
			k.home()
		k.mat(Pal.CLOTH[0], 0, 1).blob(Vector3(0, 1.94, 0.10), Vector3(0.47, 0.32, 0.42), 18, 10)                      # headscarf, and the knot of it
		k.horn(Vector3(0.10, 1.80, 0.44), Vector3(0.20, 1.62, 0.60), Vector3(0.16, 1.38, 0.62), 0.09, 6, 4)
		k.horn(Vector3(-0.10, 1.80, 0.44), Vector3(-0.24, 1.66, 0.58), Vector3(-0.28, 1.46, 0.58), 0.09, 6, 4)
		for s: float in [-1.0, 1.0]:                                                                                 # sleeves, and hands on the counter
			k.mat(shawl.darkened(0.12), 0, 1).tube([Vector3(s * 0.46, 1.18, -0.06), Vector3(s * 0.72, 0.98, -0.34), Vector3(s * 0.56, 1.04, -0.72)], [0.17, 0.17, 0.13], 9)
			k.mat(skin, 0, 1).blob(Vector3(s * 0.52, 1.08, -0.88), Vector3(0.12, 0.09, 0.16), 10, 6)
		return Kit.smooth(k.mesh(toon), 50.0))

## Whoever else is left. v: 0 a long man with a hat, 1 a woman with a candle, 2 a small one with a big coat.
static func townsman(v: int) -> Mesh:
	return _once("town%d" % v, func() -> Mesh:
		var k := Kit.new()
		var c: Color = [Pal.CLOTH[1], Pal.CLOTH[0], Pal.CLOTH[3]][v]
		var skin: Color = [Color("c99d7d"), Color("dcae8c"), Color("e4bd9b")][v]
		var h: float = [1.62, 1.30, 0.92][v]                                                                       # where the neck is
		var w: float = [0.30, 0.38, 0.34][v]
		k.mat(c, 0, 1).skirt(h * 0.62, w * 0.72, 0.06, w * 1.25, c, c.darkened(0.25), 7, 0.0, 30, 0.06)
		k.rev([Vector2(w * 0.74, h * 0.58), Vector2(w * 0.98, h * 0.82), Vector2(w * 0.80, h * 0.95), Vector2(0.10, h)], 16, Kit.one(c))
		k.mat(Color("3f2b2a"), 0, 1)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(s * w * 0.45, 0.05, -0.06), Vector3(0.15, 0.10, 0.30), 0.02)
		var y := h + 0.20
		k.mat(skin, 0, 1).blob(Vector3(0, y, -0.03), Vector3(0.21, 0.25, 0.22), 16, 11)
		k.blob(Vector3(0, y - 0.02, -0.25), Vector3(0.055, 0.075 if v else 0.11, 0.08), 9, 6)
		k.mat(INK, 0, 1)
		for s: float in [-1.0, 1.0]:
			k.orb(Vector3(s * 0.085, y + 0.05, -0.215), Vector3(0.028, 0.038, 0.03), Kit.one(INK), 8, 6)
		k.tube([Vector3(-0.07, y - 0.125, -0.215), Vector3(0, y - 0.135, -0.23), Vector3(0.07, y - 0.125, -0.215)], [0.012, 0.016, 0.012], 5)
		match v:
			0: # a tall hat, and both hands to the fire
				k.mat(IRON, 0, 1).at(Vector3(0, y + 0.15, 0), Vector3(6, 0, -5)).cyl(0.36, 0.0, 0.05, 18, 0.01).cyl(0.21, 0.04, 0.44, 14, 0.02)
				k.mat(Pal.CLOTH[0], 0, 1).cyl(0.222, 0.06, 0.14, 14, 0.0)
				k.home()
				for s: float in [-1.0, 1.0]:
					k.mat(c, 0, 1).tube([Vector3(s * 0.26, h * 0.88, 0), Vector3(s * 0.33, h * 0.70, -0.20), Vector3(s * 0.17, h * 0.70, -0.50)], [0.09, 0.08, 0.06], 8)
					k.mat(skin, 0, 1).ball(Vector3(s * 0.16, h * 0.70, -0.56), 0.065, 9)
			1: # a shawl over her head, and a light of her own
				k.mat(c.darkened(0.18), 0, 1).blob(Vector3(0, y + 0.07, 0.07), Vector3(0.27, 0.27, 0.25), 16, 10)
				k.rev([Vector2(0.44, h * 0.66), Vector2(0.38, h * 0.88), Vector2(0.20, h + 0.10)], 16, Kit.one(c.darkened(0.18)))
				k.mat(c, 0, 1).tube([Vector3(0.30, h * 0.84, 0), Vector3(0.36, h * 0.66, -0.22), Vector3(0.14, h * 0.70, -0.46)], [0.10, 0.09, 0.06], 8)
				k.mat(skin, 0, 1).ball(Vector3(0.12, h * 0.70, -0.50), 0.065, 9)
				candle(k, Vector3(0.12, h * 0.72, -0.52), 0.26, 0.85)
			2: # one tuft of hair, and a sack with something in it
				k.mat(Color("7a5236"), 0, 1)
				for i in 3:
					k.horn(Vector3(-0.05 + i * 0.05, y + 0.20, 0), Vector3(-0.09 + i * 0.09, y + 0.36, 0.02), Vector3(-0.16 + i * 0.17, y + 0.42, 0.05), 0.045, 5, 3)
				k.mat(Color("b9a076"), 0, 1).blob(Vector3(0.30, h * 0.52, 0.14), Vector3(0.24, 0.30, 0.24), 12, 8)
				k.mat(BONE, 0, 1).tube([Vector3(0.28, h * 0.74, 0.12), Vector3(0.34, h * 1.18, 0.16)], [0.04, 0.04], 6)
				k.ball(Vector3(0.31, h * 1.22, 0.16), 0.065, 8)
				k.ball(Vector3(0.39, h * 1.20, 0.16), 0.065, 8)
		return Kit.smooth(k.mesh(toon), 50.0))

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

## A piece of the pavement with the ground still under it, as the earthquake throws it up.
static func heave() -> Mesh:
	return _once("heave", func() -> Mesh:
		var k := Kit.new()
		k.mat(Pal.STONEC, 0, 1).slab([Vector2(-0.70, -0.9), Vector2(0.62, -0.9), Vector2(0.74, 0.55), Vector2(0.34, 1.22), Vector2(0.02, 0.90), Vector2(-0.46, 1.42), Vector2(-0.66, 0.60)], 0.40, Color("7d736c"))
		k.mat(Pal.STONE, 0, 1).at(Vector3(0.45, 0, -0.42), Vector3(-16, 24, 12)).slab([Vector2(-0.36, -0.8), Vector2(0.34, -0.8), Vector2(0.28, 0.42), Vector2(-0.08, 0.78), Vector2(-0.34, 0.36)], 0.30, Color("5d5350"))
		return k.home().mesh(toon))

## A ring of candles, two metres across: stand inside it.
static func vigil() -> Mesh:
	return _once("vigil", func() -> Mesh:
		var k := Kit.new()
		for i in 13:
			var a := TAU * i / 13.0
			candle(k, Vector3(cos(a), 0, sin(a)) * 2.0, 0.30 + (i * 37 % 10) * 0.055, 1.15)
		return Kit.smooth(k.mesh(toon), 50.0))
