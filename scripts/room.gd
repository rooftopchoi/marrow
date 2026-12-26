class_name Room
extends Node3D
## Dungeon rooms: two back walls, open front, Hades framing. Kitbashed from code.
const R := 9.5
var theme := "street"
var rng := RandomNumberGenerator.new()
var solids: Array = []     # [Vector3, radius]
var fires: Array = []      # [Vector3, size]
var flick: Array = []      # [light, energy, speed]
var k: Kit                 # props, toon
var w: Kit                 # masonry, env shader
var ft := 0.0
const NEON := {"pink": Color(1.0, 0.12, 0.42), "cyan": Color(0.10, 0.75, 0.95), "green": Color(0.45, 1.0, 0.25), "amber": Color(1.0, 0.55, 0.12), "red": Color(1.0, 0.10, 0.08)}

func build(th: String, sd: int) -> void:
	theme = th
	rng.seed = sd
	k = Kit.new()
	w = Kit.new()
	var street := theme == "street"
	# floor
	var f := Kit.new()
	f.mat(Color.WHITE, 0, 1).poly([Vector3(-R - 2, 0, -R - 2), Vector3(R + 1.2, 0, -R - 2), Vector3(R + 1.2, 0, R + 1.2), Vector3(-R - 2, 0, R + 1.2)], Vector3.UP, Color.WHITE)
	_mi(f.mesh(Art.env(Art.cobble if street else Art.flags, 1.0 if street else 0.0)))
	# front lip dropping into the dark
	w.mat(Color(0.8, 0.8, 0.9), 0, 1)
	w.box(Vector3(R + 1.3, -1.2, 0), Vector3(0.5, 2.6, R * 2 + 3), 0.05)
	w.box(Vector3(0, -1.2, R + 1.3), Vector3(R * 2 + 3, 2.6, 0.5), 0.05)
	if street:
		_street(sd)
	else:
		_chapel()
	_mi(w.mesh(Art.env(Art.brick if street else Art.flags)))
	_mi(k.mesh(Art.toon))
	_lights(street)

func _mi(m: Mesh, p := Vector3.ZERO, yaw := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.position = p
	mi.rotation.y = yaw
	add_child(mi)
	return mi

func _omni(p: Vector3, c: Color, e: float, r: float, fl := 0.0, shadow := false) -> void:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = c
	l.light_energy = e
	l.omni_range = r
	l.omni_attenuation = 0.8
	l.shadow_enabled = shadow
	add_child(l)
	if fl > 0:
		flick.append([l, e, fl])

func _lights(street: bool) -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 62, 0) if street else Vector3(-50, -112, 0)
	sun.light_color = Color(0.86, 0.88, 1.0) if street else Color(0.84, 0.84, 0.98)
	sun.light_energy = 1.45
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 60
	add_child(sun)

## Walls are authored along +X facing +Z, then turned for the left-hand side.
func _side(left: bool) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-R - 0.6, 0, 0)) if left else Transform3D(Basis.IDENTITY, Vector3(0, 0, -R - 0.6))

func _arch(kk: Kit, t: Transform3D, hw: float, h: float, z: float, col: Color, e: float, frame: Color) -> void:
	var pts := []
	for i in 7:
		var u := i / 6.0
		pts.append(Vector3(-hw * (1.0 - u * u), h + sin(u * PI * 0.5) * hw * 1.7, z))
	var all := [Vector3(-hw, 0, z)] + pts
	for i in range(5, -1, -1):
		all.append(Vector3(-pts[i].x, pts[i].y, z))
	all.append(Vector3(hw, 0, z))
	kk.xf = t
	kk.mat(col, 0, 1, e)
	kk.poly(all, Vector3(0, 0, 1), col)
	kk.mat(frame, 0.2, 0.8)
	var rad := []
	for i in all.size():
		rad.append(0.09)
	kk.tube(all, rad, 5)
	if e > 0:
		kk.mat(Color(0.04, 0.03, 0.05), 0, 1).box(Vector3(0, h * 0.7, z + 0.03), Vector3(0.06, h * 1.4 + hw * 1.7, 0.05), 0.0)
		for i in 3:
			kk.box(Vector3(0, h * (0.28 + i * 0.36), z + 0.03), Vector3(hw * 2, 0.05, 0.05), 0.0)

