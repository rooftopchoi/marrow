class_name FormArt
## The pictures on Form 9, on a sheet of 1280 by 720. Drawing only: no rules, no state.
## The spade here and Art.blade() are the same weapon: change one and the other has to follow.
const TABLE := Color("5c1d1b")
const RULE := Color("cdb88f")
const PALE := Color("8a6a5c")
const LEAF := [0, -22, 56, -22, 86, -44, 88, -140, 54, -202, 0, -244]
const RIM := [62, -32, 86, -44, 88, -140, 54, -202, 0, -244, 0, -222, 40, -190, 66, -134, 65, -52]
## How far each look reaches above the middle of the weapon; it ends REACH below.
const TOP := [250.0, 262.0, 300.0, 318.0, 330.0, 338.0]
const REACH := 258.0
static var _kept := {}

static func _once(key: String, make: Callable) -> Quill:
	if not _kept.has(key):
		var q := Quill.new()
		make.call(q)
		q.kept = true
		_kept[key] = q
	return _kept[key]

static func rnd(n: float) -> float:
	return fposmod(sin(n * 127.1 + 311.7) * 43758.5453, 1.0)

# ------------------------------------------------------------------ the spade
static func grow(plus: int) -> float:
	return 1.0 + 0.012 * plus

## Where it has to stand to fill the space from top to bottom, and how large: [middle, scale].
static func place(plus: int, x: float, top: float, bottom: float, most := 1.04) -> Array:
	var k := grow(plus)
	var up: float = TOP[Art.tier(plus)] * k
	var z := minf(most, (bottom - top) / (up + REACH * k))
	return [Vector2(x, top + maxf(0.0, (bottom - top - (up + REACH * k) * z) / 2.0) + up * z), z]

const FRAMES := 6
## One of FRAMES drawings of the spade with its fire moving. shut: the jaw is closed.
static func spade(plus: int, frame := 0, shut := false) -> Quill:
	return _once("spade%d,%d,%s" % [plus, frame % FRAMES, shut], func(q: Quill) -> void:
		q.put(0, 0, 0, grow(plus))
		_bite(q, plus, (frame % FRAMES) * 0.131, shut)
		q.pop())

static func engraving(plus: int) -> Quill:
	if not _kept.has("wash%d" % plus):
		_kept["wash%d" % plus] = spade(plus).washed()
	return _kept["wash%d" % plus]

## A point on the edge of the blade, u from the shoulder (0) to the tip (1): [x, y, angle outwards].
static func _edge(u: float) -> Array:
	var a := [Vector2(86, -50), Vector2(88, -140), Vector2(54, -202), Vector2(6, -240)]
	var l := [90.0, 71.0, 61.0]
	var d := clampf(u, 0, 0.999) * 222.0
	for i in 3:
		if d <= l[i]:
			var p: Vector2 = a[i].lerp(a[i + 1], d / l[i])
			return [p.x, p.y, (a[i + 1] - a[i]).angle() + PI / 2]
		d -= l[i]
	return [6.0, -240.0, -1.0]

static func _haft(q: Quill, plus: int, c: Color, sh: Color, grip: Color, gsh: Color) -> void:
	q.solid(Quill.poly([-10, -6, 10, -6, 11, 236, -11, 236]), c, sh, 5.0, Vector2(-7, 0))
	for i in plus: # a notch for every plus
		var y := 208.0 - i * 14.5
		var p := Quill.poly([-14, y - 5, 3, y, -14, y + 5])
		q.ink(p, 4.0)
		q.fill(p, Pal.YEL)
	q.solid(Quill.curve([-42, 228, 42, 228, 46, 240, 42, 252, -42, 252, -46, 240]), grip, gsh, 5.0, Vector2(-6, -6))
	q.solid(Quill.poly([-13, -72, 13, -72, 16, 2, -16, 2]), Pal.IRON, Pal.INK, 5.0, Vector2(-9, 0))

