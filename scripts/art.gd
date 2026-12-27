class_name Art
## Every texture and model, built in code. Characters are sets of rigid parts for Rig.
const N := 256
const IRON := Color(0.40, 0.42, 0.50)
const BLACK := Color(0.17, 0.17, 0.23)
const LEATHER := Color(0.30, 0.17, 0.12)
const SKIN := Color(0.74, 0.50, 0.37)
const BONE := Color(0.84, 0.77, 0.60)
const RED := Color(0.60, 0.07, 0.09)
const CLOTH := Color(0.20, 0.16, 0.22)
const RUST := Color(0.52, 0.27, 0.14)
const GOLD := Color(0.78, 0.57, 0.22)
const EMBER := Color(1.0, 0.50, 0.12)

static var noise: ImageTexture
static var cobble: ImageTexture
static var flags: ImageTexture
static var brick: ImageTexture
static var cells: ImageTexture    # crack pattern for ground marks
static var normals := {}       # albedo texture -> baked normal texture
static var toon: ShaderMaterial
static var cache := {}

static func _n(freq: float, sd: int, oct := 4) -> PackedByteArray:
	var f := FastNoiseLite.new()
	f.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	f.frequency = freq
	f.seed = sd
	f.fractal_octaves = oct
	var im := f.get_seamless_image(N, N)
	im.convert(Image.FORMAT_L8)
	return im.get_data()

static func _tex(d: PackedByteArray, fmt: int) -> ImageTexture:
	return ImageTexture.create_from_image(Image.create_from_data(N, N, false, fmt as Image.Format, d))

## Masonry painter: rows of blocks with baked top-left light, chips, cracks and moss.
static func _blocks(rowh: int, wmin: int, wmax: int, ramp: Array, gap: Color, sd: int, nz: PackedByteArray, crack: float, moss: Color) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var im := Image.create_empty(N, N, false, Image.FORMAT_RGB8)
	im.fill(gap)
	var y := 0
	while y < N:
		var h := mini(rowh, N - y)
		var x0 := rng.randi_range(0, wmax)
		var x := 0
		while x < N:
			var w := rng.randi_range(wmin, wmax)
			if N - x - w < wmin:
				w = N - x
			var t := rng.randi_range(0, ramp.size() - 1)
			var c: Color = ramp[t]
			if rng.randf() < 0.05:
				c = c * 0.45
			for j in range(1, h):
				for i in range(1, w):
					if (i == 1 or i == w - 1) and (j == 1 or j == h - 1):
						continue
					var px := (x + i + x0) % N
					var k: int = nz[(y + j) * N + px]
					var m := 1.0
					if j == 1 or i == 1:
						m = 1.42
					elif j == h - 1 or i == w - 1:
						m = 0.60
					elif k < 88:
						m = 0.80
					elif k > 170:
						m = 1.16
					if absf(k - 128.0) < crack:
						m = 0.42
					var o := c * m
					if k > 176 and j > h - 5:
						o = moss
					im.set_pixel(px, y + j, Color(o.r, o.g, o.b))
			x += w
		y += rowh
	return ImageTexture.create_from_image(im)

static func build() -> void:
	if toon:
		return
	var g := _n(0.022, 3, 5)
	noise = _tex(g, Image.FORMAT_L8)
	var fine := _n(0.05, 8, 4)
	cobble = _blocks(9, 10, 17, [Color(0.25, 0.235, 0.29), Color(0.30, 0.28, 0.33), Color(0.21, 0.20, 0.26), Color(0.28, 0.24, 0.26)], Color(0.07, 0.06, 0.09), 5, fine, 0.0, Color(0.13, 0.17, 0.13))
	flags = _blocks(32, 32, 48, [Color(0.31, 0.29, 0.33), Color(0.22, 0.20, 0.25), Color(0.27, 0.24, 0.26), Color(0.19, 0.17, 0.22)], Color(0.06, 0.05, 0.08), 9, g, 1.6, Color(0.20, 0.13, 0.11))
	brick = _blocks(8, 13, 17, [Color(0.36, 0.23, 0.23), Color(0.30, 0.20, 0.22), Color(0.40, 0.26, 0.23), Color(0.25, 0.18, 0.21)], Color(0.09, 0.07, 0.10), 2, fine, 0.0, Color(0.16, 0.20, 0.16))
	var none := Image.create_empty(4, 4, false, Image.FORMAT_R8)
	none.fill(Color.WHITE)
	cells = ImageTexture.create_from_image(none)
	for t: ImageTexture in [cobble, flags, brick]:
		var flat := Image.create_empty(4, 4, false, Image.FORMAT_RGB8)
		flat.fill(Color(0.5, 0.5, 1.0))
		normals[t] = ImageTexture.create_from_image(flat)
	toon = ShaderMaterial.new()
	toon.shader = load("res://shaders/toon.gdshader")
	toon.set_shader_parameter("grime", noise)

## Repaints the masonry at 1024 px on the GPU, with relief. The small versions from build() show until it is done.
static func bake(host: Node) -> void:
	if DisplayServer.get_name() == "headless" or cache.has("baked"):
		return
	cache.baked = true
	var jobs := [
		[cobble, {rows = 28.0, cols = 19.0, bevel = 0.34, seed = 5.0, c0 = Color(0.27, 0.255, 0.32), c1 = Color(0.33, 0.31, 0.365), c2 = Color(0.22, 0.21, 0.28), c3 = Color(0.31, 0.265, 0.28), gap = Color(0.055, 0.050, 0.075), moss = Color(0.13, 0.18, 0.12)}],
		[flags, {rows = 8.0, cols = 6.0, bevel = 0.05, joint = 0.018, crack = 0.5, seed = 9.0, c0 = Color(0.270, 0.310, 0.345), c1 = Color(0.200, 0.232, 0.280), c2 = Color(0.250, 0.272, 0.292), c3 = Color(0.180, 0.212, 0.262), gap = Color(0.038, 0.044, 0.062), moss = Color(0.22, 0.13, 0.10)}],
		[brick, {rows = 32.0, cols = 17.0, bevel = 0.20, seed = 2.0, c0 = Color(0.39, 0.25, 0.245), c1 = Color(0.32, 0.21, 0.23), c2 = Color(0.44, 0.285, 0.25), c3 = Color(0.265, 0.19, 0.22), gap = Color(0.080, 0.062, 0.088), moss = Color(0.15, 0.20, 0.15)}],
	]
	jobs.append([cells, {pass_ = 2, seed = 4.0}])
	var out := []
	for j: Array in jobs:
		for i in (1 if j[0] == cells else 2):
			var vp := SubViewport.new()
			vp.size = Vector2i(1024, 1024) if j[0] != cells else Vector2i(512, 512)
			vp.disable_3d = true
			vp.render_target_update_mode = SubViewport.UPDATE_ONCE
			var r := ColorRect.new()
			r.size = vp.size
			var m := ShaderMaterial.new()
			m.shader = load("res://shaders/bake_stone.gdshader")
			m.set_shader_parameter("pass_", i)
			for key: String in j[1]:
				var v: Variant = j[1][key]
				m.set_shader_parameter(key, Vector3(v.r, v.g, v.b) if v is Color else v)
			r.material = m
			vp.add_child(r)
			host.add_child(vp)
			out.append([vp, normals[j[0]] if i else j[0], i])
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	for o: Array in out:
		var im: Image = o[0].get_texture().get_image()
		im.convert(Image.FORMAT_RGB8 if o[1] != cells else Image.FORMAT_R8)
		im.generate_mipmaps()
		o[1].set_image(im)
		o[0].queue_free()

## Cold shadows, ember highlights, a little more contrast.
static func grade_lut() -> ImageTexture3D:
	const D := 24
	var slices: Array[Image] = []
	for b in D:
		var im := Image.create_empty(D, D, false, Image.FORMAT_RGB8)
		for g in D:
			for r in D:
				var c := Vector3(r, g, b) / (D - 1)
				var l := c.dot(Vector3(0.30, 0.59, 0.11))
				c = Vector3.ONE * l + (c - Vector3.ONE * l) * (1.0 + 0.10 * smoothstep(0.05, 0.4, l))
				c *= Vector3(0.84, 0.92, 1.14).lerp(Vector3(1.05, 1.0, 0.93), smoothstep(0.02, 0.45, l))
				var s := c.clamp(Vector3.ZERO, Vector3.ONE)
				c = c.lerp(s * s * (Vector3.ONE * 3.0 - 2.0 * s), 0.30)
				im.set_pixel(r, g, Color(maxf(c.x, 0.020), maxf(c.y, 0.018), maxf(c.z, 0.032)))
		slices.append(im)
	var t := ImageTexture3D.new()
	t.create(Image.FORMAT_RGB8, D, D, D, false, slices)
	return t

