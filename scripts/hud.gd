class_name Hud
extends Control
const BONE := Look.STRONG
const DIM := Look.RUST
const INK := Pal.INK
var btns := {}               # what can be clicked on the title and the pause screen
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
var altar := Altar.new()
var lift := Lift.new()
var badge := Rect2()        # the button that opens the skill tree
var badge2 := Rect2()       # and the one that opens THE FORM

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(altar)
	add_child(boss_bar)
	add_child(tip)
	add_child(lift)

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
		6: _tale()
		_:
			_prey()
			_cast()
			_bottom()
			_boss()
			if m.state == 3: _dead()
			if m.paused:
				_pause()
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

## BREAKING GROUND, held: a bar over the skills, filling up toward the mark. It stays a moment to show where he let go.
func _cast() -> void:
	var h: Hero = G.hero
	if h == null or G.main.state != 1 or h.dead or h.dig < 0 and h.dug[2] > 0.7:
		return
	var s: Dictionary = h.sk.F
	var held := h.dig >= 0
	var v: float = h.dig if held else h.dug[0]
	if not held and h.dug[1] == "":
		return
	var ripe: bool = h.ripe() if held else h.dug[1] == "good"
	var w := 190.0
	var r := Rect2(size.x * 0.5 - w * 0.5, size.y - Altar.SIZE.y - 24, w, 12)
	if not held and h.dug[1] == "good": # it bursts
		var k: float = h.dug[2] / 0.7
		for q in 16:
			var o := Vector2(cos(TAU * q / 16.0) * 1.9, sin(TAU * q / 16.0))
			var c := Vector2(r.position.x + w * s.at / s.full, r.get_center().y)
			draw_line(c + o * (12 + 30 * k), c + o * (22 + 44 * k), INK, 5.0 * (1.0 - k) + 1.5, true)
			draw_line(c + o * (12 + 30 * k), c + o * (22 + 44 * k), Pal.YEL, 3.0 * (1.0 - k) + 0.5, true)
	Plate.card(self, r.grow(2.5), Color("1c1016"), Pal.CREAM if ripe else Pal.PLASTER, 1.8, 4.0, 2.0)
	var a: float = r.position.x + w * (s.at - s.tol) / s.full
	var b: float = r.position.x + w * (s.at + s.tol) / s.full
	_r(a, r.position.y, b - a, r.size.y, Pal.YEL if not ripe else Color.WHITE)
	Plate.hatch(self, Rect2(b, r.position.y, r.end.x - b, r.size.y), Pal.BLOOD, 3.4)
	var x := r.position.x + w * clampf(v / s.full, 0, 1)
	_r(r.position.x, r.position.y, minf(x, a) - r.position.x, r.size.y, Pal.CREAM if v < s.at + s.tol else Pal.STONEC)
	if x > b:
		_r(b, r.position.y, x - b, r.size.y, Pal.BLOOD)
	for q: float in [a, b]:
		_r(q - 0.8, r.position.y, 1.6, r.size.y, INK)
	_r(x - 2.2, r.position.y - 3.5, 4.4, r.size.y + 7, INK) # where it is now
	_r(x - 1.1, r.position.y - 2.5, 2.2, r.size.y + 5, Color.WHITE)
	var m := Vector2((a + b) * 0.5, r.position.y - 5.0)
	for q: Array in [[INK, 1.8], [Pal.YEL if not ripe else Color.WHITE, 0.0]]:
		draw_colored_polygon(PackedVector2Array([m + Vector2(-5 - q[1], -6 - q[1]), m + Vector2(5 + q[1], -6 - q[1]), m + Vector2(0, 1.5 + q[1])]), q[0])
	var say := "HOLD" if held and v < s.at - s.tol else ("NOW" if ripe and held else "")
	if not held:
		say = {"good": "", "soon": "TOO SOON", "late": "TOO LATE"}[h.dug[1]]
	if say == "NOW":
		Px.head(self, m + Vector2(0, -26), say, 0, 1.25)
	elif say != "":
		Px.text(self, m + Vector2(0, -17), say, BONE if held else Look.BAD, 1, 1)
	Px.text(self, Vector2(r.position.x, r.position.y - 13), s.name, BONE)
	if held and h.dig_down: # how far the ground will go
		_hoop(h.position, s.end_wide, Color.WHITE if ripe else Pal.CREAM, 2.6 if ripe else 1.3, 1.0 if ripe else 0.6)