static func _bite(q: Quill, plus: int, t: float, shut: bool) -> void:
	var k := Art.tier(plus)
	var w := 1.0 + 0.012 * plus
	var dark := Color("3b2920")
	if k >= 4: # ribs round the handle
		for i in range(3, -1, -1):
			for s: float in [-1.0, 1.0]:
				var y := 78.0 + i * 36
				var r := 60.0 - i * 5
				q.tube(Quill.curve([0, y, s * r * 0.7, y - 16, s * r * 1.12, y + 8, s * r * 0.86, y + 36], true), Pal.BONE, 10.0, Pal.BON2, 4.0)
	if k >= 2: # fire along the edge
		var n := 6 if k >= 4 else (5 if k >= 3 else 4)
		for s: float in [-1.0, 1.0]:
			for i in n:
				var e := _edge(0.12 + float(i) / n * 0.86)
				q.flame(s * e[0] * (1.22 if k >= 3 else 1.03), e[1] + 10, (38 + k * 7 + (i % 2) * 12) * (1.3 if k >= 3 else 1.0), t, i + s * 3, s * 0.16)
	_haft(q, plus, Color("2a1d26") if k >= 2 else Pal.WOOD, Pal.INK if k >= 2 else dark, Pal.YEL if k >= 1 else Pal.WOOD, Pal.YEL2 if k >= 1 else dark)
	if k >= 4:
		for i in 5:
			q.solid(Quill.card(-19, 74 + i * 30, 38, 17, 5), Pal.BONE, Pal.BON2, 4.0, Vector2(-9, 0))
	if k >= 1: # red binding, with two loose ends
		for i in 2:
			var s := sin(t * 2.4 + i * 2) * 9.0
			q.tube(Quill.curve([8, 34, 34 + s * 0.4, 46 + i * 14, 52 + s, 84 + i * 20, 40 + s * 1.6, 120 + i * 18], true), Pal.STAIN if i else Pal.PULP, 9.0, Quill.NONE, 3.5)
		q.solid(Quill.card(-18, 14, 36, 54, 6), Pal.PULP, Pal.STAIN, 5.0, Vector2(-12, 0))
		for y: float in [28, 42, 56]:
			q.ink(Quill.poly([-16, y + 4, 16, y - 5]), 3.0, Pal.INK, true)
	var teeth := func(s: float) -> void:
		var n := 6 if k >= 3 else (5 if plus >= 4 else 4)
		for i in n:
			var e := _edge(0.06 + float(i) / n * (0.9 if k >= 2 else 0.62))
			q.fang(s * e[0] * w, e[1], e[2] - 0.35 if s > 0 else PI - e[2] + 0.35, 20 + k * 6 + (i % 2) * 4, 17, Pal.BONE, Pal.BON2, -s * 0.35, 4.0)
	if k < 3:
		if k >= 1:
			teeth.call(1.0)
			teeth.call(-1.0)
		_blade(q, w, Color("4a4350") if k == 2 else Pal.STEEL, Pal.IRON if k == 2 else Color("8d8791"), [Pal.CREAM, Pal.YEL, Pal.FLAME][k])
		if k == 2:
			var p := Quill.curve([0, -176, 20, -140, 0, -104, -20, -140])
			q.fill(p, Pal.FLAME)
			q.ink(p, 5.0)
			q.fill(Quill.poly([-4, -166, 4, -166, 4, -114, -4, -114]), Pal.INK)
		return
	# from +7 the blade has split into a jaw
	var a := (0.27 + 0.03 * (k - 3)) * (0.08 if shut else 1.0)
	if not shut:
		q.fill(Quill.poly([0, -28, -250 * sin(a), -215, 0, -250, 250 * sin(a), -215]), Pal.YEL2)
		for f: Array in [[-24, 130, 1], [24, 130, 2], [0, 190, 3]]:
			q.flame(f[0], -40, f[1], t, f[2], 0, 0)
	for s: float in [-1.0, 1.0]:
		q.put(0, -24, s * a)
		q.put(0, 24)
		teeth.call(s)
		var p := Quill.poly(LEAF)
		p = Transform2D(0.0, Vector2(s * w, 1), 0.0, Vector2.ZERO) * p
		q.fill(p, Color("4a4350") if s < 0 else Pal.IRON)
		q.fill(Transform2D(0.0, Vector2(s * w, 1), 0.0, Vector2.ZERO) * Quill.poly(RIM), Pal.FLAME)
		q.hatch(Transform2D(0.0, Vector2(s, 1), 0.0, Vector2.ZERO) * Quill.poly([26, -60, 62, -56, 62, -126, 34, -116]), Pal.INK, 11.0, 2.6)
		q.ink(p, 6.0)
		for i in 5:
			q.fang(-s, -84 - i * 31, PI if s > 0 else 0.0, 24 + (i % 2) * 8, 22, Pal.CREAM, Pal.BON2, s * 0.15, 4.0)
		if k >= 4:
			for c: Array in [[92, -140, 40], [62, -196, 48], [26, -226, 36]]:
				q.candle(s * c[0], c[1] + 6, c[2], t, 15, c[0] + s, s * 0.05)
		q.pop()
		q.pop()
	if k >= 5: # and it can see
		q.solid(Quill.oval(0, -64, 56), Pal.IRON, Pal.INK, 6.0, Vector2(-8, -8))
		for i in 10:
			var u := i / 10.0 * TAU
			q.fang(cos(u) * 48, -64 + sin(u) * 48, u, 22, 17, Pal.BONE, Pal.BON2, 0.1, 4.0)
		q.fill(Quill.oval(0, -64, 46), Pal.STAIN)
		q.eyeball(0, -64, 33, Vector2(0.5, 0.35))

