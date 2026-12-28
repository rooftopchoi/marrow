class_name BoneTree
extends Control
## The skill tree as a picture: a skeleton growing out of a grave. What is lit is bone, what is not is ink with a chalk edge, like everything in Marrow.
## Rules and numbers are in bones.gd. The game stands still while this is open.
const RISE := {"S1": 284.0, "S2": 222.0, "S3": 160.0, "S4": 100.0}    # how high each part of the spine sits
const RIBS := [["Q", "W", "S1"], ["E", "R", "S2"], ["F", "V", "S3"]]   # left, right, and what they grow out of
const CURVE := [Vector2(10, 0), Vector2(46, -15), Vector2(92, -19), Vector2(134, -6), Vector2(162, 18), Vector2(170, 44)]
const THICK := [8.0, 7.6, 7.2, 6.8, 5.6, 2.2]
const INNER := 0.34          # where along a rib its two nodes sit
const OUTER := 0.70
const SKY := Color("7e1a18")
const MOON := Color("efdcae")
const NODE := 11.0
var open := false
var hot := ""                # the node, or the button, under the pointer
var t := 0.0
var us := 0
var note := ""
var note_t := 0.0
var burst := {}              # node: seconds since it was lit
var btns := {}
var faces := {}              # skill: its plate at the end of the rib

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for k: String in Keys.SKILLS:
		var f := ColorRect.new()
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/held.gdshader")
		m.set_shader_parameter("what", Keys.SKILLS.find(k))
		f.material = m
		f.size = Vector2(30, 30)
		f.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(f)
		faces[k] = f
	close()

func show_up() -> void:
	open = true
	visible = true
	mouse_filter = MOUSE_FILTER_STOP
	note_t = 0.0
	hot = ""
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
	note_t = maxf(0.0, note_t - d)
	for k: String in burst.keys():
		burst[k] += d
	hot = at(G.main.pointer())
	for k: String in faces:
		faces[k].position = _tip(k) - faces[k].size * 0.5
		faces[k].material.set_shader_parameter("on", 1.0 if Bones.has(k + "1") else 0.0)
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
			Bones.reset()
			_changed("ALL OUT. TEN POINTS AGAIN")
			G.sfx.play("break", -8.0)
	elif Bones.LIST.has(k):
		if ev.button_index == MOUSE_BUTTON_LEFT:
			_learn(k)
		else:
			_forget(k)

func _learn(k: String) -> void:
	if Bones.learn(k):
		burst[k] = 0.0
		_changed("")
		G.sfx.play("level", -6.0)
		G.sfx.play("clang", -10.0)
		return
	if Bones.has(k):
		_say("THIS ONE IS LIT. RIGHT CLICK PUTS IT OUT")
	elif not Bones.open(k):
		_say("LIGHT %s FIRST" % Bones.LIST[Bones.LIST[k].on].name)
	else:
		_say("NO POINTS LEFT. RIGHT CLICK ONE TO TAKE IT BACK")
	G.sfx.play("deny", -8.0)

func _forget(k: String) -> void:
	if Bones.forget(k):
		_changed("")
		G.sfx.play("ui", -6.0)
	elif Bones.has(k):
		_say("%s HANGS ON IT" % Bones.LIST[Bones.holds(k)[0]].name)
		G.sfx.play("deny", -8.0)

func _say(s: String) -> void:
	note = s
	note_t = 3.0

## He keeps the same share of his health, so lighting and putting out heals nobody.
func _changed(s: String) -> void:
	if s != "":
		_say(s)
	var h: Hero = G.hero
	var part := h.hp / h.max_hp
	h.recalc()
	h.hp = h.max_hp * part
	h.hp_lag = h.hp

# ------------------------------------------------------------------ where things are
func _foot() -> Vector2:
	return Vector2(size.x * 0.5 - 107, size.y * 0.5 - 180)

static func side(k: String) -> float:
	return -1.0 if RIBS.any(func(r): return r[0] == k) else 1.0

