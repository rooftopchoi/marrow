class_name Hud
extends Control
const BONE := Color("dfb985")
const DIM := Color("9c958a")
const INK := Color("07060b")
var gal_btn := Rect2()
var ann := ["", ""]
var ann_t := 9.0
var ban := ""
var ban_t := 9.0
var intro := ["", ""]
var intro_t := 9.0
var tst := ""
var tst_t := 9.0
var pick_t := 0.0
var picked := -1
var end_t := 0.0
var t := 0.0
var rects: Array[Rect2] = []

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE

func announce(a: String, b: String) -> void:
	ann = [a, b]
	ann_t = 0

func banner(a: String) -> void:
	ban = a
	ban_t = 0

func boss_intro(a: String, b: String) -> void:
	intro = [a, b]
	intro_t = 0

func toast(a: String) -> void:
	tst = a
	tst_t = 0

func card_at(p: Vector2) -> int:
	for i in rects.size():
		if rects[i].has_point(p):
			return i
	return -1

func _process(dt: float) -> void:
	var u := minf(dt / Engine.time_scale if Engine.time_scale > 0.01 else 0.016, 0.05)
	t += u
	ann_t += u
	ban_t += u
	intro_t += u
	tst_t += u
	pick_t += u
	end_t += u
	queue_redraw()

func _r(x: float, y: float, w: float, h: float, c: Color) -> void:
	draw_rect(Rect2(roundf(x), roundf(y), roundf(w), roundf(h)), c)

## Wrought-iron frame with spiked corners.
func _frame(r: Rect2, c := Color("454563"), fill := Color(0.03, 0.025, 0.045, 0.92)) -> void:
	r = Rect2(r.position.round(), r.size.round())
	draw_rect(r.grow(3), INK)
	draw_rect(r.grow(2), c)
	draw_rect(r.grow(1), INK)
	draw_rect(r, fill)
	_r(r.position.x - 2, r.position.y - 2, r.size.x + 4, 1, c.lightened(0.35))
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var p := r.get_center() + (r.size * 0.5 + Vector2(1, 1)) * q
		draw_colored_polygon([p + Vector2(-q.x * 4, 0), p + Vector2(0, -q.y * 4), p + q * 5], INK)
		draw_colored_polygon([p + Vector2(-q.x * 2, 0), p + Vector2(0, -q.y * 2), p + q * 4], c.lightened(0.25))

func _bar(r: Rect2, v: float, lag: float, ramp: Array) -> void:
	_frame(r, Color("454563"), Color("0f0d17"))
	var w := r.size.x
	_r(r.position.x, r.position.y, w * clampf(lag, 0, 1), r.size.y, Color("f2e0b8"))
	var f := roundf(w * clampf(v, 0, 1))
	_r(r.position.x, r.position.y, f, r.size.y, ramp[1])
	_r(r.position.x, r.position.y, f, 2, ramp[2])
	_r(r.position.x, r.end.y - 2, f, 2, ramp[0])

func _draw() -> void:
	var m = G.main
	rects.clear()
	match m.state:
		0: _title()
		5: _gallery()
		_:
			_foebars()
			_bottom()
			_boss()
			_combo()
			if m.state == 2: _pick()
			if m.state == 3: _dead()
			if m.paused:
				Px.head(self, size * 0.5 - Vector2(0, 40), "PAUSED", 0, 1.5)
				Px.text(self, size * 0.5 + Vector2(0, 4), "ESC RESUME   M MUTE   TAB CONTROLS   F11 FULLSCREEN", DIM, 1, 1)
	_banners()
	if m.fade > 0:
		# iron shutter wipe
		var h: float = size.y * 0.5 * m.fade
		_r(0, 0, size.x, h, INK)
		_r(0, size.y - h, size.x, h + 1, INK)
		if m.fade < 1.0:
			for i in int(size.x / 12) + 1:
				draw_colored_polygon([Vector2(i * 12, h), Vector2(i * 12 + 12, h), Vector2(i * 12 + 6, h + 10)], INK)
				draw_colored_polygon([Vector2(i * 12, size.y - h), Vector2(i * 12 + 12, size.y - h), Vector2(i * 12 + 6, size.y - h - 10)], INK)

