extends Node
## Plays with real key presses only: moving, aiming, fighting, looting and the character panel.
## Started by the bot's --keys flag.
var fails := 0
var m
var h: Hero
var p: CharPanel
var b: Bag

func ok(what: String, good: bool, note := "") -> void:
	if not good: fails += 1
	print("%s  %s  %s" % ["PASS" if good else "FAIL", what, note])

func _frames(n := 2) -> void:
	for i in n: await get_tree().process_frame

func _hold(k: Key, down := true) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)

func _tap(k: Key) -> void:
	_hold(k)
	await _frames()
	_hold(k, false)
	await _frames()

func _calm() -> void:
	h.lock = 0
	h.vel_t = 0
	h.spin_t = 0
	h.buf = ""
	h.dashes = 2
	h.dash_t = 0
	h.wrath = 0
	for k in h.cds: h.cds[k] = 0.0

func _foe(at: Vector3, k := "brute") -> Foe:
	m.spawn(k, at)
	var e: Foe = G.foes[-1]
	e.position = at
	e.spawn_t = 0.0
	e.speed = 0.0
	e.cd = 999.0
	e.max_hp = 1e9
	e.hp = 1e9
	return e

func _clear() -> void:
	for e in G.foes: e.queue_free()
	G.foes.clear()

## Presses arrows until the choice stands on such a zone.
func _to(act: String, f := Callable()) -> bool:
	for i in 80:
		var z := p._under()
		if z.get("act", "") == act and (not f.is_valid() or f.call(z.arg)): return true
		var want := Rect2()
		for q in p.zones:
			if q.act == act and (not f.is_valid() or f.call(q.arg)): want = q.r
		var d := want.get_center() - p.mouse
		var was := p.mouse
		await _tap((KEY_RIGHT if d.x > 0 else KEY_LEFT) if absf(d.x) > absf(d.y) else (KEY_DOWN if d.y > 0 else KEY_UP))
		if p.mouse == was:
			await _tap((KEY_RIGHT if d.x > 0 else KEY_LEFT) if absf(d.x) <= absf(d.y) else (KEY_DOWN if d.y > 0 else KEY_UP))
	return false

