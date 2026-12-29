class_name DamageNumbers
extends Control
## Damage numbers that hit hard without piling up. Each foe carries one running total: every new blow kicks it
## on a spring, crits slam in digit by digit over a jagged burst, and only the MOST that matter are shown at all.
class Num:
	var pos: Vector3
	var off := Vector2.ZERO
	var vel := Vector2.ZERO
	var s := ""
	var sum := 0.0
	var hits := 0
	var t := 0.0               # since the last blow
	var age := 0.0
	var life := 0.7
	var size := 8.0            # cap height
	var style := 0             # 0 plain, 1 crit, 2 back attack / own wounds, 3 counter
	var tag := ""
	var word := false
	var mine := false          # his own wound: always comes first
	var on := false            # one of the few that are shown
	var gone := 0.0            # outdone by a better one: seconds left to leave in
	var hot := 0.0             # 1 -> 0 white flash after a blow
	var burst := 0.0           # 1 -> 0 spikes behind the number
	var sc := 0.0              # spring: extra scale and its speed
	var sv := 0.0
	var tilt := 0.0            # spring: rotation and its speed
	var tv := 0.0
	var seed_ := 0.0

const MERGE := 0.42           # seconds a total stays open for more hits
const OUT := 0.10             # seconds a number takes to leave
const REACH := 0.75           # metres; closer than this is the same foe
const MOST := 3               # numbers on screen at once. The rest are counted, but not drawn
const CAP := [8.0, 13.5, 14.5, 21.0]
var list: Array[Num] = []
var top := 12.0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func hit(pos: Vector3, amount: float, crit: bool, style: int, weight: float, tag := "", mine := false) -> void:
	var st := style if style else (1 if crit else 0)
	var n: Num = null
	var bd := REACH
	for o in list:
		if not o.word and o.mine == mine and o.t < MERGE and (st == 2) == (o.style == 2 and style == 2):
			var d := G.flat(o.pos - pos).length()
			if d < bd:
				bd = d
				n = o
	if n == null:
		n = Num.new()
		n.pos = pos
		n.mine = mine
		n.off = Vector2(randf_range(-4, 4), -11.0 - CAP[st] * 0.55)
		n.seed_ = randf() * TAU
		n.sc = 0.25 if st else 0.15
		list.append(n)
	n.pos = n.pos.lerp(pos, 0.5)
	n.sum += amount
	n.hits += 1
	n.s = G.commas(int(n.sum))
	n.style = maxi(n.style, st)
	n.size = maxf(n.size, CAP[st] * lerpf(0.84, 1.25, weight)) * (1.0 + 0.035 * minf(n.hits - 1, 1))
	n.size = minf(n.size, CAP[n.style] * 1.55)
	n.life = maxf(n.life, [0.55, 0.85, 0.90, 1.25][st])
	n.t = 0.0
	n.hot = 1.0 if n.hits == 1 or weight > 0.5 else 0.55
	n.vel = Vector2(0, -30)
	n.sv = minf(n.sv + [5.0, 11.0, 11.0, 15.0][st] * lerpf(0.75, 1.15, weight), 15.0)
	n.tv += randf_range(-1.0, 1.0) * [1.0, 5.5, 5.5, 4.0][st]
	if st:
		n.burst = 1.0
		n.seed_ += 0.7
	if tag != "" and not list.any(func(o): return o.tag != ""):
		n.tag = tag

## What a number is worth: his own wounds first, then counters, then size.
func _worth(n: Num) -> float:
	return 1e12 if n.mine else n.sum * (9.0 if n.style == 3 else 1.0)

## Lets the best few in. A number gets in with a blow or not at all, and one that is outdone leaves at once.
func _pick() -> void:
	var best := list.filter(func(n): return not n.word and n.t < n.life - OUT)
	best.sort_custom(func(a, b): return _worth(a) > _worth(b))
	for i in best.size():
		var n: Num = best[i]
		if i < MOST:
			n.on = n.on or n.t < 0.05 and n.gone <= 0.0
		elif n.on:
			n.on = false
			n.gone = OUT

