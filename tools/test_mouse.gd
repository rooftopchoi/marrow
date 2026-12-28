extends Node
## Plays with real mouse and key events only: walking, attacking, drinking, the tooltips, the leap, the key screen, dragging icons along the bar and the way in.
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
	if snap != "":
		m.bots = p
	var e := InputEventMouseMotion.new()
	e.position = get_viewport().get_final_transform() * p
	e.global_position = e.position
	Input.parse_input_event(e)

func _button(p: Vector2, down: bool, b := MOUSE_BUTTON_RIGHT) -> void: # the right one walks
	_point(p)
	var e := InputEventMouseButton.new()
	e.button_index = b
	e.position = get_viewport().get_final_transform() * p
	e.global_position = e.position
	e.pressed = down
	Input.parse_input_event(e)

## Down and up again before the next frame, the way a trackpad taps.
func _click(p: Vector2, b := MOUSE_BUTTON_RIGHT) -> void:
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
	_button(Vector2(320, 100), false, MOUSE_BUTTON_LEFT)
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
	if snap != "": # the bot wants pictures of the lesson, nothing else
		var half := OS.get_cmdline_user_args().has("--second")
		if half: m.lesson._begin(5)
		await _teach(not half, half)
		get_tree().quit()
		return
	for part: String in ["walking", "bottles", "tips", "skills", "leaping", "keys", "dragging", "tree", "chest", "entering", "learning"]: # --only=skills,keys runs just those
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
	for k in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_A, KEY_S, KEY_D, KEY_TAB]: await _tap(k)
	await _wait(0.2)
	ok("arrows, A, S, D and TAB do nothing", h.position.length() < 0.01 and h.lock <= 0 and h.dashes == 2 and h.flasks == 3)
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
	await _click(_at(Vector3(0, 0, -1.2)), MOUSE_BUTTON_LEFT)
	await _wait(0.3)
	ok("left button: a swing where he stands", _is(e.max_hp - e.hp, 1.0) and h.position.length() < 0.8, "%d damage, moved %.1f m" % [e.max_hp - e.hp, h.position.length()])
	_button(_at(Vector3(0, 0, -1.2)), true, MOUSE_BUTTON_LEFT)
	await _wait(1.0)
	ok("held down it goes on", e.max_hp - e.hp > h.atk * 2.5, "%d damage" % (e.max_hp - e.hp))
	# swinging with one button and sent away with the other
	var from := h.position
	await _click(_at(Vector3(0, 0, 3.0)))
	await _wait(0.5)
	ok("a right click sends him off, though the left button is still down", h.position.z > from.z + 1.2 and h.moving, "%s to %s" % [from, h.position])
	var was := e.hp
	await _wait(0.25)
	ok("and he does not swing on the way", e.hp == was and h.lock <= 0)
	await _wait(0.8)
	ok("once he is there he goes on swinging", h.position.z > 2.6 and m.swings and h.combo_t > 0, str(h.position))
	_button(_at(Vector3(0, 0, -1.2)), false, MOUSE_BUTTON_LEFT)
	for away in [Vector3(0, 0, 3.0), Vector3(-3.0, 0, 1.0), Vector3(2.4, 0, 2.0)]: # tapping, and the click comes at any moment of a swing
		var bad := []
		for late in 12:
			await _calm()
			e = _foe(Vector3(0, 0, -1.9))
			for i in 3:
				await _click(_at(Vector3(0, 0, -1.2)), MOUSE_BUTTON_LEFT)
				await _frames(4)
			await _frames(late)
			await _click(_at(away))
			await _wait(1.3)
			if h.position.distance_to(away) > 0.5: bad.append([late, h.position])
		ok("tapped out of a swing to %s at any moment" % away, bad.is_empty(), str(bad))
	await _calm()
	e = _foe(Vector3(0, 0, -1.9))
	var beside := _foe(Vector3(1.6, 0, 1.2))
	_button(_at(Vector3(0, 0, -1.2)), true, MOUSE_BUTTON_LEFT)
	await _wait(0.4)
	_button(_at(beside.position + Vector3(0, 0.6, 0)), true)
	await _wait(0.2)
	ok("in the middle of swinging a right click on a foe is a way out as well", m.prey == null and m.hold == "walk")
	_button(_at(Vector3(-3.0, 0, 2.5)), true)
	await _wait(1.0)
	ok("with both buttons down the walking one counts", h.position.distance_to(Vector3.ZERO) > 3.4 and h.combo_t <= 0.0, str(h.position))
	_button(_at(Vector3(-3.0, 0, 2.5)), false)
	_button(_at(Vector3(-3.0, 0, 2.5)), false, MOUSE_BUTTON_LEFT)
	await _wait(1.0)
	ok("nothing goes on by itself afterwards", not m.swings and not m.waits and h.lock <= 0 and not h.moving)
	await _calm()
	e = _foe(Vector3(0, 0, -2.4))
	_button(_at(e.position + Vector3(0, 1.0, 0)), true)
	await _wait(0.8)
	_point(_at(Vector3(0.5, 0, 3.0)))
	await _wait(1.2)
	ok("held on a foe and pulled away from it, he comes along", m.prey == null and m.hold == "walk" and h.position.z > 2.5 and h.combo_t <= 0.0, str(h.position))
	var counts := []
	for weave in [false, true]: # walking out of a swing must not be a way to swing faster
		await _calm()
		e = _foe(Vector3(0, 0, -1.9))
		seed(5)
		var n := 0
		if not weave: _button(_at(Vector3(0, 0, -1.2)), true, MOUSE_BUTTON_LEFT)
		var t0: float = G.fx.now
		var blows := [0, 0.0]
		var tally := func() -> void:
			if h.lock > blows[1]: blows[0] += 1
			blows[1] = h.lock
		get_tree().process_frame.connect(tally)
		while G.fx.now - t0 < 2.8:
			if weave:
				await _click(_at(Vector3(0.0, 0, -0.6 + 0.4 * (n % 2))))
				await _click(_at(Vector3(0, 0, -1.2)), MOUSE_BUTTON_LEFT)
				n += 1
			else:
				await get_tree().process_frame
		get_tree().process_frame.disconnect(tally)
		counts.append(blows[0])
	ok("clicking to and fro is no faster than holding", counts[1] <= counts[0] and counts[0] >= 7, "%d swings against %d" % [counts[1], counts[0]])
	_button(_at(Vector3(0, 0, -1.2)), false, MOUSE_BUTTON_LEFT)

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
	await _click(G.panel._find("close").get_center(), MOUSE_BUTTON_LEFT)
	await _wait(0.2)
	ok("closing the character panel is not an order", not G.panel.open and not h.moving)
	G.gear = true
	m.drop_chest(Vector3(0, 0, -3.5))
	await _wait(1.0)
	await _click(_at(m.chest.position + Vector3(0, 0.5, 0)), MOUSE_BUTTON_LEFT)
	ok("on a chest the swinging button walks as well", h.moving and h.lock <= 0)
	await _wait(1.4)
	ok("a click on the chest opens it", m.chest.opened)
	m.enter(1) # the chest is something solid; a new room is not
	G.gear = false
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
	var spots := {}
	for k: String in Keys.row + ["DASH", "1", "2", "3"]: spots[k] = o + Tip.place(k)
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
	await _wait(0.3)
	ok("Q: damage as written, and he stays where he is", _is(hp - e.hp, s.Q.dmg) and h.position.length() < 0.01, "%d" % (hp - e.hp))
	var z0 := 7.0
	await _calm(Vector3(0, 0, z0))
	var line: Array = [2.5, 6.0, s.Q.reach - 0.2, s.Q.reach + s.Q.wide + 1.4].map(func(z): return _foe(Vector3(0, 0, z0 - z), "thug"))
	var beside := _foe(Vector3(s.Q.wide + 1.2, 0, z0 - 5.0), "thug")
	await _cast(KEY_Q, line[0])
	var far := 0.0
	while h.cuts.size() == 0: await _frames(1)
	while h.cuts.size():
		far = z0 - h.cuts[0][1].z
		await _frames(1)
	var took: Array = line.map(func(f): return f.max_hp - f.hp)
	ok("Q: through everyone as far as written, once each, and nobody past it or beside it", took.slice(0, 3).all(func(d): return _is(d, s.Q.dmg)) and took[3] == 0 and beside.hp == beside.max_hp and absf(far - s.Q.reach) < 0.6, "%s, %.1f m" % [took, far])
	await _calm()
	G.room.solids.append([Vector3(0, 0, -5.0), 1.0])
	e = _foe(Vector3(0, 0, -8.0), "thug")
	await _cast(KEY_Q, e)
	await _wait(0.7)
	ok("Q: a wall stops it", e.hp == e.max_hp and h.cuts.is_empty())
	G.room.solids.pop_back()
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