static func env(tex: Texture2D, wet := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/env.gdshader")
	m.set_shader_parameter("tex", tex)
	m.set_shader_parameter("nrm", normals[tex])
	m.set_shader_parameter("relief", 1.0)
	m.set_shader_parameter("grime", noise)
	m.set_shader_parameter("wet", wet)
	return m

static func _once(key: String, f: Callable) -> Variant:
	if not cache.has(key):
		cache[key] = f.call()
	return cache[key]

static func _strap(k: Kit, a: Vector3, b: Vector3, c: Vector3, w := 0.05) -> void:
	k.tube([a, b, c], [w, w, w], 4)

static func _wraps(k: Kit, r: float, y0: float, y1: float, n: int) -> void:
	for i in n:
		var y := lerpf(y0, y1, float(i) / n)
		k.at(Vector3(0, y, 0), Vector3(10 if i % 2 else -10, 0, 0)).lathe([Vector2(r, -0.03), Vector2(r + 0.022, -0.015), Vector2(r + 0.022, 0.02), Vector2(r, 0.035)], 8)
	k.home()

# ================================================================== the Guttersaint
static func hero() -> Dictionary:
	return _once("hero", func() -> Dictionary:
		var d := {}
		# --- hips: belt, skull buckle, torn tabard, chain
		var k := Kit.new()
		k.mat(CLOTH, 0.0, 0.9).box(Vector3(0, 0.0, 0), Vector3(0.46, 0.26, 0.34), 0.07)
		k.mat(LEATHER, 0.1, 0.7).box(Vector3(0, 0.12, 0), Vector3(0.54, 0.12, 0.40), 0.04)
		k.mat(BONE, 0, 0.6).blob(Vector3(0, 0.12, -0.23), Vector3(0.09, 0.085, 0.07), 8, 6)
		k.mat(Color(0.02, 0.02, 0.03), 0, 1)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(s * 0.035, 0.125, -0.295), Vector3(0.035, 0.04, 0.03), 0.0)
			k.mat(LEATHER, 0.1, 0.7).box(Vector3(s * 0.27, 0.03, -0.05), Vector3(0.13, 0.17, 0.18), 0.04)
			k.mat(IRON, 0.8, 0.4).box(Vector3(s * 0.33, 0.05, -0.05), Vector3(0.03, 0.06, 0.06), 0.01)
			k.mat(Color(0.02, 0.02, 0.03), 0, 1)
		k.mat(RED, 0, 0.9).at(Vector3(0, -0.20, -0.21), Vector3(-6, 0, 0)).box(Vector3.ZERO, Vector3(0.24, 0.52, 0.03), 0.01, Vector2(0.9, 1))
		k.at(Vector3(0.05, -0.50, -0.24), Vector3(-10, 0, 12)).box(Vector3.ZERO, Vector3(0.10, 0.16, 0.025), 0.01)
		k.at(Vector3(-0.12, -0.20, 0.21), Vector3(10, 0, 4)).box(Vector3.ZERO, Vector3(0.22, 0.56, 0.03), 0.01)
		k.at(Vector3(0.13, -0.15, 0.21), Vector3(12, 0, -6)).box(Vector3.ZERO, Vector3(0.20, 0.44, 0.03), 0.01)
		k.home()
		d.hips = k.mesh(toon)
		# --- torso: slab chest, bandolier, fur collar, halo of rusted nails
		k = Kit.new()
		k.mat(CLOTH, 0, 0.9).box(Vector3(0, 0.12, 0), Vector3(0.44, 0.28, 0.32), 0.08)
		k.mat(BLACK, 0.7, 0.4).box(Vector3(0, 0.40, -0.01), Vector3(0.72, 0.42, 0.46), 0.11, Vector2(1.06, 0.95))
		k.mat(IRON, 0.9, 0.3).box(Vector3(-0.15, 0.42, -0.23), Vector3(0.27, 0.28, 0.08), 0.05, Vector2(1.1, 1))
		k.box(Vector3(0.16, 0.42, -0.23), Vector3(0.27, 0.28, 0.08), 0.05, Vector2(1.1, 1))
		k.mat(BLACK, 0.7, 0.4)
		for i in 3:
			k.box(Vector3(0, 0.22 - i * 0.075, -0.17), Vector3(0.36 - i * 0.03, 0.06, 0.06), 0.02)
		k.mat(LEATHER, 0, 0.8)
		_strap(k, Vector3(-0.36, 0.60, -0.12), Vector3(0.0, 0.36, -0.31), Vector3(0.30, 0.08, -0.17), 0.055)
		k.mat(GOLD, 0.9, 0.3)
		for i in 7:
			var f := i / 6.0
			var p := Vector3(-0.32, 0.58, -0.17).lerp(Vector3(0.0, 0.36, -0.36), f * 2.0) if f < 0.5 else Vector3(0.0, 0.36, -0.36).lerp(Vector3(0.28, 0.10, -0.22), f * 2.0 - 1.0)
			k.at(p, Vector3(0, 0, 38)).cyl(0.026, -0.07, 0.06, 6, 0.01)
		k.home().mat(Color(0.34, 0.25, 0.20), 0, 1)
		for i in 11:
			var a := TAU * i / 11.0
			var p := Vector3(sin(a) * 0.29, 0.62, cos(a) * 0.23)
			k.blob(p, Vector3(0.11, 0.09, 0.11), 7, 5)
			k.horn(p, p * 1.12 + Vector3(0, -0.02, 0), p * 1.32 + Vector3(0, -0.20, 0), 0.06, 4, 2)
		# right shoulder: strapped rag; left: spiked iron pauldron
		k.mat(LEATHER, 0, 0.8).blob(Vector3(0.44, 0.52, 0), Vector3(0.19, 0.16, 0.20), 9, 6, -0.1)
		k.mat(IRON, 0.9, 0.3)
		for i in 3:
			k.blob(Vector3(-0.46 - i * 0.035, 0.58 - i * 0.085, 0), Vector3(0.25 - i * 0.012, 0.20, 0.28 - i * 0.02), 10, 6, 0.05)
		for z: float in [-0.13, 0.0, 0.13]:
			k.mat(RUST, 0.5, 0.6).horn(Vector3(-0.52, 0.72, z), Vector3(-0.60, 0.84, z), Vector3(-0.74, 0.97, z * 1.6), 0.055, 5, 3)
		# halo
		k.mat(RUST, 0.6, 0.5).at(Vector3(0, 1.02, 0.20), Vector3(82, 0, 0)).lathe([Vector2(0.29, -0.02), Vector2(0.335, -0.02), Vector2(0.335, 0.02), Vector2(0.29, 0.02), Vector2(0.29, -0.02)], 16)
		k.home()
		for i in 11:
			if i == 3 or i == 7:
				continue
			var a := TAU * i / 11.0
			var o := Vector3(sin(a), cos(a), -0.12 * cos(a))
			var q := Vector3(0, 1.02, 0.20)
			k.mat(RUST if i % 2 else IRON, 0.7, 0.5).horn(q + o * 0.32, q + o * 0.40, q + o * (0.58 if i % 2 else 0.47), 0.034, 4, 2)
		k.mat(IRON, 0.8, 0.4).tube([Vector3(0, 0.55, 0.22), Vector3(0, 0.74, 0.25)], [0.035, 0.025], 5)
		d.torso = k.mesh(toon)
		# --- head: executioner bucket helm with a burning cross slit
		k = Kit.new()
		k.mat(LEATHER, 0, 0.9).cyl(0.13, -0.06, 0.08, 8, 0.02)
		k.mat(IRON, 0.95, 0.25).lathe([Vector2(0.17, 0.0), Vector2(0.215, 0.05), Vector2(0.225, 0.27), Vector2(0.19, 0.39), Vector2(0.09, 0.45), Vector2(0, 0.46)], 10)
		k.mat(BLACK, 0.8, 0.4).box(Vector3(0, 0.22, -0.20), Vector3(0.07, 0.40, 0.09), 0.02)
		k.box(Vector3(0, 0.25, -0.18), Vector3(0.36, 0.10, 0.10), 0.03)
		k.mat(EMBER, 0, 0.3, 1.0).box(Vector3(0, 0.25, -0.232), Vector3(0.28, 0.038, 0.03), 0.0)
		k.box(Vector3(0, 0.17, -0.245), Vector3(0.034, 0.20, 0.03), 0.0)
		k.mat(GOLD, 0.9, 0.3).lathe([Vector2(0.218, 0.03), Vector2(0.236, 0.035), Vector2(0.236, 0.07), Vector2(0.222, 0.075)], 10)
		k.mat(IRON, 0.9, 0.3).box(Vector3(0, 0.42, 0.0), Vector3(0.045, 0.12, 0.40), 0.02)
		d.head = k.mesh(toon)
		# --- right arm: bare muscle and bandage
		k = Kit.new()
		k.mat(SKIN, 0, 0.7).blob(Vector3(0, -0.02, 0), Vector3(0.14, 0.14, 0.14), 9, 6)
		k.tube([Vector3(0, 0, 0), Vector3(0, -0.16, -0.01), Vector3(0, -0.36, 0)], [0.12, 0.135, 0.09], 8)
		k.mat(IRON, 0.6, 0.5)
		k.at(Vector3(0, -0.24, 0)).lathe([Vector2(0.115, -0.03), Vector2(0.135, -0.03), Vector2(0.135, 0.03), Vector2(0.115, 0.03)], 8)
		d.ar = k.mesh(toon)
		k = Kit.new()
		k.mat(SKIN, 0, 0.7).tube([Vector3(0, 0, 0), Vector3(0, -0.12, 0), Vector3(0, -0.34, 0)], [0.10, 0.125, 0.085], 8)
		k.mat(BONE, 0, 0.9)
		_wraps(k, 0.11, -0.10, -0.32, 5)
		k.mat(LEATHER, 0, 0.8).box(Vector3(0, -0.41, 0), Vector3(0.17, 0.17, 0.19), 0.05)
		k.mat(IRON, 0.9, 0.3).box(Vector3(0, -0.45, -0.09), Vector3(0.17, 0.07, 0.05), 0.02)
		d.fr = k.mesh(toon)
		# --- left arm: oversized iron gauntlet
		k = Kit.new()
		k.mat(CLOTH, 0, 0.9).tube([Vector3(0, 0, 0), Vector3(0, -0.18, 0), Vector3(0, -0.36, 0)], [0.12, 0.12, 0.10], 8)
		k.mat(BLACK, 0.8, 0.4).box(Vector3(-0.03, -0.18, 0), Vector3(0.22, 0.22, 0.24), 0.06)
		d.al = k.mesh(toon)
		k = Kit.new()
		k.mat(IRON, 0.95, 0.28).lathe([Vector2(0.0, 0.06), Vector2(0.17, 0.04), Vector2(0.19, -0.04), Vector2(0.14, -0.30), Vector2(0.0, -0.32)], 9)
		k.mat(GOLD, 0.9, 0.3).lathe([Vector2(0.17, 0.05), Vector2(0.205, 0.03), Vector2(0.205, -0.03), Vector2(0.18, -0.05)], 9)
		k.mat(BLACK, 0.8, 0.4).box(Vector3(0, -0.42, -0.01), Vector3(0.25, 0.24, 0.27), 0.06)
		k.mat(IRON, 0.95, 0.28)
		for i in 4:
			k.box(Vector3(-0.09 + i * 0.06, -0.53, -0.08), Vector3(0.052, 0.12, 0.15), 0.02)
			k.mat(RUST, 0.6, 0.5).horn(Vector3(-0.09 + i * 0.06, -0.48, -0.14), Vector3(-0.09 + i * 0.06, -0.50, -0.20), Vector3(-0.09 + i * 0.06, -0.52, -0.27), 0.03, 4, 2)
			k.mat(IRON, 0.95, 0.28)
		k.mat(EMBER, 0, 0.3, 0.9).box(Vector3(-0.15, -0.14, 0), Vector3(0.05, 0.16, 0.05), 0.01)
		d.fl = k.mesh(toon)
		# --- legs
		k = Kit.new()
		k.mat(CLOTH, 0, 0.9).tube([Vector3(0, 0.02, 0), Vector3(0, -0.2, -0.01), Vector3(0, -0.44, 0)], [0.17, 0.165, 0.12], 8)
		k.mat(LEATHER, 0, 0.8).box(Vector3(0, -0.26, 0), Vector3(0.31, 0.06, 0.33), 0.02)
		d.lr = k.mesh(toon)
		k.mat(IRON, 0.9, 0.3).box(Vector3(-0.10, -0.15, -0.03), Vector3(0.12, 0.28, 0.28), 0.05)
		d.ll = k.mesh(toon)
		k = Kit.new()
		k.mat(LEATHER, 0, 0.8).tube([Vector3(0, 0, 0), Vector3(0, -0.2, 0.02), Vector3(0, -0.42, 0)], [0.12, 0.14, 0.12], 8)
		k.mat(IRON, 0.9, 0.3).box(Vector3(0, 0.0, -0.12), Vector3(0.18, 0.17, 0.10), 0.05)
		k.box(Vector3(0, -0.21, -0.12), Vector3(0.19, 0.28, 0.08), 0.04, Vector2(1.1, 1))
		k.mat(BLACK, 0.3, 0.6).box(Vector3(0, -0.41, -0.07), Vector3(0.25, 0.16, 0.44), 0.05, Vector2(0.85, 0.8))
		k.mat(IRON, 0.9, 0.3).box(Vector3(0, -0.41, -0.26), Vector3(0.22, 0.12, 0.09), 0.03)
		d.sr = k.mesh(toon)
		d.sl = d.sr
		d.w = blade(0)
		d.dims = {hip = 0.92, spine = 0.66, sh = 0.46, up = 0.36, fore = 0.42, thigh = 0.44, legx = 0.17, sy = 0.50}
		return d)

