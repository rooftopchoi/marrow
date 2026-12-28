class_name FormScreen
extends Control
## THE FORM: how the hammer gets better. One sheet of paper from the town office, a drawing of the hammer, two boxes to tick and a line to sign.
## The Left Hand decides, with a stamp. The rule is Bag.ask(): it is settled and saved the moment he signs, the rest is only the show.
## The game stands still while this is open. Drawn on 640 by 360, in the middle of the screen.
const PAPER := Rect2(100, 14, 440, 318)
const TAPS := [0.95, 1.25, 1.55]                 # when the fingernail comes down
const FALL := 2.15                               # and when the stamp does
const SHOW := 4.2                                # after this the sheet is a new one
const YES := Color("3d6b2c")
const NO := Color("a81d18")
const PALE := Color("8a7a5c")                    # small print
var open := false
var dust := true                                 # does he want Tooth Dust in, if there is any
var hot := ""
var t := 0.0
var us := 0
var at_ := -1.0                                  # seconds since he signed, or -1
var done := -1                                   # what came of it: 1 granted, 0 refused
var was := 0                                     # the plus before
var used := false                                # was there dust in it
var heard := 0
var zones := {}

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	close()

func show_up() -> void:
	open = true
	visible = true
	mouse_filter = MOUSE_FILTER_STOP
	at_ = -1.0
	G.sfx.play("ui", -4.0)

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
	hot = at(G.main.pointer())
	if at_ >= 0:
		at_ += d
		while heard < 4 and at_ >= (TAPS + [FALL])[heard]:
			heard += 1
			if heard < 4:
				G.sfx.play("hit", -13.0)
			else:
				G.sfx.play("boom", -3.0)
				G.sfx.play("level" if done else "break", -4.0)
		if at_ > SHOW:
			at_ = -1.0
	queue_redraw()

func at(p: Vector2) -> String:
	for k: String in zones:
		if zones[k].has_point(p):
			return k
	return ""

func _gui_input(ev: InputEvent) -> void:
	if not ev is InputEventMouseButton:
		return
	accept_event()
	if not ev.pressed or ev.button_index != MOUSE_BUTTON_LEFT:
		return
	if at_ >= 0: # nobody has to wait for an office
		at_ = FALL if at_ < FALL else SHOW
		return
	match at(ev.position):
		"close":
			close()
			G.sfx.play("ui", -10.0)
		"dust":
			if G.bag.count("ash"):
				dust = not dust
				G.sfx.play("ui", -6.0)
			else:
				G.sfx.play("deny", -8.0)
		"sign":
			sign_it()

func _dusted() -> bool:
	return dust and G.bag.count("ash") > 0 and Items.form_odds(G.bag.weapon_plus(), false) < 1.0

func sign_it() -> void:
	was = G.bag.weapon_plus()
	used = _dusted()
	done = G.bag.ask(used)
	if done < 0:
		G.sfx.play("deny", -8.0)
		return
	at_ = 0.0
	heard = 0
	G.sfx.play("slash", -16.0)

## The plus everybody may know about: the answer is out once the stamp has come down.
func told() -> int:
	return was if open and at_ >= 0 and at_ < FALL else G.bag.weapon_plus()

## His attack with this plus on the hammer.
func _attack(plus: int) -> int:
	var it: Dictionary = G.bag.weapon().duplicate()
	it.plus = plus
	return int(Bones.hero(G.bag.stats_with(it)).atk)

# ------------------------------------------------------------------ the sheet
func _corner() -> Vector2:
	return Vector2(size.x * 0.5 - 320, size.y * 0.5 - 180)

## Handwriting and print: ink on paper, without an edge.
func _ink(p: Vector2, s: String, c := Pal.INK, h := 6.4, al := 0) -> void:
	Ink.text(self, p, s, h, c, al, Color(0, 0, 0, 0))

func _line(a: Vector2, b: Vector2, c := Pal.INK, w := 1.0) -> void:
	draw_line(a, b, c, w, true)