func _down(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)

## Holds the leap's key and lets go when the bar stands at t. Returns the dummy's health just before that.
func _leap(at: Vector3, t: float, e: Foe) -> float:
	_point(_at(at))
	await _frames(2)
	_down(KEY_F, true)
	while h.dig < 0: await get_tree().process_frame
	while h.dig >= 0 and h.dig < t: await get_tree().process_frame
	var hp := e.hp
	_down(KEY_F, false)
	return hp

func _leaping() -> void:
	var s: Dictionary = Hero.SK.F
	await _calm()
	var e := _foe(Vector3(0, 0, -4.4))
	var hp := await _leap(Vector3(0, 0, -3.0), 0.1, e)
	await _wait(0.7)
	ok("F, a tap: a leap to the pointer that lands as written, and no more", _is(hp - e.hp, s.dmg) and h.position.distance_to(Vector3(0, 0, -3.0)) < 0.3 and h.dig < 0 and h.can_act(), "%d at %s" % [hp - e.hp, h.position])
	await _calm(Vector3(0, 0, 3.0))
	e = _foe(Vector3(6, 0, -6))
	await _leap(Vector3(0, 0, -9.0), 0.1, e)
	await _wait(0.7)
	ok("F: never further than written", absf(3.0 - h.position.z - s.reach) < 0.3, str(h.position))
	for q: Array in [["on the mark", s.at, true], ["at the near edge of the mark", s.at - s.tol + 0.03, true], ["too soon", s.at - s.tol - 0.08, false], ["too late", s.at + s.tol + 0.05, false]]:
		await _calm()
		e = _foe(Vector3(0, 0, -5.6)) # out of reach of the landing, inside that of the quake
		hp = await _leap(Vector3(0, 0, -0.6), q[1], e)
		ok("F: the landing did not reach it", hp == e.max_hp)
		await _wait(0.8)
		ok("F, let go %s: %s" % [q[0], "earthquake as written" if q[2] else "nothing"], _is(hp - e.hp, s.end) if q[2] else e.hp == hp, "%d" % (hp - e.hp))
		ok("and the bar says so", h.dug[1] == ("good" if q[2] else ("soon" if q[1] < s.at else "late")), h.dug[1])
	await _calm()
	e = _foe(Vector3(0, 0, -5.6))
	_point(_at(Vector3(0, 0, -0.6)))
	await _frames(2)
	_down(KEY_F, true)
	await _wait(s.full + 0.5)
	ok("F, never let go: it ends by itself, without a quake", h.dig < 0 and e.hp == e.max_hp and h.dug[1] == "late")
	_down(KEY_F, false)
	await _calm()
	_down(KEY_F, true)
	await _wait(0.9)
	h.invuln = 0.0
	hp = h.hp
	h.wound(100.0, Vector3(3, 0, 0))
	ok("dug in, blows do as much as written", absf(hp - h.hp - 100.0 * h.taken * s.brace) < 0.5 and h.dig > 0, "%.1f" % (hp - h.hp))
	_point(_at(Vector3(3, 0, 0)))
	await _tap(KEY_SPACE)
	await _wait(0.1)
	ok("a dash gets him away", h.dig < 0 and h.rig.position.y == 0.0 and h.dash_safe > 0)
	_down(KEY_F, false)
	await _calm()
	await _tap(KEY_R)
	await _wait(0.3)
	_point(_at(Vector3(3, 0, 0)))
	await _tap(KEY_SPACE)
	await _wait(0.1)
	ok("the dash breaks off R and leaves nothing behind", h.spin_t <= 0 and not is_instance_valid(h.saw))
	await _calm()
	e = _foe(Vector3(0, 0, -2.4))
	await _cast(KEY_E, e)
	await _wait(0.4)
	hp = e.hp
	await _tap(KEY_E)
	await _wait(0.5)
	ok("a second press of a skill does nothing", e.hp == hp and h.cds.E > 0)