static func _blade(q: Quill, w: float, face: Color, dark: Color, rim: Color) -> void:
	q.put(0, 0, 0, w, 1)
	for s in 2:
		q.fill(Quill.poly(Quill.flip(LEAF) if s == 0 else LEAF), face if s == 0 else dark)
	for s in 2:
		q.fill(Quill.poly(Quill.flip(RIM) if s == 0 else RIM), rim)
	q.hatch(Quill.poly([20, -60, 60, -50, 62, -130, 30, -120]), Pal.INK, 11.0, 2.6)
	q.ink(Quill.poly([56, -22, 86, -44, 88, -140, 54, -202, 0, -244, -54, -202, -88, -140, -86, -44, -56, -22]), 6.0)
	q.ink(Quill.poly([0, -70, 0, -216]), 3.0, Pal.INK, true)
	q.pop()

# ------------------------------------------------------------------ the paper
static func paper() -> Quill:
	return _once("paper", func(q: Quill) -> void:
		q.fill(Quill.poly([-900, -700, 2180, -700, 2180, 1420, -900, 1420]), Pal.ROOF)
		for i in 23: # the table
			var y := -704.0 + i * 96
			q.ink(Quill.curve([-900, y + 6, 512, y + 8, 2180, y - 4], true), 5.0, TABLE, true)
		for i in 34:
			var p := Vector2(rnd(i + 6) * 2400 - 560, rnd(i + 46) * 1300 - 290)
			var w := 60 + rnd(i + 86) * 220
			q.ink(Quill.curve([p.x, p.y, p.x + w * 0.4, p.y - 5, p.x + w, p.y + 3], true), 2 + rnd(i) * 4, Color("8f3a30"), true)
		for s: Array in [[46, 30, 1190, 664, -0.012, Color("dccaa2")], [38, 20, 1204, 672, 0.005, Pal.PLASTER]]: # two sheets
			var w: float = s[2]
			var h: float = s[3]
			var e := Quill.poly([-w / 2, -h / 2 + 4, -w * 0.2, -h / 2 - 3, w / 2, -h / 2, w / 2 + 4, h * 0.1, w / 2 - 3, h / 2, w * 0.1, h / 2 + 5, -w / 2 - 3, h / 2 - 2, -w / 2 + 3, 0])
			q.put(s[0] + w / 2, s[1] + h / 2, s[4])
			q.fill(Quill.moved(e, Vector2(12, 14)), Color("2a0c0d"))
			q.solid(e, s[5], Quill.NONE, 6.0)
			q.pop()
		q.ink(Quill.card(74, 60, 440, 590, 10), 4.0)
		q.ink(Quill.card(82, 68, 424, 574, 8), 2.0)
		q.ink(Quill.card(930, 452, 290, 206, 8), 3.0, Color("a48c68"))
		q.ink(Quill.curve([566, 560, 731, 562, 896, 559], true), 3.0, Pal.INK, true)
		for i in 3:
			q.ink(Quill.curve([566, 229 + i * 96, 800, 231 + i * 96, 1036, 228 + i * 96], true), 2.5, RULE, true))

## A box to tick, with its middle at the origin.
static func tick(on: bool) -> Quill:
	return _once("tick%s" % on, func(q: Quill) -> void:
		q.solid(Quill.poly([-24, -22, 22, -24, 24, 22, -25, 24]), Pal.CREAM if on else Pal.PLASTER, Quill.NONE, 4.0)
		if on:
			q.ink(Quill.poly([-18, -14, 16, 16]), 8.0, Pal.BLOOD, true)
			q.ink(Quill.poly([18, -18, -18, 18]), 8.0, Pal.BLOOD, true))

## What goes in: "salt", "dust" or "wage", about 70 across.
static func thing(k: String) -> Quill:
	return _once(k, _thing.bind(k))

