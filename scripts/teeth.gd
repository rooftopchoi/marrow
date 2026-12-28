class_name TeethScreen
extends Control
## The skill tree: the mouth of the dead god, wide open. Every point is a gold filling in a rotten tooth, so a build is a smile.
## The four corners of the mouth are damage, utility, defence and survival. Front teeth are easy to reach, the big ones at the back come last.
## Rules and numbers are in bones.gd. The game stands still while this is open. Drawn on 640 by 360, in the middle of the screen.
const UP := [[23.0, 42.0, 62.0], [67.0, 42.0, 58.0], [110.0, 40.0, 50.0], [151.0, 37.0, 45.0], [190.0, 34.0, 40.0]]   # from the middle outwards: how far, how wide, how long
const LOW := [[84.0, 40.0, 42.0], [128.0, 41.0, 46.0], [170.0, 38.0, 42.0]]
const SIDE := {"dmg": [-1.0, true], "use": [1.0, true], "def": [-1.0, false], "life": [1.0, false]}                    # left or right, upper or lower jaw
const GUM := Color("8f3c3a")
const GUM2 := Color("6b2a2b")
const SHUT := 44.0           # how far the lower jaw has to come up to close
const OPEN := 0.30           # seconds the mouth takes to open
const FILL := 0.26           # and a filling to run in
var open := false
var hot := ""                # the tooth, or the button, under the pointer
var t := 0.0
var us := 0
var note := ""
var note_t := 0.0
var gape := 0.0              # seconds since the mouth began to open
var bite := 9.0              # seconds since it last bit down on something
var fresh := {}              # tooth: seconds since it was filled
var gone := {}               # tooth: seconds since the filling was pulled
var btns := {}
var teeth := {}              # id: {p, up, k, w, hole, shape, dark, shine, crack}, worked out once
var order: Array = []        # back to front
var faces := {}              # tooth: the icon of its skill
var mirror := Vector2.ZERO
var head: Control            # what never changes is drawn once: the skull and its upper gum,
var jaw: Control             # and the lower jaw, which moves as one piece

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	head = _plate(_head)
	jaw = _plate(_jaw)
	for kind_: String in SIDE:
		var at_ := ""
		for k in 9:
			var next: Array = Bones.LIST.keys().filter(func(id): return Bones.LIST[id].kind == kind_ and Bones.LIST[id].on == at_)
			if next.is_empty():
				break
			at_ = next[0]
			_tooth(at_, k)
	order = teeth.keys()
	order.sort_custom(func(a, b): return teeth[a].k > teeth[b].k)
	for id: String in teeth:
		if Bones.skill(id) == "":
			continue
		var f := ColorRect.new()
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/held.gdshader")
		m.set_shader_parameter("what", Keys.SKILLS.find(Bones.skill(id)))
		m.set_shader_parameter("bare", 1.0)
		f.material = m
		f.size = Vector2(36, 36) * (0.92 if teeth[id].k > 2 else 1.05)
		f.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(f)
		faces[id] = f
	close()

func _plate(f: Callable) -> Control:
	var c := Control.new()
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c.show_behind_parent = true
	c.draw.connect(f)
	add_child(c)
	return c