## Clicks a line of the key screen, then presses something.
func _bind(a: String, k: int) -> void:
	for z: Array in G.binds.zones:
		if z[1] == a:
			await _click(z[0].get_center(), MOUSE_BUTTON_LEFT)
			break
	if k > 0: await _tap(k)
	else: await _click(Vector2(320, 40), -k)
	await _frames(3)

func _keys() -> void:
	const FILE := "user://keys_test.json"
	await _calm()
	Keys.path = FILE
	await _tap(KEY_ESCAPE)
	await _frames(3)
	ok("ESC pauses", m.paused)
	await _click(G.hud.btns.keys.get_center(), MOUSE_BUTTON_LEFT)
	await _frames(3)
	ok("the pause screen leads to the keys", G.binds.open)
	await _bind("Q", KEY_W)
	ok("Q onto W: the two trade places", Keys.of.Q == KEY_W and Keys.of.W == KEY_Q and Keys.row == ["W", "Q", "E", "R", "F", "V"], str(Keys.row))
	await _bind("go", -MOUSE_BUTTON_LEFT)
	ok("the mouse buttons trade as well", Keys.of.go == -MOUSE_BUTTON_LEFT and Keys.of.swing == -MOUSE_BUTTON_RIGHT)
	await _bind("F", KEY_ESCAPE)
	ok("ESC leaves a key alone, and the screen open", Keys.of.F == KEY_F and G.binds.open and G.binds.pick == "")
	await _bind("dash", KEY_T)
	ok("a free key is simply taken", Keys.of.dash == KEY_T and Keys.short("dash") == "T")
	var codes := Keys.of.values()
	ok("no key does two things", codes.all(func(c): return codes.count(c) == 1))
	Keys.of = {}
	Keys.start(FILE)
	ok("they are still there next time", Keys.of.Q == KEY_W and Keys.of.go == -MOUSE_BUTTON_LEFT and Keys.of.dash == KEY_T)
	await _tap(KEY_ESCAPE)
	await _frames(3)
	ok("ESC closes the screen, not the pause", not G.binds.open and m.paused)
	await _click(G.hud.btns.on.get_center(), MOUSE_BUTTON_LEFT)
	await _frames(3)
	ok("GO ON goes on, and is not a swing", not m.paused and h.lock <= 0 and not h.moving)
	var e := _foe(Vector3(0, 0, -3.0))
	await _cast(KEY_W, e)
	ok("W now does what Q did", h.cds.Q > 0 and h.cds.W == 0)
	await _calm()
	await _click(_at(Vector3(2, 0, 1)), MOUSE_BUTTON_LEFT)
	ok("and the left button walks", h.moving and h.goal.distance_to(Vector3(2, 0, 1)) < 0.1)
	Keys.put("bag", -MOUSE_BUTTON_XBUTTON1)
	await _click(Vector2(320, 90), MOUSE_BUTTON_XBUTTON1)
	ok("the skill tree opens from a mouse button too", G.tree.open and not G.panel.open)
	await _tap(KEY_ESCAPE)
	await _frames(3)
	await _tap(KEY_SPACE)
	ok("the old key of the dash is dead, the new one works", h.dashes == 2)
	await _tap(KEY_T)
	ok("T dashes", h.dashes == 1)
	var tip: Tip = G.hud.tip
	_point(Vector2(tip.size.x * 0.5, tip.size.y - Altar.SIZE.y - 1) + Tip.place("Q"))
	await _wait(0.4)
	ok("the tooltip follows the plate", tip.on == "Q" and Tip.place("Q").x == Altar.X[1])
	_point(Vector2(320, 90))
	for bad: String in ["{", "[]", '{"Q": 87, "W": 87}', '{"Q": "x", "go": -4, "E": 4194305}']: # broken files
		var f := FileAccess.open(FILE, FileAccess.WRITE)
		f.store_string(bad)
		f.close()
		Keys.start(FILE)
		codes = Keys.of.values()
		if codes.size() != Keys.LIST.size() or not codes.all(func(c): return codes.count(c) == 1 and Keys.usable(c)):
			ok("a broken file does no harm", false, bad)
	var older := Keys.LIST.keys().filter(func(a): return a != "form")
	var f2 := FileAccess.open(FILE, FileAccess.WRITE) # from before there was a hammer to better, by somebody who had H for something else
	f2.store_string(JSON.stringify(older.reduce(func(d, a):
		d[a] = Keys.LIST[a][1] if a != "Q" else KEY_H
		return d, {})))
	f2.close()
	Keys.start(FILE)
	codes = Keys.of.values()
	ok("a new action steps aside for keys that were chosen before it came", Keys.of.Q == KEY_H and Keys.of.W == KEY_W and Keys.of.form != KEY_H and codes.all(func(c): return codes.count(c) == 1), Keys.called("form"))
	Keys.path = ""
	Keys.reset()
	ok("AS IT WAS puts everything back", Keys.LIST.keys().all(func(a): return Keys.of[a] == Keys.LIST[a][1]) and Keys.row == Keys.SKILLS)
	DirAccess.remove_absolute(FILE)