static func _root(k: String) -> float:
	return RISE[RIBS.filter(func(r): return k in r)[0][2]]

## The middle line of a rib, u from the spine to the tip.
func _rib(k: String, u: float) -> Vector2:
	var f := clampf(u, 0.0, 1.0) * (CURVE.size() - 1)
	var i := mini(int(f), CURVE.size() - 2)
	var p: Vector2 = CURVE[i].cubic_interpolate(CURVE[i + 1], CURVE[maxi(i - 1, 0)], CURVE[mini(i + 2, CURVE.size() - 1)], f - i)
	return _foot() + Vector2(p.x * side(k), _root(k) + p.y)

func spot(id: String) -> Vector2:
	if Bones.skill(id) == "":
		return _foot() + Vector2(0, RISE[id])
	return _rib(id[0], INNER if id[1] == "1" else OUTER)

func _tip(k: String) -> Vector2:
	return _rib(k, 0.70) + Vector2(38 * side(k), -13)

func at(p: Vector2) -> String:
	for id: String in Bones.LIST:
		if spot(id).distance_to(p) < NODE + 4.0:
			return id
	for k: String in btns:
		if btns[k].has_point(p):
			return k
	return ""

# ------------------------------------------------------------------ the picture
func _draw() -> void:
	if not open:
		return
	_place()
	_spine()
	for r: Array in RIBS:
		for i in 2:
			_draw_rib(r[i])
	_skull()
	for id: String in Bones.LIST:
		_node(id)
	for k: String in Keys.SKILLS:
		var p := _tip(k)
		KeyScreen.cap(self, p + Vector2(0, 19), Keys.short(k), 1, Bones.has(k + "1"))
		var q := _rib(k, 0.5) + Vector2(0, -26)
		_words(q, Hero.SK[k].name, Look.STRONG if Bones.has(k + "1") else Look.BONE)
	_card()

func _words(p: Vector2, s: String, c: Color) -> void:
	for o: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(1, 1)]:
		Px.text(self, p + o, s, Pal.INK, 1, 1)
	Px.text(self, p, s, c, 1, 1)