func _ready() -> void:
	m = G.main
	h = G.hero
	p = G.panel
	b = G.bag
	_clear()
	m.wave_i = 99
	m.wave_t = -999.0
	m.bot = null
	m.controls(true, false)

	# walking: up on the keyboard is up on the screen
	for c: Array in [[KEY_UP, Vector2.UP], [KEY_DOWN, Vector2.DOWN], [KEY_LEFT, Vector2.LEFT], [KEY_RIGHT, Vector2.RIGHT]]:
		_calm()
		h.position = Vector3.ZERO
		await _frames(60)
		var a: Vector3 = h.position
		_hold(c[0])
		await _frames(15)
		_hold(c[0], false)
		await _frames(2)
		var way: Vector2 = G.cam.unproject_position(h.position) - G.cam.unproject_position(a)
		ok("%s walks that way on screen" % OS.get_keycode_string(c[0]), way.length() > 5 and way.normalized().dot(c[1]) > 0.97, str(way.round()))
	var stop: Vector3 = h.position
	await _frames(10)
	ok("letting go stops him", h.position.distance_to(stop) < 0.05)

	# aiming
	h.position = Vector3.ZERO
	h.yaw = PI
	await _frames()
	ok("with no foes he aims ahead", m.prey == null and h.fwd().dot(m.aim - h.position) > 3)
	var near := _foe(Vector3(0, 0, 2.2))
	var far := _foe(Vector3(0, 0, -5.0))
	await _frames(3)
	ok("he aims at the near foe he faces", m.prey == near)
	_hold(KEY_A)
	var hp := near.hp
	await _frames(20)
	ok("holding A hits it", near.hp < hp and far.hp == 1e9)
	await _frames(60)
	var n: int = m.combo
	ok("and keeps swinging", n >= 3, "%d hits" % n)
	for k: Array in [[KEY_W, "W"], [KEY_F, "F"]]: # pressed in the middle of a swing
		_calm()
		h.hp = h.max_hp * 0.3
		h.flasks = 3
		while h.lock < 0.2: await _frames(1)
		await _tap(k[0])
		await _frames(30)
		ok("%s works while A is held" % k[1], h.cds.W > 0 if k[1] == "W" else h.flasks == 2)
		await _frames(60)
	_hold(KEY_A, false)
	await _frames(40)
	_calm()
	h.position = Vector3.ZERO
	_hold(KEY_UP)
	_hold(KEY_RIGHT)
	await _frames(2)
	ok("walking towards another foe aims at that one", m.prey == far)
	_hold(KEY_UP, false)
	_hold(KEY_RIGHT, false)
	await _frames(30)

	# every skill lands without a pointer
	for k: Array in [[KEY_Q, "Q"], [KEY_W, "W"], [KEY_E, "E"], [KEY_R, "R"], [KEY_V, "V"]]:
		_clear()
		_calm()
		h.position = Vector3.ZERO
		h.yaw = 0.0
		var e := _foe(Vector3(1.6, 0, 1.2))
		await _frames(3)
		_calm()
		if k[1] == "V": h.wrath = 100
		await _tap(k[0])
		await _frames(150)
		ok("%s reaches the foe" % k[1], e.hp < 1e9, G.commas(int(1e9 - e.hp)))
	_clear()
	_calm()
	h.position = Vector3.ZERO
	var boss := _foe(Vector3(0, 0, -3.2), "boss")
	boss.yaw = PI
	boss.rotation.y = PI
	boss.act = "test"
	boss.act_t = 9.0
	boss._open_counter(1.0)
	h.yaw = 0.0
	await _frames(3)
	var was: int = m.counters
	await _tap(KEY_E)
	await _frames(20)
	ok("E counters the blue glow", m.counters == was + 1)
	_clear()
	m.ink(0.0)
	m.hold_t = 0
	await _frames(40)

	# dashing
	for c: Array in [[KEY_SPACE, KEY_LEFT, Vector3(-1, 0, 1)], [KEY_D, KEY_UP, Vector3(-1, 0, -1)]]:
		_calm()
		h.position = Vector3.ZERO
		_foe(Vector3(3, 0, 0))
		_hold(c[1])
		await _frames(2)
		_hold(c[0])
		await _frames(8)
		_hold(c[0], false)
		_hold(c[1], false)
		ok("%s dashes the way he walks, not at the foe" % OS.get_keycode_string(c[0]), h.dashes == 1 and h.position.length() > 1.5 and h.position.normalized().dot(c[2].normalized()) > 0.9, str(h.position))
		_clear()
		await _frames(30)

	# loot
	_calm()
	h.position = Vector3(4, 0, 4)
	Samples.fill(b)
	b.owe(b.open_chest(3, {"counters": 3}))
	m.drop_chest(Vector3(0, 0, 0))
	var ch: Chest = m.chest
	await _frames(90)
	await _tap(KEY_G)
	await _frames(10)
	_hold(KEY_RIGHT)
	_hold(KEY_DOWN)
	await _frames(12)
	_hold(KEY_RIGHT, false)
	_hold(KEY_DOWN, false)
	var at: Vector3 = h.position
	await _frames(40)
	ok("walking away from the chest calls it off", not ch.opened and h.position.distance_to(at) < 0.2)
	await _tap(KEY_G)
	await _frames(100)
	ok("G walks to the chest and opens it", ch.opened)
	await _frames(240)
	var lying: int = ch.drops.size()
	for i in 12:
		if ch.drops.is_empty(): break
		await _tap(KEY_G)
		await _frames(90)
	ok("G picks everything up", lying > 0 and ch.drops.is_empty() and b.owed.is_empty(), "%d things" % lying)

	# the character panel
	b.deepest = 3
	await _tap(KEY_I)
	ok("I opens the panel on something", p.open and p._under().size() > 0)
	var t0: float = m.clock
	var got := await _to("piece", func(i): return Items.def(i).slot == "helm")
	var it: Dictionary = p._under().arg
	await _tap(KEY_ENTER)
	ok("ENTER on a piece goes to EQUIP", got and p.pick.uid == it.uid and p._under().get("act") == "equip" and not b.is_worn(it))
	await _tap(KEY_ENTER)
	ok("ENTER again wears it", b.is_worn(it) and h.max_hp == b.stats().hp)
	await _tap(KEY_LEFT)
	ok("LEFT goes back to the list", p._under().get("act") == "piece")
	await _to("piece", func(i): return Items.def(i).slot == "boots")
	it = p._under().arg
	await _tap(KEY_E)
	ok("E wears a piece at once", b.is_worn(it))
	await _to("worn", func(i): return i is Dictionary and i.uid == it.uid)
	await _tap(KEY_E)
	ok("E on a worn piece takes it off", not b.is_worn(it))
	await _to("worn", func(i): return i is Dictionary and Items.def(i).slot == "blade")
	it = p._under().arg
	it.plus = 0
	await _tap(KEY_ENTER)
	got = await _to("enchant")
	await _tap(KEY_ENTER)
	ok("a blade can be enchanted", got and it.plus == 1, "+%d" % it.plus)
	await _tap(KEY_LEFT)
	got = await _to("piece", func(i): return p._precious(i))
	it = p._under().arg
	await _tap(KEY_ENTER)
	await _to("salvage")
	await _tap(KEY_ENTER)
	ok("salvaging something precious asks first", got and b.has(it) and p.sure == "salvage")
	await _tap(KEY_ENTER)
	ok("and then does it", not b.has(it) and p._under().size() > 0, p._under().get("act", "nothing"))
	for i in 80: b.gain({gear = [Items.make("mercy", 110)], mats = {}})
	await _to("piece")
	for i in 40:
		if p._under().get("act") != "piece": break
		await _tap(KEY_DOWN)
	var l := p._bag_list()
	ok("DOWN scrolls through a long bag to its end", p.scroll.BAG > 0 and p.scroll.BAG == ceili(l.size() / 8.0) - p.bag_rows() and p._under().get("act") == "mat", "row %d of %d" % [p.scroll.BAG, ceili(l.size() / 8.0)])
	await _tap(KEY_TAB)
	ok("TAB turns to the forge", p.tab == "FORGE" and p._under().get("act") == "recipe")
	for e in p._counted(): b.mats[e.id] = 99
	for i in 60: await _tap(KEY_DOWN)
	ok("DOWN reaches the last recipe", p._under().get("arg") == p._recipes()[-1].id)
	var count := b.items.size()
	await _tap(KEY_ENTER)
	await _tap(KEY_ENTER)
	ok("ENTER twice forges it", b.items.size() == count + 1)
	ok("the game waited meanwhile", m.clock == t0)
	await _tap(KEY_TAB)
	ok("the dungeon page opens on DESCEND", p.tab == "DUNGEON" and p._under().get("act") == "go")
	await _tap(KEY_UP)
	await _tap(KEY_LEFT)
	for i in 3: await _tap(KEY_ENTER)
	await _tap(KEY_RIGHT)
	await _tap(KEY_ENTER)
	ok("the starting depth can be chosen", b.start == 2, str(b.start))
	await _tap(KEY_DOWN)
	await _tap(KEY_ENTER)
	ok("leaving a run asks first", p.open and p.sure == "go")
	await _tap(KEY_ENTER)
	await _frames(90)
	ok("and then starts at that depth", not p.open and m.depth == 2 and m.room_i == 0)

	# switching
	await _tap(KEY_TAB)
	ok("TAB: mouse", not m.keys and not m.wasd and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE)
	await _tap(KEY_TAB)
	ok("TAB: WASD", not m.keys and m.wasd)
	await _tap(KEY_TAB)
	ok("TAB: arrows again", m.keys and not m.wasd)
	print("RESULT %s" % ("ALL PASS" if fails == 0 else "%d FAILED" % fails))
	get_tree().quit()