static func _thing(q: Quill, k: String) -> void:
	match k:
		"salt":
			q.solid(Quill.curve([-17, -20, -32, 2, -36, 26, -20, 36, 20, 36, 36, 26, 32, 2, 17, -20]), Pal.BON2, Color("a48c68"), 4.0, Vector2(-9, -4))
			for g: Array in [[-10, -30, 9], [3, -36, 11], [14, -27, 8]]:
				var a: float = g[0]
				var b: float = g[1]
				var r: float = g[2]
				q.solid(Quill.poly([a - r, b + r * 0.7, a - r * 0.4, b - r, a + r * 0.7, b - r * 0.6, a + r, b + r * 0.6]), Pal.CREAM, Pal.STEEL, 3.0, Vector2(-3, -2))
			q.solid(Quill.card(-20, -24, 40, 10, 4), Pal.ROOF, Quill.NONE, 3.0)
			q.ink(Quill.poly([0, -2, 0, 22]), 4.5, Pal.STAIN, true)
			q.ink(Quill.poly([-8, 6, 8, 6]), 4.5, Pal.STAIN, true)
		"dust":
			for i in 7:
				q.solid(Quill.oval(-30 + i * 10, 32 + absf(3 - i) * 1.5 - (i % 2) * 4, 8, 5), Pal.STEEL, Quill.NONE, 2.5)
			q.put(0, -4)
			q.solid(Quill.curve([-26, -22, -13, -30, 0, -24, 13, -30, 26, -22, 27, 2, 19, 20, 15, 36, 6, 30, 0, 12, -6, 30, -15, 36, -19, 20, -27, 2]), Pal.CREAM, Pal.BON2, 4.0, Vector2(-8, -5))
			q.ink(Quill.poly([8, -24, 3, -12, 10, -4, 6, 6]), 2.6, Pal.INK, true)
			q.pop()
		"wage":
			q.solid(Quill.oval(0, 0, 36), Pal.YEL, Pal.YEL2, 4.0, Vector2(-6, -5))
			q.ink(Quill.oval(0, 0, 27), 2.5, Pal.YEL2)
			q.solid(Quill.curve([-13, 16, -13, -5, -8, -16, 0, -19, 8, -16, 13, -5, 13, 16]), Pal.CREAM, Pal.BON2, 3.0, Vector2(-4, -2))
			q.ink(Quill.poly([0, -12, 0, 9]), 4.0, Pal.INK, true)
			q.ink(Quill.poly([-5, -5, 5, -5]), 4.0, Pal.INK, true)

## GRANTED or REFUSED without its word, middle at the origin, w by h.
static func mark(win: bool, w: float, h: float) -> Quill:
	return _once("mark%s" % win, func(q: Quill) -> void:
		var e := Quill.card(-w / 2, -h / 2, w, h, 9)
		var i := Quill.card(-w / 2 + 8, -h / 2 + 8, w - 16, h - 16, 6)
		if win:
			q.ink(e, 14.0)
			q.fill(e, Pal.YEL)
			q.ink(i, 3.0)
		else:
			q.ink(e, 7.0, Pal.BLOOD)
			q.ink(i, 3.0, Pal.BLOOD))

static func nib() -> Quill:
	return _once("nib", func(q: Quill) -> void:
		q.solid(Quill.curve([0, 0, 14, -34, 60, -110, 96, -150, 84, -90, 40, -26]), Pal.CREAM, Pal.BON2, 4.5, Vector2(-6, -8))
		q.ink(Quill.poly([0, 0, 70, -112]), 3.0, Pal.INK, true))