## A red night, a moon, the roofs of the town, and the grave it all grows out of.
func _place() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), SKY)
	var f := _foot()
	for i in 9: # torn clouds
		var y := 24.0 + i * 31.0
		var x := fposmod(i * 173.0 + t * (2.0 + i % 3), size.x + 260.0) - 130.0
		draw_colored_polygon(PackedVector2Array([Vector2(x - 90, y), Vector2(x - 20, y - 3), Vector2(x + 80, y - 1), Vector2(x + 40, y + 3), Vector2(x - 40, y + 4)]), Color("641314"))
	draw_circle(f + Vector2(0, 92), 88.0, Pal.INK, true, -1, true)
	draw_circle(f + Vector2(0, 92), 85.5, MOON, true, -1, true)
	draw_circle(f + Vector2(30, 62), 11.0, Color("dcc48e"), true, -1, true)
	draw_circle(f + Vector2(-44, 118), 7.0, Color("dcc48e"), true, -1, true)
	var roofs := PackedVector2Array([Vector2(0, size.y)])
	var x := 0.0
	var n := 0
	while x < size.x: # the town
		var w := 22.0 + 17.0 * absf(sin(n * 2.31))
		var y := 296.0 - 34.0 * absf(sin(n * 1.73)) - 0.0004 * pow(x - f.x, 2.0)
		roofs.append_array([Vector2(x, y), Vector2(x + w * 0.5, y - 13.0 - 6.0 * absf(sin(n * 3.1))), Vector2(x + w, y)])
		x += w
		n += 1
	roofs.append(Vector2(size.x, size.y))
	draw_colored_polygon(roofs, Pal.INK)
	for i in 26:
		var p := Vector2(fposmod(i * 97.0, size.x), 300.0 + fposmod(i * 41.0, 26.0))
		if absf(p.x - f.x) > 30.0:
			draw_rect(Rect2(p, Vector2(2.4, 3.6)), Pal.YEL2 if i % 3 else Pal.YEL)
	var hill := PackedVector2Array([Vector2(0, size.y)])
	for i in 25:
		var hx := size.x * i / 24.0
		hill.append(Vector2(hx, 336.0 - 24.0 * exp(-pow((hx - f.x) / 74.0, 2.0)) + 2.0 * sin(i * 2.2)))
	hill.append(Vector2(size.x, size.y))
	draw_colored_polygon(hill, Color("3c2220"))
	var edge := hill.slice(1, hill.size() - 1)
	draw_polyline(edge, Pal.INK, 4.0, true)
	draw_polyline(edge, Pal.BON2, 1.1, true)
	for i in 40: # hatched where the light ends
		var p := Vector2(size.x * i / 40.0 + 6.0, 344.0 + 6.0 * absf(sin(i * 1.9)))
		draw_line(p, p + Vector2(-9, 16), Pal.INK, 1.5, true)
	for q: Array in [[-86.0, 0.9], [-54.0, 0.65], [60.0, 0.75], [92.0, 1.0]]: # its neighbours
		var g := f + Vector2(q[0], 335.0)
		var s: float = q[1]
		var stone := PackedVector2Array([g + Vector2(-9, 4) * s, g + Vector2(-9, -14) * s, g + Vector2(-5, -21) * s, g + Vector2(5, -21) * s, g + Vector2(9, -14) * s, g + Vector2(9, 4) * s])
		draw_colored_polygon(stone, Pal.STONEC)
		draw_colored_polygon(PackedVector2Array([stone[3], stone[4], stone[5], g + Vector2(3, 4) * s, g + Vector2(3, -17) * s]), Color("6f665f"))
		stone.append(stone[0])
		draw_polyline(stone, Pal.INK, 2.0, true)
		draw_line(g + Vector2(0, -16) * s, g + Vector2(0, -4) * s, Pal.INK, 1.6, true)
		draw_line(g + Vector2(-4, -12) * s, g + Vector2(4, -12) * s, Pal.INK, 1.6, true)

## A bone between these points. on: how much of it is lit, from the first point outward.
func _bone(pts: PackedVector2Array, wide: PackedFloat32Array, on: float) -> void:
	var n := pts.size()
	var a := PackedVector2Array()
	var b := PackedVector2Array()
	for i in n:
		var d := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var s := Vector2(-d.y, d.x)
		if s.y > 0: s = -s # a is always the upper edge
		a.append(pts[i] + s * wide[i])
		b.append(pts[i] - s * wide[i])
	for i in n - 1: # the ink round all of it
		draw_line(pts[i], pts[i + 1], Pal.INK, (wide[i] + wide[i + 1]) + 5.0, true)
		draw_circle(pts[i], wide[i] + 2.4, Pal.INK, true, -1, true)
	draw_circle(pts[-1], wide[-1] + 2.4, Pal.INK, true, -1, true)
	for i in n - 1:
		if (i + 1.0) / (n - 1) > on + 0.001:
			continue
		draw_colored_polygon(PackedVector2Array([a[i], a[i + 1], b[i + 1], b[i]]), Pal.BONE)
		draw_colored_polygon(PackedVector2Array([pts[i].lerp(b[i], 0.25), pts[i + 1].lerp(b[i + 1], 0.25), b[i + 1], b[i]]), Pal.BON2)
	var k := roundi(on * (n - 1))
	if k < n - 1: # chalk where it is dark
		draw_polyline(a.slice(k), Color(Pal.PLASTER, 0.62), 1.0, true)
		draw_polyline(b.slice(k), Color(Pal.PLASTER, 0.62), 1.0, true)
		draw_line(a[-1], b[-1], Color(Pal.PLASTER, 0.62), 1.0, true)

