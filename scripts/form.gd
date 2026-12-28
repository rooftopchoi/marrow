class_name Form
extends Control
## FORM 9, REQUEST FOR A BETTER HAMMER: the enchanting screen. Laid out on a sheet of 1280 by 720.
## Bag.enchant() decides and saves the result the moment it is signed; everything after that is theatre.
## A try goes load (things drop in), rite (the Hand hovers), hush, out (what the town says), and back to idle.
const SHEET := Vector2(1280, 720)
const FIG := 294.0                              # middle of the drawing
const MARK := Vector2(1075, 565)                # where the stamp lands
const ROWS := {"salt": 183.0, "dust": 279.0, "wage": 375.0}
const ITEM := {"salt": Items.SALT, "dust": Items.DUST, "wage": Items.WAGE}
const ZONES := {"dust": Rect2(566, 236, 470, 90), "wage": Rect2(566, 332, 470, 90), "go": Rect2(566, 574, 330, 90), "leave": Rect2(1106, 36, 126, 46)}
const TAPS := [0.5, 0.62, 0.76]                 # the fingernail, as parts of the wait
const STEP := 0.17                              # between two plusses crossed out
const PARTS := ["TWO EDGES", "TEETH", "A HOT EDGE", "TWO JAWS", "RIBS", "AN EYE"]
const SAYS := {3: "IT GREW TEETH", 5: "IT RUNS HOT", 7: "BOTH EDGES SPLIT", 9: "RIBS AND CANDLES", 10: "IT CAN SEE YOU"}
var open := false
var it: Dictionary = {}          # the blade on the form
var dust := true                 # what is ticked; remembered from try to try
var wage := false
var phase := "idle"
var t := 0.0                     # seconds into the phase
var was := -1.0                  # t one frame ago
var dur := 1.0
var from := 0                    # the plus it had, the plus it has, and what happened: see Bag.enchant()
var to := 0
var res := ""
var used := {}                   # what went into this try
var hurry := 1.0
var stop := 0.0
var shake := 0.0
var flash := 0.0
var flash_c := Pal.CREAM
var bits: Array = []             # [kind, position, velocity, angle, spin, age, life, size]
var hover := ""
var mask := 0
var ahead: Array[Callable] = []  # pictures the reveal will need, drawn one by one during the wait
var now := 0.0
var us := 0
var tries := 0
var view := SubViewport.new()    # a picture of its own, because only this screen is made of bare triangles that need smoothing
var zoom := 1.0                  # screen pixels per unit of this control
var stage := Node2D.new()
var paper := Node2D.new()        # drawn again only when something on it changes
var fig := Node2D.new()          # the drawing of the hammer, the same
var live := Node2D.new()         # drawn every frame

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	view.msaa_2d = Viewport.MSAA_4X
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(view)
	view.add_child(stage)
	for n: Array in [[paper, _draw_paper], [fig, _draw_fig], [live, _draw_live]]:
		stage.add_child(n[0])
		n[0].texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		n[0].draw.connect(n[1])
	resized.connect(_place)
	visible = false
	mouse_filter = MOUSE_FILTER_IGNORE

## blade: which hammer. Without gear there is only the one he carries.
func show_up(blade: Dictionary = G.bag.weapon()) -> void:
	it = blade
	open = true
	visible = true
	mouse_filter = MOUSE_FILTER_STOP
	bits = []
	shake = 0.0
	flash = 0.0
	us = Time.get_ticks_usec()
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	mask = G.cam.cull_mask
	G.cam.cull_mask = 0 # nobody sees the street behind the paper, so it is not drawn
	_idle()
	_place()
	G.sfx.play("paper", -6.0)

func close() -> void:
	if not open:
		return
	open = false
	visible = false
	mouse_filter = MOUSE_FILTER_IGNORE
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	G.cam.cull_mask = mask
	G.sfx.play("paper", -10.0)

func busy() -> bool:
	return phase != "idle"

# ------------------------------------------------------------------ the try
func can_sign() -> bool:
	return not busy() and G.bag.can_enchant(it, dust)