func _foebars() -> void:
	for e in G.foes:
		if e.boss or e.hurt_t <= 0:
			continue
		var p: Vector2 = G.cam.unproject_position(e.position + Vector3(0, e.tall + 0.25, 0)).round()
		var w := 40.0 if e.big else 20.0
		_r(p.x - w / 2 - 1, p.y - 1, w + 2, 5 if not e.big else 8, INK)
		_r(p.x - w / 2, p.y, w * clampf(e.hp_lag / e.max_hp, 0, 1), 3, Color("f2e0b8"))
		_r(p.x - w / 2, p.y, w * clampf(e.hp / e.max_hp, 0, 1), 3, Color("d63a2a"))
		if e.big:
			_r(p.x - w / 2, p.y + 4, w * (1.0 - e.stag / e.stag_max) if e.broken <= 0 else 0.0, 2, Color("ab74dc"))

func _bottom() -> void:
	var h: Hero = G.hero
	var cx := roundf(size.x * 0.5)
	var y := size.y - 14
	_bar(Rect2(cx - 92, y - 42, 184, 9), h.hp / h.max_hp, h.hp_lag / h.max_hp, [Color("7a0f1c"), Color("ab1c22"), Color("f2664a")])
	Px.text(self, Vector2(cx, y - 42), "%s/%s" % [G.commas(int(h.hp)), G.commas(int(h.max_hp))], Color.WHITE, 1, 1)
	var keys := ["Q", "W", "E", "R", "V"]
	for i in 5:
		_skill(Rect2(cx - 76 + i * 31, y - 25, 24, 24), keys[i], (str(i + 1) if i < 4 else "V") if G.main.wasd else keys[i])
	# dash pips, flasks
	for i in 2:
		var p := Vector2(cx - 104 + i * 11, y - 13)
		draw_colored_polygon([p + Vector2(0, -6), p + Vector2(5, 0), p + Vector2(0, 6), p + Vector2(-5, 0)], INK)
		draw_colored_polygon([p + Vector2(0, -4), p + Vector2(3, 0), p + Vector2(0, 4), p + Vector2(-3, 0)], Color("4fd4dc") if i < h.dashes else Color("232135"))
	Px.text(self, Vector2(cx - 99, y - 3), "SPACE", DIM, 1, 1)
	for i in 3:
		var p := Vector2(cx + 90 + i * 11, y - 14)
		_r(p.x - 3, p.y - 3, 7, 9, INK)
		_r(p.x - 1, p.y - 6, 3, 4, INK)
		_r(p.x - 2, p.y - 2, 5, 7, Color("e86a12") if i < h.flasks else Color("232135"))
		if i < h.flasks:
			_r(p.x - 1, p.y - 1, 1, 3, Color("fff0a0"))
	Px.text(self, Vector2(cx + 101, y - 3), "F", DIM, 1, 1)
	# item level block
	Px.text(self, Vector2(8, size.y - 32), "ITEM LEVEL", DIM)
	Px.head(self, Vector2(6, size.y - 24), str(h.ilv), 1, 1.0, 0)
	Px.text(self, Vector2(8, size.y - 44), "ATK %s" % G.commas(int(h.atk)), BONE)
	for i in h.gear.size():
		var g: Dictionary = h.gear[i]
		_r(9 + i * 8, size.y - 54, 6, 6, INK)
		_r(10 + i * 8, size.y - 53, 4, 4, G.main.RAR[g.r][1])
	Px.text(self, Vector2(size.x - 8, 6), "DEPTH %d" % G.main.depth, BONE, 1, 2)
	Px.text(self, Vector2(size.x - 8, 16), G.main.ROOMS[G.main.room_i].name, DIM, 1, 2)
	Px.text(self, Vector2(6, 6), "%d FPS" % Engine.get_frames_per_second(), Color("454563"))