func _draw_rib(k: String) -> void:
	var pts := PackedVector2Array()
	var w := PackedFloat32Array()
	for i in 31:
		var u := i / 30.0
		var f := u * (THICK.size() - 1)
		var j := mini(int(f), THICK.size() - 2)
		pts.append(_rib(k, u))
		w.append(lerpf(THICK[j], THICK[j + 1], f - j) * (1.0 + 0.10 * cos(u * 9.0)))
	_bone(pts, w, 1.0 if Bones.has(k + "2") else (0.5 if Bones.has(k + "1") else 0.0))

func _spine() -> void:
	var f := _foot()
	var ids := ["S1", "S2", "S3", "S4"]
	for i in 4:
		var y: float = RISE[ids[i]]
		var low: float = RISE[ids[i - 1]] if i else 326.0
		var on := Bones.has(ids[i])
		for j in 3: # the small ones between
			var v := lerpf(low, y, (j + 1.0) / 4.0 + (0.0 if i else -0.06))
			_block(f + Vector2(sin(v * 0.05) * 1.5, v), Vector2(9.0, 5.0), on)
	for i in 4:
		_wings(f + Vector2(0, RISE[ids[i]]), Bones.has(ids[i]))
	_block(f + Vector2(0, 80), Vector2(8.0, 5.0), Bones.has("S4"))

func _block(p: Vector2, s: Vector2, on: bool) -> void:
	var q := PackedVector2Array([p + Vector2(-s.x, -s.y * 0.5), p + Vector2(-s.x * 0.6, -s.y), p + Vector2(s.x * 0.6, -s.y), p + Vector2(s.x, -s.y * 0.5), p + Vector2(s.x, s.y * 0.5), p + Vector2(s.x * 0.6, s.y), p + Vector2(-s.x * 0.6, s.y), p + Vector2(-s.x, s.y * 0.5)])
	_shape(q, on, p + Vector2(0, s.y * 0.25))

## A flat shape with ink round it: bone with a shadow under `line`, or ink with a chalk edge.
func _shape(q: PackedVector2Array, on: bool, line: Vector2) -> void:
	var shut := q.duplicate()
	shut.append(q[0])
	draw_polyline(shut, Pal.INK, 5.0, true)
	draw_colored_polygon(q, Pal.BONE if on else Pal.INK)
	if on:
		for under: PackedVector2Array in Geometry2D.intersect_polygons(q, PackedVector2Array([line + Vector2(-90, 0), line + Vector2(90, 0), line + Vector2(90, 90), line + Vector2(-90, 90)])):
			draw_colored_polygon(under, Pal.BON2)
	draw_polyline(shut, Pal.INK if on else Color(Pal.PLASTER, 0.62), 1.2 if on else 1.0, true)

func _wings(p: Vector2, on: bool) -> void:
	_shape(PackedVector2Array([p + Vector2(-27, -6), p + Vector2(-14, -12), p + Vector2(0, -15), p + Vector2(14, -12), p + Vector2(27, -6), p + Vector2(24, 3), p + Vector2(13, 10), p + Vector2(0, 14), p + Vector2(-13, 10), p + Vector2(-24, 3)]), on, p + Vector2(0, 3))