## An icon taken off the bar with the left button and put down on another one, while the game goes on.
func _dragging() -> void:
	const FILE := "user://drag_test.json"
	await _calm()
	Keys.reset()
	Keys.path = FILE
	var tip: Tip = G.hud.tip
	var o := Vector2(tip.size.x * 0.5, tip.size.y - Altar.SIZE.y - 1)
	var pull := func(a: String, b: Vector2) -> void:
		_button(o + Tip.place(a), true, MOUSE_BUTTON_LEFT)
		await _frames(2)
		_point((o + Tip.place(a) + b) * 0.5 + Vector2(0, -20))
		await _frames(2)
		_point(b)
		await _frames(2)
	var drop := func(b: Vector2) -> void:
		_button(b, false, MOUSE_BUTTON_LEFT)
		await _frames(2)
	await pull.call("Q", o + Tip.place("W"))
	var t0: float = G.fx.now
	await _frames(4)
	ok("the icon is in his hand, over the other one, and the game goes on", G.hud.lift.off and G.hud.lift.onto == "W" and not m.paused and G.fx.now > t0 and h.lock <= 0)
	await drop.call(o + Tip.place("W"))
	ok("Q dropped on W: keys and places are traded", Keys.of.Q == KEY_W and Keys.of.W == KEY_Q and Keys.row == ["W", "Q", "E", "R", "F", "V"], str(Keys.row))
	ok("that was neither a swing nor a step", h.lock <= 0 and not h.moving and not m.swings and G.hud.lift.held == "")
	var e := _foe(Vector3(0, 0, -3.0))
	await _cast(KEY_W, e)
	ok("the new key casts it at once", h.cds.Q > 0 and h.cds.W == 0)
	await _calm()
	Keys.of = {}
	Keys.start(FILE)
	ok("it is still so next time", Keys.of.Q == KEY_W and Keys.of.W == KEY_Q)
	Keys.reset()
	await pull.call("E", o + Tip.place("DASH"))
	await drop.call(o + Tip.place("DASH"))
	ok("E dropped on the dash", Keys.of.E == KEY_SPACE and Keys.of.dash == KEY_E and Keys.row == Keys.SKILLS, str(Keys.row))
	Keys.reset()
	await pull.call("1", o + Tip.place("R"))
	await drop.call(o + Tip.place("R"))
	ok("a bottle dropped on R", Keys.of["1"] == KEY_R and Keys.of.R == KEY_1)
	Keys.reset()
	Keys.put("Q", KEY_T)
	Keys.put("E", KEY_Y)
	var was := Keys.row.duplicate()
	await pull.call("Q", o + Tip.place("E"))
	await drop.call(o + Tip.place("E"))
	ok("two on keys of the player's own change places too", Keys.of.Q == KEY_Y and Keys.of.E == KEY_T and Keys.row.find("Q") == was.find("E") and Keys.row.find("E") == was.find("Q"), "%s, %s" % [was, Keys.row])
	Keys.reset()
	var before := Keys.of.duplicate()
	await pull.call("Q", Vector2(320, 120))
	await drop.call(Vector2(320, 120))
	ok("dropped on nothing it goes back, and that is no swing", Keys.of == before and h.lock <= 0)
	await _click(o + Tip.place("Q"), MOUSE_BUTTON_LEFT)
	ok("a click alone changes nothing", Keys.of == before and G.hud.lift.held == "" and h.lock <= 0)
	await pull.call("Q", o + Tip.place("W"))
	await _tap(KEY_ESCAPE)
	await drop.call(o + Tip.place("W"))
	ok("ESC lets go of it and does not pause", Keys.of == before and not m.paused)
	await pull.call("Q", o + Tip.place("W"))
	await _tap(KEY_SPACE)
	ok("he can dash with an icon in the hand", h.dashes == 1 and G.hud.lift.off)
	await drop.call(Vector2(320, 120))
	Keys.path = ""
	Keys.reset()
	DirAccess.remove_absolute(FILE)

## From the title to the first wave, the way a player gets there.
## What a hit of this does to a brute that stands still, in times his attack.
func _dealt(k: Key, secs: float, at := Vector3(0, 0, -2.4)) -> float:
	await _calm()
	h.wrath = 100.0
	var e := _foe(at)
	e.act = "test" # does not turn to him: this is its side, so that nothing counts as its back
	e.act_t = 99.0
	e.yaw = PI * 0.5
	e.rotation.y = e.yaw
	_point(_at(at + Vector3(0, 0.4, 0)))
	await _frames(3)
	await _tap(k)
	await _wait(secs)
	return (e.max_hp - e.hp) / h.atk

func _pick(id: String, b := MOUSE_BUTTON_LEFT) -> void:
	await _click(G.tree.spot(id), b)
	await _frames(2)

## Lights exactly these.
func _lit(ids: Array) -> void:
	Bones.take(ids)
	h.recalc()
	h.hp = h.max_hp

