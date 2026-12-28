extends Node
## Checks in the running game that every item rule and new deed counter does what its text says.
## Started by the bot's --rules flag.
var fails := 0
var h: Hero
var b: Bag

func ok(what: String, good: bool, note := "") -> void:
	if not good: fails += 1
	print("%s  %s  %s" % ["PASS" if good else "FAIL", what, note])

func _wait(s: float) -> void:
	var t0: float = G.fx.now
	while G.fx.now - t0 < s: await get_tree().process_frame

func _foe(k := "brute", at := Vector3(0, 0, -2.0)) -> Foe:
	for e in G.foes: e.queue_free()
	G.foes.clear()
	return _add(k, at)

func _add(k: String, at: Vector3) -> Foe:
	G.main.spawn(k, at)
	var e: Foe = G.foes[-1]
	e.position = at
	e.spawn_t = 0.0
	e.speed = 0.0
	e.cd = 999.0
	e.yaw = 0.0 if at.z > h.position.z else PI # facing the hero
	e.max_hp = 1e9
	e.hp = 1e9
	return e

func _wear(rule: String) -> void:
	b.worn.clear()
	for e: Dictionary in Items.of_kind("gear"):
		if e.effects.has(rule):
			var it := Items.make(e.id, 100)
			b._own(it)
			b.worn[e.slot] = it
	b.changed.emit()
	h.crit = 0.0

## Damage of one blow with the rule, over the same blow without it.
func _gain(rule: String, e: Foe, blow: Callable) -> float:
	var got := []
	var keep: Variant = h.rules[rule]
	for v: Variant in [0.0, keep]:
		h.rules[rule] = v
		var hp := e.hp
		seed(4)
		blow.call()
		got.append(hp - e.hp)
		e.hp = hp
	h.rules[rule] = keep
	return got[1] / got[0]

## Frames until a 0.2 s step runs, counted after `prep`.
func _frames(prep: Callable) -> int:
	var hit := [false]
	var n := 0
	G.main.stop_t = 0.0
	G.main.slow_t = 0.0
	await get_tree().process_frame
	prep.call()
	G.main.after(0.2, func() -> void: hit[0] = true)
	while not hit[0] and n < 600:
		await get_tree().process_frame
		n += 1
	return n

func _step(ran: Array) -> void:
	ran[0] += 1

## A callback that belongs to no object, only to the script.
static func _loose(ran: Array) -> void:
	G.main.after(0.05, func() -> void: ran[0] += 1)

func _near(a: float, w: float) -> bool:
	return absf(a - w) < 0.02