func _skull() -> void:
	var p := _foot() + Vector2(0, 44)
	var on := Bones.has("S4")
	var head := PackedVector2Array()
	for i in 21: # the cranium, and cheeks that come in to the teeth
		var a := lerpf(PI * 0.86, PI * 2.14, i / 20.0)
		head.append(p + Vector2(cos(a) * 34.0, sin(a) * 31.0))
	head.append_array([p + Vector2(27, 21), p + Vector2(18, 24), p + Vector2(17, 31), p + Vector2(-17, 31), p + Vector2(-18, 24), p + Vector2(-27, 21)])
	_shape(head, on, p + Vector2(0, 12))
	var chalk := Color(Pal.PLASTER, 0.62)
	for s: float in [-1.0, 1.0]:
		var eye := PackedVector2Array([p + Vector2(5 * s, 0), p + Vector2(9 * s, -9), p + Vector2(20 * s, -10), p + Vector2(25 * s, -1), p + Vector2(20 * s, 9), p + Vector2(9 * s, 8)])
		draw_colored_polygon(eye, Pal.INK)
		if not on:
			eye.append(eye[0])
			draw_polyline(eye, chalk, 1.0, true)
		else: # somebody is home
			_flame(p + Vector2(15 * s, 7), 1.0, 3.0 * s)
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, 7), p + Vector2(5, 17), p + Vector2(-5, 17)]), Pal.INK if on else Color(Pal.PLASTER, 0.40))
	for i in 5:
		var x := -12.0 + i * 6.0
		draw_line(p + Vector2(x, 21), p + Vector2(x, 31), Pal.INK if on else chalk, 1.6 if on else 1.0, true)
	draw_polyline(PackedVector2Array([p + Vector2(10, -30), p + Vector2(14, -22), p + Vector2(9, -17), p + Vector2(13, -11)]), Pal.INK if on else chalk, 1.6 if on else 1.0, true)

func _flame(p: Vector2, s: float, off := 0.0) -> void:
	Look.flame(self, p, s, t, off)

func _node(id: String) -> void:
	var p := spot(id)
	var on := Bones.has(id)
	var next := Bones.can(id)
	var r := NODE + (1.5 if hot == id else 0.0)
	if next or burst.get(id, 9.0) < 0.5: # splinters round what can be lit
		var k: float = burst.get(id, 9.0)
		var far := r + 6.0 + (28.0 * k if k < 0.5 else 1.5 * sin(t * 5.0))
		for pass_ in 2:
			for i in 12:
				var a := TAU * i / 12.0 + floorf(t * 5.0) * 0.26
				var d := Vector2(cos(a), sin(a))
				draw_line(p + d * (r + 1.0), p + d * (far if i % 2 else far - 2.5), Pal.INK if pass_ == 0 else (Pal.CREAM if k < 0.5 else Pal.YEL), 4.2 if pass_ == 0 else 1.8, true)
	draw_circle(p, r + 3.0, Pal.INK, true, -1, true)
	draw_circle(p, r + 1.0, Pal.CREAM if on or hot == id else (Pal.YEL if next else Look.EDGE), true, -1, true)
	draw_circle(p, r - 0.8, Pal.INK, true, -1, true)
	draw_circle(p, r - 1.8, Pal.YEL if on else (Look.LIT if next else Color("1c1016")), true, -1, true)
	kind(self, p, Bones.LIST[id].kind, Pal.INK if on else (Pal.CREAM if next else Look.EDGE), 1.0)
	if on:
		_flame(p + Vector2(0, -r - 1.5), 0.95, p.x)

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

# ------------------------------------------------------------------ the card beside it
func _card() -> void:
	var r := Rect2(_foot().x + 222, size.y * 0.5 - 172, 194, 344)
	Look.sheet(self, r)
	var x := r.position.x + 10
	var y := r.position.y + 6
	var w := r.size.x - 20
	Px.head(self, Vector2(x, y), "SKILL TREE", 1, 1.05, 0)
	y += 34
	for i in Bones.POINTS: # one candle a point; spent ones are stubs
		var p := Vector2(x + 7 + i * (w - 14) / 9.0, y + 16)
		var full := i < Bones.left()
		var h := 9.0 if full else 3.0
		draw_rect(Rect2(p + Vector2(-4, -h - 1.5), Vector2(8, h + 3)), Pal.INK)
		draw_rect(Rect2(p + Vector2(-2.6, -h), Vector2(5.2, h)), Pal.WAX if full else Color("6b5a50"))
		if full:
			_flame(p + Vector2(0, -h - 1.0), 0.62, i * 1.7)
	y += 22
	Look.text(self, Vector2(x, y), "%d OF %d POINTS LEFT" % [Bones.left(), Bones.POINTS], Look.HOT if Bones.left() else Look.DIM)
	y += 14
	Look.rule(self, Vector2(x, y), w)
	y += 8
	if Bones.LIST.has(hot):
		_about(hot, x, y, w)
	else:
		_intro(x, y, w)
	btns = {"reset": Rect2(x, r.end.y - 29, w * 0.5 - 3, 20), "close": Rect2(x + w * 0.5 + 3, r.end.y - 29, w * 0.5 - 3, 20)}
	Look.button(self, btns.reset, "START OVER", Bones.lit.size() > 0, hot == "reset")
	Look.button(self, btns.close, "DONE", true, hot == "close")
	if note_t > 0:
		Look.para(self, Vector2(x, r.end.y - 58), note, w, Look.BAD)