func _tree() -> void:
	await _calm()
	Bones.take([])
	h.recalc()
	ok("ten points, nothing lit", Bones.left() == 10 and Bones.lit.is_empty())
	await _click(G.hud.badge.get_center(), MOUSE_BUTTON_LEFT)
	await _frames(3)
	ok("the button in the corner opens the tree, and is not a swing", G.tree.open and h.lock <= 0)
	var clock: float = m.clock
	await get_tree().create_timer(0.3, true, false, true).timeout
	ok("the game stands still while it is open", m.clock - clock < 0.02, "%.3f s" % (m.clock - clock))
	await _pick("E1")
	ok("a tooth further back has to wait for the one before it", Bones.lit.is_empty() and G.tree.note != "", G.tree.note)
	h.hp = h.max_hp * 0.5
	var hp := h.max_hp
	await _pick("S1")
	ok("a click lights GOOD MARROW: 20% more health, still half full", Bones.lit == ["S1"] and absf(h.max_hp - hp * 1.2) < 1.0 and absf(h.hp / h.max_hp - 0.5) < 0.01, "%d of %d" % [h.hp, h.max_hp])
	await _pick("E1")
	await _pick("S1", MOUSE_BUTTON_RIGHT)
	ok("the right button cannot take away what something hangs on", Bones.lit == ["S1", "E1"], G.tree.note)
	await _pick("E1", MOUSE_BUTTON_RIGHT)
	await _pick("S1", MOUSE_BUTTON_RIGHT)
	ok("from the back to the front it can", Bones.lit.is_empty() and is_equal_approx(h.max_hp, hp))
	var starts := Bones.LIST.keys().filter(func(id): return Bones.LIST[id].on == "")
	ok("each corner of the mouth begins with one tooth and goes back in a row", starts.size() == 4 and Bones.LIST.keys().all(func(id): return Bones.LIST[id].on == "" or Bones.LIST[Bones.LIST[id].on].kind == Bones.LIST[id].kind) and Bones.LIST.keys().all(func(id): return Bones.LIST.keys().filter(func(k): return Bones.LIST[k].on == id).size() < 2))
	for id in ["S2", "W1", "R1", "Q2", "F2", "Q1", "F1", "V1", "E2", "S4", "S3"]: await _pick(id)
	ok("ten points are ten points", Bones.lit.size() == 10 and Bones.left() == 0 and not Bones.has("S3"), G.tree.note)
	await _click(G.tree.btns.reset.get_center(), MOUSE_BUTTON_LEFT)
	ok("START OVER gives them all back", Bones.left() == 10 and is_equal_approx(h.max_hp, hp))
	await _click(G.tree.btns.close.get_center(), MOUSE_BUTTON_LEFT)
	ok("DONE closes it", not G.tree.open)
	await _tap(KEY_I)
	ok("so does its key open it", G.tree.open)
	await _tap(KEY_I)
	ok("and close it", not G.tree.open and h.lock <= 0)
	await _tap(KEY_G)
	ok("there is no inventory, and nothing to pick up yet", not G.panel.open and m.chest == null and h.lock <= 0)

	# what each of them really does
	var a0 := h.atk
	_lit(["S2", "S3", "Q1", "F1", "V1", "E2", "S4"])
	ok("STRONG BACK: 10% more attack. SPARE TOOTH: a third dash", is_equal_approx(h.atk, a0 * 1.1) and h.dash_max == 3)
	h.invuln = 0.0
	h.wound(100.0, Vector3(3, 0, 0))
	ok("OILED COAT: 15% less damage", absf(h.max_hp - h.hp - 85.0) < 0.1, "%.1f of 100" % (h.max_hp - h.hp))
	_lit([])
	var far: float = await _dealt(KEY_Q, 1.7)
	_lit(["S2", "W1", "R1", "Q2", "Q1"])
	var back: float = await _dealt(KEY_Q, 1.7)
	ok("NOTHING STAYS BURIED: the cut hits again on its way back, for 60%", _is(back * h.atk, 3.4 * 1.6) and _is(far * h.atk, 3.4), "%.2f, without %.2f" % [back, far])
	ok("DEEPER THAN SIX: 15 m", is_equal_approx(h.sk.Q.reach, 15.0) and Hero.SK.Q.reach == 11.0)
	_lit([])
	var w0: float = await _dealt(KEY_W, 1.3)
	var bare: bool = h.guard_t > 0
	_lit(["S2", "W1", "S3", "R2", "W2"])
	var w1: float = await _dealt(KEY_W, 1.3)
	ok("GOOD SOIL: 30% more", w1 / w0 > 1.1 and w1 / w0 < 1.55, "%.2f to %.2f" % [w0, w1])
	h.hp = h.max_hp
	h.invuln = 0.0
	h.wound(100.0, Vector3(3, 0, 0))
	ok("PICKET FENCE: 30% less damage after it hit, on top of the coat", not bare and h.guard_t > 0 and absf(h.max_hp - h.hp - 70.0 * 0.85) < 0.1, "%.1f of 100" % (h.max_hp - h.hp))
	await _wait(4.2)
	ok("for four seconds", h.guard_t <= 0)
	_lit(["S1", "E1", "Q1", "F1", "V1", "E2"])
	await _calm()
	var e := _foe(Vector3(0, 0, -1.9))
	h.hp = h.max_hp * 0.5
	_point(_at(e.position))
	await _frames(3)
	await _tap(KEY_E)
	await _wait(0.4)
	ok("WARM HANDS: a punch gives back 5%", absf(h.hp / h.max_hp - 0.55) < 0.002, "%.3f" % (h.hp / h.max_hp))
	await _calm()
	e = _foe(Vector3(0, 0, -1.9))
	h.hp = h.max_hp * 0.5
	e.act = "test"
	e.act_t = 9.0
	e._open_counter(1.0)
	_point(_at(e.position))
	await _frames(3)
	await _tap(KEY_E)
	while e.broken <= 0 and e.blue: await get_tree().process_frame
	var down := e.broken
	await _frames(3)
	ok("a counter 15%, and it stays down half as long again", absf(h.hp / h.max_hp - 0.65) < 0.002 and absf(down - Foe.KNEEL[0] * 1.5) < 0.1, "%.3f, %.2f s" % [h.hp / h.max_hp, down])
	_lit([])
	var r0: float = await _dealt(KEY_R, 2.4)
	_lit(["S2", "W1", "R1", "S3", "R2"])
	var r1: float = await _dealt(KEY_R, 2.4)
	ok("WET CLAY: 25% more", r1 / r0 > 1.05 and r1 / r0 < 1.45, "%.2f to %.2f" % [r0, r1])
	await _calm()
	await _tap(KEY_R)
	await _wait(0.5)
	h.invuln = 0.0
	h.wound(100.0, Vector3(3, 0, 0))
	ok("DUST IN THE AIR: half the damage while he turns, on top of the coat", h.spin_t > 0 and absf(h.max_hp - h.hp - 50.0 * 0.85) < 0.1, "%.1f of 100" % (h.max_hp - h.hp))
	_lit(["S2", "W1", "R1", "Q2", "F2", "Q1", "F1", "V1"])
	ok("STEADY HANDS: the mark is half as wide again", is_equal_approx(h.sk.F.tol, Hero.SK.F.tol * 1.5))
	await _calm()
	e = _foe(Vector3(0, 0, -3.4))
	h._quake()
	await _wait(0.7)
	var q0 := (e.max_hp - e.hp) / h.atk
	await _wait(1.0)
	var q1 := (e.max_hp - e.hp) / h.atk - q0
	ok("AFTERSHOCK: the ground breaks again, for 40%", _is(q0 * h.atk, 10.0) and _is(q1 * h.atk, 4.0), "%.2f and %.2f" % [q0, q1])
	ok("SHORT MOURNING: wrath fills 30% faster", is_equal_approx(h.wrath_mul, 1.3))
	_lit(["S1", "E1", "V2"])
	await _calm()
	e = _foe(Vector3(0, 0, -2.4))
	h.wrath = 100.0
	h.hp = h.max_hp * 0.3
	_point(_at(e.position))
	await _frames(3)
	await _tap(KEY_V)
	await _wait(2.6)
	ok("THE WAKE: LAST RITES gives back 35%", absf(h.hp / h.max_hp - 0.65) < 0.002, "%.3f" % (h.hp / h.max_hp))
	# kept
	Bones.path = "user://test_tree.json"
	Bones.save()
	Bones.start("user://test_tree.json")
	ok("the tree is kept from one evening to the next", Bones.lit == ["S1", "E1", "V2"], str(Bones.lit))
	var f := FileAccess.open("user://test_tree.json", FileAccess.WRITE)
	f.store_string('{"lit": ["V2", "S1", "S1", 7, "NOPE", "Q2", "Q1"]}')
	f.close()
	Bones.start("user://test_tree.json")
	ok("a file somebody has been in only lights what the rules allow", Bones.lit == ["S1", "Q1"], str(Bones.lit))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_tree.json"))
	Bones.start("")
	h.recalc()

