class_name Hud
extends Control
const BONE := Look.STRONG
const DIM := Look.RUST
const INK := Pal.INK
var gal_btn := Rect2()
var ann := ["", ""]
var ann_t := 9.0
var ann_high := false
var ban := ""
var ban_t := 9.0
var intro := ["", ""]
var intro_t := 9.0
var tst := ""
var tst_t := 9.0
var end_t := 0.0
var t := 0.0
var boss_bar := Plate.Bar.new()
var tip := Tip.new()

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(Altar.new())
	add_child(boss_bar)
	add_child(tip)

## high: said in the middle of a fight, so small and up under the boss's health, clear of the floor.
func announce(a: String, b: String, high := false) -> void:
	ann = [a, b]
	ann_high = high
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

func _process(dt: float) -> void:
	var u := minf(dt / Engine.time_scale if Engine.time_scale > 0.01 else 0.016, 0.05)
	t += u
	ann_t += u
	ban_t += u
	intro_t += u
	tst_t += u
	end_t += u
	queue_redraw()

func _r(x: float, y: float, w: float, h: float, c: Color) -> void:
	draw_rect(Rect2(x, y, w, h), c)

func _draw() -> void:
	var m = G.main
	boss_bar.visible = false
	match m.state:
		0: _title()
		5: _gallery()
		_:
			_prey()
			_again()
			_bottom()
			_boss()
			_combo()
			if m.state == 3: _dead()
			if m.paused:
				Px.head(self, size * 0.5 - Vector2(0, 76), "PAUSED", 0, 1.5)
				Px.text(self, size * 0.5 + Vector2(0, -34), "LEFT CLICK: WALK THERE, OR ATTACK WHAT YOU CLICK", BONE, 1, 1)
				Px.text(self, size * 0.5 + Vector2(0, -22), "RIGHT CLICK: SWING WHERE YOU STAND   SPACE: DASH", BONE, 1, 1)
				Px.text(self, size * 0.5 + Vector2(0, -10), "Q W E R V: SKILLS   1 2 3: DRINK   G: LOOT   I: CHARACTER", BONE, 1, 1)
				Px.text(self, size * 0.5 + Vector2(0, 8), "REST THE POINTER ON A SKILL TO READ ABOUT IT", Look.HOT, 1, 1)
				Px.text(self, size * 0.5 + Vector2(0, 26), "ESC RESUME   M MUTE   F11 FULLSCREEN", BONE, 1, 1)
	_banners()
	if m.fade > 0:
		_jaws(m.fade)

## Going somewhere else: the mouth closes, and opens on the next place.
func _jaws(f: float) -> void:
	var n := 11
	var w := size.x / n
	var reach := (size.y * 0.5 + 34.0) * (1.0 - pow(1.0 - f, 1.6))
	for sd: float in [-1.0, 1.0]:
		var y := size.y * 0.5 + sd * (size.y * 0.5 - reach + 34.0)                       # where the gum ends
		var far := size.y * 0.5 + sd * (size.y * 0.5 + 20.0)
		for i in range(-1, n + 1):
			var x := (i + (0.0 if sd < 0 else 0.5)) * w
			var l := (54.0 + 14.0 * sin(i * 2.3 + sd)) * -sd
			var p := PackedVector2Array([Vector2(x + 2, y), Vector2(x + 3, y + l * 0.72), Vector2(x + w * 0.30, y + l), Vector2(x + w * 0.70, y + l * 0.97), Vector2(x + w - 3, y + l * 0.70), Vector2(x + w - 2, y)])
			draw_colored_polygon(p, Pal.BONE if i % 4 else Pal.YEL)
			p.append(p[0])
			draw_polyline(p, INK, 3.0, true)
			draw_line(Vector2(x + w * 0.66, y), Vector2(x + w * 0.62, y + l * 0.45), INK, 1.4, true)
		draw_rect(Rect2(-10, minf(y, far), size.x + 20, absf(far - y)), INK)
		draw_rect(Rect2(-10, y - 5.0 if sd < 0 else y, size.x + 20, 5.0), Pal.PULP)

## A circle lying on the ground, r metres wide. part: how much of each quarter is drawn.
func _hoop(p: Vector3, r: float, c: Color, w := 2.0, part := 1.0) -> void:
	draw_set_transform(G.cam.unproject_position(G.flat(p)), 0.0, Vector2(1.0, sin(-G.cam.rotation.x)))
	var h := PI * 0.25 * part
	for pass_ in 2:
		for i in 4:
			var a := i * PI * 0.5 + PI * 0.25
			var e := h + (0.04 if pass_ == 0 and part < 1.0 else 0.0)
			draw_arc(Vector2.ZERO, r * size.y / G.cam.size, a - e, a + e, 12, INK if pass_ == 0 else c, w + 2.2 if pass_ == 0 else w, true)
	draw_set_transform(Vector2.ZERO)