func _about(id: String, x: float, y: float, w: float) -> void:
	var d: Dictionary = Bones.LIST[id]
	Look.text(self, Vector2(x, y), d.name, Look.STRONG)
	y += 13
	draw_circle(Vector2(x + 7, y + 6), 8.0, Pal.INK, true, -1, true)
	kind(self, Vector2(x + 7, y + 6), d.kind, Pal.YEL, 0.85)
	var k := Bones.skill(id)
	Look.text(self, Vector2(x + 20, y + 2), Bones.KINDS[d.kind] + ("" if k == "" else ", " + Hero.SK[k].name), Look.DIM)
	y += 20
	y += Look.para(self, Vector2(x, y), Bones.words(id), w, Look.BONE) * 10 + 8
	if Bones.has(id):
		var on := Bones.holds(id)
		Look.para(self, Vector2(x, y), "LIT. RIGHT CLICK TAKES THE POINT BACK." if on.is_empty() else "LIT. %s HANGS ON IT." % Bones.LIST[on[0]].name, w, Look.GOOD)
	elif not Bones.open(id):
		Look.para(self, Vector2(x, y), "LIGHT %s FIRST." % Bones.LIST[d.on].name, w, Look.BAD)
	elif Bones.left() > 0:
		Look.para(self, Vector2(x, y), "CLICK TO LIGHT IT. ONE POINT.", w, Look.HOT)
	else:
		Look.para(self, Vector2(x, y), "NO POINTS LEFT.", w, Look.BAD)

func _intro(x: float, y: float, w: float) -> void:
	y += Look.para(self, Vector2(x, y), "EVERY POINT LIGHTS A CANDLE. START AT THE FOOT OF THE SPINE. EACH PAIR OF RIBS CARRIES TWO OF YOUR SKILLS.", w, Look.BONE) * 10 + 4
	y += Look.para(self, Vector2(x, y), "LEFT CLICK LIGHTS ONE, RIGHT CLICK PUTS IT OUT.", w, Look.DIM) * 10 + 8
	for k: String in Bones.KINDS:
		draw_circle(Vector2(x + 7, y + 4), 7.4, Pal.INK, true, -1, true)
		kind(self, Vector2(x + 7, y + 4), k, Pal.YEL, 0.8)
		Look.text(self, Vector2(x + 20, y), Bones.KINDS[k], Look.BONE)
		Look.text(self, Vector2(x + w, y), "%d" % Bones.lit.filter(func(id): return Bones.LIST[id].kind == k).size(), Look.STRONG, 2)
		y += 15
	y += 3
	Look.rule(self, Vector2(x, y), w)
	y += 7
	var h: Hero = G.hero
	for q: Array in [["HEALTH", G.commas(int(h.max_hp))], ["ATTACK", G.commas(int(h.atk))], ["DAMAGE TAKEN", "%d%%" % roundi(h.taken * 100)], ["DASHES", str(h.dash_max)]]:
		Look.text(self, Vector2(x, y), q[0], Look.DIM)
		Look.text(self, Vector2(x + w, y), q[1], Look.STRONG, 2)
		y += 12