## A click on one of the places of THE FORM.
func _sign(z: String) -> void:
	await _click((G.form.get_global_transform_with_canvas() * G.form.spot(z)).get_center(), MOUSE_BUTTON_LEFT)
	await _frames(2)

## The end of a boss: the chest falls, he opens it, walks over what is in it and spends it on THE FORM.
func _chest() -> void:
	m.enter(2)
	m.wave_i = 99
	m.wave_t = -999.0
	await _calm(Vector3(3.5, 0, 3.5))
	var b: Bag = G.bag
	b._fresh()
	b.changed.emit()
	await _frames(3)
	ok("before the first chest nobody has heard of THE FORM", not G.hud.knows_form() and G.hud.badge2.size == Vector2.ZERO)
	await _tap(KEY_H)
	ok("and its key does nothing", not G.form.open and h.lock <= 0)
	var boss := _foe(Vector3(-1.0, 0, -1.0), "boss")
	m.boss_down(boss)
	G.foes.erase(boss)
	ok("what the boss leaves is his at once", b.owed.size() >= 7 and b.owed.all(func(q): return not q.has("gear")), str(b.owed))
	var due := {}
	for q: Dictionary in b.owed: due[q.id] = due.get(q.id, 0) + q.count
	for i in 60:
		await _wait(0.1)
		if m.chest and m.chest.ready_to_open(): break
	var c: Chest = m.chest
	ok("a chest stands there", c != null and c.ready_to_open())
	await _click(_at(c.position + Vector3(0, 0.4, 0)))
	await _wait(3.6)
	ok("the walking button walks up and opens it", c.opened and h.lock <= 0)
	for i in 40: # a lucky chest holds more, and takes longer
		if c.way == Vector3.INF: await _wait(0.1)
	ok("then the way on is open", c.way != Vector3.INF)
	var gold: Array = c.drops.filter(func(d): return d.id == "gold")
	ok("gold lies about in heaps, and everything there is picked up by walking", c.drops.all(func(d): return d.auto() and d.landed) and gold.size() + int(b.count("gold") > 0) >= 3, "%d heaps left" % gold.size())
	for i in 8:
		if c.drops.is_empty(): break
		await _tap(KEY_G)
		await _wait(1.2)
	ok("the loot key fetches the rest", c.drops.is_empty() and due.keys().all(func(k): return b.count(k) == due[k]) and b.owed.is_empty(), str(b.mats))
	ok("he owns gold and what enchanting takes, and no gear to put on", not G.gear and b.items.is_empty() and b.mats.keys().all(func(k): return k in ["gold", Items.SALT, Items.DUST, Items.WAGE]), str(b.mats.keys()))
	await _tap(KEY_I)
	ok("no key opens a bag: this one is the skill tree", G.tree.open and not G.panel.open)
	await _tap(KEY_I)
	await _wait(0.3)
	ok("now the button for THE FORM is there", G.hud.knows_form() and G.hud.badge2.size.x > 0)
	await _click(G.hud.badge2.get_center(), MOUSE_BUTTON_LEFT)
	await _frames(3)
	var f: Form = G.form
	ok("a click on it opens the sheet, and is not a swing", f.open and not G.panel.open and h.lock <= 0)
	var clock: float = m.clock
	await get_tree().create_timer(0.3, true, false, true).timeout
	ok("the game stands still behind it", m.clock - clock < 0.02)
	b._add({Items.SALT: 40, Items.DUST: 40, Items.WAGE: 5})
	var a0 := h.atk
	f.dust = true
	await _frames(3)
	await _sign("go")
	ok("signing decides and saves at once", b.weapon_plus() == 1 and f.busy() and b.count(Items.SALT) == 39 + due[Items.SALT])
	ok("but nobody is told before the stamp comes down", f.told() == 0)
	await _frames(3)
	await _tap(KEY_H)
	ok("nobody leaves while the Hand is over the page", f.open)
	while f.busy(): await get_tree().process_frame
	ok("then it says +1, and he hits harder", f.told() == 1 and h.atk > a0, "%d, was %d" % [h.atk, a0])
	await _sign("dust")
	ok("the box can be ticked off", not f.dust)
	b.weapon().plus = 8
	f._idle()
	await _sign("wage")
	ok("from +4 on a wage can go in", f.wage)
	b.weapon().plus = 0
	b.mats.erase(Items.SALT)
	f._idle()
	await _frames(3)
	await _sign("go")
	ok("without Grave Salt nothing is signed", b.weapon_plus() == 0 and not f.busy())
	await _sign("leave")
	ok("LEAVE puts it away, and the world is there again", not f.open and G.cam.cull_mask != 0 and h.lock <= 0)
	await _tap(KEY_H)
	ok("its key opens it", f.open and G.cam.cull_mask == 0)
	await _tap(KEY_H)
	ok("and closes it", not f.open and G.cam.cull_mask != 0)
	await _tap(KEY_H)
	await _tap(KEY_ESCAPE)
	ok("so does ESC, and that is not a pause", not f.open and not m.paused and G.cam.cull_mask != 0)
	Keys.put("form", KEY_B)
	await _tap(KEY_H)
	ok("on another key the old one is dead", not f.open)
	await _tap(KEY_B)
	await _tap(KEY_B)
	ok("and the new one opens and closes it", not f.open and G.cam.cull_mask != 0)
	Keys.reset()
	h.position = c.way + (G.flat(Vector3.ZERO) - c.way).normalized() * 2.4
	await _wait(0.6)
	await _click(_at(c.way))
	await _wait(2.6)
	ok("the way on leads to town", m.room_i == m.TOWN and m.town != null and m.chest == null, "room %d" % m.room_i)
	b._fresh()
	b.changed.emit()