func sign_it() -> void:
	if not can_sign():
		G.sfx.play("deny", -8.0)
		return
	used = {"salt": true, "dust": dust, "wage": wage and Bag.at_risk(it)}
	from = it.plus
	res = G.bag.enchant(it, dust, wage)
	to = it.plus
	tries += 1
	ahead = [FormArt.shadow, FormArt.star, FormArt.rays.bind(0, new_look()), FormArt.rays.bind(1, new_look()), FormArt.engraving.bind(to)]
	for i in FormArt.FRAMES: ahead.append(FormArt.hammer.bind(to, i))
	if Art.tier(to) >= 3:
		for i in FormArt.FRAMES: ahead.append(FormArt.hammer.bind(to, i, true))
	for i in range(1, 5): ahead.append(FormArt.hand.bind(i))
	_enter("load")
	G.sfx.play("ui", -4.0)

func _idle() -> void:
	phase = "idle"
	t = 0.0
	was = -1.0
	from = it.plus
	to = from
	res = ""
	hurry = 1.0
	dust = dust and G.bag.count(Items.DUST) > 0
	wage = wage and G.bag.count(Items.WAGE) > 0
	paper.queue_redraw()
	fig.queue_redraw()

func _enter(p: String) -> void:
	phase = p
	t = 0.0
	was = -1.0
	match p:
		"load": dur = 0.85
		"rite": dur = 4.4 * (1.0 + 0.02 * from)
		"hush": dur = 0.55 + 0.05 * from
		"out":
			dur = {"win": 4.4 if new_look() else 2.7, "keep": 2.5, "fall": 2.9 + (from - to) * STEP, "saved": 3.1}[res]
			hurry = 1.0
			flash = 1.0
			flash_c = Pal.CREAM if res == "win" else (Pal.RED if res == "fall" else Pal.PLASTER)
			_jolt(1.0 if res in ["win", "fall"] else 0.6, 0.1)
	paper.queue_redraw()
	fig.queue_redraw()

func new_look() -> bool:
	return res == "win" and Art.tier(to) > Art.tier(from)

## True in the one frame in which the clock of phase p passes s seconds.
func _at(p: String, s: float) -> bool:
	return phase == p and was < s and t >= s

func _jolt(a: float, still := 0.0) -> void:
	shake = maxf(shake, a)
	stop = maxf(stop, still)

func _throw(k: String, p: Vector2, n: int, speed: float, wide := PI, size := 1.0, life := 1.0, spread := Vector2.ZERO) -> void:
	for i in n:
		var v := Vector2.from_angle(-PI / 2 + randf_range(-wide, wide)) * speed * randf_range(0.35, 1.0)
		bits.append([k, p + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * spread, v, randf() * TAU, randf_range(-9, 9), 0.0, life * randf_range(0.6, 1.1), size * randf_range(0.6, 1.2)])

func _process(_dt: float) -> void:
	if not open:
		return
	var u := Time.get_ticks_usec() # the game's clock is stopped here
	var d := minf((u - us) * 1e-6, 0.05)
	us = u
	if G.main.fixed_step or DisplayServer.get_name() == "headless":
		d = 1.0 / 60.0
	now += d
	shake = maxf(0.0, shake - d * 1.7)
	flash = maxf(0.0, flash - d * 5.0)
	if stop > 0:
		stop -= d
	else:
		for b in bits:
			b[2].y += (500.0 if b[0] == "paper" else 1100.0) * d
			b[1] += b[2] * d
			b[3] += b[4] * d
			b[5] += d
		bits = bits.filter(func(b): return b[5] < b[6])
		if busy():
			var seen := _shown()
			was = t
			t += d * hurry
			_cues()
			if phase != "out" and ahead.size() and Engine.get_process_frames() % 3 == 0: ahead.pop_front().call()
			if t >= dur:
				match phase:
					"load": _enter("rite")
					"rite": _enter("hush")
					"hush": _enter("out")
					"out": _idle()
			if _shown() != seen:
				fig.queue_redraw()
	_place()
	live.queue_redraw()