func _skill(r: Rect2, k: String, label: String) -> void:
	var h: Hero = G.hero
	var cd: float = h.cds[k]
	var full: float = Hero.SK[k].cd * h.cdr
	var ok := cd <= 0
	var fr := cd / full
	if k == "V":
		ok = h.wrath >= 100
		fr = 1.0 - h.wrath / 100.0
	var glow_ := k == "V" and ok and int(t * 8) % 2 == 0
	var now_ := k == "E" and ok and G.foes.any(func(e): return e.blue)
	if now_:
		draw_rect(r.grow(5 + int(t * 14) % 3), Color("4a8cff"))
	_frame(r, Color("b4f7ee") if now_ else Color("fb9a24") if glow_ else (Color("78452c") if ok else Color("312f4a")), Color("241414"))
	var o := r.position
	var a := Color("fb9a24") if ok else Color("4a4745")
	var b := Color("fff0a0") if ok else Color("716b64")
	var c := Color("ab1c22") if ok else Color("2b2a2c")
	match k:
		"Q":
			draw_colored_polygon([o + Vector2(3, 20), o + Vector2(10, 9), o + Vector2(22, 3), o + Vector2(13, 14)], c)
			draw_colored_polygon([o + Vector2(5, 18), o + Vector2(11, 10), o + Vector2(22, 3), o + Vector2(12, 12)], a)
			draw_line(o + Vector2(8, 14), o + Vector2(22, 3), b)
			for i in 3: _r(o.x + 2 + i * 3, o.y + 6 + i * 2 - i, 5, 1, c)
		"W":
			for i in 3:
				var x := 5 + i * 7
				var s := [6, 0, 4][i] as int
				_r(o.x + x - 1, o.y + 4 + s, 3, 18 - s, a)
				_r(o.x + x - 3, o.y + 9 + s, 7, 2, a)
				_r(o.x + x - 1, o.y + 4 + s, 1, 18 - s, b)
			_r(o.x + 1, o.y + 21, 22, 2, c)
		"E":
			_r(o.x + 6, o.y + 8, 12, 10, Color("4a8cff") if ok else Color("4a4745"))
			for i in 4: _r(o.x + 6 + i * 3, o.y + 5, 2, 6, Color("b4f7ee") if ok else Color("716b64"))
			_r(o.x + 3, o.y + 11, 4, 5, Color("2050d0") if ok else Color("2b2a2c"))
			for i in 4:
				var q := o + Vector2(12, 12) + Vector2.from_angle(i * PI / 2 + PI / 4) * 12
				draw_line(q, q + Vector2.from_angle(i * PI / 2 + PI / 4) * 3, Color.WHITE)
		"R":
			for i in 8:
				var q := Vector2.from_angle(i * TAU / 8 + (t * 3.0 if ok else 0.0))
				draw_colored_polygon([o + Vector2(12, 12) + q * 11, o + Vector2(12, 12) + q.rotated(0.5) * 7, o + Vector2(12, 12) + q.rotated(-0.35) * 7], b)
			draw_circle(o + Vector2(12, 12), 7, a)
			draw_circle(o + Vector2(12, 12), 3, c)
		"V":
			_r(o.x + 11, o.y + 2, 3, 20, b)
			_r(o.x + 5, o.y + 7, 15, 3, b)
			_r(o.x + 11, o.y + 12, 3, 10, a)
			for i in 5: _r(o.x + 2 + i * 5, o.y + 21 - (int(t * 9) + i * 2) % 4, 2, 3, c)
	if fr > 0 and not ok:
		var hh := roundf(24 * fr)
		draw_rect(Rect2(o, Vector2(24, hh)), Color(0.02, 0.02, 0.04, 0.72))
		_r(o.x, o.y + hh - 1, 24, 1, Color("8b8fac") if k != "V" else Color("e86a12"))
		if k != "V":
			Px.head(self, o + Vector2(12, 2), str(ceili(cd)), 0, 0.9)
	if h.pop[k] > 0:
		var e: float = 1.0 - h.pop[k]
		draw_rect(r.grow(3 + e * 6), Color("fff0a0"), false, 1)
		if h.pop[k] > 0.7:
			draw_rect(r, Color.WHITE)
	_r(o.x - 3, o.y + 17, 9, 10, INK)
	Px.text(self, o + Vector2(-2, 17), label, BONE)