func _sign(t: Transform3D, s: String, c: Color, sz := 0.10) -> void:
	k.xf = t
	var u := sz * 0.72            # metres per glyph unit
	var W := Ink.width(s, 10.0) * u + 0.2
	k.mat(Color(0.07, 0.06, 0.09), 0.3, 0.8).box(Vector3(0, 0, -0.10), Vector3(W + 0.15, 9 * sz + 0.25, 0.12), 0.04)
	k.mat(c.darkened(0.2), 0, 0.3, 0.6)
	for y: float in [-1.0, 1.0]:
		k.box(Vector3(0, y * (4.5 * sz + 0.08), -0.02), Vector3(W + 0.05, 0.04, 0.04), 0.0)
	k.mat(c.lightened(0.25), 0, 0.3, 1.0)
	var x := -W * 0.5 + 0.1
	for ch in s: # bent glass tube, one length per pen stroke
		for st: Array in Ink.G_[ch]:
			var pts := []
			var rad := []
			for i in range(0, st.size(), 2):
				pts.append(Vector3(x + st[i] * u, (5.0 - st[i + 1]) * u, 0.0))
				rad.append(sz * 0.42)
			k.tube(pts, rad, 6)
		x += Ink.adv(ch) * u

func _cage(p: Vector3, h: float) -> void:
	k.home().mat(Art.BLACK, 0.6, 0.5)
	k.tube([p + Vector3(0, h + 5, 0), p + Vector3(0, h + 1.5, 0)], [0.035, 0.035], 4)
	k.at(p + Vector3(0, h, 0)).lathe([Vector2(0.42, 0), Vector2(0.45, 0.05), Vector2(0.42, 0.10)], 8)
	k.lathe([Vector2(0.42, 0.70), Vector2(0.45, 0.75), Vector2(0.42, 0.80)], 8)
	k.home()
	for i in 8:
		var a := TAU * i / 8
		var o := Vector3(cos(a) * 0.43, 0, sin(a) * 0.43)
		k.tube([p + o + Vector3(0, h, 0), p + o + Vector3(0, h + 1.05, 0), p + Vector3(0, h + 1.5, 0)], [0.025, 0.025, 0.025], 4)
	k.mat(Art.BONE, 0, 0.8).blob(p + Vector3(0, h + 0.55, 0), Vector3(0.14, 0.15, 0.15), 7, 5)
	for i in 3:
		k.tube([p + Vector3(-0.16, h + 0.36 - i * 0.08, 0), p + Vector3(0, h + 0.34 - i * 0.08, -0.12), p + Vector3(0.16, h + 0.36 - i * 0.08, 0)], [0.02, 0.025, 0.02], 4)

func _candles(p: Vector3, n: int, sp := 0.35) -> void:
	for i in n:
		var q := p + Vector3(rng.randf_range(-sp, sp), 0, rng.randf_range(-sp, sp))
		var h := rng.randf_range(0.10, 0.42)
		k.mat(Art.BONE, 0, 0.9).at(q).cyl(0.055, 0, h, 6, 0.01)
		k.mat(Color(1, 0.7, 0.22), 0, 0.3, 1.0).blob(Vector3(0, h + 0.07, 0), Vector3(0.032, 0.075, 0.032), 5, 4)
	k.home()