## MERCY, the engine-cleaver. look 0: as found. 1 (from +3): nailed, bound in brass, edge running hot.
## 2 (+5): canonised. The slab has split into two prongs round a molten heart, inside a halo of nails.
static func blade(look: int) -> Mesh:
	return _once("blade%d" % look, func() -> Mesh:
		var k := Kit.new()
		var hot := EMBER if look < 2 else Color(1.0, 0.74, 0.34)
		var trim := [RUST, GOLD, GOLD][look] as Color
		k.mat(LEATHER if look < 2 else RED, 0, 0.8).at(Vector3.ZERO, Vector3(-90, 0, 0)).cyl(0.045, -0.34, 0.24, 7, 0.01)
		k.home().mat(trim, 0.7, 0.5).box(Vector3(0, 0.0, 0.36), Vector3(0.11, 0.13, 0.09), 0.03)
		k.mat(BLACK, 0.8, 0.4).box(Vector3(0, 0.02, -0.38), Vector3(0.24, 0.40, 0.32), 0.06)          # engine block
		k.mat(IRON if look < 2 else GOLD, 0.9, 0.3)
		for i in 4:
			k.box(Vector3(0, 0.16 - i * 0.075, -0.38), Vector3(0.28, 0.03, 0.27), 0.01)              # cooling fins
		for s: float in [-1.0, 1.0]:
			k.mat(trim, 0.8, 0.4).tube([Vector3(s * 0.10, 0.10, -0.32), Vector3(s * 0.17, 0.26, -0.22), Vector3(s * 0.17, 0.34, 0.02)], [0.045, 0.045, 0.055], 6)
		k.mat(hot, 0, 0.3, 0.9).box(Vector3(0, 0.02, -0.55), Vector3(0.10, 0.28, 0.04), 0.01)
		if look < 2:
			var tall := 0.36 + 0.08 * look
			k.mat(IRON, 0.95, 0.22).box(Vector3(0, 0.03, -1.20), Vector3(0.07, tall, 1.28), 0.03)     # slab blade
			k.mat(BLACK, 0.8, 0.4).box(Vector3(0, 0.10, -1.14), Vector3(0.10, 0.10, 1.10), 0.03)
			var up := 0.03 + tall * 0.5
			for x: float in [-1.0, 1.0]:
				k.mat(IRON, 0.95, 0.22).poly([Vector3(0.035 * x, up, -1.84), Vector3(0.035 * x, up - tall, -1.84), Vector3(0.0, 0.16 + 0.10 * look, -2.18 - 0.14 * look)], Vector3(x, 0, -0.2), IRON)
			for i in 11:                                                                              # chain teeth
				var z := -0.64 - i * 0.115
				k.mat(BONE if i % 3 else RUST, 0.6, 0.4).horn(Vector3(0, -0.13 - 0.04 * look, z), Vector3(0, -0.20 - 0.04 * look, z - 0.01), Vector3(0, -0.265 - 0.07 * look, z - 0.08), 0.045, 4, 2)
			k.mat(hot, 0, 0.3, 0.7 + 0.2 * look).box(Vector3(0, 0.10, -1.14), Vector3(0.112, 0.03 + 0.02 * look, 0.90), 0.0)
			if look == 1:
				k.box(Vector3(0, -0.155, -1.22), Vector3(0.078, 0.05, 1.20), 0.0)                     # the edge runs hot
				k.mat(GOLD, 0.8, 0.35)
				for z: float in [-0.72, -1.12, -1.52]:
					k.box(Vector3(0, 0.03, z), Vector3(0.115, 0.47, 0.055), 0.015)
				k.mat(IRON, 0.9, 0.3)
				for z: float in [-0.72, -1.12, -1.52]:                                                # and out of both sides, seen from above
					for x: float in [-1.0, 1.0]:
						k.horn(Vector3(0.03 * x, 0.08, z), Vector3(0.14 * x, 0.08, z), Vector3(0.27 * x, 0.08, z + 0.09), 0.05, 5, 3)
				for i in 5:                                                                           # nails through the spine
					var z := -0.78 - i * 0.24
					k.horn(Vector3(0, 0.22, z), Vector3(0, 0.36, z - 0.02), Vector3(0, 0.50 - i * 0.02, z + 0.12), 0.045, 5, 3)
		else:
			for p: Array in [[0.20, 0.17, 1.55, 0.14], [-0.10, 0.15, 1.20, -0.10]]:                   # the two prongs
				var y: float = p[0]
				var l: float = p[2]
				k.mat(IRON.lightened(0.18), 0.95, 0.2).box(Vector3(0, y, -0.56 - l * 0.5), Vector3(0.075, p[1], l), 0.03)
				for x: float in [-1.0, 1.0]:
					k.poly([Vector3(0.037 * x, y + p[1] * 0.5, -0.56 - l), Vector3(0.037 * x, y - p[1] * 0.5, -0.56 - l), Vector3(0, y + p[3], -1.02 - l)], Vector3(x, 0, -0.2), IRON.lightened(0.18))
				k.mat(GOLD, 0.8, 0.3).box(Vector3(0, y + 0.085 * signf(p[3]), -0.52 - l * 0.5), Vector3(0.088, 0.03, l * 0.96), 0.01)
			k.mat(Color(1.0, 0.50, 0.14), 0, 0.3, 0.85).box(Vector3(0, 0.045, -1.10), Vector3(0.05, 0.16, 1.05), 0.0, Vector2(0.7, 1.0)) # molten heart
			for i in 6:                                                                               # it drips between the prongs
				k.horn(Vector3(0, 0.05, -1.55 - i * 0.02), Vector3(0, 0.05, -1.72), Vector3(0, 0.03 + 0.02 * (i % 3), -1.95), 0.05, 4, 2)
			for i in 9:
				var z := -0.70 - i * 0.125
				k.mat(hot if i % 2 else BONE, 0.3, 0.4, 0.8 if i % 2 else 0.0).horn(Vector3(0, -0.16, z), Vector3(0, -0.25, z - 0.01), Vector3(0, -0.36, z - 0.11), 0.05, 4, 2)
			var ring := []
			var rr := []
			for i in 21:
				ring.append(Vector3(cos(i * TAU / 20) * 0.36, 0.04 + sin(i * TAU / 20) * 0.36, -0.62))
				rr.append(0.028)
			k.mat(hot, 0.2, 0.3, 0.85).tube(ring, rr, 5)                                               # halo
			for i in 10:
				var d := Vector3(cos(i * TAU / 10), sin(i * TAU / 10), 0)
				var o := Vector3(0, 0.04, -0.62) + d * 0.35
				k.mat(IRON, 0.9, 0.3).horn(o, o + d * 0.10, o + d * (0.28 if i % 2 else 0.19) + Vector3(0, 0, 0.07), 0.034, 5, 2)
		return k.mesh(toon))