func word(pos: Vector3, s: String, style := 0, sz := 1.0, life := 1.1) -> void:
	var n := Num.new()
	n.pos = pos
	n.s = s
	n.style = style
	n.size = 14.0 * sz
	n.life = life
	n.word = true
	n.hot = 1.0
	n.burst = 1.0 if style else 0.0
	n.sc = 0.8
	n.sv = 6.0
	n.tv = randf_range(-3, 3)
	n.vel = Vector2(0, -34)
	n.seed_ = randf() * TAU
	list.append(n)

func _process(dt: float) -> void:
	# numbers keep moving through hit-stop, at half speed, so the blow and its number land together
	var d := maxf(dt, minf(get_process_delta_time() / maxf(Engine.time_scale, 0.02), 0.03) * 0.5) if Engine.time_scale > 0 else 0.0
	_pick()
	for i in range(list.size() - 1, -1, -1):
		var n := list[i]
		n.t += d
		n.age += d
		n.gone = maxf(0, n.gone - d)
		n.hot = maxf(0, n.hot - d * 11.0)
		n.burst = maxf(0, n.burst - d * 6.0)
		n.sv += (-420.0 * n.sc - 22.0 * n.sv) * d
		n.sc += n.sv * d
		n.tv += (-300.0 * n.tilt - 16.0 * n.tv) * d
		n.tilt += n.tv * d
		n.off += n.vel * d
		n.vel *= exp(-4.5 * d)
		if n.t > n.life:
			list.remove_at(i)
	_spread()
	queue_redraw()

## Where a number sits on screen: always inside it, and below the boss bar and its COUNTER NOW if there is one.
func _at(n: Num) -> Vector2:
	var h := n.size
	var w := Ink.width(n.s, h)
	var p: Vector2 = G.cam.unproject_position(n.pos) + n.off
	return Vector2(clampf(p.x, w * 0.5 + 6, size.x - w * 0.5 - 6), clampf(p.y, top + h * 0.6, size.y - 76))

## Height including the kick it is going through right now, and half the width that goes with it.
func _high(n: Num) -> float:
	return n.size * (1.0 + clampf(n.sc, 0.0, 0.5))

func _wide(n: Num) -> float:
	return Ink.width(n.s, _high(n)) * 0.5 + _high(n) * 0.25

## Numbers that would overlap are stacked: from the bottom up, then back down from the top edge of the screen.
func _spread() -> void:
	top = 64.0 if G.foes.any(func(e): return e.boss) else 12.0
	var at := {}
	var order := list.filter(_seen)
	for n in order:
		at[n] = _at(n)
	order.sort_custom(func(a, b): return at[a].y > at[b].y)
	var y := {}
	for up: bool in [true, false]:
		for i in order.size():
			var n: Num = order[i]
			var to: float = y.get(n, at[n].y)
			if not up:
				to = maxf(to, top + _high(n) * 0.6)
			for k in i:
				var o: Num = order[k]
				if absf(at[n].x - at[o].x) < _wide(n) + _wide(o):
					var gap := (_high(n) + _high(o)) * 0.60
					to = minf(to, y[o] - gap) if up else maxf(to, y[o] + gap)
			y[n] = to
		order.reverse()
	for n in order: # a fresh number takes its place at once, settled ones slide there
		n.off.y += (y[n] - at[n].y) * (1.0 if n.age < 0.12 else 0.35)

func _seen(n: Num) -> bool:
	return n.on or n.word or n.gone > 0.0

static func slam(t: float, big: float) -> float:
	if t < 0: return 0.0
	if t < 0.06: return lerpf(big, 0.92, t / 0.06)
	if t < 0.13: return lerpf(0.92, 1.05, (t - 0.06) / 0.07)
	if t < 0.19: return lerpf(1.05, 1.0, (t - 0.13) / 0.06)
	return 1.0

func _draw() -> void:
	if G.main.state not in [0, 5]:
		_foebars()
	for pass_ in 2:
		for n in list:
			if _seen(n) and (n.style > 0) == (pass_ == 1):
				_num(n)
	draw_set_transform(Vector2.ZERO)