## Everything that happens at one moment: sounds, jolts and flying bits.
func _cues() -> void:
	var i := 0
	for k: String in ROWS:
		if used.get(k, false) and _at("load", 0.42 + 0.12 * i): G.sfx.play("hit", -14.0)
		i += 1
	if phase == "rite":
		var p := t / dur
		if p < 0.2 and int(t * 11.0) != int(was * 11.0): G.sfx.play("pen", -12.0)
		if _at("rite", dur * 0.2): G.sfx.play("dash", -10.0)
		for k: float in TAPS:
			if _at("rite", dur * k):
				G.sfx.play("tap", -10.0 + k * 10.0)
				_jolt(0.12 + k * 0.2)
	if phase != "out":
		return
	var win := res == "win"
	if _at("out", 0.1):
		_jolt(1.0, 0.09)
		G.sfx.play("stamp", 2.0)
		G.sfx.play("boom", -8.0)
		_throw("ink" if win else "red", MARK, 12, 560.0, PI, 0.9)
		_throw("paper", MARK + Vector2(0, 20), 8, 600.0, 1.4, 1.1, 1.4)
	if _at("out", 0.42):
		if win:
			G.sfx.play("counter", -4.0)
			G.sfx.play("level", -2.0)
			if new_look(): G.sfx.play("bell", 0.0)
			_throw("gold", Vector2(560, 330), 34 if new_look() else 18, 1100.0, PI, 1.7, 0.9)
			_throw("spark", Vector2(560, 330), 16, 900.0, PI, 1.4, 0.8)
			_jolt(0.7, 0.05)
		elif res == "saved":
			G.sfx.play("clang", -4.0)
			G.sfx.play("glint", -8.0)
		else:
			G.sfx.play("tear", -2.0)
			_throw("paper", Vector2(FIG + 150, 330), 10, 420.0, PI, 1.2, 1.3, Vector2(10, 260))
			if res == "keep": G.sfx.play("deny", -8.0)
	if res == "fall":
		for j in from - to:
			if _at("out", 0.55 + j * STEP):
				G.sfx.play("break", -9.0)
				_jolt(0.35, 0.03)
				_throw("fang", Vector2(FIG, 300), 5, 560.0, 1.5, 1.3, 1.3, Vector2(60, 90))
		if _at("out", 0.7 + (from - to) * STEP): G.sfx.play("bell", -6.0)

## The plus everybody may know about: nothing is told before the stamp comes down.
func told() -> int:
	return _shown() if open and it.uid == G.bag.weapon().uid else G.bag.weapon_plus()

## The plus the drawing shows right now.
func _shown() -> int:
	if phase != "out" or res in ["keep", "saved"]:
		return from
	if res == "win":
		return from if t < 0.5 else to
	return maxi(to, from - maxi(0, floori((t - 0.55) / STEP) + 1))

# ------------------------------------------------------------------ input
## k: the key itself, a: what the player has it do. The keys that open this and the panel behind it also close it.
func key(k: int, a := "") -> void:
	if a in ["mute", "full"]:
		return
	if k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] and not a in ["form", "bag"]:
		if busy(): hurry = 5.0
		else: sign_it()
	elif k == KEY_ESCAPE or a in ["form", "bag"]:
		if busy(): hurry = 5.0
		else: close()

func _gui_input(ev: InputEvent) -> void:
	if not ev is InputEventMouse:
		return
	accept_event()
	if ev is InputEventMouseButton and ev.pressed and ev.button_index > MOUSE_BUTTON_RIGHT:
		return key(0, Keys.act(ev))
	var h := ""
	var p := stage.transform.affine_inverse() * ((ev as InputEventMouse).position * zoom)
	for z: String in ZONES:
		if ZONES[z].has_point(p): h = z
	if h != hover:
		hover = h
		paper.queue_redraw()
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		if busy(): hurry = 5.0 # nobody should have to sit through this thirty times
		else: _press(h)

func _press(z: String) -> void:
	match z:
		"go": sign_it()
		"leave": close()
		"dust", "wage":
			var fine: bool = G.bag.count(ITEM[z]) > 0 and from < Items.MAX_PLUS and (z == "dust" or Bag.at_risk(it))
			if fine and z == "dust": dust = not dust
			elif fine: wage = not wage
			G.sfx.play("pen" if fine else "deny", -8.0)
			paper.queue_redraw()

# ------------------------------------------------------------------ drawing
func _draw() -> void:
	draw_texture_rect(view.get_texture(), Rect2(Vector2.ZERO, size), false)

## Where a button is, in this control's own units.
func spot(z: String) -> Rect2:
	return Transform2D(0.0, Vector2.ONE / zoom, 0.0, Vector2.ZERO) * stage.transform * ZONES[z]