func _boss() -> void:
	for e in G.foes:
		if not e.boss or e.spawn_t > 0:
			continue
		var w := minf(330, size.x - 200)
		var x := roundf(size.x * 0.5 - w * 0.5)
		var n := 25
		var per: float = e.max_hp / n
		var hp: float = maxf(e.hp, 0)
		var lay := ceili(hp / per)
		var f := hp / per - maxf(lay - 1, 0)
		var ramps := [["7a0f1c", "ab1c22", "f2664a"], ["b8400f", "e86a12", "ffc94a"], ["452070", "7440a8", "ab74dc"], ["10395a", "14618a", "4fd4dc"], ["2f4d35", "527544", "c5cf74"]]
		var r0: Array = ramps[lay % 5].map(func(s): return Color(s))
		var r := Rect2(x, 22, w, 10)
		_bar(r, f, clampf(e.hp_lag / per - (lay - 1), 0, 1), r0)
		if lay > 1:
			var u: Color = Color(ramps[(lay + 4) % 5][0])
			_r(r.position.x + w * f, r.position.y, w * (1 - f), r.size.y, u.darkened(0.35))
			var lg := clampf(e.hp_lag / per - (lay - 1), 0, 1)
			if lg > f:
				_r(r.position.x + w * f, r.position.y, w * (lg - f), r.size.y, Color("f2e0b8"))
		Px.text(self, Vector2(x, 9), "THE SEXTON", BONE)
		Px.head(self, Vector2(x + w + 6, 17), "X%d" % lay, 0, 0.85, 0)
		Px.text(self, Vector2(size.x * 0.5, 23), G.commas(int(hp)), Color.WHITE, 1, 1)
		var s := Rect2(x + 20, 38, w - 40, 3)
		draw_rect(s.grow(1), INK)
		if e.broken > 0:
			_r(s.position.x, s.position.y, s.size.x * e.broken / 6.0, 3, Color("fff0a0") if int(t * 12) % 2 else Color("fb9a24"))
			Px.text(self, Vector2(size.x * 0.5, 45), "STAGGERED  DAMAGE UP", Color("ffc94a"), 1, 1)
		else:
			_r(s.position.x, s.position.y, s.size.x * (1.0 - e.stag / e.stag_max), 3, Color("ab74dc"))
			if e.check >= 0:
				Px.head(self, Vector2(size.x * 0.5, 48), "%.1f" % e.check, 2 if e.check < 4 else 1, 1.4)
			elif e.blue:
				Px.text(self, Vector2(size.x * 0.5, 45), "COUNTER NOW", Color("b4f7ee") if int(t * 14) % 2 else Color("4a8cff"), 1, 1)

func _combo() -> void:
	var m = G.main
	if m.combo < 5 or m.state != 1:
		return
	var p := Vector2(size.x - 14, 96)
	Px.head(self, p, str(m.combo), 1, 1.8, 2)
	Px.text(self, p + Vector2(0, 38), "HITS", BONE, 1, 2)
	_r(p.x - 50, p.y + 49, 50 * clampf(m.combo_t / 2.2, 0, 1), 2, Color("e86a12"))