# ================================================================== the congregation
static func foe(kind: String) -> Dictionary:
	return _once("f_" + kind, func() -> Dictionary: return Callable(Art, "_" + kind).call())

static func _thug() -> Dictionary:
	var d := {}
	var flesh := Color(0.46, 0.50, 0.40)
	var rag := Color(0.36, 0.25, 0.20)
	var k := Kit.new()
	k.mat(rag, 0, 0.9).lathe([Vector2(0.18, 0.12), Vector2(0.22, -0.05), Vector2(0.27, -0.26), Vector2(0.24, -0.34)], 7, false)
	k.mat(LEATHER, 0, 0.8).lathe([Vector2(0.18, 0.02), Vector2(0.225, 0.03), Vector2(0.225, 0.10), Vector2(0.18, 0.12)], 7)
	d.hips = k.mesh(toon)
	k = Kit.new()
	k.mat(flesh, 0, 0.8).tube([Vector3(0, 0, 0), Vector3(0, 0.2, 0.03), Vector3(0, 0.46, 0)], [0.14, 0.18, 0.15], 8)
	k.mat(BONE, 0, 0.8)
	for i in 3:
		k.tube([Vector3(-0.14, 0.18 + i * 0.07, -0.08), Vector3(0, 0.16 + i * 0.07, -0.19), Vector3(0.14, 0.18 + i * 0.07, -0.08)], [0.02, 0.025, 0.02], 4)
	k.mat(rag, 0, 0.9).blob(Vector3(0, 0.40, 0.04), Vector3(0.33, 0.20, 0.25), 9, 6, -0.3, 0, 0.1)
	k.mat(IRON, 0.6, 0.5)
	for i in 5:
		var a := -0.9 + i * 0.45
		k.at(Vector3(sin(a) * 0.24, 0.36, -cos(a) * 0.20), Vector3(0, 0, i * 90)).box(Vector3.ZERO, Vector3(0.05, 0.07, 0.03), 0.01)
	d.torso = k.mesh(toon)
	k = Kit.new()
	k.mat(Color(0.05, 0.04, 0.05), 0, 1).blob(Vector3(0, 0.12, -0.04), Vector3(0.14, 0.15, 0.13), 8, 6)
	k.mat(rag, 0, 0.9).blob(Vector3(0, 0.13, 0.04), Vector3(0.21, 0.23, 0.20), 9, 7, -0.6)
	k.horn(Vector3(0, 0.30, 0.05), Vector3(0, 0.40, 0.16), Vector3(0, 0.30, 0.34), 0.13, 6, 3)
	k.mat(Color(0.9, 1.0, 0.25), 0, 0.3, 1.0)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 0.06, 0.13, -0.17), Vector3(0.05, 0.035, 0.02), 0.0)
	k.mat(BONE, 0, 0.6).box(Vector3(0, 0.02, -0.13), Vector3(0.15, 0.07, 0.08), 0.02)
	d.head = k.mesh(toon)
	for s: float in [-1.0, 1.0]:
		k = Kit.new()
		k.mat(flesh, 0, 0.8).tube([Vector3.ZERO, Vector3(0, -0.16, 0), Vector3(0, -0.34, 0)], [0.085, 0.08, 0.06], 7)
		if s > 0:
			k.mat(RUST, 0.6, 0.6).blob(Vector3(0.02, 0.0, 0), Vector3(0.15, 0.13, 0.15), 8, 5, -0.1)
			k.horn(Vector3(0.06, 0.08, 0), Vector3(0.12, 0.18, 0), Vector3(0.2, 0.26, 0), 0.04, 4, 2)
		d["ar" if s > 0 else "al"] = k.mesh(toon)
		k = Kit.new()
		k.mat(flesh, 0, 0.8).tube([Vector3.ZERO, Vector3(0, -0.12, 0), Vector3(0, -0.32, 0)], [0.07, 0.085, 0.06], 7)
		k.mat(Color(0.55, 0.50, 0.42), 0, 0.9)
		_wraps(k, 0.075, -0.10, -0.24, 3)
		k.mat(flesh, 0, 0.8).box(Vector3(0, -0.38, -0.01), Vector3(0.12, 0.14, 0.13), 0.04)
		d["fr" if s > 0 else "fl"] = k.mesh(toon)
	k = Kit.new()
	k.mat(Color(0.24, 0.20, 0.22), 0, 0.9).tube([Vector3(0, 0.02, 0), Vector3(0, -0.2, 0), Vector3(0, -0.38, 0)], [0.11, 0.10, 0.075], 7)
	d.lr = k.mesh(toon)
	d.ll = d.lr
	k = Kit.new()
	k.mat(flesh.darkened(0.2), 0, 0.8).tube([Vector3.ZERO, Vector3(0, -0.2, 0), Vector3(0, -0.36, 0)], [0.075, 0.07, 0.05], 7)
	k.mat(LEATHER, 0, 0.9).box(Vector3(0, -0.36, -0.05), Vector3(0.15, 0.10, 0.29), 0.03)
	d.sr = k.mesh(toon)
	d.sl = d.sr
	k = Kit.new() # nail club
	k.mat(Color(0.45, 0.29, 0.18), 0, 0.9).tube([Vector3(0, 0, 0.18), Vector3(0, 0, -0.35), Vector3(0, 0, -0.95)], [0.035, 0.05, 0.085], 6)
	k.mat(IRON, 0.8, 0.4)
	for i in 7:
		var a := i * 2.4
		var o := Vector3(cos(a), sin(a), 0)
		var p := Vector3(0, 0, -0.55 - i * 0.055)
		k.horn(p, p + o * 0.10, p + o * 0.19, 0.022, 4, 1)
	d.w = k.mesh(toon)
	d.dims = {hip = 0.76, spine = 0.48, sh = 0.27, up = 0.34, fore = 0.36, thigh = 0.38, legx = 0.11, sy = 0.42}
	return d

