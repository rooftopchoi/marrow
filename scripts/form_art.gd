class_name FormArt
## The pictures on Form 9, on a sheet of 1280 by 720. Drawing only: no rules, no state.
## The hammer here and Art.hammer() are the same weapon: change one and the other has to follow.
const TABLE := Color("5c1d1b")
const RULE := Color("cdb88f")
const PALE := Color("8a6a5c")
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

# ------------------------------------------------------------------ the hammer
const HEAD := -140.0                            # height of the middle of the block; the origin is on the handle
# one axe head and its ground edge, to the right of the middle of the block, and the upper half of both for when it splits
const AXE := [34, -26, 58, -30, 84, -58, 100, -94, 120, -124, 142, -82, 154, -38, 158, 0, 154, 38, 142, 82, 120, 124, 100, 94, 84, 58, 58, 30, 34, 26]
const RIM := [120, -124, 142, -82, 154, -38, 158, 0, 154, 38, 142, 82, 120, 124, 121, 82, 131, 38, 134, 0, 131, -38, 121, -82]
const JAW := [34, -26, 58, -30, 84, -58, 100, -94, 120, -124, 142, -82, 154, -38, 158, -3, 34, -3]
const LIP := [120, -124, 142, -82, 154, -38, 158, -3, 134, -3, 131, -38, 121, -82]
static var _boxes := {}

static func grow(plus: int) -> float:
	return 1.0 + 0.010 * plus

## The room the drawing takes up, round its origin.
static func bounds(plus: int) -> Rect2:
	if not _boxes.has(plus):
		var p := hammer(plus).pts
		var r := Rect2(p[0], Vector2.ZERO)
		for q in p: r = r.expand(q)
		_boxes[plus] = r
	return _boxes[plus]

## Where it has to stand to fill the space from top to bottom, no further than `wide` to each side, and how large: [origin, scale].
static func place(plus: int, x: float, top: float, bottom: float, most := 1.04, wide := INF) -> Array:
	var b := bounds(plus)
	var z := minf(minf(most, (bottom - top) / b.size.y), wide / maxf(-b.position.x, b.end.x))
	return [Vector2(x, top + (bottom - top - b.size.y * z) / 2.0 - b.position.y * z), z]

const FRAMES := 6
## One of FRAMES drawings of the hammer with its fire moving. shut: the jaws are closed.
static func hammer(plus: int, frame := 0, shut := false) -> Quill:
	return _once("hammer%d,%d,%s" % [plus, frame % FRAMES, shut], func(q: Quill) -> void:
		q.put(0, 0, 0, grow(plus))
		_bite(q, plus, (frame % FRAMES) * 0.131, shut)
		q.pop())

static func engraving(plus: int) -> Quill:
	if not _kept.has("wash%d" % plus):
		_kept["wash%d" % plus] = hammer(plus).washed()
	return _kept["wash%d" % plus]

## A point on the ground edge of the right axe head, u from the upper horn (0) to the lower one (1): [x, y, angle outwards].
static func _edge(u: float) -> Array:
	var a := Quill.poly(RIM.slice(0, 14))
	var d := clampf(u, 0, 0.999) * 262.0
	for i in 6:
		var l := a[i].distance_to(a[i + 1])
		if d <= l or i == 5:
			var p := a[i].lerp(a[i + 1], minf(1.0, d / l))
			return [p.x, p.y, (a[i + 1] - a[i]).angle() - PI / 2]
		d -= l
	return [158.0, 0.0, 0.0]

static func _haft(q: Quill, plus: int, k: int) -> void:
	var dark := Color("3b2920")
	q.solid(Quill.poly([-10, -96, 10, -96, 12, 236, -12, 236]), Color("2a1d26") if k >= 2 else Pal.WOOD, Pal.INK if k >= 2 else dark, 5.0, Vector2(-7, 0))
	for i in 5: # the grip
		q.fill(Quill.poly([-14, 86 + i * 28, 14, 80 + i * 28, 14, 94 + i * 28, -14, 100 + i * 28]), Pal.INK)
	for i in plus: # a notch for every plus
		var y := 214.0 - i * 14.5
		var p := Quill.poly([-15, y - 5, 4, y, -15, y + 5])
		q.ink(p, 4.0)
		q.fill(p, Pal.YEL)
	q.solid(Quill.oval(0, 240, 18), Pal.YEL if k >= 1 else Pal.IRON, Pal.YEL2 if k >= 1 else Pal.INK, 5.0, Vector2(-6, -6))
	q.solid(Quill.poly([-14, -100, 14, -100, 17, -34, -17, -34]), Pal.IRON, Pal.INK, 5.0, Vector2(-9, 0))