func _place() -> void:
	zoom = maxf(0.1, get_viewport().get_stretch_transform().get_scale().x)
	var px := (size * zoom).round()
	if Vector2(view.size) != px:
		view.size = Vector2i(px)
		queue_redraw()
	var z := minf(px.x / SHEET.x, px.y / SHEET.y)
	var lean := 0.0 # the page comes closer while the Hand makes up its mind
	if phase == "rite": lean = 0.045 * pow(t / dur, 3.0)
	elif phase == "hush": lean = 0.06
	var s := z * (1.0 + lean + shake * 0.03)
	var q := shake * shake * 22.0 * z
	stage.scale = Vector2(s, s)
	stage.position = (px - SHEET * s) * 0.5 + Vector2(randf_range(-q, q), randf_range(-q, q))

## Marrow's lettering. y is the middle of the line, h the height of a capital. al: 0 left, 1 centre, 2 right.
static func say(ci: CanvasItem, s: String, x: float, y: float, h: float, c := Pal.INK, al := 0, edge := Quill.NONE, foot := Quill.NONE) -> void:
	Ink.text(ci, Vector2(x, y - h * 0.5), s, h, c, al, edge, foot)

func _draw_paper() -> void:
	var ci := paper
	FormArt.paper().draw(ci)
	if it.is_empty():
		return
	var b: Bag = G.bag
	var top := from >= Items.MAX_PLUS
	var risk := from > Items.falls_to(from)
	say(ci, "FORM 9", 566, 64, 21, Pal.STAIN)
	say(ci, "REQUEST FOR A BETTER HAMMER", 566, 98, 29)
	say(ci, "FOR: %s%s" % [Items.def(it).name, " +%d" % from if from else ""], 566, 129, 15, Pal.HIDE)
	say(ci, "LEAVE  X", 1222, 60, 19, Pal.BLOOD if hover == "leave" and not busy() else Pal.HIDE, 2)
	for k: String in ROWS:
		var y: float = ROWS[k]
		var n := b.count(ITEM[k])
		var on: bool = used[k] if busy() else (not top if k == "salt" else (dust if k == "dust" else wage and risk))
		var has := n > 0 or busy() and on
		if not (busy() and on and phase != "out" or phase == "out" and on):
			FormArt.thing(k).draw(ci, Transform2D(0, Vector2(0.86, 0.86), 0, Vector2(612, y)), FormArt.RULE if not has or not on else Quill.NONE)
		var word: String = {"salt": "REQUIRED", "dust": "SWEETENS THE ODDS", "wage": "IN CASE OF REFUSAL"}[k]
		if k == "wage" and not risk and not top: word = "NOT NEEDED UNTIL +4"
		elif k == "wage" and on: word = "SPENT EITHER WAY"
		elif not has: word = "EVERY CHEST HOLDS SOME" if k != "wage" else "YOUR FIRST 3 CHESTS A DAY"
		say(ci, "THE DAY'S WAGE" if k == "wage" else Items.defs[ITEM[k]].name, 668, y - 14, 24, Pal.INK if on else FormArt.PALE)
		say(ci, word, 668, y + 16, 15, Pal.HIDE)
		say(ci, "%d LEFT" % n, 964, y + 16, 15, Pal.HIDE if n > 0 else Pal.BLOOD, 2)
		if hover == k and not busy():
			ci.draw_rect(Rect2(980, y - 27, 56, 54), Color(Pal.YEL, 0.55))
		FormArt.tick(on).draw(ci, Transform2D(0, Vector2(1008, y)))
	if top:
		say(ci, "+10", 1136, 218, 74, Pal.BLOOD, 1)
		say(ci, "NOTHING LEFT", 1136, 286, 17, Pal.INK, 1)
		say(ci, "TO ASK FOR", 1136, 312, 17, Pal.INK, 1)
	else:
		var o := Items.odds(from, used.dust if busy() else dust)
		say(ci, "+%d TO +%d" % [from, from + 1], 1136, 170, 24, Pal.INK, 1)
		say(ci, "%d%%" % roundi(o * 100), 1136, 232, 66, Pal.BLOOD, 1)
		say(ci, "LIKELY,", 1136, 290, 17, Pal.INK, 1)
		say(ci, "SAYS THE TOWN", 1136, 316, 17, Pal.INK, 1)
		var paid: bool = used.wage if busy() else wage
		var good := "IF IT WORKS: ATTACK +%d%%" % roundi(Items.bonus(from + 1) * 100) + (", NOW +%d%%" % roundi(Items.bonus(from) * 100) if from else "")
		say(ci, good, 566, 454, minf(17, 348.0 / Ink.width(good, 1.0)), Pal.HIDE)
		say(ci, "CANNOT FAIL" if o >= 1.0 else ("IF IT FAILS: " + ("NOTHING IS LOST" if not risk else ("THE WAGE HOLDS +%d" % from if paid else "BACK TO +%d" % Items.falls_to(from)))), 566, 484, 18, Pal.STAIN)
	say(ci, "SIGNED", 566, 532, 16, Pal.HIDE)
	if not G.gear: say(ci, "YOUR GOLD: %s" % G.commas(b.count("gold")), 1222, 676, 14, FormArt.PALE, 2)
	say(ci, "FOR THE TOWN", MARK.x, 480, 16, FormArt.PALE, 1)
	var up := can_sign()
	FormArt.button("off" if not up else ("hot" if hover == "go" else "on")).draw(ci)
	var l := "PENDING" if busy() else ("FINISHED" if top else ("SIGN HERE" if up else "NO GRAVE SALT"))
	say(ci, l, 731, 619, minf(37, 290.0 / Ink.width(l, 1.0)), Pal.CREAM if up else Pal.BON2, 1, Pal.INK)