func _barrel_fire(p: Vector3) -> void:
	k.at(p).mat(Art.RUST, 0.4, 0.7).lathe([Vector2(0.34, 0), Vector2(0.36, 0.05), Vector2(0.34, 0.32), Vector2(0.37, 0.36), Vector2(0.34, 0.40), Vector2(0.35, 0.80), Vector2(0.37, 0.85), Vector2(0.30, 0.85), Vector2(0.28, 0.65)], 10)
	k.mat(Color(1, 0.4, 0.08), 0, 0.3, 1.0).lathe([Vector2(0.29, 0.68), Vector2(0, 0.74)], 10)
	for i in 3:
		k.box(Vector3(-0.14 + i * 0.14, 0.2, 0.33), Vector3(0.06, 0.10, 0.08), 0.0)
	k.home()
	fires.append([p + Vector3(0, 0.85, 0), 0.55])
	_omni(p + Vector3(0, 1.5, 0), Color(1, 0.52, 0.18), 2.6, 5.5, 9.0)
	solids.append([p, 0.45])

func _fence(a: Vector3, b: Vector3) -> void:
	k.home().mat(Color(0.10, 0.09, 0.13), 0.5, 0.6)
	var n := int(a.distance_to(b) / 0.42)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		var h := 1.0 + (0.28 if i % 6 == 0 else 0.0) - (0.4 if rng.randf() < 0.10 else 0.0)
		k.box(p + Vector3(0, h * 0.5, 0), Vector3(0.05, h, 0.05), 0.0)
		k.horn(p + Vector3(0, h - 0.04, 0), p + Vector3(0, h + 0.1, 0), p + Vector3(0, h + 0.24, 0), 0.06, 4, 1)
	for y: float in [0.25, 0.85]:
		k.tube([a + Vector3(0, y, 0), b + Vector3(0, y, 0)], [0.03, 0.03], 4)

func _skulls(p: Vector3, n: int) -> void:
	for i in n:
		var a := rng.randf() * TAU
		var r := rng.randf() * 0.5
		var q := p + Vector3(cos(a) * r, 0.10 + maxf(0, 0.36 - r) * rng.randf() * 1.3, sin(a) * r)
		k.at(q, Vector3(rng.randf_range(-30, 30), rng.randf_range(0, 90), rng.randf_range(-20, 20)))
		k.mat(Art.BONE.darkened(rng.randf() * 0.3), 0, 0.9).blob(Vector3.ZERO, Vector3(0.12, 0.12, 0.14), 7, 5)
		k.box(Vector3(0, -0.09, -0.08), Vector3(0.12, 0.08, 0.10), 0.02)
		k.mat(Color(0.03, 0.02, 0.03), 0, 1)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(s * 0.045, 0.0, -0.125), Vector3(0.05, 0.05, 0.04), 0.0)
	k.home()