func _draw() -> void:
	if not open:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(Pal.INK, 0.45))
	var shown: bool = at_ >= FALL                     # is the answer on the sheet
	var plus := told()
	var o := _corner()
	if shown and at_ < FALL + 0.16: # the desk jumps
		o += Vector2(3.0 * sin(at_ * 90.0), 4.0 * cos(at_ * 70.0)).round()
	var r := Rect2(o + PAPER.position, PAPER.size)
	draw_set_transform(r.get_center() + Vector2(4, 5), 0.022)
	draw_rect(Rect2(-r.size * 0.5, r.size), Pal.INK)
	draw_rect(Rect2(-r.size * 0.5, r.size).grow(-1.8), Color("c9b48c"))
	draw_set_transform(Vector2.ZERO)
	draw_rect(r.grow(2.4), Pal.INK)
	draw_rect(r, Pal.PLASTER)
	draw_colored_polygon(PackedVector2Array([r.end, r.end - Vector2(20, 0), r.end - Vector2(0, 20)]), Color("c9b48c"))
	var p := r.position
	_ink(p + Vector2(16, 14), "FORM 9", Pal.INK, 15.0)
	_ink(p + Vector2(96, 13), "REQUEST FOR A BETTER HAMMER")
	_ink(p + Vector2(96, 24), "ONE HAMMER A FORM. ONE FORM A TRY. NO WIDOWS.", PALE, 5.6)
	_line(p + Vector2(14, 36), p + Vector2(r.size.x - 14, 36), Pal.INK, 2.0)
	_line(p + Vector2(14, 39), p + Vector2(r.size.x - 14, 39), Pal.INK, 0.8)
	_drawing(Rect2(p + Vector2(16, 48), Vector2(152, 206)), plus, shown and done == 1)
	_fields(p + Vector2(184, 48), r.size.x - 200, plus, shown)
	_foot(r)
	if shown:
		_answer(p, r)
	if at_ >= 0:
		_hand(o)

## The hammer, in ink; in colour for as long as he is pleased with it.
func _drawing(r: Rect2, plus: int, lit: bool) -> void:
	draw_rect(r, Color("e6d7b2"))
	for i in 9: # squared paper
		_line(r.position + Vector2(0, 20 + i * 20), r.position + Vector2(r.size.x, 20 + i * 20), Color("d6c497"), 0.8)
	for i in 7:
		_line(r.position + Vector2(16 + i * 20, 0), r.position + Vector2(16 + i * 20, r.size.y), Color("d6c497"), 0.8)
	draw_rect(r, Pal.INK, false, 1.6)
	var c := r.get_center() + Vector2(0, -6)
	var up := 1.0
	if lit:
		var u := at_ - FALL
		up = 1.0 + 0.28 * exp(-5.0 * u) * absf(cos(13.0 * u))
		for pass_ in 2: # splinters round it, while it is new
			for i in 18:
				var v := Vector2.from_angle(TAU * i / 18.0 + floorf(t * 6.0) * 0.17)
				draw_line(c + v * 62, c + v * (74.0 + 9.0 * absf(sin(i * 2.3 + floorf(t * 9.0)))), Pal.INK if pass_ == 0 else Pal.YEL, 5.0 if pass_ == 0 else 2.4, true)
	draw_set_transform(c, 0.36, Vector2.ONE * up)
	var look := 2 if plus >= 5 else (1 if plus >= 3 else 0)
	var paper := Pal.PLASTER
	_part([Vector2(-3.4, 74), Vector2(-3.4, -34), Vector2(3.4, -34), Vector2(3.4, 74)], Pal.WOOD if lit else paper)
	draw_circle(Vector2(0, 77), 6.0, Pal.INK, true, -1, true)
	draw_circle(Vector2(0, 77), 4.2, Pal.IRON if lit else paper, true, -1, true)
	for i in 5:
		_line(Vector2(-3.4, 62 - i * 6), Vector2(3.4, 59 - i * 6), Pal.INK, 1.8)
	for i in plus: # a notch for every plus
		_line(Vector2(3.4, 14 - i * 7), Vector2(-0.6, 12 - i * 7), Pal.INK, 2.2)
	for s: float in [-1.0, 1.0]:
		var blade := [Vector2(9, -8), Vector2(24, -11), Vector2(38, -32), Vector2(47, -22), Vector2(51, 0), Vector2(47, 22), Vector2(38, 32), Vector2(24, 11), Vector2(9, 8)]
		var edge := [Vector2(38, -32), Vector2(47, -22), Vector2(51, 0), Vector2(47, 22), Vector2(38, 32), Vector2(42, 18), Vector2(44, 0), Vector2(42, -18)]
		var put := func(q: Vector2) -> Vector2: return Vector2(q.x * s, q.y - 48)
		_part(blade.map(put), [Pal.STONEC, Pal.STONEC, Pal.IRON][look] if lit else paper)
		_part(edge.map(put), [Pal.STEEL, Pal.YEL, Pal.FLAME][look] if lit else (Color("cdbb8f") if look else paper), 1.2)
		if not lit:
			for i in 5:
				_line(put.call(Vector2(20 + i * 4, 4 + i * 2)), put.call(Vector2(25 + i * 3.4, -5 - i * 2)), Color(Pal.INK, 0.55), 0.8)
	_part([Vector2(-11, -61), Vector2(11, -61), Vector2(11, -35), Vector2(-11, -35)], [Pal.STONEC, Pal.STONEC, Pal.IRON][look] if lit else paper)
	_line(Vector2(0, -57), Vector2(0, -39), Pal.INK, 3.0)
	_line(Vector2(-5, -51), Vector2(5, -51), Pal.INK, 3.0)
	for i in 4 if look else 0: # teeth
		var x := -8.0 + i * 5.4
		_part([Vector2(x - 2.4, -61), Vector2(x + 2.4, -61), Vector2(x + 0.6, -70 - look * 2)], Pal.CREAM if lit else paper, 1.2)
	draw_set_transform(Vector2.ZERO)
	var badge := r.position + Vector2(r.size.x - 10, r.size.y - 24)
	_ink(badge, "+%d" % plus, Pal.INK, 17.0, 2)
	_ink(r.position + Vector2(8, r.size.y - 13), "FIG. 1", PALE, 5.6)