func _rest(plus: int) -> Array:
	return FormArt.place(plus, FIG, 80, 640, 1.0, 206)

func _draw_fig() -> void:
	if it.is_empty() or phase == "out" and res == "win":
		return # it has left the page
	var plus := _shown()
	var r := _rest(plus)
	FormArt.engraving(plus).draw(fig, Transform2D(0, Vector2(r[1], r[1]), 0, r[0]))
	var y: float = r[0].y
	say(fig, "FIG. %d" % (plus + 1), 98, 628, 17, Pal.STAIN)
	var k := Art.tier(plus)
	var at: Array = {4: [Vector2(54, 112), Vector2(96, 128)], 5: [Vector2(26, -92), Vector2(72, 30)]}.get(k, [Vector2(142, -70), Vector2(158, 40)]) # what the label points at, and its way there
	var a: Vector2 = Vector2(FIG, y) + at[0] * r[1]
	var b: Vector2 = Vector2(FIG, y) + at[1] * r[1]
	for l: Array in [[[a.x, a.y, b.x, b.y, FIG + 140, 500], PARTS[k], FIG + 146, 520], [[FIG - 126, 544, FIG - 80, 506, FIG - 16, 492], "A HANDLE", FIG - 136, 560]]:
		fig.draw_polyline(Quill.curve(l[0], true), Pal.INK, 3.0, true)
		say(fig, l[1], l[2], l[3], 17, Pal.INK, 1)

static func _u(x: float, a: float, b: float) -> float:
	return clampf((x - a) / (b - a), 0.0, 1.0)

## Overshoots a little and settles.
static func _pop(x: float) -> float:
	return 1.0 + 2.7 * pow(x - 1.0, 3.0) + 1.7 * pow(x - 1.0, 2.0)

func _draw_live() -> void:
	if not open:
		return
	var ci := live
	var out := phase == "out"
	var win := out and res == "win"
	var p := t / dur if phase == "rite" else 0.0
	if phase == "load": # the things drop into the drawing
		var i := 0
		for k: String in ROWS:
			var u := pow(_u(t - i * 0.12, 0.0, 0.5), 3.0)
			if used[k] and u < 1.0:
				var at := Vector2(612, ROWS[k]).lerp(Vector2(FIG, 366), u) - Vector2(0, sin(u * PI) * 90)
				FormArt.thing(k).draw(ci, Transform2D(u * 5.0, Vector2.ONE * 0.86 * (1.0 - u * 0.4), 0, at))
			i += 1
	_draw_name(ci, _u(p, 0.0, 0.2) if phase == "rite" else (1.0 if phase in ["hush", "out"] else 0.0))
	if out:
		_draw_mark(ci, win)
		if not win: _draw_damage(ci)
	_draw_hand(ci, p)
	if win: _draw_prize(ci)
	for b in bits:
		var z: float = b[7] * (1.0 - pow(b[5] / b[6], 3.0))
		var a: float = b[2].angle() if b[0] in ["spark", "gold"] else b[3]
		if z > 0.05: FormArt.bit(b[0]).draw(ci, Transform2D(a, Vector2(z, z), 0, b[1]))
	if out: _draw_verdict(ci)
	if flash > 0.45:
		ci.draw_rect(Rect2(-900, -700, 3080, 2120), Color(flash_c, 0.92 if flash > 0.7 else 0.5))