static func _gunner() -> Dictionary:
	var d := {}
	var coat := Color(0.27, 0.29, 0.26)
	var k := Kit.new()
	k.mat(coat, 0, 0.9).lathe([Vector2(0.20, 0.14), Vector2(0.24, 0.0), Vector2(0.34, -0.42), Vector2(0.31, -0.50)], 9, false)
	k.mat(LEATHER, 0, 0.8).lathe([Vector2(0.2, 0.04), Vector2(0.25, 0.05), Vector2(0.25, 0.13), Vector2(0.2, 0.14)], 9)
	for i in 3:
		k.box(Vector3(-0.14 + i * 0.14, 0.05, -0.25), Vector3(0.10, 0.12, 0.08), 0.02)
	d.hips = k.mesh(toon)
	k = Kit.new()
	k.mat(coat, 0, 0.9).box(Vector3(0, 0.26, 0), Vector3(0.52, 0.52, 0.34), 0.10, Vector2(1.05, 0.95))
	k.mat(GOLD, 0.8, 0.4)
	for i in 3:
		k.box(Vector3(0.07, 0.16 + i * 0.12, -0.18), Vector3(0.04, 0.04, 0.03), 0.0)
	k.mat(coat.darkened(0.25), 0, 0.9).lathe([Vector2(0.24, 0.44), Vector2(0.30, 0.56), Vector2(0.26, 0.62), Vector2(0.18, 0.56)], 9)
	# censer backpack, leaking green
	k.mat(RUST, 0.7, 0.5).at(Vector3(0, 0.30, 0.28)).cyl(0.17, -0.22, 0.26, 9, 0.04)
	k.mat(Color(0.55, 1.0, 0.3), 0, 0.3, 0.9).cyl(0.175, -0.05, 0.06, 9, 0.0)
	k.home().mat(BLACK, 0.5, 0.5).tube([Vector3(0.1, 0.5, 0.26), Vector3(0.28, 0.62, 0.1), Vector3(0.12, 0.62, -0.14)], [0.035, 0.035, 0.035], 5)
	d.torso = k.mesh(toon)
	k = Kit.new()
	k.mat(LEATHER.darkened(0.2), 0, 0.8).blob(Vector3(0, 0.13, 0), Vector3(0.15, 0.17, 0.17), 9, 7)
	k.mat(BLACK, 0.5, 0.5).at(Vector3(0, 0.04, -0.15), Vector3(-75, 0, 0)).cyl(0.075, 0, 0.13, 8, 0.02)
	k.home()
	for s: float in [-1.0, 1.0]:
		k.mat(IRON, 0.8, 0.4).at(Vector3(s * 0.075, 0.15, -0.13), Vector3(-90, 0, 0)).cyl(0.062, 0, 0.045, 8, 0.01)
		k.mat(Color(0.5, 1.0, 0.3), 0, 0.2, 1.0).cyl(0.042, 0.04, 0.055, 8, 0.0)
	k.home().mat(BLACK, 0.8, 0.4).lathe([Vector2(0.31, 0.20), Vector2(0.30, 0.23), Vector2(0.19, 0.27), Vector2(0.17, 0.36), Vector2(0.08, 0.42), Vector2(0, 0.43)], 11)
	k.mat(RED, 0, 0.7).box(Vector3(0, 0.32, -0.17), Vector3(0.035, 0.12, 0.03), 0.0)
	k.box(Vector3(0, 0.335, -0.17), Vector3(0.09, 0.03, 0.03), 0.0)
	d.head = k.mesh(toon)
	for s in 2:
		k = Kit.new()
		k.mat(coat, 0, 0.9).tube([Vector3.ZERO, Vector3(0, -0.16, 0), Vector3(0, -0.34, 0)], [0.12, 0.11, 0.09], 7)
		d["ar" if s else "al"] = k.mesh(toon)
		k = Kit.new()
		k.mat(coat, 0, 0.9).tube([Vector3.ZERO, Vector3(0, -0.26, 0)], [0.09, 0.105], 7)
		k.mat(LEATHER, 0, 0.8).box(Vector3(0, -0.34, 0), Vector3(0.13, 0.16, 0.14), 0.04)
		d["fr" if s else "fl"] = k.mesh(toon)
	k = Kit.new()
	k.mat(coat.darkened(0.3), 0, 0.9).tube([Vector3.ZERO, Vector3(0, -0.4, 0)], [0.11, 0.09], 7)
	d.lr = k.mesh(toon)
	d.ll = d.lr
	k = Kit.new()
	k.mat(BLACK, 0.2, 0.7).tube([Vector3.ZERO, Vector3(0, -0.36, 0)], [0.10, 0.09], 7)
	k.box(Vector3(0, -0.40, -0.05), Vector3(0.17, 0.12, 0.33), 0.03)
	d.sr = k.mesh(toon)
	d.sl = d.sr
	k = Kit.new() # rifle + bayonet
	k.mat(Color(0.40, 0.24, 0.15), 0, 0.8).box(Vector3(0, -0.02, 0.12), Vector3(0.07, 0.15, 0.40), 0.03)
	k.box(Vector3(0, 0.02, -0.30), Vector3(0.065, 0.09, 0.55), 0.02)
	k.mat(BLACK, 0.9, 0.3).box(Vector3(0, 0.08, -0.12), Vector3(0.08, 0.09, 0.30), 0.02)
	k.at(Vector3(0, 0.07, -0.3), Vector3(-90, 0, 0)).cyl(0.028, 0, 0.68, 6, 0.0)
	k.home().mat(IRON, 0.95, 0.2).horn(Vector3(0, 0.02, -0.85), Vector3(0, 0.02, -1.1), Vector3(0, 0.02, -1.35), 0.035, 4, 2)
	d.w = k.mesh(toon)
	d.dims = {hip = 0.84, spine = 0.55, sh = 0.31, up = 0.34, fore = 0.34, thigh = 0.40, legx = 0.12, sy = 0.45}
	return d