## One tooth, drawn round its own middle, which is where the hole is.
func _tooth(id: String, k: int) -> void:
	var s: Array = SIDE[Bones.LIST[id].kind]
	var up: bool = s[1]
	var d: Array = UP[k] if up else LOW[k]
	var x: float = 320.0 + s[0] * d[0]
	var u: float = d[0] / 200.0
	var gum := 112.0 - 30.0 * u * u if up else 262.0 - 36.0 * u * u
	var q := 1.0 if up else -1.0                       # which way it grows
	var a: float = -q * d[2] * 0.52                          # the gum, seen from the hole
	var b: float = q * d[2] * 0.48                           # and the edge that bites
	var w: float = d[1] * 0.5
	var p := PackedVector2Array([Vector2(-w * 0.78, a), Vector2(w * 0.78, a), Vector2(w, a + q * d[2] * 0.45)])
	if k > 1: # a molar has cusps
		p.append_array([Vector2(w * 0.9, b - q * 5), Vector2(w * 0.45, b + q * 2), Vector2(0, b - q * 4), Vector2(-w * 0.45, b + q * 2), Vector2(-w * 0.9, b - q * 5)])
	else:
		p.append_array([Vector2(w * 0.95, b - q * 3), Vector2(w * 0.8, b), Vector2(-w * 0.8, b), Vector2(-w * 0.95, b - q * 3)])
	p.append(Vector2(-w, a + q * d[2] * 0.45))
	var lit := PackedVector2Array()
	for v in p:
		lit.append(v + Vector2(-6, -5 if up else 5))
	teeth[id] = {p = Vector2(x, gum + q * d[2] * 0.52), up = up, k = k, w = d[1], hole = _lump(Vector2.ZERO, Vector2.ONE * d[1] * 0.35, k + x, 12, 0.24), shape = p, dark = _parts(Geometry2D.clip_polygons(p, lit)),
		shine = PackedVector2Array([Vector2(-w * 0.66, a + q * 9), Vector2(-w * 0.40, a + q * 9), Vector2(-w * 0.52, a + q * 23), Vector2(-w * 0.76, a + q * 21)]),
		crack = PackedVector2Array([Vector2(w * 0.55, a + q * 3), Vector2(w * 0.32, a + q * 9), Vector2(w * 0.58, a + q * 14), Vector2(w * 0.40, a + q * 19)])}

func show_up() -> void:
	open = true
	visible = true
	mouse_filter = MOUSE_FILTER_STOP
	note_t = 0.0
	hot = ""
	gape = 0.0
	bite = 9.0
	fresh = {}
	gone = {}
	mirror = _corner() + Vector2(660, 380)
	G.sfx.play("clang", -14.0)

func close() -> void:
	open = false
	visible = false
	mouse_filter = MOUSE_FILTER_IGNORE

func _process(_dt: float) -> void: # the game is stopped while this is open, so use the wall clock
	var now := Time.get_ticks_usec()
	var d := minf((now - us) * 1e-6, 0.1)
	us = now
	if not open:
		return
	t += d
	gape += d
	bite += d
	note_t = maxf(0.0, note_t - d)
	for q: Dictionary in [fresh, gone]:
		for k: String in q.keys():
			q[k] += d
	hot = at(G.main.pointer())
	jaw.position.y = _low()
	if teeth.has(hot):
		mirror = mirror.lerp(_place(hot), 1.0 - exp(-d * 26.0))
	else:
		mirror = mirror.lerp(_corner() + Vector2(700, 420), 1.0 - exp(-d * 7.0))
	for id: String in faces:
		faces[id].position = _place(id) - faces[id].size * 0.5
		var c := _ink(id)
		faces[id].material.set_shader_parameter("tint", Vector3(c.r, c.g, c.b))
	queue_redraw()

func _gui_input(ev: InputEvent) -> void:
	if not ev is InputEventMouseButton:
		return
	accept_event()
	if not ev.pressed or not ev.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		return
	var k := at(ev.position)
	if k == "close":
		close()
		G.sfx.play("ui", -10.0)
	elif k == "reset":
		if Bones.lit.size():
			for id: String in Bones.lit:
				gone[id] = 0.0
			fresh = {}
			Bones.reset()
			_changed("ALL PULLED. RINSE. TEN FILLINGS AGAIN")
			G.sfx.play("break", -8.0)
	elif Bones.LIST.has(k):
		if ev.button_index == MOUSE_BUTTON_LEFT:
			_learn(k)
		else:
			_forget(k)

func _learn(k: String) -> void:
	if Bones.learn(k):
		fresh[k] = 0.0
		gone.erase(k)
		bite = 0.0
		_changed("")
		G.sfx.play("clang", -8.0)
		G.sfx.play("level", -6.0)
		return
	if Bones.has(k):
		_say("THIS ONE IS GOLD. RIGHT CLICK PULLS IT")
	elif not Bones.open(k):
		_say("FILL %s FIRST" % Bones.LIST[Bones.LIST[k].on].name)
	else:
		_say("NO GOLD LEFT. RIGHT CLICK A TOOTH TO GET SOME BACK")
	G.sfx.play("deny", -8.0)