func _banners() -> void:
	var cx := size.x * 0.5
	if ann_t < 2.8:
		var a := clampf(minf(ann_t * 4, (2.8 - ann_t) * 4), 0, 1)
		var y := size.y * 0.28
		_r(0, y - 8 + 26 * (1 - a), size.x, 52 * a, Color(0.02, 0.015, 0.03, 0.8))
		if a > 0.9:
			Px.head(self, Vector2(cx, y - 4), ann[0], 0, 1.35)
			Px.text(self, Vector2(cx, y + 28), ann[1], Color("d63a2a"), 1, 1)
			_r(cx - 130, y + 40, 260, 1, Color("78452c"))
	if intro_t < 2.6 and intro_t > 0.3:
		var y := size.y * 0.58
		Px.head(self, Vector2(cx, y), intro[0], 1, 2.2 * DamageNumbers.slam(intro_t - 0.3, 1.8))
		Px.text(self, Vector2(cx, y + 46), intro[1], BONE, 1, 1)
	if tst_t < 2.2:
		Px.text(self, Vector2(cx, size.y - 76), tst, Color("4fd4dc"), 1, 1)
	if ban_t < 1.3:
		var k := 1.0 - pow(1.0 - clampf(ban_t / 0.18, 0, 1), 3.0)
		var out := clampf((ban_t - 1.0) / 0.3, 0, 1)
		var x := lerpf(-size.x, 0, k) + out * size.x * 1.4
		var y := size.y * 0.60
		draw_colored_polygon([Vector2(x - 40, y + 26), Vector2(x + size.x + 40, y - 30), Vector2(x + size.x + 40, y + 20), Vector2(x - 40, y + 76)], INK)
		for s: float in [0.0, 47.0]:
			draw_colored_polygon([Vector2(x - 40, y + 26 + s), Vector2(x + size.x + 40, y - 30 + s), Vector2(x + size.x + 40, y - 27 + s), Vector2(x - 40, y + 29 + s)], Color("ab1c22"))
		Px.head(self, Vector2(cx + x + ban_t * 20, y - 2), ban, 1, 2.8)

func _pick() -> void:
	var cx := size.x * 0.5
	Px.head(self, Vector2(cx, 34), "CLAIM YOUR RELIC", 0, 1.3)
	Px.text(self, Vector2(cx, 66), "CLICK A CARD OR PRESS 1 2 3", DIM, 1, 1)
	var mp := get_local_mouse_position()
	for i in G.main.cards.size():
		var g: Dictionary = G.main.cards[i]
		var c: Color = G.main.RAR[g.r][1]
		var a := clampf((pick_t - i * 0.09) * 5, 0, 1)
		var r := Rect2(cx - 232 + i * 158, 90 + (1 - a) * 260, 148, 172)
		var hov := r.has_point(mp) and picked < 0
		if hov or picked == i:
			r.position.y -= 6
		rects.append(r)
		_frame(r, c if hov or picked == i else c.darkened(0.35), Color("0f0d17"))
		_r(r.position.x, r.position.y, r.size.x, 54, c.darkened(0.72))
		for q in 5: # banded glow behind the relic
			draw_circle(r.position + Vector2(74, 28), 25 - q * 5, c.darkened(0.6 - q * 0.10))
		_relic(r.position + Vector2(74, 28), g.id, c)
		Px.text(self, r.position + Vector2(5, 4), str(i + 1), BONE)
		Px.text(self, r.position + Vector2(74, 59), RARN(g), c.lightened(0.2), 1, 1)
		var words: PackedStringArray = g.name.split(" ")
		var l := ["", ""]
		for w in words:
			if Px.width(l[0] + w) < 132 and l[1] == "":
				l[0] += w + " "
			else:
				l[1] += w + " "
		Px.text(self, r.position + Vector2(74, 74), l[0].strip_edges(), Color.WHITE, 1, 1)
		Px.text(self, r.position + Vector2(74, 84), l[1].strip_edges(), Color.WHITE, 1, 1)
		_r(r.position.x + 12, r.position.y + 97, 124, 1, Color("454563"))
		Px.head(self, r.position + Vector2(74, 98), "+%s" % G.commas(int(g.atk)), 1, 1.0)
		Px.text(self, r.position + Vector2(74, 119), "ATTACK", DIM, 1, 1)
		var tx: PackedStringArray = g.txt.split(" ")
		l = ["", ""]
		for w in tx:
			if Px.width(l[0] + w) < 134 and l[1] == "":
				l[0] += w + " "
			else:
				l[1] += w + " "
		Px.text(self, r.position + Vector2(74, 134), l[0].strip_edges(), Color("c5cf74"), 1, 1)
		Px.text(self, r.position + Vector2(74, 144), l[1].strip_edges(), Color("c5cf74"), 1, 1)
		Px.text(self, r.position + Vector2(74, 159), "ITEM LEVEL +%d" % g.ilv, BONE, 1, 1)
		if picked == i:
			draw_rect(r.grow(4 + fmod(t * 30, 8)), Color("fff0a0"), false, 1)