func _street(sd: int) -> void:
	var words := [["SIN", "MEAT", "PRAY"], ["TALLOW", "ROT", "BAR"]][sd % 2] as Array
	var nc: Array = [[NEON.pink, NEON.cyan, NEON.red], [NEON.green, NEON.amber, NEON.pink]][sd % 2]
	var si := 0
	for left: bool in [false, true]:
		var t := _side(left)
		w.home()
		w.xf = t
		w.mat(Color.WHITE, 0, 1).box(Vector3(0, 3.8, -0.6), Vector3(R * 2 + 3.5, 7.6, 1.2), 0.02)
		w.mat(Color(0.75, 0.75, 0.85), 0, 1).box(Vector3(0, 0.35, 0.12), Vector3(R * 2 + 3.5, 0.7, 0.35), 0.06)
		w.box(Vector3(0, 4.1, 0.10), Vector3(R * 2 + 3.5, 0.28, 0.34), 0.06)
		for i in 5:
			var x := -R + 0.2 + i * 4.75
			w.mat(Color(0.85, 0.85, 0.95), 0, 1)
			w.box(Vector3(x, 1.9, 0.28), Vector3(0.75, 3.8, 0.7), 0.08, Vector2(0.9, 0.8))
			w.box(Vector3(x, 5.4, 0.16), Vector3(0.6, 3.4, 0.5), 0.08, Vector2(0.8, 0.5))
			k.xf = t
			k.mat(Color(0.30, 0.28, 0.36), 0.1, 0.9).box(Vector3(x, 3.9, 0.35), Vector3(0.95, 0.20, 0.9), 0.05)
			if i < 4:
				var cx := x + 2.38
				var pick := (i + sd + (2 if left else 0)) % 4
				var tw := t * Transform3D(Basis.IDENTITY, Vector3(cx, 0, 0))
				if pick == 0: # door
					_arch(k, tw, 0.75, 1.7, 0.03, Color(0.13, 0.08, 0.07), 0.0, Color(0.34, 0.32, 0.40))
					k.mat(Color(0.26, 0.15, 0.11), 0, 0.9)
					for j in 5:
						k.box(Vector3(-0.56 + j * 0.28, 1.05, 0.06), Vector3(0.24, 2.1, 0.06), 0.02)
					k.mat(Art.IRON, 0.7, 0.5)
					for y: float in [0.6, 1.6]:
						k.box(Vector3(0, y, 0.10), Vector3(1.36, 0.10, 0.04), 0.01)
				else:
					var lit := pick != 2
					_arch(k, t * Transform3D(Basis.IDENTITY, Vector3(cx, 1.35, 0)), 0.55, 1.0, 0.04, Color(0.95, 0.52, 0.16) if lit else Color(0.05, 0.06, 0.10), 0.55 if lit else 0.0, Color(0.34, 0.32, 0.40))
					if lit:
						_omni(t * Vector3(cx, 2.0, 1.0), Color(1, 0.55, 0.2), 1.3, 3.6)
					else:
						k.mat(Color(0.33, 0.21, 0.14), 0, 0.9)
						for j in 3:
							k.xf = t * Transform3D(Basis(Vector3.BACK, 0.25 - j * 0.22), Vector3(cx, 1.7 + j * 0.42, 0.10))
							k.box(Vector3.ZERO, Vector3(1.4, 0.2, 0.05), 0.02)
				_arch(k, t * Transform3D(Basis.IDENTITY, Vector3(cx, 4.9, 0)), 0.5, 0.9, 0.04, Color(0.55, 0.18, 0.12), 0.35, Color(0.26, 0.24, 0.32))
				if (i + int(left)) % 2 == 0 and si < 3:
					var c: Color = nc[si]
					var st := t * Transform3D(Basis.IDENTITY, Vector3(cx, 3.55, 0.45))
					_sign(st, words[si], c, 0.115)
					_omni(st * Vector3(0, -0.9, 1.3), c, 3.4, 6.5, 23.0 if si == 1 else 1.7)
					si += 1
			# pipes
			k.xf = t
			k.mat(Art.RUST, 0.5, 0.6).tube([Vector3(x + 0.75, 7, 0.12), Vector3(x + 0.75, 0.9, 0.12), Vector3(x + 0.75, 0.25, 0.42)], [0.07, 0.07, 0.07], 6)
		# gargoyles
		for x: float in [-4.4, 5.1]:
			k.xf = t * Transform3D(Basis.IDENTITY, Vector3(x, 4.2, 0.5))
			k.mat(Color(0.30, 0.29, 0.38), 0, 0.9).blob(Vector3(0, 0.25, 0.1), Vector3(0.25, 0.28, 0.34), 8, 6, -1, 0, 0.1)
			k.blob(Vector3(0, 0.45, 0.50), Vector3(0.17, 0.16, 0.22), 7, 5)
			for s: float in [-1.0, 1.0]:
				k.horn(Vector3(s * 0.1, 0.56, 0.42), Vector3(s * 0.2, 0.8, 0.3), Vector3(s * 0.12, 0.9, 0.15), 0.05, 4, 3)
				k.horn(Vector3(s * 0.15, 0.40, 0.0), Vector3(s * 0.9, 0.9, -0.1), Vector3(s * 0.75, 0.1, 0.1), 0.13, 4, 4)
	k.home()
	_car(Vector3(-6.4, 0, -6.3) if sd % 2 == 0 else Vector3(5.6, 0, -7.2), -38 if sd % 2 == 0 else 76)
	_barrel_fire(Vector3(3.8, 0, -7.6) if sd % 2 == 0 else Vector3(-7.4, 0, -4.6))
	_barrel_fire(Vector3(-7.9, 0, 4.6) if sd % 2 == 0 else Vector3(-1.0, 0, -8.0))
	_gallows(Vector3(7.6, 0, -6.2) if sd % 2 == 0 else Vector3(-6.7, 0, 6.8))
	_cage(Vector3(-8.0, 0, 0.6), 2.4)
	_cage(Vector3(0.6, 0, -8.2), 2.9)
	for i in 7: # crates and trash
		var p := Vector3(rng.randf_range(-8.6, -7.6), 0, rng.randf_range(-3.5, 8)) if i % 2 else Vector3(rng.randf_range(-4, 8), 0, rng.randf_range(-8.7, -7.8))
		if rng.randf() < 0.5:
			var s := rng.randf_range(0.5, 0.8)
			k.at(p + Vector3(0, s * 0.5, 0), Vector3(0, rng.randf() * 90, 0)).mat(Color(0.38, 0.25, 0.16), 0, 0.9).box(Vector3.ZERO, Vector3(s, s, s), 0.03)
			k.mat(Color(0.26, 0.16, 0.11), 0, 0.9)
			for y: float in [-1.0, 1.0]:
				k.box(Vector3(0, y * s * 0.42, 0), Vector3(s * 1.05, s * 0.13, s * 1.05), 0.01)
			solids.append([p, s * 0.6])
		else:
			k.home().mat(Color(0.13, 0.13, 0.17), 0.3, 0.5).blob(p + Vector3(0, 0.22, 0), Vector3(0.36, 0.32, 0.34), 8, 6, -0.7, 0, 0.12)
			k.blob(p + Vector3(0.4, 0.16, 0.2), Vector3(0.28, 0.24, 0.27), 8, 6, -0.7, 0, 0.12)
	_skulls(Vector3(-8.4, 0, 8.2), 9)
	_candles(Vector3(-8.0, 0, 7.6), 6)
	_omni(Vector3(-7.8, 0.9, 7.6), Color(1, 0.6, 0.25), 1.3, 3.0, 7.0)
	_fence(Vector3(R + 1.1, 0, -R + 1), Vector3(R + 1.1, 0, R + 1.1))
	_fence(Vector3(-R + 1, 0, R + 1.1), Vector3(R + 1.1, 0, R + 1.1))