## The Left Hand with the town's stamp. tap: the last finger, 0 down to 1 raised, in quarters.
static func hand(tap := 0) -> Quill:
	return _once("hand%d" % tap, func(q: Quill) -> void:
		q.solid(Quill.limb([150, -900, 70, -330, 14, -120], [92, 72, 62]), Pal.FLESH, Pal.VEIN, 7.0, Vector2(-22, -6))
		q.put(44, -226, -0.24)
		q.solid(Quill.card(-84, -17, 168, 34, 9), Pal.YEL, Pal.YEL2, 6.0, Vector2(-20, -4))
		q.pop()
		q.solid(Quill.poly([-15, -64, 15, -64, 19, 92, -19, 92]), Pal.WOOD, Color("3b2920"), 6.0, Vector2(-8, 0))
		q.solid(Quill.card(-96, 88, 192, 44, 8), Color("7a4a34"), Color("4d2c1e"), 6.0, Vector2(-26, -10))
		q.solid(Quill.poly([-88, 130, 88, 130, 88, 144, -88, 144]), Pal.STAIN, Quill.NONE, 5.0)
		q.solid(Quill.limb([-52, -70, -92, -10, -60, 46], [30, 25, 17]), Pal.FLESH, Pal.VEIN, 6.0, Vector2(-9, -6))
		q.solid(Quill.oval(-57, 42, 12, 16, -0.5), Pal.NAIL)
		q.solid(Quill.curve([-66, -130, 0, -150, 72, -128, 90, -62, 70, -8, 0, 8, -62, -12, -82, -66]), Pal.FLESH, Pal.VEIN, 7.0, Vector2(-22, -12))
		for i in 4:
			var u := tap / 4.0 if i == 3 else 0.0
			var x := -44.0 + i * 34
			var y := (i % 2) * 6.0
			q.solid(Quill.limb([x, -46, x + (i - 1) * 4, 14 - u * 34, x - 4 + (i - 1) * 3, 68 - u * 60 + y], [23, 20, 13]), Pal.FLESH, Pal.VEIN, 6.0, Vector2(-7, -6))
			q.solid(Quill.oval(x - 3 + (i - 1) * 3, 70 - u * 62 + y, 10, 14), Pal.NAIL, Pal.STAIN, 4.0, Vector2(-3, -3))
			q.ink(Quill.curve([x - 10, -6 - u * 14, x, -12 - u * 14, x + 10, -6 - u * 14], true), 3.0, Pal.INK, true)
			if i == 2:
				q.solid(Quill.card(x - 25, -34, 50, 18, 5), Pal.YEL, Pal.YEL2, 5.0, Vector2(-10, 0)))

## Bits that fly off. All about 20 across.
static func bit(k: String) -> Quill:
	return _once("bit" + k, _bit.bind(k))

static func _bit(q: Quill, k: String) -> void:
	match k:
		"fang": q.fang(-10, 0, 0, 22, 11, Pal.BONE, Pal.BON2, 0.2, 3.0)
		"paper": q.solid(Quill.poly([-10, -7, 10, -5, 8, 7, -9, 6]), Pal.PLASTER, Quill.NONE, 2.5)
		"ink": q.fill(Quill.oval(0, 0, 9, 7, 0, 10), Pal.INK)
		"red": q.fill(Quill.oval(0, 0, 9, 7, 0, 10), Pal.BLOOD)
		"spark": q.fill(Quill.poly([-14, 0, 0, -3.2, 7, 0, 0, 3.2]), Pal.CREAM)
		"gold": q.fill(Quill.poly([-14, 0, 0, -3.2, 7, 0, 0, 3.2]), Pal.FLAME)

static func button(state: String) -> Quill:
	return _once("button" + state, func(q: Quill) -> void:
		var e := Quill.card(566, 574, 330, 90, 16)
		q.fill(Quill.moved(e, Vector2(7, 9)), Pal.INK)
		q.ink(e, 11.0)
		q.fill(e, {"on": Pal.BLOOD, "hot": Color("e8402c"), "off": Color("3a2226")}[state])
		if state == "off": q.hatch(Quill.card(573, 581, 316, 76, 12), Color("5c4448"), 11.0, 2.4)
		q.ink(e, 4.0, Pal.BON2 if state == "off" else Pal.CREAM))

## The shadow of the Hand on the paper.
static func shadow() -> Quill:
	return _once("shadow", func(q: Quill) -> void: q.hatch(Quill.oval(0, 0, 130, 46), PALE, 9.0, 3.4))

## Two rings of light behind the spade that turn against each other, 620 long.
static func rays(which: int, many: bool) -> Quill:
	return _once("rays%d%s" % [which, many], func(q: Quill) -> void:
		var n := 18 if many else 13
		var r := 620.0 * (0.72 if which else 1.0)
		for i in n:
			var a := TAU * i / n
			var w := TAU / n * (0.42 if which else 0.55) * (0.7 + 0.6 * rnd(i))
			var l := r * (0.75 + 0.4 * rnd(i + 9))
			var p := PackedVector2Array([Vector2.ZERO])
			for u: Vector2 in [Vector2(-0.5, 1), Vector2(0, 1.06), Vector2(0.5, 1)]:
				p.append(Vector2.from_angle(a + w * u.x) * l * u.y)
			q.fill(p, Pal.FLAME if which else Pal.YEL))

static func star() -> Quill:
	return _once("star", func(q: Quill) -> void:
		var p := PackedVector2Array()
		for i in 40:
			p.append(Vector2.from_angle(PI * i / 20.0) * 248.0 * (0.86 if i % 2 else 0.8 + 0.4 * rnd(i)))
		q.fill(p, Pal.CREAM))