func RARN(g: Dictionary) -> String:
	return "%s %s" % [G.main.RAR[g.r][0], g.slot]

func _relic(o: Vector2, id: String, c: Color) -> void:
	var w := Color("f2e0b8")
	var k := Color("0f0d17")
	var i_ := Color("8b8fac")
	match id:
		"teeth", "nail", "twin":
			for s in ([-7, 7] if id == "twin" else [0]):
				draw_colored_polygon([o + Vector2(-4 + s, 14), o + Vector2(-4 + s, -10), o + Vector2(0 + s, -18), o + Vector2(4 + s, -10), o + Vector2(4 + s, 14)], k)
				draw_colored_polygon([o + Vector2(-2 + s, 12), o + Vector2(-2 + s, -9), o + Vector2(0 + s, -15), o + Vector2(2 + s, -9), o + Vector2(2 + s, 12)], i_)
				_r(o.x + s, o.y - 13, 1, 24, Color.WHITE)
				_r(o.x - 8 + s, o.y + 10, 16, 3, c)
				if id == "teeth":
					for q in 5: draw_colored_polygon([o + Vector2(3, -8 + q * 4), o + Vector2(8, -7 + q * 4), o + Vector2(3, -5 + q * 4)], w)
		"spine":
			for q in 6:
				var p := o + Vector2(sin(q * 0.8) * 4, -15 + q * 6)
				_r(p.x - 7, p.y, 14, 2, k)
				_r(p.x - 3, p.y - 1, 6, 4, w)
				_r(p.x - 6, p.y, 12, 1, w)
		"bell":
			draw_colored_polygon([o + Vector2(-13, 12), o + Vector2(-8, -8), o + Vector2(0, -15), o + Vector2(8, -8), o + Vector2(13, 12)], k)
			draw_colored_polygon([o + Vector2(-10, 10), o + Vector2(-6, -7), o + Vector2(0, -12), o + Vector2(6, -7), o + Vector2(10, 10)], Color("c18a55"))
			_r(o.x - 5, o.y - 5, 2, 13, w)
			draw_circle(o + Vector2(0, 13), 3, c)
		"eye":
			draw_colored_polygon([o + Vector2(-17, 0), o + Vector2(0, -11), o + Vector2(17, 0), o + Vector2(0, 11)], k)
			draw_colored_polygon([o + Vector2(-14, 0), o + Vector2(0, -8), o + Vector2(14, 0), o + Vector2(0, 8)], w)
			draw_circle(o, 6, c)
			draw_circle(o, 3, k)
			_r(o.x - 2, o.y - 3, 2, 2, Color.WHITE)
			_r(o.x - 1, o.y + 9, 2, 8, Color("ab1c22"))
		"marrow", "heart":
			draw_circle(o + Vector2(-5, -4), 8, k)
			draw_circle(o + Vector2(5, -4), 8, k)
			draw_colored_polygon([o + Vector2(-13, -2), o + Vector2(13, -2), o + Vector2(0, 16)], k)
			draw_circle(o + Vector2(-5, -4), 6, Color("ab1c22"))
			draw_circle(o + Vector2(5, -4), 6, Color("ab1c22"))
			draw_colored_polygon([o + Vector2(-10, -1), o + Vector2(10, -1), o + Vector2(0, 13)], Color("ab1c22"))
			_r(o.x - 8, o.y - 7, 4, 3, Color("f2664a"))
			if id == "marrow":
				for q in 3: draw_colored_polygon([o + Vector2(-7 + q * 6, -9), o + Vector2(-3 + q * 6, -9), o + Vector2(-5 + q * 6, -17 - (q % 2) * 3)], Color("ffc94a"))
		"clock":
			draw_circle(o, 14, k)
			draw_circle(o, 12, Color("14618a"))
			draw_circle(o, 9, w)
			draw_line(o, o + Vector2(0, -7), k, 2)
			draw_line(o, o + Vector2(5, 3), Color("ab1c22"), 2)