func _ready() -> void:
	var m = G.main
	h = G.hero
	b = G.bag
	m.wave_i = 99
	m.wave_t = -999.0
	h.position = Vector3.ZERO
	h.yaw = 0.0

	_wear("execute")
	var e := _foe()
	var a := _gain("execute", e, func() -> void: e.hurt(1000.0))
	e.hp = e.max_hp * 0.24
	var z := _gain("execute", e, func() -> void: e.hurt(1000.0))
	ok("THE LONG AMEN: +50% below a quarter health, not above", _near(a, 1.0) and _near(z, 1.5), "%.2f / %.2f" % [a, z])

	_wear("last_stand")
	e = _foe()
	h.hp = h.max_hp * 0.5
	a = _gain("last_stand", e, func() -> void: h._hit([e], 1.0))
	h.hp = h.max_hp * 0.3
	z = _gain("last_stand", e, func() -> void: h._hit([e], 1.0))
	ok("CROWN OF WICKS: +40% below 35% health, not above", _near(a, 1.0) and _near(z, 1.4), "%.2f / %.2f" % [a, z])
	h.hp = h.max_hp

	_wear("kneel_dmg")
	e = _foe()
	a = _gain("kneel_dmg", e, func() -> void: e.hurt(1000.0))
	e.broken = 3.0
	z = _gain("kneel_dmg", e, func() -> void: e.hurt(1000.0))
	ok("KNEEL: +40% while they kneel, not otherwise", _near(a, 1.0) and _near(z, 1.4), "%.2f / %.2f" % [a, z])

	_wear("stagger_reset")
	e = _foe()
	for k in h.cds: h.cds[k] = 5.0
	e._break()
	ok("THIMBLE OF A GOD: a stagger resets Q W E R", ["Q", "W", "E", "R"].all(func(k): return h.cds[k] == 0))

	_wear("counter_wrath")
	e = _foe()
	h.wrath = 10.0
	e._countered()
	ok("THE POLITE LAMP: a counter fills 35 wrath", _near(h.wrath, 45.0), str(h.wrath))

	b.worn.clear()
	b.changed.emit()
	e = _foe()
	e._countered()
	a = e.broken
	_wear("counter_time")
	e = _foe()
	e._countered()
	ok("THE LAMP THAT SAID NO: twice as long on their knees", _near(e.broken / a, 2.0), "%.1f to %.1f s" % [a, e.broken])
	await _wait(0.8)

	_wear("dash_burn")
	h.position = Vector3(0, 0, 2.0)
	e = _foe("thug", Vector3(0, 0, 0.0))
	var side := _add("thug", Vector3(3.0, 0, 0.0))
	h.dashes = 2
	h.dash_t = 0.0
	h.dash(Vector3(0, 0, -6.0))
	await _wait(0.5)
	ok("CANDLE CLOGS: burns what the dash passed, not what it missed", e.hp < e.max_hp and side.hp == side.max_hp, "%d damage" % (e.max_hp - e.hp))

	_wear("dash_extra")
	_foe("thug", Vector3(6, 0, 6))
	await _wait(6.0)
	ok("NINE STEPS AHEAD: three charges come back", h.dash_max == 3 and h.dashes == 3, str(h.dashes))
	b.worn.clear()
	b.changed.emit()
	ok("taking them off goes back to two", h.dash_max == 2 and h.dashes == 2)

	_wear("dash_back")
	h.position = Vector3(0, 0, 2.0)
	h.yaw = 0.0
	e = _foe("brute", Vector3(0, 0, -7.0))
	h.dash(Vector3(0, 0, -6.0))
	await _wait(0.3)
	h.position = Vector3(0, 0, -5.0)
	var hits := []
	for i in 2:
		var hp := e.hp
		seed(4)
		e.hurt(1000.0)
		hits.append(hp - e.hp)
	ok("THE SHADOW'S DEBT: the first hit after a dash is a back attack, the second is not", _near(hits[0] / hits[1], h.back), "x%.2f of x%.2f" % [hits[0] / hits[1], h.back])

	# deed counters
	await _wait(1.0)
	h.dead = false
	h.invuln = 0.0
	h.dash_safe = 0.0
	var n: int = m.dodges
	var hurt: int = m.hits
	h.invuln = 0.5 # a skill's protection
	h.wound(10.0, Vector3.ZERO)
	ok("a skill's protection is not a dodge", m.dodges == n and m.hits == hurt)
	h.invuln = 0.0
	h.dash(Vector3(9, 0, 0))
	for i in 5: h.wound(10.0, Vector3.ZERO)
	ok("dashing through one attack counts once", m.dodges == n + 1 and m.hits == hurt)
	await _wait(1.0)
	h.wound(10.0, Vector3.ZERO)
	ok("being hurt counts as a hit", m.hits == hurt + 1)
	h.invuln = 0.0
	h.dashes = 2
	h.dash_t = 0.0
	h.dash(Vector3(9, 0, 0))
	var hp0 := h.hp
	var safe := 0.0
	var t0: float = G.fx.now
	while h.hp == hp0 and safe < 2.0:
		await get_tree().process_frame
		safe = G.fx.now - t0
		h.wound(10.0, Vector3.ZERO)
	ok("a dash protects for half a second", absf(safe - 0.5) < 0.04, "%.2f s" % safe)
	ok("a dash comes back 30%% slower than the 1.7 seconds it was" % [], is_equal_approx(Hero.DASH.wait, 1.7 * 1.3) and is_equal_approx(h.dash_wait, Hero.DASH.wait * (1.0 - G.bag.stats().dash)), "%.2f s" % h.dash_wait)
	n = m.rite_kills
	h.rites_t = 0.0
	e = _foe("thug")
	e.hp = 1.0
	e.hurt(50.0)
	ok("an ordinary kill is not a LAST RITES kill", m.rite_kills == n)
	h.wrath = 100.0
	h.lock = 0.0
	h.cds.V = 0.0
	e = _foe("thug", h.position + Vector3(0, 0, -3))
	e.hp = 1.0
	h.cast("V", e.position)
	await _wait(2.4)
	ok("a LAST RITES kill is", m.rite_kills == n + 1, "%d" % (m.rite_kills - n))
	e = _foe("boss", Vector3(0, 0, -4))
	n = m.staggers
	e._break()
	ok("staggering the boss counts", m.staggers == n + 1)
	# the chest, from a click across the room to the next depth
	for x in G.foes: x.queue_free()
	G.foes.clear()
	b._fresh()
	b.changed.emit()
	m.enter(2)
	m.wave_i = 99
	m.wave_t = -999.0
	await _wait(0.1)
	h.position = Vector3(5, 0, 5)
	b.rng.seed = 12
	var loot: Dictionary = b.open_chest(m.depth, {"counters": 3})
	var total: int = loot.gear.size() + loot.mats.size()
	b.owe(loot)
	m.drop_chest(Vector3.ZERO)
	var c: Chest = m.chest
	ok("a falling chest cannot be opened", not c.ready_to_open())
	await _wait(1.0)
	c.click(c.position, Vector2(-9, -9))
	await _wait(1.6)
	ok("one click walks over and opens it", c.opened)
	await _wait(3.2)
	ok("everything in it lies on the floor, none of it in the bag", c.drops.size() + b.items.size() + b.mats.size() == total and b.items.is_empty() and c.drops.all(func(d): return d.landed), "%d things, %d already walked over" % [total, b.mats.size()])
	var tags: Array = G.spoils.tags
	var clash := 0
	for i in tags.size():
		for j in i:
			if tags[i][0].intersects(tags[j][0]): clash += 1
	ok("every item in view has a label, and none overlap", clash == 0 and tags.size() > 0, "%d labels" % tags.size())
	ok("a label's text fits inside its box", tags.all(func(g): return Px.width(g[1].title()) <= g[0].size.x))
	var piece: Drop = c.drops.filter(func(d): return d.gear.size())[0]
	var tag: Array = tags.filter(func(g): return g[1] == piece)[0]
	h.combo_t = 0.0
	ok("clicking a label is taken as loot, not a swing", c.click(Vector3(99, 0, 99), tag[0].get_center()) and c.want == piece and h.lock == 0)
	await _wait(1.6)
	ok("the hero walks over and picks it up", b.items.size() == 1 and is_same(b.items[0], piece.gear if is_instance_valid(piece) else b.items[0]) and c.want == null)
	ok("clicking bare floor is not loot", not c.click(Vector3(99, 0, 99), Vector2(-9, -9)))
	var far: Drop = c.drops.filter(func(d): return not d.auto())[0]
	c.go_for(far)
	h.move_to(h.position + (h.position - far.position).normalized() * 0.5)
	c.want = null
	await _wait(0.6)
	ok("another order calls the pick-up off", is_instance_valid(far) and c.drops.has(far))
	c.nearest()
	ok("G goes for something", c.want != null)
	var small: Array = c.drops.filter(func(d): return d.auto())
	if small.size():
		var had := b.count(small[0].id)
		var n0: int = small[0].count
		var sid: String = small[0].id
		c.want = null
		h.moving = false
		h.position = small[0].position
		await _wait(0.1)
		ok("materials are picked up by walking over them", b.count(sid) == had + n0)
	var saved := JSON.stringify(b.owed)
	ok("what is still on the floor is still owed", b.owed.size() == c.drops.size() and b.owed.size() > 0 and saved.length() > 4, "%d left" % b.owed.size())
	await _wait(0.5)
	c.want = null
	var deep: int = m.depth
	h.position = c.way + (Vector3.ZERO - c.way).normalized() * 2.0
	h.move_to(c.way)
	await _wait(2.5)
	ok("the exit of the first boss leads to the second level, at the same depth", m.depth == deep and m.room_i == 3 and m.chest == null)
	var same: bool = loot.mats.keys().all(func(k): return b.count(k) == loot.mats[k])
	ok("loot left behind arrives in the bag, exactly once", b.items.size() == loot.gear.size() and same and b.owed.is_empty(), "%d pieces" % b.items.size())
	# the exit must not swallow someone standing where it appears
	m.enter(2)
	m.wave_i = 99
	m.wave_t = -999.0
	await _wait(0.1)
	b.owe(b.open_chest(m.depth))
	m.drop_chest(Vector3.ZERO)
	await _wait(1.0)
	m.chest.open()
	await _wait(0.2)
	m.chest.way = G.flat(h.position)
	deep = m.depth
	await _wait(0.6)
	ok("an exit that opens under the hero waits", m.depth == deep and m.chest != null)
	# delayed steps: every kind of callback still runs, and none outlives its owner
	var ran := [0, 0]
	var filler := []
	m.after(0.05, func() -> void: ran[0] += 1)
	m.after(0.05, _step.bind(ran))
	_loose(ran)
	for i in 300:
		var gone := Foe.new()
		gone._at(0.05, func() -> void: ran[1] += 1)
		gone.free()
		var next := Drop.new() # likely to land in the memory just freed
		next.set_process(false)
		add_child(next)
		filler.append(next)
	await _wait(0.3)
	for junk: Drop in filler:
		junk.queue_free()
	ok("delayed steps run, whatever kind of callback they are", ran[0] == 3, "%d of 3" % ran[0])
	ok("a delayed step dies with its owner", ran[1] == 0)
	var plain: int = await _frames(func() -> void: pass)
	var stopped: int = await _frames(func() -> void: m.hitstop(0.3))
	var slowed: int = await _frames(func() -> void: m.slow(0.3))
	ok("hit-stop and slow-mo hold delayed steps back", stopped > plain + 8 and slowed > plain + 4, "%d frames, %d in hit-stop, %d in slow-mo" % [plain, stopped, slowed])
	m.enter(2)
	m.wave_i = 99
	m.wave_t = -999.0
	await _wait(0.1)
	var boss := _add("boss", Vector3(-2.5, 0, -2.5))
	boss.hp = 1.0
	boss.hurt(1000.0)
	await _wait(2.15)
	ok("the dead boss is removed before its chest is due", not is_instance_valid(boss) and m.chest == null)
	await _wait(0.6)
	ok("the chest still comes, with the loot saved as owed", m.chest != null and b.owed.size() > 0, "%d things" % b.owed.size())
	await _wait(1.0)
	m.chest.open()
	await _wait(6.0)
	ok("the chest still throws every piece", m.chest.drops.size() > 0 and m.chest.drops.size() == b.owed.size(), "%d on the floor" % m.chest.drops.size())
	for l in m.LEVELS:
		m.counters += 3
		m.enter(l)
		var d: Dictionary = m.deeds()
		ok("level %d starts every deed at zero" % (m.LEVELS.find(l) + 1), Items.DEEDS.all(func(k): return d.has(k) and d[k] == 0), str(d))
	print("RESULT %s" % ("ALL PASS" if fails == 0 else "%d FAILED" % fails))
	get_tree().quit()