func _entering() -> void:
	m.first = 0
	m.wave_t = 0.0
	m.load_room(0, "title")
	m.state = m.St.TITLE
	await _frames(6)
	await _click(Vector2(500, 60), MOUSE_BUTTON_LEFT)
	await _frames(3)
	ok("a click beside the button starts nothing", m.state == m.St.TITLE and m.fade_to == 0)
	await _click(G.hud.btns.enter.get_center(), MOUSE_BUTTON_LEFT)
	while m.tale == null: await get_tree().process_frame
	ok("ENTER GAME opens on the story", m.state == m.St.TALE)
	var shots := [0]
	var t0: float = G.fx.now
	while m.tale and G.fx.now - t0 < 40.0:
		if m.tale.n != shots[-1]: shots.append(m.tale.n)
		await get_tree().process_frame
	ok("which tells itself, all of it, in under half a minute", shots.size() == Tale.SHOTS.size() and G.fx.now - t0 < 30.0, "%.1f s, %d pictures" % [G.fx.now - t0, shots.size()])
	while m.fade > 0 or m.lesson == null: await get_tree().process_frame
	h = G.hero
	await _wait(3.0)
	ok("then the lesson, outside, with nobody but the dummy", m.state == m.St.PLAY and G.room.theme == "yard" and G.foes.size() == 1 and G.foes[0] is Dummy and m.wave_i == 0)
	await _click(m.lesson.card.get_center())
	ok("a click on the card is not a walk", not h.moving)
	await _teach(true, false)
	m.lesson._begin(Lesson.STEPS.size() - 1)
	await _wait(2.6)
	await _walk_in()
	while m.lesson != null or m.fade > 0: await get_tree().process_frame
	h = G.hero
	ok("the mouth leads to Rib Street, and he starts fresh", m.room_i == 0 and G.room.theme == "street" and G.foes.is_empty() and h.cds.values().all(func(c): return c == 0) and h.wrath == 0 and h.hp == h.max_hp and h.flasks == 3 and m.total == 0 and m.kills == 0 and m.counters == 0)
	await _wait(3.4)
	ok("and they come", m.wave_i == 1 and G.foes.size() > 0, "%d of them" % G.foes.size())
	# and once more, in a hurry
	m.load_room(0, "title")
	m.state = m.St.TITLE
	await _frames(6)
	await _tap(KEY_ENTER)
	while m.tale == null or m.fade > 0: await get_tree().process_frame
	await _tap(KEY_SPACE)
	t0 = G.fx.now
	while m.lesson == null or m.fade > 0: await get_tree().process_frame
	ok("any key skips the story", G.fx.now - t0 < 2.0, "%.1f s" % (G.fx.now - t0))
	h = G.hero
	await _frames(4)
	h.position = Room.at(0, 8.0)
	await _click(_at(Room.at(0, 11.0)))
	await _wait(1.0)
	ok("nobody gets in while the teeth are shut", m.lesson != null and not m.lesson.gone and h.position.distance_to(Room.at(0, Room.MOUTH)) > 2.0, "%.1f m away" % h.position.distance_to(Room.at(0, Room.MOUTH)))
	await _click(m.lesson.btn.get_center(), MOUSE_BUTTON_LEFT)
	while m.lesson != null or m.fade > 0: await get_tree().process_frame
	ok("SKIP goes straight to the street", m.state == m.St.PLAY and G.room.theme == "street")

## Goes through the whole lesson the way a player does. With `snap` it takes pictures on the way.
var snap := ""
func _shot(what: String) -> void:
	if snap != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://shots/%s_%s.png" % [snap, what])

## Waits for the next card, or says that it did not come.
func _card(id: String, secs := 9.0) -> void:
	var t0: float = G.fx.now
	while m.lesson.id() == id and G.fx.now - t0 < secs: await get_tree().process_frame
	ok("card %s: done by doing it" % id, m.lesson.id() != id, "%.1f s, %d of %d" % [G.fx.now - t0, m.lesson.got, Lesson.STEPS[m.lesson.n].need])
	if m.lesson.id() == id: # so that the others are tested all the same
		m.lesson._begin(m.lesson.n + 1)
	await _wait(0.3)

func _near(p: Vector3) -> void:
	await _click(_at(p))
	var t0: float = G.fx.now
	while h.position.distance_to(p) > 0.3 and G.fx.now - t0 < 3.0: await get_tree().process_frame
	await _wait(0.2)

## The second half of the lesson by itself, so that both can be tested at the same time.
func _learning() -> void:
	m.start_run(0, false, true)
	while m.lesson == null or m.fade > 0: await get_tree().process_frame
	m.lesson._begin(5)
	await _teach(false, true)