static func _brute() -> Dictionary:
	var d := {}
	var fat := Color(0.72, 0.56, 0.50)
	var k := Kit.new()
	k.mat(CLOTH, 0, 0.9).lathe([Vector2(0.44, 0.15), Vector2(0.50, 0.0), Vector2(0.46, -0.25)], 10, false)
	k.mat(Color(0.62, 0.54, 0.44), 0, 0.9).at(Vector3(0, -0.24, -0.42), Vector3(-8, 0, 0)).box(Vector3.ZERO, Vector3(0.62, 0.66, 0.05), 0.02, Vector2(0.95, 1))
	k.mat(RED, 0, 0.7).at(Vector3(0.08, -0.20, -0.45), Vector3(-8, 0, 14)).box(Vector3.ZERO, Vector3(0.30, 0.34, 0.02), 0.0)
	k.home().mat(IRON, 0.8, 0.4)
	for i in 9:
		var a := -1.9 + i * 0.32
		k.at(Vector3(sin(a) * 0.5, 0.03 - absf(sin(i * 1.1)) * 0.06, cos(a) * 0.5), Vector3(0, rad_to_deg(a), 90 * (i % 2))).lathe([Vector2(0.03, -0.02), Vector2(0.06, 0), Vector2(0.03, 0.02)], 6)
	d.hips = k.mesh(toon)
	k = Kit.new()
	k.mat(fat, 0, 0.7).blob(Vector3(0, 0.22, -0.08), Vector3(0.58, 0.46, 0.52), 13, 9, -1, 0, 0.03)
	k.blob(Vector3(0, 0.62, 0.05), Vector3(0.56, 0.32, 0.40), 12, 8)
	for s: float in [-1.0, 1.0]:
		k.blob(Vector3(s * 0.22, 0.55, -0.27), Vector3(0.22, 0.15, 0.15), 9, 6)
		k.mat(LEATHER, 0, 0.8)
		_strap(k, Vector3(s * 0.36, 0.84, 0.05), Vector3(s * 0.30, 0.52, -0.42), Vector3(s * 0.26, 0.05, -0.56), 0.05)
		k.mat(fat, 0, 0.7)
	k.mat(Color(0.62, 0.54, 0.44), 0, 0.9).box(Vector3(0, 0.18, -0.55), Vector3(0.56, 0.50, 0.10), 0.03)
	k.mat(RED, 0, 0.7).box(Vector3(-0.06, 0.16, -0.60), Vector3(0.30, 0.30, 0.03), 0.0)
	k.box(Vector3(0.17, 0.30, -0.60), Vector3(0.10, 0.16, 0.03), 0.0)
	k.mat(Color(0.35, 0.12, 0.12), 0, 0.8) # stitched scar across the back
	k.tube([Vector3(-0.3, 0.7, 0.36), Vector3(0, 0.45, 0.46), Vector3(0.28, 0.2, 0.40)], [0.03, 0.035, 0.03], 5)
	k.mat(IRON, 0.7, 0.4)
	for i in 3:
		k.horn(Vector3(-0.28 + i * 0.28, 0.85, 0.24), Vector3(-0.3 + i * 0.3, 1.02, 0.36), Vector3(-0.32 + i * 0.32, 1.12, 0.52), 0.06, 5, 3)
	d.torso = k.mesh(toon)
	k = Kit.new()
	k.mat(Color(0.60, 0.50, 0.36), 0, 0.95).blob(Vector3(0, 0.14, 0), Vector3(0.21, 0.25, 0.21), 9, 8, -1, 0, 0.08)
	k.lathe([Vector2(0.20, -0.06), Vector2(0.27, -0.12), Vector2(0.16, 0.0)], 9)
	k.mat(LEATHER, 0, 0.8).lathe([Vector2(0.18, -0.04), Vector2(0.215, -0.03), Vector2(0.215, 0.02), Vector2(0.19, 0.03)], 9)
	k.mat(Color(0.02, 0.01, 0.02), 0, 1).box(Vector3(-0.08, 0.17, -0.19), Vector3(0.08, 0.075, 0.05), 0.02)
	k.mat(Color(1, 0.18, 0.1), 0, 0.3, 1.0).box(Vector3(0.085, 0.18, -0.195), Vector3(0.05, 0.045, 0.04), 0.0)
	k.mat(LEATHER.darkened(0.4), 0, 1)
	k.box(Vector3(0, 0.05, -0.20), Vector3(0.22, 0.02, 0.03), 0.0)
	for i in 4:
		k.box(Vector3(-0.09 + i * 0.06, 0.05, -0.20), Vector3(0.018, 0.075, 0.035), 0.0)
	d.head = k.mesh(toon)
	for s in 2:
		k = Kit.new()
		k.mat(fat, 0, 0.7).tube([Vector3(0, 0.05, 0), Vector3(0, -0.2, 0), Vector3(0, -0.46, 0)], [0.22, 0.21, 0.15], 9)
		d["ar" if s else "al"] = k.mesh(toon)
		k = Kit.new()
		k.mat(fat, 0, 0.7).tube([Vector3.ZERO, Vector3(0, -0.16, 0), Vector3(0, -0.42, 0)], [0.15, 0.19, 0.13], 9)
		k.mat(LEATHER, 0, 0.8).lathe([Vector2(0.14, -0.42), Vector2(0.18, -0.38), Vector2(0.19, -0.24), Vector2(0.16, -0.22)], 8)
		if s:
			k.mat(fat, 0, 0.7).box(Vector3(0, -0.50, 0), Vector3(0.24, 0.22, 0.24), 0.07)
		else: # hook hand
			k.mat(IRON, 0.9, 0.3).cyl(0.12, -0.50, -0.40, 8, 0.02)
			k.tube([Vector3(0, -0.48, 0), Vector3(0, -0.72, 0.02), Vector3(0, -0.88, -0.12), Vector3(0, -0.80, -0.28), Vector3(0, -0.66, -0.30)], [0.05, 0.045, 0.045, 0.035, 0.005], 6)
		d["fr" if s else "fl"] = k.mesh(toon)
	k = Kit.new()
	k.mat(CLOTH, 0, 0.9).tube([Vector3(0, 0.05, 0), Vector3(0, -0.2, 0), Vector3(0, -0.40, 0)], [0.25, 0.22, 0.16], 8)
	d.lr = k.mesh(toon)
	d.ll = d.lr
	k = Kit.new()
	k.mat(fat.darkened(0.15), 0, 0.8).tube([Vector3.ZERO, Vector3(0, -0.15, 0.02), Vector3(0, -0.36, 0)], [0.15, 0.17, 0.12], 8)
	k.mat(LEATHER, 0, 0.9).box(Vector3(0, -0.36, -0.06), Vector3(0.28, 0.15, 0.44), 0.05)
	d.sr = k.mesh(toon)
	d.sl = d.sr
	k = Kit.new() # slab cleaver
	k.mat(LEATHER, 0, 0.8).at(Vector3.ZERO, Vector3(-90, 0, 0)).cyl(0.05, -0.22, 0.30, 7, 0.01)
	k.home().mat(IRON, 0.9, 0.3).box(Vector3(0, -0.10, -0.80), Vector3(0.06, 0.58, 1.02), 0.03)
	k.mat(BONE, 0.95, 0.2).box(Vector3(0, -0.40, -0.80), Vector3(0.03, 0.08, 1.0), 0.01)
	k.mat(RED, 0.2, 0.5).box(Vector3(0, -0.28, -0.98), Vector3(0.07, 0.24, 0.50), 0.01)
	d.w = k.mesh(toon)
	d.dims = {hip = 0.80, spine = 0.86, sh = 0.60, up = 0.46, fore = 0.50, thigh = 0.40, legx = 0.25, sy = 0.68}
	return d