func _bottom() -> void:
	var h: Hero = G.hero
	if G.gear:
		_worn(h)
	elif G.main.lesson == null or G.main.lesson.last():
		_badge()
		_badge2()
	else:
		badge = Rect2()
		badge2 = Rect2()
	Px.text(self, Vector2(size.x - 8, 6), G.main.place(), BONE, 1, 2)
	if G.gear:
		Px.text(self, Vector2(size.x - 8, 16), "DEPTH %d" % G.main.depth, BONE, 1, 2)
		return _fps()
	var m = G.main
	if G.shop.open or G.delve.open: # they say it themselves
		return _fps()
	if m.town:
		Px.text(self, Vector2(size.x - 8, 18), "%s GOLD" % G.commas(G.bag.count("gold")), Look.HOT, 1, 2)
	elif m.lesson == null and m.room_i >= m.LEVELS[-1]:
		Px.text(self, Vector2(size.x - 8, 18), "MYTHIC %d" % m.mythic, Look.HOT, 1, 2)
	var y := 30.0
	for id: String in G.bag.pack if m.town else G.bag.using: # what he bought: still in the bag, or at work
		Px.text(self, Vector2(size.x - 24, y + 3), Items.defs[id].name, BONE, 1, 2)
		Look.icon(self, Rect2(size.x - 22, y, 14, 14), id, Pal.BONE if id == "wishbone" else Pal.YEL)
		y += 15
	_fps()

func _fps() -> void:
	Px.text(self, Vector2(6, 6), "%d FPS" % Engine.get_frames_per_second(), Color(Look.DIM, 0.8))

## The way to the skill tree: click it, or press its key. It asks for attention as long as there are points to spend.
func _badge() -> void:
	badge = Rect2(6, size.y - 27, 92, 20)
	var over := badge.has_point(G.main.pointer())
	var n := Bones.left()
	Plate.card(self, badge, Look.LIT if over else Color("1c1016"), Pal.YEL if over or n and int(t * 1.6) % 2 else Pal.PLASTER, 1.4, 4.0, 1.5)
	Look.text(self, badge.position + Vector2(8, 6), "SKILL TREE", Look.STRONG)
	KeyScreen.cap(self, Vector2(badge.end.x - 3, badge.get_center().y), Keys.short("bag"), 2)
	if n:
		Look.text(self, badge.position + Vector2(1, -12), "%d %s TO SPEND" % [n, "POINT" if n == 1 else "POINTS"], Look.HOT)

## Before the first chest he has never heard of it.
func knows_form() -> bool:
	return not G.gear and G.main.state == G.main.St.PLAY and G.main.lesson == null and (G.bag.home or G.bag.count("gold") > 0 or G.bag.count(Items.SALT) > 0 or G.bag.weapon_plus() > 0)

## The way to THE FORM, above the other one. It asks for attention while there is a try to spend.
func _badge2() -> void:
	badge2 = Rect2()
	if not knows_form():
		return
	badge2 = Rect2(6, size.y - 65, 92, 20)
	var over := badge2.has_point(G.main.pointer())
	var n: int = G.bag.count(Items.SALT) if G.bag.weapon_plus() < Items.MAX_PLUS else 0
	Plate.card(self, badge2, Look.LIT if over else Color("1c1016"), Pal.YEL if over or n and int(t * 1.6) % 2 else Pal.PLASTER, 1.4, 4.0, 1.5)
	Look.text(self, badge2.position + Vector2(8, 6), "HAMMER +%d" % G.form.told(), Look.STRONG)
	KeyScreen.cap(self, Vector2(badge2.end.x - 3, badge2.get_center().y), Keys.short("form"), 2)
	if n:
		Look.text(self, badge2.position + Vector2(1, -12), "%d %s TO SIGN" % [n, "FORM" if n == 1 else "FORMS"], Look.HOT)

## With items on: how good the gear is.
func _worn(h: Hero) -> void:
	Px.text(self, Vector2(8, size.y - 32), "ITEM LEVEL", BONE)
	Px.head(self, Vector2(6, size.y - 24), str(h.ilv), 1, 1.0, 0)
	Px.text(self, Vector2(8, size.y - 44), "ATK %s" % G.commas(int(h.atk)), BONE)
	for i in h.gear.size():
		var g: Dictionary = h.gear[i]
		var o := Vector2(12 + i * 9, size.y - 51)
		draw_circle(o, 3.6, INK, true, -1, true)
		draw_circle(o, 2.6, G.main.RAR[g.r][1], true, -1, true)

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
		Px.text(self, Vector2(cx, size.y - 112), tst, Look.GOOD, 1, 1)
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
	if not G.gear:
		Px.text(self, Vector2(cx, y + 104), "THE CHEST OF MYTHIC %d STAYS DOWN THERE" % m.mythic if m.back() == m.TOWN else "THE CHEST STAYS WHERE IT IS", Look.BAD, 1, 1)
	Px.text(self, Vector2(cx, y + 62), ("DEPTH %d   ITEM LEVEL %d   " % [m.depth, G.hero.ilv] if G.gear else "") + "KILLS %d" % m.kills, BONE, 1, 1)
	Px.text(self, Vector2(cx, y + 76), "BIGGEST HIT %s" % G.commas(int(m.best)), Look.HOT, 1, 1)
	Px.text(self, Vector2(cx, y + 90), "TOTAL DAMAGE %s   FROM BEHIND %d%%" % [G.commas(int(m.total)), int(m.backs / maxf(m.total, 1) * 100)], BONE, 1, 1)
	if end_t > 1.2 and int(t * 2) % 2:
		Px.text(self, Vector2(cx, y + 122), "CLICK TO CLIMB OUT" if G.gear or m.back() != m.TOWN else "CLICK TO CLIMB BACK TO TOWN", Look.STRONG, 1.2, 1)