## Four short arcs at the feet of the foe under the pointer, thicker round the one he is after.
func _prey() -> void:
	if G.main.state != 1:
		return
	for e in [G.main.over, G.main.prey]:
		if not is_instance_valid(e) or e.dead or e == G.main.over and e == G.main.prey:
			continue
		_hoop(e.position, e.radius + 0.28, BONE if e != G.main.prey else Pal.YEL, 1.4 if e != G.main.prey else 2.2, 0.38)
	var p = G.main.prey
	if is_instance_valid(p) and p == G.main.over and not p.dead:
		_hoop(p.position, p.radius + 0.28, Pal.YEL, 2.2, 0.38)

## What can be pressed again: its key over his head, how long is left, and for the timed ones two rings that have to meet.
func _again() -> void:
	var h: Hero = G.hero
	if h == null or h.dead or G.main.state != 1:
		return
	var n := h.again.size()
	var i := 0
	for k: String in h.again:
		var g: Dictionary = h.again[k]
		var ripe := h.ripe(k)
		var at: Vector3 = h.position if g.where == Vector3.INF else g.where
		if g.at >= 0 and g.t <= g.at + g.tol:
			var small := 1.25
			_hoop(at, small, Color.WHITE if ripe else Pal.YEL, 3.2 if ripe else 2.0)
			_hoop(at, small + 3.4 * maxf(0.0, 1.0 - g.t / g.at), Color.WHITE if ripe else Pal.CREAM, 3.2 if ripe else 1.6)
		var p: Vector2 = G.cam.unproject_position(h.position + Vector3(0, 2.75, 0)) + Vector2((i - (n - 1) * 0.5) * 24.0, 0)
		var s := 8.5 + (3.0 if ripe else 0.0)
		var r := Rect2(p - Vector2(s, s), Vector2(s, s) * 2)
		if ripe:
			for q in 12:
				var o := Vector2.from_angle(TAU * q / 12.0 + 0.2)
				draw_line(p + o * (s + 5), p + o * (s + 10 + 3 * (q % 2)), INK, 4.0, true)
				draw_line(p + o * (s + 5), p + o * (s + 10 + 3 * (q % 2)), Pal.YEL, 2.0, true)
		Plate.card(self, r, Pal.YEL if ripe else Color("1c1016"), Pal.CREAM if ripe else Pal.YEL, 1.6, 4.0)
		Px.head(self, p - Vector2(0, 10 if not ripe else 12), k, 0, 0.8 if not ripe else 1.0)
		var left := clampf(1.0 - g.t / g.end, 0, 1)
		_r(p.x - 9, p.y + s + 3, 18, 4, INK)
		_r(p.x - 8, p.y + s + 4, 16 * left, 2, Pal.YEL)
		i += 1

func _bottom() -> void:
	var h: Hero = G.hero
	# item level block
	Px.text(self, Vector2(8, size.y - 32), "ITEM LEVEL", BONE)
	Px.head(self, Vector2(6, size.y - 24), str(h.ilv), 1, 1.0, 0)
	Px.text(self, Vector2(8, size.y - 44), "ATK %s" % G.commas(int(h.atk)), BONE)
	for i in h.gear.size():
		var g: Dictionary = h.gear[i]
		var o := Vector2(12 + i * 9, size.y - 51)
		draw_circle(o, 3.6, INK, true, -1, true)
		draw_circle(o, 2.6, G.main.RAR[g.r][1], true, -1, true)
	Px.text(self, Vector2(size.x - 8, 6), "DEPTH %d" % G.main.depth, BONE, 1, 2)
	Px.text(self, Vector2(size.x - 8, 16), G.main.ROOMS[G.main.room_i].name, BONE, 1, 2)
	Px.text(self, Vector2(6, 6), "%d FPS" % Engine.get_frames_per_second(), Color(Look.DIM, 0.8))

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
		var ramps := ["efe3c6", "d9a53a", "a8513c", "86607e", "71754a"]
		var r := Rect2(x, 22, w, 10)
		var u: Color = Color(ramps[(lay + 4) % 5]).darkened(0.45) if lay > 1 else INK
		boss_bar.visible = true
		boss_bar.fit(r)
		boss_bar.pour(f, clampf(e.hp_lag / per - (lay - 1), 0, 1), Color(ramps[lay % 5]), u)
		Px.text(self, Vector2(size.x * 0.5, 7), G.main.BOSS[e.kind][0], BONE, 1.25, 1)
		Px.head(self, Vector2(x + w + 14, 17), "X%d" % lay, 0, 0.8, 0)
		Px.text(self, Vector2(size.x * 0.5, 25), G.commas(int(hp)), Pal.CREAM, 1, 1)
		var s := Rect2(x + 40, 40.5, w - 80, 3)
		_r(s.position.x - 1.5, s.position.y - 1.5, s.size.x + 3, 6, INK)
		if e.broken > 0:
			_r(s.position.x, s.position.y, s.size.x * minf(1.0, e.broken / 6.0), 3, Pal.CREAM if int(t * 12) % 2 else Pal.YEL)
			Px.text(self, Vector2(size.x * 0.5, 48), "STAGGERED  DAMAGE UP", Look.HOT, 1, 1)
		else:
			_r(s.position.x, s.position.y, s.size.x * (1.0 - e.stag / e.stag_max), 3, Pal.YEL)
			if e.check >= 0:
				Px.head(self, Vector2(size.x * 0.5, 50), "%.1f" % e.check, 2 if e.check < 4 else 1, 1.4)
			elif e.blue:
				Px.text(self, Vector2(size.x * 0.5, 48), "COUNTER NOW", Color("8fe0ff") if int(t * 14) % 2 else Color.WHITE, 1, 1)
			elif e is Heart and e.veins.size():
				Px.text(self, Vector2(size.x * 0.5, 48), "ARTERIES HOLDING: %d   DAMAGE -%d%%" % [e.veins.size(), roundi((1.0 - e.soak()) * 100)], Look.HOT, 1, 1)