func _part(q: Array, c: Color, w := 1.7) -> void:
	var p := PackedVector2Array(q)
	draw_colored_polygon(p, c)
	p.append(p[0])
	draw_polyline(p, Pal.INK, w, true)

func _fields(p: Vector2, w: float, plus: int, shown: bool) -> void:
	var b: Bag = G.bag
	var top := plus >= Items.MAX_PLUS
	var y := p.y
	for q: Array in [["1. WHO ASKS", "THE GRAVEDIGGER"], ["2. WHAT HE HAS", "HAMMER +%d" % plus], ["3. WHAT HE WANTS", "NOTHING. IT IS PERFECT" if top else "HAMMER +%d" % (plus + 1)]]:
		_ink(Vector2(p.x, y), q[0], PALE, 5.6)
		_ink(Vector2(p.x + 96, y - 1), q[1], Pal.INK, 7.2)
		_line(Vector2(p.x + 92, y + 9), Vector2(p.x + w, y + 9), PALE, 0.8)
		y += 17
	_ink(Vector2(p.x + 96, y - 2), "ATTACK %s%s" % [G.commas(_attack(plus)), "" if top else " TO %s" % G.commas(_attack(plus + 1))], NO if not top else Pal.INK, 6.0)
	y += 17
	zones = {}
	_ink(Vector2(p.x, y), "4. WHAT HE ENCLOSES", PALE, 5.6)
	y += 12
	var salt := b.count("grave_salt")
	var ash := b.count("ash")
	var sure := not top and Items.form_odds(plus, false) >= 1.0
	_box(Vector2(p.x, y), salt > 0 or at_ >= 0, "GRAVE SALT", "ONE TRY. ALWAYS NEEDED", salt, false)
	y += 25
	zones.dust = Rect2(p.x - 3, y - 3, w + 6, 24)
	_box(Vector2(p.x, y), used if at_ >= 0 else _dusted(), "TOOTH DUST", "NOT NEEDED FOR THIS ONE" if sure else "HALF AGAIN AS LIKELY", ash, hot == "dust" and ash > 0 and not sure)
	y += 29
	if top:
		_ink(Vector2(p.x, y), "THERE IS NO FORM FOR A BETTER ONE.", Pal.INK, 6.4)
		return
	var odds := Items.form_odds(was if at_ >= 0 else plus, used if at_ >= 0 else _dusted())
	_ink(Vector2(p.x, y), "5. CHANCE", PALE, 5.6)
	_ink(Vector2(p.x + 54, y - 3), "%d%%" % roundi(odds * 100.0), Pal.INK, 13.0)
	for i in 20: # tallied
		var x := p.x + 104 + i * 6.6
		_line(Vector2(x, y + 9), Vector2(x + 1.6, y - 1), Pal.INK if i < roundi(odds * 20.0) else Color("cfbd93"), 2.6 if i < roundi(odds * 20.0) else 1.6)
	y += 17
	if not shown:
		var k := was if at_ >= 0 else plus
		_ink(Vector2(p.x, y), "NOBODY REFUSES THIS ONE." if odds >= 1.0 else ("IF REFUSED: ONLY WHAT YOU ENCLOSED IS GONE." if k <= Items.FALL else "IF REFUSED: BACK TO +%d." % Items.FALL), PALE if k <= Items.FALL else NO, 5.8)