func _teach(first: bool, second: bool) -> void:
	var l: Lesson = m.lesson
	var d: Dummy = l.dummy
	h = G.hero
	h.crit = 0.0
	var mark := func() -> Vector2: return _at(Vector3(0, 0.4, 0))
	if first:
		await _basics(l, d, mark)
	if second:
		await _tools(l, d, mark)

func _basics(l: Lesson, d: Dummy, mark: Callable) -> void:
	await _shot("go")
	await _tap(KEY_Q)
	await _wait(0.5)
	ok("a skill that was not asked for does not turn the page", l.id() == "go" and l.got == 0)
	for i in 3:
		await _near(l.ring())
		if i == 0: await _shot("go1")
	await _card("go")
	_button(mark.call(), true)
	await _wait(1.6)
	await _shot("swing")
	await _wait(1.0)
	_button(mark.call(), false)
	await _card("swing")
	for i in 2:
		_point(_at(Room.at(-3.0 if i else 3.0, -3.0)))
		await _tap(KEY_SPACE)
		await _wait(0.12)
		if i == 0: await _shot("dash")
		await _wait(0.5)
	await _card("dash")
	await _near(Room.at(0, -2.0))
	# once too early, then right
	while d.due < 0: await get_tree().process_frame
	await _wait(0.2)
	_point(_at(Room.at(0.3, -1.0)))
	await _tap(KEY_SPACE)
	while d.due >= 0: await get_tree().process_frame
	await _wait(0.2)
	ok("a dash too early is told so", l.id() == "dodge" and l.said.begins_with("SAFE, BUT TOO EARLY") and l.done_t < 0, l.said)
	await _shot("dodge0")
	await _near(Room.at(0, -2.0))
	while d.due < 0 or d.due > 0.22: await get_tree().process_frame
	await _shot("dodge1")
	_point(_at(Room.at(0.3, 1.5)))
	await _tap(KEY_SPACE)
	await _card("dodge")
	ok("then he is hurt, so that a bottle does something", h.hp < h.max_hp * 0.5)
	await _shot("drink")
	await _tap(KEY_2)
	await _card("1")
	ok("and it did", h.hp > h.max_hp * 0.85)

func _tools(l: Lesson, d: Dummy, mark: Callable) -> void:
	await _near(Room.at(-3.6, -3.0))
	var after := {"Q": 0.24, "W": 0.42, "R": 0.7, "V": 1.2, "E": 0.12}
	for k: String in ["Q", "W", "R", "F", "V", "E"]:
		if l.id() != k:
			ok("card %s comes next" % k, false, l.id())
			return
		if k in ["R", "E"]:
			await _near(Room.at(-0.6, -1.9) if k == "R" else Room.at(0.4, -1.7))
		_point(mark.call())
		await _frames(3)
		if k == "Q":
			_point(_at(h.position + (h.position - d.position) * 0.4)) # away from it first: a miss
			await _frames(3)
			await _tap(KEY_Q)
			await _wait(1.0)
			ok("a miss does not count, and need not wait long", l.id() == "Q" and l.done_t < 0 and h.cds.Q <= 0.8, "card %s, %.1f s to wait" % [l.id(), h.cds.Q])
			_point(mark.call())
			await _wait(0.9)
		if k == "F":
			var e := InputEventKey.new()
			e.physical_keycode = KEY_F
			e.keycode = KEY_F
			for late in [false, true]:
				e.pressed = true
				Input.parse_input_event(e.duplicate())
				while h.dig < (h.sk.F.at if late else 0.9): await get_tree().process_frame
				await _shot("F%d" % int(late))
				e.pressed = false
				Input.parse_input_event(e.duplicate())
				await _wait(0.25)
				if not late:
					ok("let go too soon is told so", l.id() == "F" and l.said.begins_with("TOO SOON"), l.said)
					await _wait(1.4)
			await _shot("F2")
		else:
			await _tap(OS.find_keycode_from_string(k))
			await _wait(after[k])
			await _shot(k)
		await _card(k)
	await _near(Room.at(0.3, -1.8))
	while not d.blue: await get_tree().process_frame
	await _wait(0.3)
	await _shot("blue")
	_point(mark.call())
	await _wait(0.4)
	await _tap(KEY_E)
	await _wait(0.12)
	await _shot("counter")
	ok("a counter in the first blue, which lasts two seconds", l.got == 1 and d.broken > 0)
	while d.broken > 0: await get_tree().process_frame
	while not d.blue: await get_tree().process_frame
	while d.blue: await get_tree().process_frame
	await _wait(0.6)
	ok("the second lasts one, and missing it is told", l.got == 1 and l.said.begins_with("TOO LATE"), l.said)
	while not d.blue: await get_tree().process_frame
	h.position = d.position - d.fwd() * 1.8
	h.goal = h.position
	h.moving = false
	await _frames(3)
	_point(mark.call())
	await _tap(KEY_E)
	await _wait(0.3)
	ok("from behind it does not count, and the card says why", l.got == 1 and l.said.begins_with("ONLY FROM"), l.said)
	await _near(Room.at(0.3, -1.8))
	while d.blue: await get_tree().process_frame
	while not d.blue: await get_tree().process_frame
	_point(mark.call())
	await _frames(3)
	await _tap(KEY_E)
	await _card("counter")
	ok("all of it learned: the mouth opens", l.last() and G.room.maw_to > 1.0)
	await _wait(1.0)
	await _shot("open")
	await _wait(2.2)
	await _shot("mouth")
	await _tap(KEY_I)
	ok("the skill tree can be looked at first", G.tree.open)
	await _tap(KEY_ESCAPE)
	await _frames(3)
	await _walk_in()

func _walk_in() -> void:
	var t0: float = G.fx.now
	while m.lesson and not m.lesson.gone and G.fx.now - t0 < 6.0:
		await _click(_at(Room.at(0, Room.MOUTH)))
		await _wait(0.4)
	await _shot("in")
	ok("he walks in", m.lesson != null and m.lesson.gone, "%.1f s" % (G.fx.now - t0))