func _forget(k: String) -> void:
	if Bones.forget(k):
		gone[k] = 0.0
		fresh.erase(k)
		_changed("")
		G.sfx.play("ui", -6.0)
	elif Bones.has(k):
		_say("PULL %s FIRST" % Bones.LIST[Bones.holds(k)[0]].name)
		G.sfx.play("deny", -8.0)

func _say(s: String) -> void:
	note = s
	note_t = 3.0

## He keeps the same share of his health, so filling and pulling heals nobody.
func _changed(s: String) -> void:
	if s != "":
		_say(s)
	else:
		note_t = 0.0
	var h: Hero = G.hero
	var part := h.hp / h.max_hp
	h.recalc()
	h.hp = h.max_hp * part
	h.hp_lag = h.hp

# ------------------------------------------------------------------ where things are
func _corner() -> Vector2:
	return Vector2(size.x * 0.5 - 320, size.y * 0.5 - 180)

func spot(id: String) -> Vector2:
	return _corner() + teeth[id].p

## The same, while the jaw is on its way.
func _place(id: String) -> Vector2:
	return spot(id) + Vector2(0, 0.0 if teeth[id].up else _low())

## How far the lower jaw stands from where it rests: it opens, and it bites down on every new filling.
func _low() -> float:
	var u := clampf(gape / OPEN, 0.0, 1.0)
	var y := -SHUT * pow(1.0 - u, 2.0) + (5.0 * exp(-12.0 * (gape - OPEN)) * sin(30.0 * (gape - OPEN)) if gape > OPEN else 0.0)
	return roundf(y - 9.0 * exp(-11.0 * bite) * absf(cos(20.0 * bite)))

func at(p: Vector2) -> String:
	for id: String in teeth:
		var d: Vector2 = p - spot(id)
		if absf(d.x) < teeth[id].w * 0.5 and Geometry2D.is_point_in_polygon(d, teeth[id].shape):
			return id
	for k: String in btns:
		if btns[k].has_point(p):
			return k
	return ""

## The colour of whatever is written on a tooth.
func _ink(id: String) -> Color:
	if Bones.has(id) and fresh.get(id, 9.0) > FILL * 0.5:
		return Pal.INK
	return Pal.CREAM if Bones.can(id) or hot == id else Color("8d7c69")

# ------------------------------------------------------------------ the picture
static func _rnd(s: float) -> float:
	return fposmod(sin(s * 127.1 + 11.7) * 43758.5453, 1.0)

static func _lump(p: Vector2, r: Vector2, seed_: float, n := 14, rough := 0.18) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		out.append(p + Vector2(cos(a), sin(a)) * r * (1.0 + rough * (_rnd(i + seed_ * 9.0) - 0.5)))
	return out