func _box(p: Vector2, on: bool, title: String, say: String, n: int, over: bool) -> void:
	var r := Rect2(p, Vector2(15, 15))
	if over:
		draw_rect(r.grow(3), Color("cfbd93"))
	draw_rect(r, Color("f8efd8"))
	draw_rect(r, Pal.INK, false, 1.8)
	if on:
		draw_polyline(PackedVector2Array([p + Vector2(2, 7), p + Vector2(6.5, 13), p + Vector2(18, -4)]), NO, 3.0, true)
	_ink(p + Vector2(24, 0), title, Pal.INK if n else PALE, 7.0)
	_ink(p + Vector2(24, 10), say, PALE, 5.4)
	_ink(p + Vector2(236, 2), "YOU HAVE %d" % n, Pal.INK if n else NO, 6.0, 2)

func _foot(r: Rect2) -> void:
	var b: Bag = G.bag
	var y := r.end.y - 50
	var x := r.position.x + 184
	var can: bool = b.count("grave_salt") > 0 and b.weapon_plus() < Items.MAX_PLUS
	_line(Vector2(x, y + 26), Vector2(r.end.x - 104, y + 26), Pal.INK, 1.2)
	_ink(Vector2(x, y + 30), "SIGNATURE OR THUMB", PALE, 5.4)
	if at_ >= 0: # his mark
		var pts := PackedVector2Array()
		for i in int(clampf(at_ / 0.45, 0.0, 1.0) * 44.0) + 2:
			var u := i / 45.0
			pts.append(Vector2(x + 8 + u * 116, y + 17 + 9.0 * sin(u * 31.0) * (1.0 - u * 0.7) + 4.0 * sin(u * 13.0)))
		draw_polyline(pts, Pal.INK, 2.0, true)
	elif not can and b.weapon_plus() < Items.MAX_PLUS:
		_ink(Vector2(x, y + 14), "NO GRAVE SALT LEFT. CHESTS HAVE IT.", NO, 6.0)
	zones.sign = Rect2(r.end.x - 98, y + 4, 86, 22)
	Look.button(self, zones.sign, "SIGN HERE", can and at_ < 0, hot == "sign")
	zones.close = Rect2(r.position.x + 16, y + 14, 70, 19)
	Look.button(self, zones.close, "DONE", at_ < 0, hot == "close")
	_ink(Vector2(r.position.x + 96, y + 21), "GOLD %s" % G.commas(b.count("gold")), Pal.INK, 6.4)