func _dead() -> void:
	var m = G.main
	var a := clampf((end_t - 0.5) * 2, 0, 1)
	if a <= 0:
		return
	var cx := size.x * 0.5
	var y := size.y * 0.30
	_r(0, y - 14, size.x, 64, Color(0.02, 0.01, 0.02, 0.85))
	Px.head(self, Vector2(cx, y - 8), "MARTYRED", 2, 2.4)
	Px.text(self, Vector2(cx, y + 62), "DEPTH %d   ITEM LEVEL %d   KILLS %d" % [m.depth, G.hero.ilv, m.kills], BONE, 1, 1)
	Px.text(self, Vector2(cx, y + 76), "BIGGEST HIT %s" % G.commas(int(m.best)), Color("ffc94a"), 1, 1)
	Px.text(self, Vector2(cx, y + 90), "TOTAL DAMAGE %s   FROM BEHIND %d%%" % [G.commas(int(m.total)), int(m.backs / maxf(m.total, 1) * 100)], DIM, 1, 1)
	if end_t > 1.2 and int(t * 2) % 2:
		Px.text(self, Vector2(cx, y + 116), "ENTER TO RISE AGAIN", Color.WHITE, 1, 1)

func _title() -> void:
	var cx := roundf(size.x * 0.5)
	var lg := Px.logo.get_size()
	for i in 6:
		_r(0, 0, size.x, 150 - i * 14, Color(0.02, 0.015, 0.03, 0.13))
	draw_texture(Px.logo, Vector2(cx - lg.x * 0.5, 34).round())
	Px.text(self, Vector2(cx, 118), "THE CITY MADE YOU HOLY. MAKE IT REGRET THAT.", BONE, 1, 1)
	var rows := [["RIGHT MOUSE", "MOVE"], ["LEFT MOUSE", "THREE-HIT COMBO"], ["Q W E R", "SKILLS, AIMED AT THE CURSOR"], ["E", "BLUE GLOW? COUNTER FROM THE FRONT"], ["V", "LAST RITES, WHEN WRATH IS FULL"], ["SPACE  F", "DASH, TWO CHARGES  /  DRINK"]]
	var y := 206.0
	cx = 168
	_frame(Rect2(cx - 150, y, 300, rows.size() * 12 + 10))
	for i in rows.size():
		Px.text(self, Vector2(cx - 60, y + 6 + i * 12), rows[i][0], Color("4a8cff") if i == 3 else Color("fb9a24"), 1, 2)
		Px.text(self, Vector2(cx - 48, y + 6 + i * 12), rows[i][1], Color("e8ebee"))
	if int(t * 2.2) % 3 < 2:
		Px.head(self, Vector2(cx, 300), "CLICK TO DESCEND", 1, 0.8)
	gal_btn = Rect2(cx - 62, 334, 124, 14)
	Px.text(self, Vector2(cx, 337), "[G] CHARACTER GALLERY", Color.WHITE if gal_btn.has_point(get_local_mouse_position()) else DIM, 1, 1)

func _gallery() -> void:
	var c: Array = G.main.CAST[G.main.gal]
	var cx := size.x * 0.5
	Px.head(self, Vector2(cx, size.y - 66), c[1], 1, 1.6)
	Px.text(self, Vector2(cx, size.y - 32), c[2], BONE, 1, 1)
	Px.text(self, Vector2(cx, 10), "ARROWS OR CLICK: NEXT    ESC: BACK    %d/%d" % [G.main.gal + 1, G.main.CAST.size()], DIM, 1, 1)