func _combo() -> void:
	var m = G.main
	if m.combo < 5 or m.state != 1:
		return
	var p := Vector2(size.x - 14, 96)
	Px.head(self, p, str(m.combo), 1, 1.8, 2)
	Px.text(self, p + Vector2(0, 38), "HITS", BONE, 1, 2)
	_r(p.x - 51, p.y + 48, 52, 4, INK)
	_r(p.x - 50, p.y + 49, 50 * clampf(m.combo_t / 2.2, 0, 1), 2, Pal.BLOOD)

func _banners() -> void:
	var cx := size.x * 0.5
	if ann_t < 2.8:
		var a := clampf(minf(ann_t * 4, (2.8 - ann_t) * 4), 0, 1)
		var y := size.y * 0.28 if not ann_high else 68.0
		var k := 1.45 if not ann_high else 0.85
		var low := 44.0 if not ann_high else 28.0
		var w := maxf(Ink.width(ann[0], 13.5 * k), Ink.width(ann[1], 6.4)) * 0.5 + (34 if not ann_high else 16)
		if a > 0.3 and ann_t < 2.62:
			Plate.strip(self, cx - w * a, cx + w * a, y - 10 if not ann_high else y - 5, y + low, not ann_high)
		if a > 0.9:
			Px.head(self, Vector2(cx, y - 8), ann[0], 0, k)
			Px.text(self, Vector2(cx, y + low - 14), ann[1], Color("ffe28a"), 1, 1)
	if intro_t < 2.6 and intro_t > 0.3:
		var y := size.y * 0.58
		var k := clampf((intro_t - 0.3) * 6, 0, 1)
		Plate.strip(self, cx - 230 * k, cx + 230 * k, y - 10, y + 62)
		Px.head(self, Vector2(cx, y - 6), intro[0], 0, 2.2 * DamageNumbers.slam(intro_t - 0.3, 1.8))
		Px.text(self, Vector2(cx, y + 48), intro[1], Color("ffe28a"), 1, 1)
	if tst_t < 2.2:
		Px.text(self, Vector2(cx, size.y - 84), tst, Look.GOOD, 1, 1)
	if ban_t < 1.3:
		# one stroke of a wide brush, and the words left out of it
		var k := 1.0 - pow(1.0 - clampf(ban_t / 0.18, 0, 1), 3.0)
		var out := clampf((ban_t - 1.0) / 0.3, 0, 1)
		var x := lerpf(-size.x, 0, k) + out * size.x * 1.4
		var y := size.y * 0.60
		for b: Array in [[-12.0, 62.0, 0.0], [-20.0, -15.0, 60.0], [66.0, 72.0, 110.0], [-2.0, 40.0, 150.0]]:
			var p := PackedVector2Array()
			for i in 9:
				p.append(Vector2(x - 40 + b[2] + i * (size.x - 40) / 8.0, y + 24 - i * 7.0 + b[0] + sin(i * 2.7 + b[0]) * 2.0))
			for i in range(8, -1, -1):
				p.append(Vector2(x - 40 + b[2] + i * (size.x - 40) / 8.0 + sin(i * 4.1) * 8.0, y + 24 - i * 7.0 + b[1] + sin(i * 1.9 + b[1]) * 2.0))
			draw_colored_polygon(p, INK)
		Px.head(self, Vector2(cx + x + ban_t * 20, y - 2), ban, 0, 2.8)