## THE SEXTON: a drowned bishop with a cracked church bell for a head.
static func _boss() -> Dictionary:
	var d := {}
	var robe := Color(0.40, 0.17, 0.30)
	var gild := Color(0.80, 0.56, 0.20)
	var bronze := Color(0.46, 0.50, 0.32)
	var fire := Color(1.0, 0.45, 0.08)
	var k := Kit.new()
	k.mat(robe, 0, 0.9).lathe([Vector2(0.32, 0.20), Vector2(0.42, 0.0), Vector2(0.60, -0.55), Vector2(0.72, -0.92)], 11, false)
	for i in 11:
		var a := TAU * i / 11.0
		var o := Vector3(sin(a), 0, cos(a))
		k.horn(o * 0.66 + Vector3(0, -0.82, 0), o * 0.74 + Vector3(0, -0.95, 0), o * 0.74 + Vector3(0, -1.10 - (i % 3) * 0.05, 0), 0.15, 4, 2)
	k.mat(gild, 0.7, 0.4).lathe([Vector2(0.36, 0.10), Vector2(0.43, 0.08), Vector2(0.45, -0.02), Vector2(0.42, -0.04)], 11)
	k.mat(Color(0.52, 0.42, 0.30), 0, 0.9).at(Vector3(0, -0.42, -0.60), Vector3(-17, 0, 0)).box(Vector3.ZERO, Vector3(0.34, 0.95, 0.04), 0.01, Vector2(0.8, 1))
	k.mat(RED, 0, 0.8).box(Vector3(0, 0.05, -0.03), Vector3(0.06, 0.50, 0.03), 0.0)
	k.box(Vector3(0, 0.12, -0.03), Vector3(0.20, 0.06, 0.03), 0.0)
	k.home().mat(BONE, 0, 0.7)
	for i in 5:
		var a := -0.9 + i * 0.45
		k.blob(Vector3(sin(a) * 0.50, -0.10, -cos(a) * 0.48), Vector3(0.075, 0.08, 0.075), 7, 5)
	d.hips = k.mesh(toon)
	k = Kit.new()
	k.mat(robe, 0, 0.9).box(Vector3(0, 0.22, 0), Vector3(0.66, 0.50, 0.46), 0.12)
	k.mat(BLACK, 0.8, 0.35).box(Vector3(0, 0.52, -0.02), Vector3(0.98, 0.46, 0.58), 0.14, Vector2(1.08, 0.95))
	k.mat(gild, 0.9, 0.3).box(Vector3(0, 0.50, -0.31), Vector3(0.10, 0.44, 0.05), 0.02)
	k.box(Vector3(0, 0.58, -0.31), Vector3(0.40, 0.09, 0.05), 0.02)
	# open furnace spine: the weak point behind every BACK ATTACK
	k.mat(fire, 0, 0.3, 1.0).box(Vector3(0, 0.46, 0.27), Vector3(0.26, 0.42, 0.08), 0.02)
	k.mat(BLACK, 0.7, 0.4)
	for i in 4:
		k.tube([Vector3(-0.30, 0.64 - i * 0.11, 0.24), Vector3(0, 0.62 - i * 0.11, 0.36), Vector3(0.30, 0.64 - i * 0.11, 0.24)], [0.035, 0.03, 0.035], 5)
	for s: float in [-1.0, 1.0]:
		k.mat(BLACK, 0.85, 0.3)
		for i in 3:
			k.blob(Vector3(s * (0.62 + i * 0.05), 0.70 - i * 0.11, 0), Vector3(0.34 - i * 0.02, 0.26, 0.36 - i * 0.02), 11, 6, 0.05)
		k.mat(gild, 0.9, 0.3).at(Vector3(s * 0.62, 0.71, 0)).lathe([Vector2(0.335, 0.0), Vector2(0.36, 0.0), Vector2(0.36, 0.04), Vector2(0.32, 0.05)], 11)
		k.home()
		for j in 3: # candles burning on the pauldrons
			var p := Vector3(s * (0.50 + j * 0.13), 0.92 - j * 0.05, -0.08 + (j % 2) * 0.18)
			k.mat(BONE, 0, 0.8).at(p).cyl(0.045, 0, 0.16 + (j % 2) * 0.08, 6, 0.01)
			k.mat(Color(1, 0.75, 0.25), 0, 0.3, 1.0).blob(Vector3(0, 0.23 + (j % 2) * 0.08, 0), Vector3(0.03, 0.065, 0.03), 5, 4)
			k.home()
		k.mat(IRON, 0.8, 0.4).horn(Vector3(s * 0.35, 0.80, 0.24), Vector3(s * 0.60, 1.25, 0.42), Vector3(s * 0.42, 1.62, 0.36), 0.08, 5, 5)
	d.torso = k.mesh(toon)
	k = Kit.new() # the bell
	k.mat(robe.darkened(0.3), 0, 0.9).cyl(0.14, -0.08, 0.10, 8, 0.02)
	k.mat(bronze, 0.95, 0.3).lathe([Vector2(0.42, -0.02), Vector2(0.44, 0.03), Vector2(0.35, 0.14), Vector2(0.29, 0.36), Vector2(0.26, 0.52), Vector2(0.15, 0.62), Vector2(0, 0.64)], 13)
	k.mat(gild, 0.95, 0.25).lathe([Vector2(0.30, 0.30), Vector2(0.325, 0.31), Vector2(0.32, 0.36), Vector2(0.285, 0.37)], 13)
	k.lathe([Vector2(0.40, 0.02), Vector2(0.455, 0.0), Vector2(0.455, 0.05), Vector2(0.41, 0.07)], 13)
	k.mat(Color(0.02, 0.01, 0.01), 0, 1).box(Vector3(0, 0.17, -0.33), Vector3(0.40, 0.17, 0.10), 0.03) # visor crack
	k.mat(fire, 0, 0.3, 1.0)
	for s: float in [-1.0, 1.0]:
		k.at(Vector3(s * 0.10, 0.18, -0.385), Vector3(0, 0, s * 18)).box(Vector3.ZERO, Vector3(0.12, 0.05, 0.03), 0.0)
	k.at(Vector3(0.06, 0.42, -0.285), Vector3(0, 0, 22)).box(Vector3.ZERO, Vector3(0.025, 0.30, 0.03), 0.0)
	k.at(Vector3(0.01, 0.34, -0.30), Vector3(0, 0, -40)).box(Vector3.ZERO, Vector3(0.02, 0.16, 0.03), 0.0)
	k.home().lathe([Vector2(0.0, -0.03), Vector2(0.36, -0.01)], 13)
	k.mat(gild, 0.95, 0.25)
	k.box(Vector3(0, 0.76, 0), Vector3(0.07, 0.30, 0.07), 0.02)
	k.box(Vector3(0, 0.80, 0), Vector3(0.22, 0.06, 0.07), 0.02)
	d.head = k.mesh(toon)
	for s in 2:
		k = Kit.new()
		k.mat(robe, 0, 0.9).tube([Vector3(0, 0.03, 0), Vector3(0, -0.2, 0), Vector3(0, -0.44, 0)], [0.18, 0.19, 0.17], 8)
		d["ar" if s else "al"] = k.mesh(toon)
		k = Kit.new()
		k.mat(robe, 0, 0.9).lathe([Vector2(0.12, 0.05), Vector2(0.18, -0.10), Vector2(0.27, -0.34), Vector2(0.20, -0.30)], 8, false)
		k.mat(gild, 0.8, 0.4).lathe([Vector2(0.235, -0.27), Vector2(0.265, -0.27), Vector2(0.285, -0.33), Vector2(0.26, -0.34)], 8)
		k.mat(BONE, 0, 0.7).tube([Vector3(0, -0.2, 0), Vector3(0, -0.42, 0)], [0.07, 0.06], 6)
		k.box(Vector3(0, -0.50, 0), Vector3(0.18, 0.18, 0.20), 0.05)
		for i in 4:
			k.horn(Vector3(-0.06 + i * 0.04, -0.56, -0.06), Vector3(-0.06 + i * 0.04, -0.66, -0.14), Vector3(-0.06 + i * 0.04, -0.72, -0.05), 0.025, 4, 2)
		d["fr" if s else "fl"] = k.mesh(toon)
	k = Kit.new()
	k.mat(robe.darkened(0.3), 0, 0.9).tube([Vector3.ZERO, Vector3(0, -0.46, 0)], [0.18, 0.14], 7)
	d.lr = k.mesh(toon)
	d.ll = d.lr
	k = Kit.new()
	k.mat(BLACK, 0.8, 0.4).tube([Vector3.ZERO, Vector3(0, -0.40, 0)], [0.15, 0.12], 7)
	k.box(Vector3(0, -0.42, -0.08), Vector3(0.25, 0.15, 0.46), 0.04)
	d.sr = k.mesh(toon)
	d.sl = d.sr
	k = Kit.new() # the clapper: bell-hammer on a grave-iron haft
	k.mat(BLACK, 0.8, 0.4).at(Vector3.ZERO, Vector3(-90, 0, 0)).cyl(0.05, -0.55, 1.35, 7, 0.01)
	k.home().mat(gild, 0.9, 0.3).box(Vector3(0, 0, -1.12), Vector3(0.18, 0.18, 0.10), 0.03)
	k.mat(bronze, 0.95, 0.3).at(Vector3(0, 0.36, -1.42), Vector3(180, 0, 0)).lathe([Vector2(0, 0.0), Vector2(0.17, 0.02), Vector2(0.22, 0.14), Vector2(0.27, 0.42), Vector2(0.38, 0.62), Vector2(0.39, 0.70), Vector2(0.30, 0.68)], 11)
	k.mat(fire, 0, 0.3, 0.9).lathe([Vector2(0, 0.60), Vector2(0.33, 0.66)], 11)
	k.mat(BLACK, 0.8, 0.3).at(Vector3(0, 0.40, -1.42)).lathe([Vector2(0.20, -0.06), Vector2(0.26, 0.0), Vector2(0.16, 0.16), Vector2(0, 0.18)], 9)
	k.horn(Vector3(0, 0.1, 0), Vector3(0, 0.3, 0), Vector3(0, 0.48, 0), 0.10, 5, 2)
	d.w = k.mesh(toon)
	d.dims = {hip = 1.02, spine = 0.92, sh = 0.66, up = 0.46, fore = 0.52, thigh = 0.48, legx = 0.20, sy = 0.62}
	return d