static func _bite(q: Quill, plus: int, t: float, shut: bool) -> void:
	var k := Art.tier(plus)
	if k >= 4: # ribs round the handle
		for i in range(3, -1, -1):
			for s: float in [-1.0, 1.0]:
				var y := 64.0 + i * 36
				var r := 60.0 - i * 5
				q.tube(Quill.curve([0, y, s * r * 0.7, y - 16, s * r * 1.12, y + 8, s * r * 0.86, y + 36], true), Pal.BONE, 10.0, Pal.BON2, 4.0)
	_haft(q, plus, k)
	if k >= 4:
		for i in 5:
			q.solid(Quill.card(-19, 60 + i * 30, 38, 17, 5), Pal.BONE, Pal.BON2, 4.0, Vector2(-9, 0))
	if k >= 1: # red binding, with two loose ends
		for i in 2:
			var s := sin(t * 2.4 + i * 2) * 9.0
			q.tube(Quill.curve([8, 4, 34 + s * 0.4, 16 + i * 14, 52 + s, 54 + i * 20, 40 + s * 1.6, 90 + i * 18], true), Pal.STAIN if i else Pal.PULP, 9.0, Quill.NONE, 3.5)
		q.solid(Quill.card(-19, -24, 38, 54, 6), Pal.PULP, Pal.STAIN, 5.0, Vector2(-12, 0))
		for y: float in [-10, 4, 18]:
			q.ink(Quill.poly([-17, y + 4, 17, y - 5]), 3.0, Pal.INK, true)
	var gape := (0.23 + 0.03 * (k - 3)) * (0.06 if shut else 1.0)
	for s: float in [-1.0, 1.0]:
		q.put(0, HEAD, 0, s, 1)
		if k < 3:
			_half(q, plus, k, 0, s, t)
		else: # from +7 both axe heads have split into jaws
			if not shut:
				q.fill(Quill.poly([30, -14, 132, -48, 138, 0, 132, 48, 30, 14]), Pal.YEL2)
				for f: Array in [[62, 48, 1], [92, 70, 2], [120, 56, 3]]:
					q.flame(f[0], 30, f[1], t, f[2] + s, 0, 0)
			for h: int in [1, -1]:
				q.put(34, 0, h * gape)
				q.put(-34, 0)
				_half(q, plus, k, h, s, t)
				q.pop()
				q.pop()
		q.pop()
	_block(q, k, t)

## An axe head, or with h the upper (-1) or lower (1) half of one. Its picture is mirrored for the left side, so its shadow must not be.
static func _half(q: Quill, plus: int, k: int, h: int, s: float, t: float) -> void:
	var a := 0.52 if h > 0 else 0.03
	var b := 0.48 if h < 0 else 0.97
	if k >= 4 and h < 0:
		q.candle(74, -40, 40, t, 15, s)
	if k >= 2: # fire along the edge
		var n := 3 if h else 5
		for i in n:
			var e := _edge(lerpf(a, b, (i + 0.5) / n))
			q.flame(e[0] * 1.04, e[1] + 14, 40 + k * 7 + (i % 2) * 12, t, i + s * 3 + h, 0.12)
	if k >= 1:
		var n := 3 if h else (6 if plus >= 4 else 5)
		for i in n:
			var e := _edge(lerpf(a, b, (i + 0.12) / (n - 0.76)))
			q.fang(e[0] - 3, e[1], e[2], 20 + k * 5 + (i % 2) * 4, 18, Pal.BONE, Pal.BON2, 0.12, 4.0)
	var turn := Transform2D(0.0, Vector2(1, -h if h else 1), 0.0, Vector2.ZERO)
	var p := turn * Quill.poly(JAW if h else AXE)
	var lit := (h < 0) if h else (s < 0) # one side is always the darker one
	var c: Color = Pal.STEEL if k < 2 else Color("4a4350")
	if not lit: c = Color("8d8791") if k < 2 else Pal.IRON
	q.fill(p, c)
	q.fill(turn * Quill.poly(LIP if h else RIM), [Pal.CREAM, Pal.YEL, Pal.FLAME][mini(k, 2)])
	q.hatch(turn * Quill.poly([44, -22, 62, -24, 88, -54, 100, -78, 104, -40, 104, -8, 44, -8]), Pal.INK, 11.0, 2.6)
	q.ink(p, 6.0)
	if h:
		for i in 4:
			q.fang(60 + i * 25 + (12 if h > 0 else 0), h * 2.0, -h * PI / 2, 24 + (i % 2) * 7, 20, Pal.CREAM, Pal.BON2, 0.1, 4.0)

## The block between the two, with whatever grows on it.
static func _block(q: Quill, k: int, t: float) -> void:
	q.put(0, HEAD)
	if k >= 4:
		for c: Array in [[-28, 40], [0, 56], [28, 36]]:
			q.candle(c[0], -46, c[1], t, 17, c[0], c[0] * 0.004)
	elif k >= 1:
		for x: float in [-32, -11, 11, 32]:
			q.fang(x, -46, -PI / 2 + x * 0.004, 26 + k * 4, 18, Pal.BONE, Pal.BON2, 0.05, 4.0)
	q.solid(Quill.card(-44, -52, 88, 104, 13), Pal.STONEC if k < 2 else Color("4a4350"), Color("6d6770") if k < 2 else Pal.IRON, 6.0, Vector2(-16, -10))
	for x: float in [-37, 25]: # two straps
		q.solid(Quill.card(x, -57, 12, 114, 3), [Pal.IRON, Pal.YEL, Color("241d24")][mini(k, 2)], [Pal.INK, Pal.YEL2, Pal.INK][mini(k, 2)], 4.0, Vector2(-5, 0))
	if k < 5:
		q.ink(Quill.poly([0, -28, 0, 30]), 9.0, Pal.INK if k < 2 else Pal.FLAME, true)
		q.ink(Quill.poly([-13, -10, 13, -10]), 9.0, Pal.INK if k < 2 else Pal.FLAME, true)
	else: # and it can see
		q.solid(Quill.oval(0, 0, 58), Pal.IRON, Pal.INK, 6.0, Vector2(-8, -8))
		for i in 10:
			var u := i / 10.0 * TAU
			q.fang(cos(u) * 50, sin(u) * 50, u, 22, 17, Pal.BONE, Pal.BON2, 0.1, 4.0)
		q.fill(Quill.oval(0, 0, 48), Pal.STAIN)
		q.eyeball(0, 0, 34, Vector2(0.5, 0.35))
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

## Two rings of light behind the hammer that turn against each other, 620 long.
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