func _dead() -> void:
	var m = G.main
	var a := clampf((end_t - 0.5) * 2, 0, 1)
	if a <= 0:
		return
	var cx := size.x * 0.5
	var y := size.y * 0.26
	Plate.card(self, Rect2(cx - 150, y - 20, 300, 166), Color("140b10"), Pal.PLASTER, 2.4, 14.0)
	_r(cx - 70, y + 42.5, 140, 1.4, Pal.BLOOD)
	Px.head(self, Vector2(cx, y - 8), "BURIED", 0, 2.6)
	Px.text(self, Vector2(cx, y + 44), "THE HOLE WAS ALREADY DUG. YOU DUG IT.", BONE, 1, 1)
	Px.text(self, Vector2(cx, y + 62), "DEPTH %d   ITEM LEVEL %d   KILLS %d" % [m.depth, G.hero.ilv, m.kills], BONE, 1, 1)
	Px.text(self, Vector2(cx, y + 76), "BIGGEST HIT %s" % G.commas(int(m.best)), Look.HOT, 1, 1)
	Px.text(self, Vector2(cx, y + 90), "TOTAL DAMAGE %s   FROM BEHIND %d%%" % [G.commas(int(m.total)), int(m.backs / maxf(m.total, 1) * 100)], BONE, 1, 1)
	if end_t > 1.2 and int(t * 2) % 2:
		Px.text(self, Vector2(cx, y + 116), "CLICK TO CLIMB OUT", Look.STRONG, 1.2, 1)

func _title() -> void:
	var cx := 160.0
	_logo(Vector2(cx, 14))
	Px.text(self, Vector2(cx, 134), "YOU DIG GRAVES. THIS ONE IS FOR A GOD.", BONE, 1.15, 1)
	var rows := [["LEFT CLICK", "WALK THERE. ON A FOE: ATTACK"], ["RIGHT CLICK", "SWING WHERE YOU STAND"], ["Q W E R", "SKILLS. PRESS AGAIN FOR MORE"], ["E", "ALL BLUE? COUNTER FROM THE FRONT"], ["V", "LAST RITES, WHEN WRATH IS FULL"], ["SPACE", "DASH, TWO CHARGES"], ["1  2  3", "DRINK"], ["G  I", "PICK UP LOOT  /  CHARACTER"]]
	var y := 154.0
	Plate.card(self, Rect2(cx - 142, y, 284, rows.size() * 13 + 14), Color("140b10"), Pal.PLASTER, 1.6, 8.0)
	for i in rows.size():
		if i % 2 == 0:
			_r(cx - 137, y + 5 + i * 13, 274, 12, Color("23161a"))
		Px.text(self, Vector2(cx - 58, y + 7 + i * 13), rows[i][0], Color("8fe0ff") if i == 3 else Look.HOT, 1, 2)
		Px.text(self, Vector2(cx - 46, y + 7 + i * 13), rows[i][1], BONE)
	var go := Rect2(cx - 92, 281, 184, 30)
	Plate.card(self, go, Color("e8402c") if int(t * 1.6) % 2 else Pal.BLOOD, Pal.CREAM, 2.0, 7.0, 3.0)
	Px.head(self, Vector2(cx, 286), "CLICK TO DIG", 0, 1.05)
	gal_btn = Rect2(cx - 62, 326, 124, 14)
	Px.text(self, Vector2(cx, 329), "[G] WHO IS WHO", Look.HOT if gal_btn.has_point(get_local_mouse_position()) else BONE, 1, 1)

## The name: cut out of the dark, with a red rule under it.
func _logo(p: Vector2) -> void:
	p += Vector2(2, 28)
	for i in 7:
		Ink.text(self, p + Vector2(0.5 * i, 0.9 * i), "MARROW", 57.0, INK, 1, INK)
	Ink.text(self, p, "MARROW", 57.0, Color("fff8e6"), 1, INK, Color("dcc794"))
	var w := Ink.width("MARROW", 57.0) * 0.5
	draw_colored_polygon(PackedVector2Array([p + Vector2(-w, 74), p + Vector2(0, 72.8), p + Vector2(w, 74), p + Vector2(0, 77.0)]), Pal.BLOOD)

func _gallery() -> void:
	var c: Array = G.main.CAST[G.main.gal]
	var cx := size.x * 0.5
	Px.head(self, Vector2(cx, size.y - 66), c[1], 1, 1.6)
	Px.text(self, Vector2(cx, size.y - 32), c[2], BONE, 1.1, 1)
	Px.text(self, Vector2(cx, 10), "CLICK: NEXT    RIGHT CLICK: BACK ONE    ESC: LEAVE    %d/%d" % [G.main.gal + 1, G.main.CAST.size()], BONE, 1, 1)