## The reliquary a dead boss leaves: a little iron house for bones. -Z is the front, the lid hinges at the back.
static func chest_body() -> Mesh:
	return _once("chest", func() -> Mesh:
		var k := Kit.new()
		var wood := Color(0.22, 0.11, 0.09)
		k.mat(wood, 0.0, 0.8).box(Vector3(0, 0.34, 0), Vector3(1.26, 0.54, 0.78), 0.04, Vector2(1.08, 1.08))
		k.mat(Color(0.95, 0.26, 0.04), 0, 0.4, 0.42).box(Vector3(0, 0.615, 0), Vector3(1.14, 0.04, 0.64), 0.0)  # embers, and what lies in them
		for i in 24:
			var o := Vector3(0.96 * fposmod(sin(i * 12.99) * 437.58, 1.0) - 0.48, 0.64, 0.48 * fposmod(sin(i * 78.23) * 437.58, 1.0) - 0.24)
			k.mat([GOLD, BONE, IRON][i % 3], 0.8 if i % 3 != 1 else 0.0, 0.35)
			if i % 3 == 1:
				k.tube([o + Vector3(-0.10, 0.01, 0.03), o + Vector3(0.10, 0.03, -0.04)], [0.028, 0.024], 5)
			else:
				k.blob(o, Vector3(0.10, 0.05, 0.08) * (0.8 + 0.4 * fmod(i * 0.7, 1.0)), 7, 4)
		k.mat(IRON, 0.9, 0.35).box(Vector3(0, 0.07, 0), Vector3(1.40, 0.12, 0.92), 0.03)
		k.box(Vector3(0, 0.585, -0.425), Vector3(1.42, 0.07, 0.06), 0.02)
		for x: float in [-0.36, 0.36]:
			k.box(Vector3(x, 0.34, -0.40), Vector3(0.10, 0.52, 0.07), 0.02)
			for y: float in [0.20, 0.46]:
				k.horn(Vector3(x, y, -0.43), Vector3(x, y, -0.48), Vector3(x, y, -0.55), 0.035, 5, 1)
		for x: float in [-0.68, 0.68]:
			for z: float in [-0.42, 0.42]:                                                                    # corner posts on claws
				k.mat(IRON, 0.9, 0.35).box(Vector3(x, 0.33, z), Vector3(0.13, 0.66, 0.13), 0.03)
				k.horn(Vector3(x, 0.10, z), Vector3(x * 1.13, 0.10, z * 1.18), Vector3(x * 1.20, -0.02, z * 1.32), 0.06, 5, 3)
			k.horn(Vector3(x, 0.64, -0.42), Vector3(x, 0.78, -0.42), Vector3(x * 1.03, 0.95, -0.44), 0.05, 5, 2)
			for c: Array in [[0.0, 0.17], [0.09, 0.11]]:                                                        # candles by the front corners
				k.mat(BONE, 0, 0.7).box(Vector3(x * 1.16 + signf(x) * c[0], c[1] * 0.5, -0.50 + c[0]), Vector3(0.075, c[1], 0.075), 0.02)
				k.mat(EMBER, 0, 0.3, 1.0).horn(Vector3(x * 1.16 + signf(x) * c[0], c[1], -0.50 + c[0]), Vector3(x * 1.16 + signf(x) * c[0], c[1] + 0.05, -0.50 + c[0]), Vector3(x * 1.16 + signf(x) * c[0], c[1] + 0.12, -0.50 + c[0]), 0.03, 5, 2)
		k.mat(BONE, 0, 0.6).blob(Vector3(0, 0.42, -0.47), Vector3(0.15, 0.16, 0.10), 9, 7)                      # the lock is a skull
		k.box(Vector3(0, 0.28, -0.49), Vector3(0.15, 0.08, 0.10), 0.02)
		k.mat(Color(0.03, 0.02, 0.02), 0, 1)
		for x: float in [-0.055, 0.055]:
			k.box(Vector3(x, 0.415, -0.555), Vector3(0.055, 0.06, 0.04), 0.0)
		var ring := []
		var rr := []
		for i in 17:
			ring.append(Vector3(cos(i * TAU / 16) * 0.24, 0.42 + sin(i * TAU / 16) * 0.24, -0.45))
			rr.append(0.022)
		k.mat(GOLD, 0.8, 0.3).tube(ring, rr, 5)
		return k.mesh(toon))

static func chest_lid() -> Mesh:
	return _once("chest_lid", func() -> Mesh: # the origin is the hinge
		var k := Kit.new()
		var wood := Color(0.26, 0.12, 0.10)
		for sd: float in [-1.0, 1.0]:                                                                           # two roof slopes
			var out := Vector3(0, 0.6, sd)
			var y0 := Vector3(0, 0.02, -0.42 + sd * 0.48)
			var y1 := Vector3(0, 0.40, -0.42 + sd * 0.03)
			k.mat(wood, 0.0, 0.8).poly([y0 + Vector3(-0.68, 0, 0), y0 + Vector3(0.68, 0, 0), y1 + Vector3(0.68, 0, 0), y1 + Vector3(-0.68, 0, 0)], out, wood)
			k.mat(IRON, 0.9, 0.35)
			for x: float in [-0.64, -0.36, 0.36, 0.64]:
				k.tube([y0 + Vector3(x, 0.01, 0), y0.lerp(y1, 0.5) + Vector3(x, 0.02, 0), y1 + Vector3(x, 0.02, 0)], [0.05, 0.045, 0.05], 5)
			k.poly([Vector3(0.68 * sd, 0.02, -0.90), Vector3(0.68 * sd, 0.02, 0.06), Vector3(0.68 * sd, 0.40, -0.42)], Vector3(sd, 0, 0), wood.darkened(0.2))
		k.poly([Vector3(-0.68, 0.02, -0.90), Vector3(0.68, 0.02, -0.90), Vector3(0.68, 0.02, 0.06), Vector3(-0.68, 0.02, 0.06)], Vector3(0, -1, 0), Color(0.05, 0.03, 0.03))
		k.mat(IRON, 0.9, 0.35).box(Vector3(0, 0.03, -0.90), Vector3(1.44, 0.09, 0.08), 0.02)
		k.box(Vector3(0, 0.41, -0.42), Vector3(1.46, 0.08, 0.10), 0.03)
		for i in 7:                                                                                             # nails along the ridge
			var x := -0.60 + i * 0.20
			k.horn(Vector3(x, 0.43, -0.42), Vector3(x, 0.52, -0.42), Vector3(x, 0.62 + 0.07 * (i % 2), -0.40), 0.035, 5, 2)
		k.mat(GOLD, 0.8, 0.3).at(Vector3(0, 0.215, -0.69), Vector3(-39, 0, 0)).box(Vector3.ZERO, Vector3(0.07, 0.05, 0.40), 0.01)  # upside-down cross on the front slope
		k.box(Vector3(0, 0, -0.10), Vector3(0.24, 0.05, 0.07), 0.01)
		k.home()
		return k.mesh(toon))

## Last Rites: an upside-down cross of a sword. The origin is where it meets the ground.
static func great_sword() -> Mesh:
	return _once("great_sword", func() -> Mesh:
		var k := Kit.new()
		k.mat(IRON, 0.9, 0.35).box(Vector3(0, 0.05, 0), Vector3(0.26, 2.1, 0.07), 0.03, Vector2(1.0, 1.0))
		k.horn(Vector3(0, -0.98, 0), Vector3(0, -1.25, 0), Vector3(0, -1.6, 0), 0.13, 4, 2)
		k.mat(Color(1.0, 0.42, 0.10), 0.0, 0.3, 1.0).box(Vector3(0, 0.10, 0), Vector3(0.05, 1.5, 0.085), 0.0)
		k.mat(IRON, 0.9, 0.35).box(Vector3(0, 1.14, 0), Vector3(1.02, 0.17, 0.12), 0.04)
		for x: float in [-1.0, 1.0]:
			k.horn(Vector3(0.50 * x, 1.14, 0), Vector3(0.62 * x, 1.12, 0), Vector3(0.70 * x, 0.98, 0), 0.08, 4, 2)
		k.mat(RUST, 0.5, 0.5).box(Vector3(0, 1.14, 0), Vector3(0.25, 0.25, 0.17), 0.04)
		k.mat(RED, 0.1, 0.6).box(Vector3(0, 1.45, 0), Vector3(0.09, 0.46, 0.09), 0.02)
		k.mat(IRON, 0.9, 0.35).box(Vector3(0, 1.74, 0), Vector3(0.19, 0.16, 0.13), 0.04)
		return k.mesh(toon))

static func spike() -> Mesh:
	return _once("spike", func() -> Mesh:
		var k := Kit.new()
		k.mat(IRON, 0.9, 0.3).box(Vector3(0, 0.75, 0), Vector3(0.20, 1.5, 0.07), 0.03, Vector2(1.0, 1.0))
		k.box(Vector3(0, 1.08, 0), Vector3(0.70, 0.17, 0.07), 0.03)
		k.mat(RUST, 0.6, 0.5).box(Vector3(0, 1.08, 0), Vector3(0.20, 0.20, 0.11), 0.03)
		k.mat(Color(1.0, 0.36, 0.08), 0.0, 0.4, 0.9).box(Vector3(0, 0.16, 0), Vector3(0.21, 0.34, 0.08), 0.01) # still hot where it broke through
		k.mat(IRON, 0.9, 0.3).horn(Vector3(0, 1.45, 0), Vector3(0, 1.6, 0), Vector3(0, 1.85, 0), 0.10, 4, 2)
		return k.mesh(toon))
