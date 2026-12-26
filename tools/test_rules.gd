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
	ok("THE SEXTON'S OWN HEAD: a stagger resets Q W E R", ["Q", "W", "E", "R"].all(func(k): return h.cds[k] == 0))

	_wear("counter_wrath")
	e = _foe()
	h.wrath = 10.0
	e._countered()
	ok("SAINT'S REBUTTAL: a counter fills 35 wrath", _near(h.wrath, 45.0), str(h.wrath))

	b.worn.clear()
	b.changed.emit()
	e = _foe()
	e._countered()
	a = e.broken
	_wear("counter_time")
	e = _foe()
	e._countered()
	ok("THE HAND THAT SAID NO: twice as long on their knees", _near(e.broken / a, 2.0), "%.1f to %.1f s" % [a, e.broken])
	await _wait(0.8)

	_wear("dash_burn")
	h.position = Vector3(0, 0, 2.0)
	e = _foe("thug", Vector3(0, 0, 0.0))
	var side := _add("thug", Vector3(3.0, 0, 0.0))
	h.dashes = 2
	h.dash_t = 0.0
	h.dash(Vector3(0, 0, -6.0))
	await _wait(0.5)
	ok("CINDER STEPS: burns what the dash passed, not what it missed", e.hp < e.max_hp and side.hp == side.max_hp, "%d damage" % (e.max_hp - e.hp))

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
	var loot: Dictionary = b.open_chest(m.depth, {})
	m.drop_chest(Vector3.ZERO, loot)
	var c: Chest = m.chest
	ok("a falling chest cannot be opened", not c.ready_to_open())
	await _wait(1.0)
	c.open() if c.in_reach() else null
	h.move_to(c.position)
	c.wanted = true
	await _wait(2.0)
	ok("one click walks over and opens it", c.opened and b.items.size() == loot.gear.size() and b.mats == loot.mats, "%d pieces" % b.items.size())
	var had := b.items.size()
	c.open()
	ok("it opens only once", b.items.size() == had)
	await _wait(2.0)
	var deep: int = m.depth
	h.move_to(c.way)
	await _wait(3.0)
	ok("the exit leads one depth down", m.depth == deep + 1 and m.room_i == 0 and m.chest == null)
	m.enter(0)
	var d: Dictionary = m.deeds()
	ok("a new dungeon starts every deed at zero", Items.DEEDS.all(func(k): return d.has(k) and d[k] == 0), str(d))
	print("RESULT %s" % ("ALL PASS" if fails == 0 else "%d FAILED" % fails))
	get_tree().quit()