## Health of the big ones, once hurt. The small ones die in a blow or three. Drawn here so that the numbers always land on top of the bars.
func _foebars() -> void:
	for e in G.foes:
		if not e.big or e.boss or e.hurt_t <= 0:
			continue
		var p: Vector2 = G.cam.unproject_position(e.position + Vector3(0, e.tall + 0.25, 0))
		var w := 40.0
		p.x -= w * 0.5
		draw_rect(Rect2(p.x - 1, p.y - 1, w + 2, 8), Pal.INK)
		draw_rect(Rect2(p.x, p.y, w, 3), Color("3a1c1e"))
		draw_rect(Rect2(p.x, p.y, w * clampf(e.hp_lag / e.max_hp, 0, 1), 3), Color.WHITE)
		draw_rect(Rect2(p.x, p.y, w * clampf(e.hp / e.max_hp, 0, 1), 3), Pal.BLOOD)
		if e.broken <= 0:
			draw_rect(Rect2(p.x, p.y + 4, w * (1.0 - e.stag / e.stag_max), 2), Pal.YEL)

func _num(n: Num) -> void:
	var h := n.size
	var w := Ink.width(n.s, h)
	var p := _at(n)
	var c: Array = Px.STY[n.style]
	# leaves by snapping flat, not by fading
	var out := clampf(maxf(n.t - n.life + OUT, OUT - n.gone if n.gone > 0.0 else 0.0) / OUT, 0, 1)
	var sc := maxf(1.0 + n.sc, 0.3)
	var hot := n.hot * n.hot
	if n.burst > 0.0:
		_burst(p, w, h, n, c)
	draw_set_transform(p, n.tilt, Vector2(sc * (1.0 + out * 0.5), sc * (1.0 - out * 0.9)))
	var main: Color = (c[1] as Color).lerp(Color.WHITE, hot)
	var foot := Color(c[2], 1.0 - hot)
	if n.style == 0 or n.age > 0.30:
		Ink.text(self, Vector2(0, -h * 0.5), n.s, h, main, 1, c[3], foot)
	else:
		# first appearance: digits drop in one after another
		var x := -w * 0.5
		for i in n.s.length():
			var k := slam(n.age - i * 0.018, 1.75)
			var a := Ink.adv(n.s[i]) * h * 0.1
			if k > 0:
				Ink.text(self, Vector2(x + a * 0.5 * (1.0 - k), -h * 0.5 * k - (k - 1.0) * h * 0.5), n.s[i], h * k, main, 0, c[3], foot)
			x += a
	if n.tag != "":
		Ink.text(self, Vector2(0, -h * 0.5 - 8), n.tag, 5.4, c[1], 1, c[3])

## Jagged spikes behind a heavy number, gone in a sixth of a second.
func _burst(p: Vector2, w: float, h: float, n: Num, c: Array) -> void:
	draw_set_transform(p, n.tilt * 0.5)
	var f := 1.0 - n.burst
	var grow := 1.0 - pow(1.0 - f, 3.0)
	var r := Vector2(w * 0.5 + h * 0.7, h * 1.05)
	for layer in 2:
		var col: Color = (c[3] as Color) if layer == 0 else (c[2] as Color).lerp(c[0], n.burst * 0.8)
		for i in 9:
			var a := n.seed_ + i * TAU / 9.0 + sin(i * 2.4 + n.seed_) * 0.22
			var d := Vector2(cos(a), sin(a))
			var l := (0.95 + 0.40 * sin(i * 5.1 + n.seed_)) * (0.55 + 0.65 * grow)
			var tip := d * r * l * (1.12 if layer == 0 else 1.0)
			var root := d * r * lerpf(0.15, 0.80, grow) * l
			var side := Vector2(-d.y, d.x) * h * (0.24 if layer == 0 else 0.15) * n.burst
			draw_colored_polygon(PackedVector2Array([root - side, tip, root + side]), col)