func _car(p: Vector3, yaw: float) -> void:
	var t := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.BACK, 0.05), p)
	k.xf = t
	k.mat(Color(0.42, 0.12, 0.12), 0.5, 0.5).box(Vector3(0, 0.52, 0), Vector3(1.55, 0.46, 3.5), 0.10, Vector2(0.94, 0.97))
	k.box(Vector3(0, 0.95, 0.25), Vector3(1.35, 0.46, 1.6), 0.12, Vector2(0.78, 0.7))
	k.mat(Color(0.04, 0.05, 0.08), 0.8, 0.2).box(Vector3(0, 0.97, 0.25), Vector3(1.38, 0.28, 1.35), 0.02, Vector2(0.82, 0.8))
	k.box(Vector3(0, 0.96, 0.25), Vector3(1.0, 0.27, 1.63), 0.02, Vector2(0.82, 0.74))
	k.mat(Art.RUST, 0.4, 0.8).box(Vector3(0.1, 0.77, -1.15), Vector3(1.2, 0.05, 1.0), 0.02)
	k.mat(Art.IRON, 0.8, 0.4).box(Vector3(0, 0.36, -1.78), Vector3(1.6, 0.14, 0.12), 0.03)
	k.mat(Color(1, 0.8, 0.35), 0, 0.3, 0.9).box(Vector3(0.52, 0.56, -1.74), Vector3(0.26, 0.16, 0.06), 0.02)
	k.mat(Color(0.05, 0.04, 0.05), 0, 1).box(Vector3(-0.52, 0.56, -1.74), Vector3(0.26, 0.16, 0.06), 0.02)
	for s: float in [-1.0, 1.0]:
		for z: float in [-1.1, 1.15]:
			k.xf = t * Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(s * 0.74, 0.32, z))
			k.mat(Color(0.09, 0.08, 0.10), 0, 1).cyl(0.33, -0.12, 0.12, 10, 0.03)
			k.mat(Art.IRON, 0.7, 0.4).cyl(0.16, -0.14, 0.14, 8, 0.02)
	k.home()
	var fw := t.basis * Vector3.FORWARD
	_omni(p + fw * 2.6 + Vector3(0, 0.6, 0), Color(1, 0.8, 0.45), 2.0, 4.0, 13.0)
	for i in 3:
		solids.append([p + fw * (i - 1) * 1.1, 0.95])