func _draw_name(ci: CanvasItem, k: float) -> void:
	if k <= 0.0:
		return
	var q := PackedVector2Array()
	var w := 0.9 + 0.2 * FormArt.rnd(tries)
	for i in int(120 * k) + 1:
		var u := i / 120.0
		q.append(Vector2(650 + u * 226 + sin(u * 40 * w) * 12, 532 + sin(u * 31 * w) * 19 * (1 - u * 0.5) + cos(u * 17) * 8))
	if q.size() > 1:
		ci.draw_polyline(q, Pal.INK, 5.0, true)
	if k < 1.0:
		FormArt.nib().draw(ci, Transform2D(0, q[-1]))

func _draw_mark(ci: CanvasItem, win: bool) -> void:
	if t < 0.1:
		return
	var word := "GRANTED" if win else "REFUSED"
	var h := minf(46, 236.0 / Ink.width(word, 1.0))
	var z := 1.0 + 0.7 * (1.0 - _u(t, 0.1, 0.18))
	FormArt.mark(win, Ink.width(word, h) + 36, h * 1.9).draw(ci, Transform2D(-0.13, Vector2(z, z), 0, MARK))
	ci.draw_set_transform(MARK, -0.13, Vector2(z, z))
	say(ci, word, 0, 0, h, Pal.INK if win else Pal.BLOOD, 1)
	ci.draw_set_transform(Vector2.ZERO)
	if res == "saved" and t > 0.45: # the coin that settled it
		var u := _pop(_u(t, 0.45, 0.7))
		FormArt.thing("wage").draw(ci, Transform2D(0.2, Vector2(maxf(0.08, absf(cos((1 - u) * 4))), 1) * 1.25 * u, 0, MARK + Vector2(84, -32)))

## Red crosses through what the town takes back, and a tear down the page.
func _draw_damage(ci: CanvasItem) -> void:
	if t < 0.3 or res == "saved":
		return
	var gone := 1.0 - _u(t, dur - 0.4, dur)
	var q := Quill.new()
	if res == "fall":
		for i in 5:
			var u := 1.0 - pow(1.0 - _u(t, 0.55 + i * 0.16, 0.71 + i * 0.16), 3.0)
			if u > 0 and gone > 0.5:
				q.ink(Quill.curve([FIG - 150, 150 + i * 62, FIG - 150 + 150 * u, 120 + i * 70, FIG - 150 + 300 * u, 170 + i * 58], true), 9.0, Pal.BLOOD, true)
	var w := 30.0 * (1.0 - pow(1.0 - _u(t, 0.3, 0.7), 3.0)) * gone
	if w > 1.0:
		var a := []
		var b := []
		for i in 10:
			var x := FIG + 150 + (FormArt.rnd(i + 3) - 0.5) * 46 - i * 9
			var y := 16.0 + i * 75
			a.append_array([x - w * (1 - i / 11.0), y])
			b = [x + w * (1 - i / 11.0), y] + b
		q.solid(Quill.poly(a + b), Color("4a1615"), Quill.NONE, 5.0)
	q.draw(ci)

func _draw_hand(ci: CanvasItem, p: float) -> void:
	var tap := 0
	var at := Vector2(MARK.x + 20, -800)
	var r := 0.0
	match phase:
		"rite":
			at.y = lerpf(-800, MARK.y - 330, _pop(_u(p, 0.2, 0.38)) if p > 0.2 else 0.0)
			at.x += sin(now * 1.3) * 16
			r = sin(now * 1.8) * 0.02
			for k: float in TAPS:
				var d := (p - k) * dur
				if d > -0.24 and d < 0.0: tap = clampi(int((1.0 + d / 0.24) * 5.0), 0, 4)
		"hush":
			var u := 1.0 - pow(1.0 - _u(t, 0, dur * 0.6), 3.0)
			at.y = MARK.y - 330 - 100 * u
			r = 0.05 * u + sin(now * 44) * 0.004
		"out":
			if t < 0.1: at.y = lerpf(MARK.y - 430, MARK.y - 136, pow(t / 0.1, 3.0))
			elif t < 0.42: at.y = MARK.y - 136
			else: at.y = lerpf(MARK.y - 136, -800, pow(_u(t, 0.42, 0.87), 3.0))
	if at.y < -680:
		return
	var h := clampf(1.0 - (MARK.y - 136 - at.y) / 330.0, 0.2, 1.0) # its shadow draws together as it comes down
	FormArt.shadow().draw(ci, Transform2D(0, Vector2(lerpf(1.35, 0.95, h), lerpf(1.35, 1.0, h)), 0, MARK + Vector2(30 * (1 - h), 10)))
	FormArt.hand(tap).draw(ci, Transform2D(r, at))