## ENTER GAME. Nothing on it but the picture, the name and what can be clicked.
func _title() -> void:
	var cx := 160.0
	_logo(Vector2(cx, 60))
	Px.text(self, Vector2(cx, 184), "YOU DIG GRAVES. THIS ONE IS FOR A GOD.", Look.STRONG, 1.15, 1)
	var over := button_at(get_local_mouse_position())
	var pop := 3.0 if over == "enter" else 0.0
	btns = {"enter": Rect2(cx - 100, 214, 200, 38), "keys": Rect2(cx - 100, 264, 96, 18), "who": Rect2(cx + 4, 264, 96, 18)}
	Plate.card(self, btns.enter.grow(pop), Color("e8402c") if over == "enter" or int(t * 1.6) % 2 else Pal.BLOOD, Pal.CREAM, 2.2, 8.0, 3.0)
	Px.head(self, Vector2(cx, 220), "ENTER GAME", 0, 1.45)
	Look.button(self, btns.keys, "KEYS", true, over == "keys")
	Look.button(self, btns.who, "WHO IS WHO", true, over == "who")
	if G.bag.home and not G.gear: # ENTER GAME starts him in town
		btns["again"] = Rect2(cx - 100, 288, 200, 18)
		Look.button(self, btns.again, "FROM THE BEGINNING", true, over == "again")

## The opening: black above and below, and one line at a time.
func _tale() -> void:
	var tale: Tale = G.main.tale
	if tale == null:
		return
	var b := 40.0
	for q: Array in [[0.0, b, b + 1.0, 1.0], [size.y - b, size.y, size.y - b - 1.0, -1.0]]:
		_r(0, q[0], size.x, b, INK)
		for i in 22: # torn, not cut
			var x := size.x * i / 21.0
			draw_colored_polygon(PackedVector2Array([Vector2(x - 17, q[2] - q[3]), Vector2(x + 17, q[2] - q[3]), Vector2(x + 5.0 * sin(i * 2.7), q[2] + q[3] * (3.0 + 3.0 * absf(sin(i * 1.9))))]), INK)
	var s := tale.words()
	Px.head(self, Vector2(size.x * 0.5, size.y - 31), s.left(int(maxf(0.0, tale.t - 0.25) * 34.0)), 0, 1.2)
	Px.text(self, Vector2(size.x - 10, 14), "CLICK TO SKIP", Look.DIM, 1, 2)
	if tale.logo >= 0:
		_logo(Vector2(size.x * 0.5, 50 - 26.0 * maxf(0.0, 1.0 - tale.logo * 9.0)))

## Which of the buttons on this screen lies here.
func button_at(p: Vector2) -> String:
	for k: String in btns:
		if btns[k].has_point(p):
			return k
	return ""

func _pause() -> void:
	var c := size * 0.5
	Px.head(self, c - Vector2(0, 100), "PAUSED", 0, 1.5)
	var l := [["go", "WALK, OR ATTACK WHAT YOU POINT AT"], ["swing", "SWING WHERE YOU STAND"], ["dash", "DASH"], ["loot", "PICK UP LOOT"], ["bag", Keys.label("bag")]].filter(func(q): return q[0] in Keys.shown())
	for i in l.size():
		var y := c.y - 62 + i * 15.0
		KeyScreen.cap(self, Vector2(c.x - 24, y + 4), Keys.called(l[i][0]), 2)
		Px.text(self, Vector2(c.x - 14, y), l[i][1], BONE)
	Px.text(self, c + Vector2(0, 18), "REST THE POINTER ON A SKILL TO READ ABOUT IT", Look.HOT, 1, 1)
	btns = {"on": Rect2(c.x - 156, c.y + 36, 100, 20), "tree": Rect2(c.x - 50, c.y + 36, 100, 20), "keys": Rect2(c.x + 56, c.y + 36, 100, 20)}
	var over := button_at(get_local_mouse_position())
	Look.button(self, btns.on, "GO ON", true, over == "on")
	Look.button(self, btns.tree, "SKILL TREE", true, over == "tree")
	Look.button(self, btns.keys, "KEYS", true, over == "keys")
	Px.text(self, c + Vector2(0, 66), "ESC GO ON   %s SOUND   %s FULL SCREEN" % [Keys.called("mute"), Keys.called("full")], BONE, 1, 1)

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