func _gallows(p: Vector3) -> void:
	k.home().mat(Color(0.30, 0.20, 0.15), 0, 0.95)
	k.box(p + Vector3(0, 0.15, 0), Vector3(1.5, 0.30, 1.5), 0.04)
	k.box(p + Vector3(-0.5, 1.9, -0.5), Vector3(0.20, 3.6, 0.20), 0.04)
	k.box(p + Vector3(0.15, 3.6, -0.5), Vector3(1.6, 0.18, 0.20), 0.04)
	k.tube([p + Vector3(-0.45, 2.9, -0.5), p + Vector3(0.15, 3.55, -0.5)], [0.07, 0.07], 4)
	var h := p + Vector3(0.7, 0, -0.5)
	k.mat(Color(0.55, 0.45, 0.30), 0, 1).tube([h + Vector3(0, 3.6, 0), h + Vector3(0, 2.75, 0)], [0.03, 0.03], 4)
	k.mat(Color(0.55, 0.46, 0.34), 0, 1).blob(h + Vector3(0, 2.6, 0), Vector3(0.14, 0.18, 0.14), 7, 6)
	k.mat(Color(0.22, 0.18, 0.21), 0, 1).lathe([Vector2.ZERO, Vector2(0.1, 0.1)], 4)
	k.at(h + Vector3(0, 1.15, 0)).lathe([Vector2(0.24, 0), Vector2(0.20, 0.6), Vector2(0.24, 1.15), Vector2(0.08, 1.3)], 8, false)
	k.home()
	solids.append([p, 0.95])

