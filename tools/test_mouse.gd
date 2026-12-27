extends Node
## Plays with real mouse and key events only: walking, attacking, drinking, the tooltips and the second presses.
## Every number a tooltip shows is measured on a foe that does not fight back. Started by the bot's --mouse flag.
var fails := 0
var m
var h: Hero

func ok(what: String, good: bool, note := "") -> void:
	if not good: fails += 1
	print("%s  %s  %s" % ["PASS" if good else "FAIL", what, note])

func _frames(n := 2) -> void:
	for i in n: await get_tree().process_frame

func _wait(s: float) -> void:
	var t0: float = G.fx.now
	while G.fx.now - t0 < s: await get_tree().process_frame

func _point(p: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = get_viewport().get_final_transform() * p
	e.global_position = e.position
	Input.parse_input_event(e)

func _button(p: Vector2, down: bool, b := MOUSE_BUTTON_LEFT) -> void:
	_point(p)
	var e := InputEventMouseButton.new()
	e.button_index = b
	e.position = get_viewport().get_final_transform() * p
	e.global_position = e.position
	e.pressed = down
	Input.parse_input_event(e)

## Down and up again before the next frame, the way a trackpad taps.
func _click(p: Vector2, b := MOUSE_BUTTON_LEFT) -> void:
	_button(p, true, b)
	_button(p, false, b)
	await _frames()

func _tap(k: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.pressed = down
		Input.parse_input_event(e)
	await _frames(1)

func _at(p: Vector3) -> Vector2:
	return G.cam.unproject_position(p)

func _foe(at: Vector3, k := "brute") -> Foe:
	m.spawn(k, at)
	var e: Foe = G.foes[-1]
	e.position = at
	e.spawn_t = 0.0
	e.speed = 0.0
	e.cd = 999.0
	e.max_hp = 1e9
	e.hp = 1e9
	e.stag_max = 1e9
	e.yaw = G.yaw_of(h.position - at)
	e.rotation.y = e.yaw
	return e

## Everything still, he stands at p looking -Z, and the camera has caught up.
func _calm(p := Vector3.ZERO) -> void:
	_button(Vector2(320, 100), false)
	_button(Vector2(320, 100), false, MOUSE_BUTTON_RIGHT)
	await _frames(3)
	for e in G.foes: e.queue_free()
	G.foes.clear()
	m.timers.clear()
	m.stop_t = 0.0
	m.slow_t = 0.0
	m.prey = null
	h.forget()
	h.position = p
	h.goal = p
	h.moving = false
	h.yaw = 0.0
	h.lock = 0.0
	h.vel_t = 0.0
	h.buf = ""
	h.dashes = 2
	h.dash_t = 0.0
	h.wrath = 0.0
	h.invuln = 0.0
	h.hp = h.max_hp
	h.crit = 0.0
	for k in h.cds: h.cds[k] = 0.0
	await _wait(0.6)

## What one hit of this many times his attack may come to: 10% either way.
func _is(got: float, mult: float, n := 1) -> bool:
	return got >= h.atk * mult * n * 0.895 and got <= h.atk * mult * n * 1.105

func _ready() -> void:
	m = G.main
	h = G.hero
	m.wave_i = 99
	m.wave_t = -999.0
	m.bot = null
	for part: String in ["walking", "bottles", "tips", "skills", "twice"]: # --only=skills,twice runs just those
		var args := OS.get_cmdline_user_args()
		if not Array(args).any(func(a): return a.begins_with("--only=") and not part in a.get_slice("=", 1).split(",")):
			await call("_" + part)
	print("RESULT %s" % ("ALL PASS" if fails == 0 else "%d FAILED" % fails))
	get_tree().quit()

func _walking() -> void:
	await _calm()
	var to := Vector3(2.0, 0, 1.0)
	await _click(_at(to))
	ok("a quick click sends him walking", h.moving and h.goal.distance_to(to) < 0.1)
	await _wait(0.9)
	ok("and he stops there", h.position.distance_to(to) < 0.2 and not h.moving, str(h.position))
	await _calm()
	for k in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_A, KEY_S, KEY_D, KEY_F, KEY_TAB]: await _tap(k)
	await _wait(0.2)
	ok("arrows, A, S, D, F and TAB do nothing", h.position.length() < 0.01 and h.lock <= 0 and h.dashes == 2 and h.flasks == 3)
	_button(_at(Vector3(0, 0, -3)), true)
	await _wait(0.2)
	_point(_at(Vector3(3, 0, 0)))
	await _frames(3)
	ok("held down, he follows the pointer", h.goal.x > 1.0 and h.moving, str(h.goal))
	var e := _foe(h.position + Vector3(1.8, 0, 0))
	_point(_at(e.position))
	await _wait(0.5)
	ok("a walk that crosses a foe stays a walk", e.hp == e.max_hp and m.prey == null)

	await _calm()
	e = _foe(Vector3(0, 0, -4.5))
	await _click(_at(e.position + Vector3(0, 1.0, 0)))
	ok("a click on a foe picks it", m.prey == e)
	await _wait(1.4)
	var d := h.position.distance_to(e.position) - e.radius
	ok("one click: he walks up and swings once", e.hp < e.max_hp and _is(e.max_hp - e.hp, 1.0) and m.prey == null, "%d damage from %.1f m" % [e.max_hp - e.hp, d])
	await _calm()
	e = _foe(Vector3(0, 0, -2.4))
	_button(_at(e.position + Vector3(0, 1.0, 0)), true)
	await _wait(1.3)
	ok("held on a foe, he goes on swinging", e.max_hp - e.hp > h.atk * 3.5, "%d damage" % (e.max_hp - e.hp))
	var other := _foe(e.position + Vector3(1.6, 0, -0.8))
	e.hp = 1.0
	await _wait(1.3)
	ok("and takes the next one when it falls", m.hold == "hunt" and m.prey == other and other.hp < other.max_hp, "%s, pointer at %s, next at %s" % [m.hold, m.aim, other.position])
	await _calm()
	e = _foe(Vector3(0, 0, -2.2))
	await _click(_at(Vector3(0, 0, -1.2)), MOUSE_BUTTON_RIGHT)
	await _wait(0.3)
	ok("right button: a swing where he stands", _is(e.max_hp - e.hp, 1.0) and h.position.length() < 0.8, "%d damage, moved %.1f m" % [e.max_hp - e.hp, h.position.length()])
	_button(_at(Vector3(0, 0, -1.2)), true, MOUSE_BUTTON_RIGHT)
	await _wait(1.0)
	ok("held down it goes on", e.max_hp - e.hp > h.atk * 2.5, "%d damage" % (e.max_hp - e.hp))

	await _calm(Vector3(0, 0, 0))
	G.room.solids.append([Vector3(0, 0, -2.5), 1.0])
	await _click(_at(Vector3(0.05, 0, -4.6)))
	await _wait(1.6)
	ok("he walks round what is in the way", h.position.distance_to(Vector3(0.05, 0, -4.6)) < 0.25, str(h.position))
	await _calm()
	await _click(_at(Vector3(0, 0, -2.5)))
	await _wait(1.2)
	ok("sent into something solid, he stops beside it", not h.moving, str(h.position))
	G.room.solids.pop_back()

	await _calm()
	G.panel.show_up()
	await _frames()
	await _click(G.panel._find("close").get_center())
	await _wait(0.2)
	ok("closing the character panel is not an order", not G.panel.open and not h.moving)
	m.drop_chest(Vector3(0, 0, -3.5))
	await _wait(1.0)
	await _click(_at(m.chest.position + Vector3(0, 0.5, 0)))
	await _wait(1.4)
	ok("a click on the chest opens it", m.chest.opened)
	m.enter(1) # the chest is something solid; a new room is not
	m.wave_i = 99
	m.wave_t = -999.0

func _bottles() -> void:
	await _calm()
	h.hp = 100.0
	await _tap(KEY_2)
	await _wait(0.8)
	ok("2 drinks the second bottle", h.bottles == [true, false, true], str(h.bottles))
	ok("and heals what the tooltip says", absf(h.hp - 100.0 - h.sip()) < 1.0, "%d" % (h.hp - 100.0))
	h.hp = 100.0
	await _tap(KEY_2)
	await _wait(0.8)
	ok("an empty bottle does nothing", h.hp == 100.0 and h.flasks == 2)
	for q in [[KEY_1, [false, false, true]], [KEY_3, [false, false, false]]]:
		h.hp = 100.0
		await _tap(q[0])
		await _wait(0.8)
		ok("%s drinks its own" % OS.get_keycode_string(q[0]), h.bottles == q[1] and h.hp > 100.0)
	h.refill()
	ok("a new place fills one", h.flasks == 1 and h.bottles[0])
	h.flasks = 3

func _tips() -> void:
	await _calm()
	var tip: Tip = G.hud.tip
	var o := Vector2(tip.size.x * 0.5, tip.size.y - Altar.SIZE.y - 1)
	var spots := {"DASH": o + Vector2(-92, 42), "1": o + Vector2(83.4, 42), "2": o + Vector2(95, 42), "3": o + Vector2(106.6, 42)}
	for k: String in Altar.AT: spots[k] = o + Altar.AT[k]
	var wrong := []
	for k: String in spots:
		_point(spots[k])
		await _wait(0.4)
		if not tip.visible or tip.on != k: wrong.append(k)
	ok("the pointer brings up a tooltip on every skill, the dash and each bottle", wrong.is_empty(), str(wrong))
	await _click(spots.Q)
	ok("clicking a skill does not send him walking", not h.moving)
	_point(Vector2(320, 90))
	await _wait(0.2)
	ok("and it goes away again", not tip.visible)
	var bad := ""
	for w: String in Tip.WORDS.values():
		for c in w: if c != " " and not c in Px.KEYS: bad += c
	ok("the lettering has every character used", bad == "", bad)

## Casts k with a dummy in front and returns the damage it took.
func _cast(k: Key, e: Foe) -> float:
	var hp := e.hp
	_point(_at(e.position))
	await _frames(2)
	await _tap(k)
	return hp

func _skills() -> void:
	var s: Dictionary = Hero.SK
	await _calm()
	var e := _foe(Vector3(0, 0, -3.0))
	var hp := await _cast(KEY_Q, e)
	await _wait(0.45)
	ok("Q: damage and distance as written", _is(hp - e.hp, s.Q.dmg) and absf(h.position.length() - s.Q.speed * s.Q.time) < 0.75, "%d, %.1f m of %.1f" % [hp - e.hp, h.position.length(), s.Q.speed * s.Q.time])
	await _calm()
	e = _foe(Vector3(0, 0, -5.5))
	hp = await _cast(KEY_W, e)
	await _wait(0.8)
	var rows := roundi((hp - e.hp) / h.atk / s.W.dmg)
	ok("W: each row as written", rows > 0 and _is(hp - e.hp, s.W.dmg, rows), "%d in %d rows" % [hp - e.hp, rows])
	await _calm()
	e = _foe(Vector3(0, 0, -2.4))
	hp = await _cast(KEY_E, e)
	await _wait(0.3)
	ok("E: a plain punch as written", _is(hp - e.hp, s.E.dmg), "%d" % (hp - e.hp))
	await _calm()
	e = _foe(Vector3(0, 0, -2.4))
	e.act = "test"
	e.act_t = 9.0
	e._open_counter(1.0)
	hp = await _cast(KEY_E, e)
	await _wait(0.3)
	ok("E: a counter as written", _is(hp - e.hp, s.E.dmg * Foe.RIPOSTE * h.crit_dmg) and e.broken > 1.5, "%d" % (hp - e.hp))
	await _calm()
	e = _foe(Vector3(0, 0, -1.6))
	hp = await _cast(KEY_R, e)
	await _wait(1.45)
	var turns := roundi((hp - e.hp) / h.atk / s.R.dmg)
	ok("R: about as many turns as written", absi(turns - int((s.R.time - 0.12) / s.R.tick)) <= 2, "%d turns" % turns)
	hp = e.hp
	await _wait(0.5)
	ok("R: the last cut as written", hp - e.hp >= h.atk * s.R.end * 0.89 and hp - e.hp <= h.atk * (s.R.end * 1.11 + s.R.dmg * 2.3), "%d" % (hp - e.hp))
	await _calm()
	e = _foe(Vector3(0, 0, -3.0))
	h.wrath = 100.0
	var back := h.back
	h.back = 1.0 # its cuts come from every side, some of them from behind
	hp = await _cast(KEY_V, e)
	await _wait(2.4)
	h.back = back
	ok("V: cuts and the last one as written", _is(hp - e.hp, s.V.dmg * s.V.cuts + s.V.end), "%d" % (hp - e.hp))

func _until(k: String, t: float) -> void:
	for i in 400:
		if h.again.has(k) and h.again[k].t >= t: return
		await get_tree().process_frame

func _twice() -> void:
	var s: Dictionary = Hero.SK
	await _calm(Vector3(0, 0, 3.0))
	var e := _foe(Vector3(0, 0, 0.0))
	await _cast(KEY_Q, e)
	await _until("Q", 0.1)
	var hp := e.hp
	await _tap(KEY_Q)
	await _wait(0.5)
	ok("Q Q: back to where he began, for what it says", h.position.distance_to(Vector3(0, 0, 3.0)) < 0.8 and _is(hp - e.hp, s.Q.again.dmg), "%s, %d" % [h.position, hp - e.hp])
	ok("Q Q: and only once", not h.again.has("Q") and h.cds.Q > 0)
	for good in [true, false]:
		await _calm(Vector3(0, 0, 3.0))
		e = _foe(Vector3(0, 0, -2.0))
		await _cast(KEY_W, e)
		await _until("W", s.W.again.at if good else 0.2)
		hp = e.hp
		await _tap(KEY_W)
		await _wait(0.2)
		ok("W W %s" % ("on yellow: double" if good else "early: the plain burst"), _is(hp - e.hp, s.W.again.dmg * (s.W.again.good if good else 1.0)), "%d" % (hp - e.hp))
	await _calm()
	e = _foe(Vector3(0, 0, -2.4))
	await _cast(KEY_W, e)
	await _wait(s.W.again.wait + 0.8)
	ok("W: left alone, the ribs go and the offer with them", not h.again.has("W"))
	await _calm()
	await _tap(KEY_E)
	await _wait(0.4)
	ok("E: a miss offers nothing", not h.again.has("E"))
	for blue in [true, false]:
		await _calm()
		e = _foe(Vector3(0, 0, -2.4))
		if blue:
			e.act = "test"
			e.act_t = 9.0
			e._open_counter(1.0)
		await _cast(KEY_E, e)
		await _until("E", 0.1)
		hp = e.hp
		var down := e.broken
		var t0: float = G.fx.now
		await _tap(KEY_E)
		await _wait(0.55)
		var soft := Foe.SOFT if blue else 1.0
		ok("E E %s" % ("after a counter: three times as hard, and longer on its knees" if blue else "after a punch: the plain lamp"), _is(hp - e.hp, s.E.again.dmg * (s.E.again.good if blue else 1.0) * soft) and (not blue or e.broken > down - (G.fx.now - t0) + s.E.again.down - 0.1), "%d" % (hp - e.hp))
	await _calm()
	e = _foe(Vector3(0, 0, -4.2))
	_point(_at(h.position))
	await _frames(2)
	await _tap(KEY_R)
	await _until("R", s.R.again.at)
	ok("R: out of reach of the plain spin", e.hp == e.max_hp)
	await _tap(KEY_R)
	ok("R R on the moment: deeper", h.deep and h.spin_t > 0.9)
	await _wait(0.6)
	ok("R R: now it reaches", e.hp < e.max_hp)
	while h.spin_t > 0: await get_tree().process_frame
	await _wait(0.05)
	hp = e.hp
	await _wait(0.6)
	ok("R R: the headstones come down as written", _is(hp - e.hp, s.R.again.end), "%d" % (hp - e.hp))
	await _calm()
	await _tap(KEY_R)
	await _until("R", 0.3)
	var left := h.spin_t
	await _tap(KEY_R)
	ok("R R too soon: the chance is gone, the spin is not", not h.deep and not h.again.has("R") and h.spin_t > left - 0.1)
	await _wait(0.2)
	_point(_at(Vector3(3, 0, 0)))
	await _tap(KEY_SPACE)
	await _wait(0.1)
	ok("the dash breaks off R and leaves nothing behind", h.spin_t <= 0 and not h.deep and not is_instance_valid(h.saw) and h.again.is_empty())