## It worked: the hammer climbs off the page in colour, is held up, and goes back.
func _draw_prize(ci: CanvasItem) -> void:
	var rest := _rest(to)
	var hero := FormArt.place(to, 560, 24, 538)
	var k := 1.0 - pow(1.0 - _u(t, 0, 0.34), 3.0)
	var end := _u(t, dur - 0.45, dur)
	var glory := (1.0 - pow(1.0 - _u(t, 0.1, 0.4), 3.0)) * (1.0 - pow(_u(t, dur - 0.5, dur), 3.0)) * (1.25 if new_look() else 0.82)
	if glory > 0.0:
		FormArt.rays(0, new_look()).draw(ci, Transform2D(now * 0.22, Vector2(glory, glory), 0, hero[0]))
		FormArt.rays(1, new_look()).draw(ci, Transform2D(-now * 0.16 + 0.2, Vector2(glory, glory), 0, hero[0]))
		FormArt.star().draw(ci, Transform2D(0, Vector2(glory, glory), 0, hero[0]))
	if t < 0.5: # between two shapes, all light
		var old := _rest(from)
		var z: float = lerpf(old[1], hero[1], k) * (1.0 + t * 0.35)
		FormArt.hammer(to if int(t * 9) % 2 else from).draw(ci, Transform2D(0, Vector2(z, z), 0, old[0].lerp(hero[0], k)), Pal.CREAM if t < 0.3 else Pal.FLAME)
		return
	var b := _pop(_u(t, 0.5, 0.9))
	var back := end * end * (3.0 - 2.0 * end)
	var s: float = lerpf(hero[1] * lerpf(1.34, 1.0, b), rest[1], back)
	FormArt.hammer(to, int(now * 9.0), t > 1.15 and t < 1.35).draw(ci, Transform2D((1.0 - b) * -0.12, Vector2(s, s), 0, hero[0].lerp(rest[0], back)))

func _draw_verdict(ci: CanvasItem) -> void:
	var at: float = {"win": 0.62, "fall": 0.62 + (from - to) * STEP}.get(res, 0.5)
	var k := (1.0 - pow(1.0 - _u(t, at, at + 0.16), 3.0)) * (1.0 - pow(_u(t, dur - 0.3, dur), 3.0))
	if t < at or k <= 0.0:
		return
	var fall := res == "fall"
	ci.draw_rect(Rect2(640 - 1100 * k, 616 - 75 * k, 2200 * k, 150 * k), Pal.STAIN if fall else Pal.INK)
	if k < 0.7:
		return
	var w: Array = {
		"win": ["+%d" % to, SAYS[to] if new_look() else "THE TOWN APPROVES", Pal.FLAME, Pal.YEL2, 84.0],
		"keep": ["REFUSED", "TRY AGAIN WITH A NICER SIGNATURE", Pal.BONE, Pal.BON2, 62.0],
		"fall": ["BACK TO +%d" % to, "SEE APPENDIX C: CONFISCATED PARTS", Color("ff8a6a"), Pal.RED, 62.0],
		"saved": ["REFUSED, BUT PAID", "THE TOWN TOOK YOUR WAGE AND LOOKED AWAY", Pal.CREAM, Pal.BON2, 62.0]}[res]
	var z := lerpf(1.8, 1.0, _pop(_u(t, at + 0.05, at + 0.35)))
	ci.draw_set_transform(Vector2(640, 594), 0, Vector2(z, z))
	say(ci, w[0], 0, 0, w[4], w[2], 1, Pal.INK, w[3])
	ci.draw_set_transform(Vector2.ZERO)
	say(ci, w[1], 640, 662, 25, Pal.CREAM, 1, Pal.INK)