func _chapel() -> void:
	for left: bool in [false, true]:
		var t := _side(left)
		w.xf = t
		w.mat(Color(0.95, 0.90, 1.0), 0, 1).box(Vector3(0, 4.5, -0.6), Vector3(R * 2 + 3.5, 9.0, 1.2), 0.02)
		w.mat(Color(1.2, 1.15, 1.25), 0, 1).box(Vector3(0, 0.30, 0.15), Vector3(R * 2 + 3.5, 0.6, 0.45), 0.06)
		for i in 6:
			var x := -R + 0.1 + i * 3.8
			for q: Vector2 in [Vector2(0, 0.30), Vector2(-0.22, 0.18), Vector2(0.22, 0.18)]:
				w.xf = t * Transform3D(Basis.IDENTITY, Vector3(x + q.x, 0, 0.35))
				w.mat(Color(1.25, 1.2, 1.3), 0, 1).cyl(q.y, 0.0, 8.5, 8, 0.02)
			w.xf = t * Transform3D(Basis.IDENTITY, Vector3(x, 0, 0.35))
			w.lathe([Vector2(0.62, 0), Vector2(0.62, 0.35), Vector2(0.45, 0.55)], 8, false)
			if i < 5:
				var cx := x + 1.9
				if i == 2:
					continue
				var c: Color = [Color(0.62, 0.10, 0.10), Color(0.15, 0.30, 0.62), Color.BLACK, Color(0.55, 0.32, 0.10), Color(0.38, 0.12, 0.48)][i]
				var tw := t * Transform3D(Basis.IDENTITY, Vector3(cx, 2.0, 0))
				_arch(k, tw, 0.72, 2.3, 0.05, c, 0.62, Color(0.36, 0.33, 0.42))
				k.mat(c.lightened(0.45), 0, 1, 0.75)
				for j in 5: # glass shards
					k.box(Vector3((j % 2) * 0.5 - 0.27, 0.45 + j * 0.55, 0.06), Vector3(0.24, 0.32, 0.03), 0.0)
		# rose window over each altar
		k.xf = t * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 4.3, 0.10))
		k.mat(Color(0.9, 0.22, 0.10), 0, 1, 0.7).cyl(1.35, -0.02, 0.04, 20, 0.0)
		for i in 10:
			var a := TAU * i / 10
			k.mat([Color(1, 0.62, 0.18), Color(0.25, 0.45, 0.95)][i % 2], 0, 1, 0.8)
			k.xf = t * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(cos(a) * 0.88, 4.3 + sin(a) * 0.88, 0.12))
			k.cyl(0.27, 0, 0.05, 8, 0.0)
		k.mat(Color(0.36, 0.33, 0.42), 0.2, 0.8)
		for r: float in [0.45, 1.38]:
			k.xf = t * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 4.3, 0.18))
			k.lathe([Vector2(r - 0.07, 0), Vector2(r, 0.08), Vector2(r + 0.07, 0)], 20)
		_omni(t * Vector3(0, 4.0, 2.2), Color(1, 0.42, 0.18), 3.0, 8.0, 1.2)
		# banners
		for x: float in [-3.75, 3.85]:
			k.xf = t * Transform3D(Basis.IDENTITY, Vector3(x, 0, 0.85))
			k.mat(Art.RED, 0, 0.9).box(Vector3(0, 3.9, 0), Vector3(0.95, 3.2, 0.05), 0.01)
			k.horn(Vector3(-0.28, 2.4, 0), Vector3(-0.28, 2.1, 0), Vector3(-0.24, 1.7, 0), 0.20, 4, 2)
			k.horn(Vector3(0.26, 2.4, 0), Vector3(0.26, 2.0, 0), Vector3(0.30, 1.9, 0), 0.20, 4, 2)
			k.mat(Art.GOLD, 0.4, 0.6).box(Vector3(0, 4.2, 0.04), Vector3(0.10, 1.3, 0.04), 0.0)
			k.box(Vector3(0, 4.5, 0.04), Vector3(0.55, 0.10, 0.04), 0.0)
			k.lathe([Vector2(0.0, 5.5), Vector2(0.07, 5.5)], 5)
	k.home()
	# headless saints in the far corner, pews smashed along the edges, candles everywhere
	for p: Vector3 in [Vector3(-8.0, 0, -8.0), Vector3(-8.3, 0, 5.8), Vector3(6.2, 0, -8.3)]:
		k.at(p).mat(Color(0.42, 0.40, 0.48), 0, 0.9)
		k.box(Vector3(0, 0.35, 0), Vector3(1.2, 0.7, 1.2), 0.08)
		k.lathe([Vector2(0.48, 0.7), Vector2(0.34, 1.7), Vector2(0.42, 2.3), Vector2(0.18, 2.65), Vector2(0.12, 2.75), Vector2(0, 2.72)], 9, false)
		k.tube([Vector3(-0.35, 2.3, 0), Vector3(-0.3, 1.8, 0.4), Vector3(0, 2.0, 0.5), Vector3(0.3, 1.8, 0.4), Vector3(0.35, 2.3, 0)], [0.12, 0.11, 0.09, 0.11, 0.12], 6)
		k.home()
		solids.append([p, 0.9])
		_candles(p + Vector3(0.6, 0, 0.7), 8, 0.5)
		_omni(p + Vector3(0.9, 1.1, 0.9), Color(1, 0.58, 0.22), 2.2, 4.5, 8.0)
	for i in 6:
		var p := Vector3(-8.1, 0, -4.6 + i * 1.6) if i < 3 else Vector3(-4.6 + (i - 3) * 1.8, 0, -8.2)
		k.at(p + Vector3(0, 0.1, 0), Vector3(rng.randf_range(-12, 12), (90 if i < 3 else 0) + rng.randf_range(-25, 25), rng.randf_range(-10, 10)))
		k.mat(Color(0.30, 0.18, 0.13), 0, 0.9).box(Vector3(0, 0.4, 0), Vector3(1.5, 0.08, 0.45), 0.02)
		k.box(Vector3(0, 0.75, -0.22), Vector3(1.5, 0.7, 0.07), 0.02)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(s * 0.7, 0.45, 0), Vector3(0.09, 0.95, 0.5), 0.03)
		solids.append([p, 0.75])
	k.home()
	for p: Vector3 in [Vector3(8.6, 0, -2), Vector3(-2, 0, 8.6), Vector3(8.4, 0, 8.4)]:
		_skulls(p, 8)
		_candles(p + Vector3(-0.2, 0, -0.5), 7, 0.6)
		_omni(p + Vector3(-0.5, 0.9, -0.5), Color(1, 0.55, 0.2), 1.8, 3.8, 6.0)
	_cage(Vector3(-6.0, 0, -8.0), 3.4)
	_cage(Vector3(-8.2, 0, 2.6), 3.0)
	_fence(Vector3(R + 1.1, 0, -R + 1), Vector3(R + 1.1, 0, R + 1.1))
	_fence(Vector3(-R + 1, 0, R + 1.1), Vector3(R + 1.1, 0, R + 1.1))
	# light shafts from the rose windows
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/shaft.gdshader")
	for left: bool in [false, true]:
		var t := _side(left)
		var s := Kit.new()
		s.xf = t
		s.emit = 0.10
		s.poly([Vector3(-1.2, 5.4, 0.3), Vector3(1.2, 5.4, 0.3), Vector3(2.4, 0.05, 7.0), Vector3(-2.4, 0.05, 7.0)], Vector3.UP, Color(1.0, 0.42, 0.20))
		for i in 4:
			s.c[i].a = 0.075 if i < 2 else 0.0
		var mi := _mi(s.mesh(sm))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _process(dt: float) -> void:
	ft += dt
	var t := Time.get_ticks_msec() * 0.001
	for f in flick:
		var n: float
		if f[2] > 15.0: # dying neon tube
			n = 1.0 if fmod(t * 1.3, 3.1) > 0.35 or fmod(t * f[2], 1.0) > 0.5 else 0.15
		else:
			n = 0.86 + 0.14 * sin(t * f[2]) * sin(t * f[2] * 0.63 + 1.0)
		f[0].light_energy = f[1] * n
	if ft > 0.07:
		ft = 0.0
		for f in fires:
			G.fx.flame(f[0], f[1])

func push_out(p: Vector3, r: float) -> Vector3:
	for s in solids:
		var o := G.flat(p - s[0])
		var m: float = s[1] + r
		if o.length() < m:
			p += (o.normalized() if o.length() > 0.01 else Vector3.RIGHT) * (m - o.length())
	return Vector3(clampf(p.x, -R + 0.4, R + 0.6), p.y, clampf(p.z, -R + 0.4, R + 0.6))