## Round corners: the curve that runs through the middle of every side.
static func _round(q: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in q.size():
		var a: Vector2 = (q[i - 1] + q[i]) * 0.5
		var b: Vector2 = (q[i] + q[(i + 1) % q.size()]) * 0.5
		for j in 6:
			var u := j / 6.0
			out.append(a.lerp(q[i], u).lerp(q[i].lerp(b, u), u))
	return out

static func _parts(l: Array) -> Array:
	return l.filter(func(s: PackedVector2Array) -> bool: return s.size() > 2 and not Geometry2D.triangulate_polygon(s).is_empty())

## A flat shape with ink round it and one hard shadow.
static func _shape(ci: CanvasItem, q: PackedVector2Array, c: Color, w := 2.0, dark := Color(0, 0, 0, 0), off := Vector2(-4, -4)) -> void:
	if w > 0:
		_edge(ci, q, w, Pal.INK)
	ci.draw_colored_polygon(q, c)
	if dark.a > 0:
		var lit := PackedVector2Array()
		for p in q:
			lit.append(p + off)
		for s: PackedVector2Array in _parts(Geometry2D.clip_polygons(q, lit)):
			ci.draw_colored_polygon(s, dark)

static func _edge(ci: CanvasItem, q: PackedVector2Array, w: float, c: Color) -> void:
	var shut := q.duplicate()
	shut.append(q[0])
	ci.draw_polyline(shut, c, w * 2.0, true)
	for p in q:
		ci.draw_circle(p, w, c, true, -1, true)

func _here(pts: Array) -> PackedVector2Array:
	var o := _corner()
	var out := PackedVector2Array()
	for p: Vector2 in pts:
		out.append(o + p)
	return out

## The dark, the throat, and the skull above it. Its eyes are only just out of the picture.
func _head() -> void:
	var c := head
	var o := _corner()
	c.draw_rect(Rect2(Vector2.ZERO, size), Pal.INK)
	for s: float in [-1.0, 1.0]:
		c.draw_colored_polygon(_here([Vector2(320 + s * 900, -300), Vector2(320 + s * 900, 700), Vector2(320 + s * 250, 700), Vector2(320 + s * 250, 360), Vector2(320 + s * 262, 240), Vector2(320 + s * 238, 150), Vector2(320 + s * 262, 60), Vector2(320 + s * 230, 0), Vector2(320 + s * 230, -300)]), Color("1c1016"))
	c.draw_colored_polygon(_round((_here([Vector2(196, 120), Vector2(444, 120), Vector2(424, 300), Vector2(216, 300)]))), Color("241016"))
	c.draw_colored_polygon(_round((_here([Vector2(236, 110), Vector2(404, 110), Vector2(392, 300), Vector2(248, 300)]))), Color("12080c"))
	_shape(c, _round((_here([Vector2(308, 150), Vector2(332, 150), Vector2(333, 196), Vector2(326, 214), Vector2(314, 214), Vector2(307, 196)]))), Color("4a1a1e"), 0.0, Color("33121a"), Vector2(-4, -3))
	_shape(c, _here([Vector2(84, -300), Vector2(86, -20), Vector2(92, 60), Vector2(112, 104), Vector2(128, 120), Vector2(512, 120), Vector2(528, 104), Vector2(548, 60), Vector2(554, -20), Vector2(556, -300)]), Pal.BONE, 3.0, Pal.BON2, Vector2(-18, -8))
	_shape(c, _here([Vector2(320, 2), Vector2(334, 16), Vector2(342, 44), Vector2(326, 38), Vector2(320, 30), Vector2(314, 38), Vector2(298, 44), Vector2(306, 16)]), Pal.INK, 0.0)
	for s: float in [-1.0, 1.0]:
		_shape(c, _round((_here([Vector2(320 + s * 58, -40), Vector2(320 + s * 62, 6), Vector2(320 + s * 104, 34), Vector2(320 + s * 156, 24), Vector2(320 + s * 176, -40)]))), Pal.INK, 0.0)
		c.draw_polyline(_here([Vector2(320 + s * 118, 48), Vector2(320 + s * 150, 58), Vector2(320 + s * 182, 52)]), Pal.BON2, 4.0, true)
		c.draw_polyline(_here([Vector2(320 + s * 46, 46), Vector2(320 + s * 58, 60), Vector2(320 + s * 58, 74)]), Pal.BON2, 4.0, true)
	c.draw_polyline(_here([Vector2(488, -4), Vector2(494, 14), Vector2(484, 28), Vector2(496, 44), Vector2(490, 56)]), Color("7a6647"), 2.0, true)
	c.draw_polyline(_here([Vector2(484, 28), Vector2(474, 34)]), Color("7a6647"), 1.6, true)
	_shape(c, _round((_here([Vector2(108, 66), Vector2(190, 86), Vector2(320, 98), Vector2(450, 86), Vector2(532, 66), Vector2(526, 106), Vector2(440, 128), Vector2(320, 138), Vector2(200, 128), Vector2(114, 106)]))), GUM, 2.4, GUM2, Vector2(0, -7))
	if size.y > 360: # a taller window shows a little more of nothing
		c.draw_rect(Rect2(0, o.y + 372, size.x, size.y), Pal.INK)

func _jaw() -> void:
	var c := jaw
	_shape(c, _here([Vector2(118, 318), Vector2(106, 262), Vector2(122, 236), Vector2(142, 300), Vector2(230, 338), Vector2(410, 338), Vector2(498, 300), Vector2(518, 236), Vector2(534, 262), Vector2(522, 318), Vector2(440, 376), Vector2(200, 376)]), Pal.BON2, 2.6, Color("a8926b"), Vector2(-8, 8))
	_shape(c, _round((_here([Vector2(116, 234), Vector2(200, 252), Vector2(320, 268), Vector2(440, 252), Vector2(524, 234), Vector2(510, 292), Vector2(430, 318), Vector2(320, 326), Vector2(210, 318), Vector2(130, 292)]))), GUM, 2.4, GUM2, Vector2(0, 7))
	for q: Array in [[298.0, 0.0], [342.0, 1.0]]: # knocked out: room for more
		c.draw_colored_polygon(_lump(_corner() + Vector2(q[0], 274), Vector2(15, 6), q[1], 14, 0.12), Pal.INK)
		c.draw_colored_polygon(_here([Vector2(q[0] - 7, 275), Vector2(q[0] - 4, 269), Vector2(q[0], 273), Vector2(q[0] + 4, 270), Vector2(q[0] + 7, 276), Vector2(q[0], 278)]), Color("7c6a56"))

func _draw() -> void:
	if not open:
		return
	for id: String in order:
		_one(id)
	draw_set_transform(Vector2.ZERO)
	_pulled()
	_mirror()
	if Bones.left() == 0: # somebody is awake
		for s: float in [-1.0, 1.0]:
			Look.flame(self, _corner() + Vector2(320 + s * 112, 24), 2.4, t, 3.0 * s)
	_words()
	_strip()

func _one(id: String) -> void:
	var d: Dictionary = teeth[id]
	var had := Bones.has(id)
	var next := Bones.can(id)
	var f: float = fresh.get(id, 9.0)
	var s := 1.0 + 0.16 * exp(-9.0 * (f - FILL)) * cos(26.0 * (f - FILL)) if f > FILL and f < 1.0 else 1.0
	draw_set_transform(_place(id), 0.0, Vector2(2.0 - s, s))
	_edge(self, d.shape, 3.2 if hot == id else 2.4, Pal.INK)
	draw_colored_polygon(d.shape, Color("f6eed6") if next or had else Color("a08c74"))
	for q: PackedVector2Array in d.dark:
		draw_colored_polygon(q, Pal.BON2 if next or had else Color("7c6a56"))
	if not had or f < FILL:
		draw_polyline(d.crack, Color("7a6647") if next or had else Color("5d4d3f"), 1.4, true)
		draw_colored_polygon(d.hole, Pal.INK)
	if had:
		var gold: Array = [d.shape]
		var dark: Array = d.dark
		if f < FILL: # it runs in from the gum
			var h: float = lerpf(-34.0, 36.0, f / FILL)
			var q := 1.0 if d.up else -1.0
			var pool := PackedVector2Array([Vector2(-40, -60 * q), Vector2(40, -60 * q), Vector2(40, (h - 5) * q), Vector2(12, (h + 3) * q), Vector2(-10, (h - 2) * q), Vector2(-40, (h + 6) * q)])
			gold = _parts(Geometry2D.intersect_polygons(d.shape, pool))
			dark = []
		for q: PackedVector2Array in gold:
			draw_colored_polygon(q, Pal.CREAM if f > FILL and f < FILL + 0.07 else Pal.YEL)
		for q: PackedVector2Array in dark:
			draw_colored_polygon(q, Pal.YEL2)
		if f > FILL:
			draw_colored_polygon(d.shine, Pal.CREAM)
			_glint(d)
	draw_set_transform(_place(id))
	if had and f > FILL and f < FILL + 0.24: # it bit on something
		_spikes(d.w * 0.62 + (f - FILL) * 90.0, 12, 9.0, Pal.YEL, 0.0)
	elif next:
		_rays(d.w * 0.42, floorf(t * 5.0) * 0.26, Pal.INK if hot == id else Pal.YEL2)
	if Bones.skill(id) == "":
		kind(self, Vector2.ZERO, Bones.LIST[id].kind, _ink(id), 1.3)

## Now and then light runs along the smile.
func _glint(d: Dictionary) -> void:
	var u: float = fposmod(t * 0.55 - d.p.x / 640.0, 2.4)
	if u > 0.16:
		return
	var x := lerpf(-34.0, 34.0, u / 0.16)
	for q: PackedVector2Array in _parts(Geometry2D.intersect_polygons(d.shape, PackedVector2Array([Vector2(x - 4, -60), Vector2(x + 5, -60), Vector2(x - 9, 60), Vector2(x - 18, 60)]))):
		draw_colored_polygon(q, Pal.CREAM)

func _spikes(r: float, n: int, l: float, c: Color, turn: float) -> void:
	for pass_ in 2:
		for i in n:
			var a := TAU * i / n + turn
			var v := Vector2(cos(a), sin(a))
			draw_line(v * r, v * (r + l - (0.0 if i % 2 else 2.0)), Pal.INK if pass_ == 0 else c, 4.2 if pass_ == 0 else 1.8, true)

## Round a hole that can be filled: short scratches, straight on the bone.
func _rays(r: float, turn: float, c: Color) -> void:
	for i in 10:
		var v := Vector2.from_angle(TAU * i / 10.0 + turn)
		draw_line(v * r, v * (r + (4.5 if i % 2 else 2.5)), c, 2.2, true)

## The fillings that have just come out.
func _pulled() -> void:
	for id: String in gone:
		var g: float = gone[id]
		if g > 0.7:
			continue
		var p := _place(id) + Vector2((_rnd(teeth[id].p.x) - 0.5) * 90.0 * g, -90.0 * g + 520.0 * g * g)
		draw_set_transform(p, g * 9.0)
		_shape(self, _lump(Vector2.ZERO, Vector2(8, 7), teeth[id].p.x, 9, 0.3), Pal.YEL, 1.8, Pal.YEL2, Vector2(-3, -3))
	draw_set_transform(Vector2.ZERO)

## A dentist's mirror, over the tooth the pointer is on.
func _mirror() -> void:
	var r := 33.0
	var a := mirror + Vector2(r, r) * 0.72
	var b := a + Vector2(0.66, 0.75) * maxf(60.0, (_corner().y + 330.0 - a.y) / 0.75) # its handle goes down behind the words
	for q: Array in [[Pal.INK, 9.0], [Pal.STONEC, 5.0], [Pal.CREAM, 1.4]]:
		draw_line(a, b, q[0], q[1], true)
	draw_arc(mirror, r, 0, TAU, 40, Pal.INK, 6.4, true)
	draw_arc(mirror, r, 0, TAU, 40, Pal.STONEC, 3.2, true)
	draw_arc(mirror, r, -2.6, -1.7, 10, Pal.CREAM, 1.8, true)

func _words() -> void:
	var o := _corner()
	Px.head(self, o + Vector2(14, 8), "OPEN", 1, 1.05, 0)
	Px.head(self, o + Vector2(14, 28), "WIDE", 1, 1.05, 0)
	for i in Bones.POINTS:
		var on := i < Bones.left()
		_shape(self, _lump(o + Vector2(20 + i % 5 * 13, 59 + i / 5 * 13), Vector2(5, 4.4), i, 9, 0.3), Pal.YEL if on else Color("241a1e"), 1.6, Pal.YEL2 if on else Color(0, 0, 0, 0), Vector2(-2, -2))
	Look.text(self, o + Vector2(14, 84), "%d %s LEFT" % [Bones.left(), "FILLING" if Bones.left() == 1 else "FILLINGS"], Look.HOT if Bones.left() else Look.DIM)
	for q: Array in [["dmg", 98.0, 134.0], ["use", 542.0, 134.0], ["def", 112.0, 206.0], ["life", 528.0, 206.0]]:
		var left: bool = q[1] < 320
		var all := teeth.keys().filter(func(id): return Bones.LIST[id].kind == q[0])
		var p := o + Vector2(q[1], q[2])
		kind(self, p + Vector2(-7 if left else 7, 4), q[0], Pal.YEL, 0.85)
		Look.text(self, p + Vector2(-18 if left else 18, 0), Bones.KINDS[q[0]], Look.STRONG, 2 if left else 0)
		Look.text(self, p + Vector2(-18 if left else 18, 11), "%d OF %d" % [all.filter(Bones.has).size(), all.size()], Look.DIM, 2 if left else 0)

## What is under the mirror, along the bottom.
func _strip() -> void:
	var o := _corner()
	var r := Rect2(o + Vector2(98, 309), Vector2(444, 46))
	btns = {"reset": Rect2(o + Vector2(8, 336), Vector2(84, 19)), "close": Rect2(o + Vector2(548, 336), Vector2(84, 19))}
	Look.button(self, btns.reset, "START OVER", Bones.lit.size() > 0, hot == "reset")
	Look.button(self, btns.close, "DONE", true, hot == "close")
	Look.sheet(self, r)
	var x := r.position.x + 30
	var y := r.position.y + 7
	if not teeth.has(hot):
		x = r.position.x + 14
		var w := r.size.x - 28
		if note_t > 0:
			Look.para(self, Vector2(x, y + 9), note, w, Look.BAD)
		else:
			y += Look.para(self, Vector2(x, y), "EVERY POINT IS ONE GOLD FILLING. BEGIN AT THE FRONT OF THE MOUTH, THE BIG ONES AT THE BACK COME LAST.", w, Look.BONE) * 10
			Look.para(self, Vector2(x, y + 1), "LEFT CLICK FILLS A TOOTH, RIGHT CLICK PULLS IT AGAIN.", w, Look.DIM)
		return
	var d: Dictionary = Bones.LIST[hot]
	kind(self, r.position + Vector2(16, 23), d.kind, Pal.YEL, 1.15)
	Look.text(self, Vector2(x, y), d.name, Look.STRONG)
	var k := Bones.skill(hot)
	if k != "":
		var q := x + Px.width(d.name) + 10
		q += KeyScreen.cap(self, Vector2(q, y + 4), Keys.short(k), 0, Bones.has(hot)) + 5
		Look.text(self, Vector2(q, y), Hero.SK[k].name, Look.DIM)
	var s := "NO GOLD LEFT"
	var c := Look.BAD
	if note_t > 0:
		s = note
	elif Bones.has(hot):
		s = "YOURS"
		c = Look.GOOD
	elif not Bones.open(hot):
		s = "FILL %s FIRST" % Bones.LIST[d.on].name
	elif Bones.left() > 0:
		s = "CLICK TO FILL IT"
		c = Look.HOT
	if note_t > 0: # what went wrong is the longer sentence: it takes the place of the words below
		Look.para(self, Vector2(x, y + 14), s, r.size.x - 44, c)
		return
	Look.text(self, Vector2(r.end.x - 12, y), s, c, 2)
	Look.para(self, Vector2(x, y + 14), Bones.words(hot), r.size.x - 44, Look.BONE)

## What it is good for: a blade, a coat, a heart, a boot.
static func kind(ci: CanvasItem, p: Vector2, k: String, c: Color, s := 1.0) -> void:
	var shapes: Array = {
		"dmg": [[Vector2(5.5, -6), Vector2(6, -3), Vector2(-1, 3.6), Vector2(-3.2, 1.6)], [Vector2(-5, 0), Vector2(-4, -1), Vector2(1, 4), Vector2(0, 5)], [Vector2(-3, 2.4), Vector2(-1.8, 3.6), Vector2(-5, 6.4), Vector2(-6, 5.4)]],
		"def": [[Vector2(-5, -5), Vector2(0, -6.4), Vector2(5, -5), Vector2(4.6, 1), Vector2(0, 6.4), Vector2(-4.6, 1)]],
		"life": [[Vector2(0, -3), Vector2(2.6, -5.4), Vector2(5.6, -4), Vector2(5.8, -0.6), Vector2(0, 6), Vector2(-5.8, -0.6), Vector2(-5.6, -4), Vector2(-2.6, -5.4)]],
		"use": [[Vector2(-3.4, -6), Vector2(1, -6), Vector2(1, 0.4), Vector2(5.4, 2), Vector2(5.8, 5.4), Vector2(-3.4, 5.4)]],
	}[k]
	for q: Array in shapes:
		ci.draw_colored_polygon(PackedVector2Array(q.map(func(v: Vector2) -> Vector2: return p + v * s)), c)