## GRANTED or REFUSED, with what it means.
func _answer(p: Vector2, r: Rect2) -> void:
	var good := done == 1
	var c := YES if good else NO
	var s := "GRANTED" if good else "REFUSED"
	draw_set_transform(p + Vector2(306, 150), -0.16)
	var w := Ink.width(s, 25.0)
	draw_rect(Rect2(-w * 0.5 - 14, -24, w + 28, 48), Color(Pal.PLASTER, 0.94))
	draw_rect(Rect2(-w * 0.5 - 12, -22, w + 24, 44), c, false, 4.0)
	draw_rect(Rect2(-w * 0.5 - 7, -17, w + 14, 34), c, false, 1.4)
	_ink(Vector2(0, -12.5), s, c, 25.0, 1)
	for i in 16: # where the ink did not take
		draw_circle(Vector2(TeethScreen._rnd(i) * (w + 20) - w * 0.5 - 10, TeethScreen._rnd(i + 50) * 40 - 20), 0.8 + 1.6 * TeethScreen._rnd(i + 9), Pal.PLASTER)
	draw_set_transform(Vector2.ZERO)
	var fell: bool = not good and was > Items.FALL
	var say := "THE HAMMER IS +%d NOW." % (was + 1) if good else ("BACK TO +%d WITH IT." % Items.FALL if fell else "ONLY WHAT YOU ENCLOSED IS GONE.")
	_ink(p + Vector2(306, 194), say, c, 7.0, 1)
	if fell: # the sheet tears right through the drawing
		var u := clampf((at_ - FALL) / 0.35, 0.0, 1.0)
		var a := PackedVector2Array()
		var b := PackedVector2Array()
		for i in int(u * 14.0) + 1:
			var q := p + Vector2(-2 + i * 13.4, 118 + (9.0 if i % 2 else -5.0) + i * 2.2)
			a.append(q)
			b.append(q + Vector2(0, 3.0 + 9.0 * (1.0 - i / 14.0)))
		b.reverse()
		a.append_array(b)
		if a.size() > 3:
			draw_colored_polygon(a, Color("1c1016"))

## The Left Hand and its stamp. It hovers, taps a nail three times, holds its breath, and comes down.
func _hand(o: Vector2) -> void:
	var up := 118.0 - 74.0 * smoothstep(0.35, 0.80, at_)              # how far over the paper
	for k: float in TAPS:
		up -= 13.0 * maxf(0.0, 1.0 - absf(at_ - k) / 0.07)
	if at_ > TAPS[2] + 0.12:
		up += 26.0 * smoothstep(TAPS[2] + 0.12, TAPS[2] + 0.36, at_)
	if at_ > FALL - 0.07:
		up = lerpf(up, 0.0, clampf((at_ - FALL + 0.07) / 0.07, 0.0, 1.0))
	if at_ > FALL + 0.16:
		up = 460.0 * pow(clampf((at_ - FALL - 0.16) / 0.45, 0.0, 1.0), 2.0)
	if up > 420.0 or at_ < 0.3:
		return
	var c := o + Vector2(406, 176 - up)
	draw_set_transform(c, -0.16)
	_bold([Vector2(-60, -18), Vector2(60, -18), Vector2(64, 0), Vector2(-64, 0)], Pal.IRON)                # the block
	_bold([Vector2(-58, 0), Vector2(58, 0), Vector2(56, 6), Vector2(-56, 6)], Pal.PULP)
	_bold([Vector2(-10, -18), Vector2(10, -18), Vector2(8, -60), Vector2(-8, -60)], Pal.WOOD)
	_bold([Vector2(-6, -400), Vector2(74, -400), Vector2(58, -96), Vector2(46, -48), Vector2(-24, -44), Vector2(-34, -84)], Pal.FLESH)       # wrist and back of the hand
	draw_colored_polygon(PackedVector2Array([Vector2(48, -400), Vector2(74, -400), Vector2(58, -96), Vector2(46, -48), Vector2(30, -47), Vector2(42, -96)]), Pal.VEIN)
	for i in 4: # fingers round the handle
		var q := Vector2(-20 + i * 2.0, -78 + i * 13)
		_bold([q, q + Vector2(34, -5), q + Vector2(42, 1), q + Vector2(36, 8), q + Vector2(0, 10), q + Vector2(-6, 5)], Pal.FLESH)
		_bold([q + Vector2(-6, 1), q + Vector2(3, 0), q + Vector2(3, 9), q + Vector2(-5, 8)], Pal.NAIL, 1.6)
	var tap := Vector2(-52, -26)                                                                             # the finger that cannot keep still
	_bold([Vector2(-16, -66), Vector2(-10, -52), tap + Vector2(8, 4), tap + Vector2(-4, 6), tap + Vector2(-6, -6)], Pal.FLESH)
	_bold([tap + Vector2(-7, -4), tap + Vector2(4, -1), tap + Vector2(1, 17), tap + Vector2(-6, 14)], Pal.NAIL, 1.6)
	draw_set_transform(Vector2.ZERO)

func _bold(q: Array, c: Color, w := 2.6) -> void:
	var p := PackedVector2Array(q)
	TeethScreen._edge(self, p, w, Pal.INK)
	draw_colored_polygon(p, c)
