extends Node
## Checks the rules of THE HEART, and that both bosses lead where they should. Started by the bot's --heart flag, with --room=4.
var fails := 0
var m
var h: Hero
var b: Heart

func ok(what: String, good: bool, note := "") -> void:
	if not good: fails += 1
	print("%s  %s  %s" % ["PASS" if good else "FAIL", what, note])

func _wait(s: float) -> void:
	var t0: float = G.fx.now
	while G.fx.now - t0 < s:
		if is_instance_valid(b): b.cd = 999.0 # it does only what it is told to
		await get_tree().process_frame

func _spot(yaw: float, r: float) -> Vector3:
	return G.flat(b.position) + G.dir_of(yaw) * r

func _stand(yaw: float, r: float) -> void:
	h.position = _spot(yaw, r)
	h.goal = h.position
	h.moving = false
	h.vel_t = 0.0
	h.lock = 0.0
	h.invuln = 0.0
	h.dash_safe = 0.0
	h.dodge_wait = 0.0
	h.dead = false
	h.hp = h.max_hp
	h.face(b.position)

func _still() -> void:
	b._cancel()
	b._clear()
	b.broken = 0.0
	b.cd = 999.0
	b.stag = 0.0
	m.slow_t = 0.0
	m.stop_t = 0.0

func _blow(a := 1000.0) -> float:
	var hp := b.hp
	seed(4)
	b.hurt(a)
	return hp - b.hp

func _ready() -> void:
	m = G.main
	h = G.hero
	while not G.foes.any(func(e): return e is Heart): await get_tree().process_frame
	b = G.foes.filter(func(e): return e is Heart)[0]
	while b.spawn_t > 0: await get_tree().process_frame
	h.crit = 0.0
	_still()
	_stand(b.yaw, 4.0)
	ok("four arteries hold it", b.veins.size() == 4 and G.foes.size() == 5)
	var got := []
	var bare := 0.0
	var all := b.veins.duplicate()
	for n in [4, 3, 2, 1, 0]:
		b.veins = all.slice(0, n)
		got.append(_blow())
		bare = got[-1]
	b.veins = all
	var share: Array = got.map(func(v): return snappedf(v / bare, 0.01))
	ok("each one that holds takes its share of a blow", share == [0.12, 0.4, 0.6, 0.8, 1.0], str(share))
	h.position = _spot(0.0, 0.5)
	await _wait(0.1)
	ok("nobody stands inside it", h.position.distance_to(b.position) > b.radius - 0.2, "%.1f m" % h.position.distance_to(b.position))

	# beats
	for c in [["in the gap: nothing", 0.0, false, false], ["at the edge of the gap: nothing", Heart.GAP * 0.8, false, false], ["beside the gap: hurt", 0.7, false, true], ["behind: hurt", PI, false, true], ["dashing through: nothing", PI, true, false]]:
		_still()
		_stand(c[1], 6.0)
		b._send(0.0, 6.0)
		if c[2]:
			while b.waves.size() and b.waves[0][1] < 5.1: await get_tree().process_frame
			h.dashes = 2
			h.dash_t = 0.0
			h.dash(b.position)
		await _wait(1.6 if not c[2] else 0.6)
		ok("a beat, %s" % c[0], (h.hp < h.max_hp) == c[3], "%d lost" % (h.max_hp - h.hp))
	_still()
	_stand(0.0, 6.0)
	b.last = ""
	b._choose("beat")
	await _wait(0.1)
	var ring: MeshInstance3D = b.tele[0]
	var mark: MeshInstance3D = b.tele[1]
	var gap: float = mark.rotation.y
	ok("before a beat leaves, the floor it will cross is marked", b.waves.is_empty() and b.tele.size() == 2 and mark.get_instance_shader_parameter("kind") == 13 and is_equal_approx(mark.scale.x, Heart.REACH))
	ok("all of it but the gap in the ring", is_equal_approx(gap, ring.rotation.y) and mark.position.distance_to(ring.position) < 0.1)
	var t1: float = G.fx.now - 0.1
	var calm := true
	while b.waves.is_empty() and G.fx.now - t1 < 4.0:
		calm = calm and is_instance_valid(mark) and mark.visible and mark.rotation.y == gap and is_equal_approx(mark.get_instance_shader_parameter("arg"), (b.radius + Heart.WIDE) / Heart.REACH)
		await get_tree().process_frame
	ok("the mark stays as it is until the ring leaves", calm)
	ok("and that gives him nearly two seconds", absf(G.fx.now - t1 - Heart.WARN) < 0.1 and Heart.WARN >= 1.5 and Heart.WARN2 >= 1.5, "%.2f s" % (G.fx.now - t1))
	ok("then it leaves, through the same gap", b.waves.size() == 1 and absf(angle_difference(b.waves[0][3], gap)) < 0.01 and b.tele.is_empty())
	await _wait(0.8)
	ok("and wipes the mark away as it goes", is_instance_valid(mark) and absf(mark.get_instance_shader_parameter("arg") * Heart.REACH - b.waves[0][1]) < Heart.WIDE)
	await _wait(1.2)
	ok("nothing is left of either", b.waves.is_empty() and not is_instance_valid(mark))

	# he can walk there from anywhere, without a dash, also when it is worried
	for r: float in [3.0, 6.0, 9.0]:
		var hurt := 0
		for q: bool in [false, true]:
			for i in 3:
				_still()
				b.phase2 = q
				_stand(i * 2.0, r)
				b._choose("beat")
				await _wait(0.35) # he has to see it first
				h.move_to(_spot(b.tele[1].rotation.y, r))
				while b.waves.size() + b.tele.size() > 0: await get_tree().process_frame
				hurt += int(h.hp < h.max_hp)
		ok("%d metres away he can walk to the gap in time" % r, hurt == 0, "hit %d of 6 times" % hurt)
	b.phase2 = false
	_still()
	_stand(0.0, 6.0)
	b._choose("beat")
	await _wait(0.2)
	b._break()
	await _wait(0.1)
	ok("a heart that is stopped takes its warning back", b.tele.is_empty() and b.waves.is_empty())
	_still()

	# jets
	_still()
	_stand(0.0, 6.0)
	b._choose("jets")
	await _wait(1.2)
	ok("a jet hurts who stands in it", h.hp < h.max_hp)
	_still()
	_stand(0.0, 6.0)
	b._choose("jets")
	await _wait(0.1)
	h.position = _spot(TAU / 12.0, 6.0)
	await _wait(1.1)
	var first := h.hp == h.max_hp
	h.position = _spot(0.0, 6.0)
	await _wait(0.9)
	ok("between them is safe, and then the other way round", first and h.hp == h.max_hp)

	# the cough
	_still()
	_stand(b.yaw, 3.6)
	b._choose("cough")
	await _wait(0.5)
	ok("the cough turns it blue", b.blue and b.is_frontal())
	var counters: int = m.counters
	h.cds.E = 0.0
	h.cast("E", b.position)
	await _wait(0.4)
	ok("a counter stops it and tears out an artery", m.counters == counters + 1 and b.broken > 1.5 and h.hp == h.max_hp and b.veins.size() == 3, "%d left" % b.veins.size())
	_still()
	_stand(b.yaw, 3.6)
	b._choose("cough")
	await _wait(1.5)
	ok("left alone, it hurts", h.hp < h.max_hp)

	# clots
	_still()
	_stand(0.0, 9.0)
	b.hp = b.max_hp * 0.8
	b._choose("clots")
	await _wait(1.0)
	var c: Array = G.foes.filter(func(e): return e.errand == b)
	ok("it calls three clots", c.size() == 3)
	var hp := b.hp
	c[0].hurt(1e6)
	await _wait(6.0)
	ok("the two that get home heal it", is_equal_approx(b.hp - hp, b.max_hp * Heart.HEAL * 2) and not G.foes.any(func(e): return e.errand == b), "+%d" % (b.hp - hp))

	# two hands of a clock
	_still()
	b.phase2 = true
	_stand(0.0, 5.0)
	b._choose("clock")
	await _wait(3.2)
	ok("the turning jets catch who stands still", h.hp < h.max_hp and b.arms.size() == 2)
	await _wait(3.0)
	ok("and stop again", b.arms.is_empty())
	b.phase2 = false

	# all four cut
	_still()
	_stand(0.0, 9.0)
	b.grow_t = 0.0
	for v: Foe in b.veins.duplicate(): v.hurt(1e6)
	await _wait(0.2)
	ok("with all four cut it stops", b.broken > 5.0 and b.veins.is_empty() and is_equal_approx(b.soak(), 1.0), "%.1f s" % b.broken)
	b.cd = 999.0
	await _wait(8.5)
	ok("it starts again and they grow back", b.broken <= 0 and b.veins.size() == 4)

	# it panics
	_still()
	_stand(0.0, 5.0)
	b.races = [0.60, 0.25]
	b.hp = b.max_hp * 0.605
	b.hurt(h.atk * 60.0)
	ok("at 60% it races", b.act == "race" and b.races == [0.25])
	var seen := {}
	var t0: float = G.fx.now
	var both := 0
	while G.fx.now - t0 < 11.0:
		for w in b.waves: seen[w[0].get_instance_id()] = true
		both = maxi(both, b.waves.size() + (1 if b.act == "race" and b.tele.size() else 0))
		await get_tree().process_frame
	ok("three beats", seen.size() == Heart.RACE, str(seen.size()))
	ok("never a warning while a ring is still running, and never two rings", both == 1, str(both))

	# the end
	_still()
	_stand(0.0, 5.0)
	b._choose("clots")
	await _wait(0.8)
	b.hp = 1.0
	b.hurt(1e6)
	ok("everything of its own dies with it", G.foes.is_empty())
	ok("and nothing solid is left behind", G.room.solids.is_empty())
	var deep: int = m.depth
	await _wait(4.4)
	ok("it leaves a chest", m.chest != null and G.bag.owed.size() == 7, str(G.bag.owed))
	while not m.chest.ready_to_open(): await _wait(0.1)
	m.chest.open()
	for i in 40: # one thing more on some days, so it takes as long as it takes
		if m.chest.way == Vector3.INF: await _wait(0.1)
	ok("and the way out opens after it", m.chest.way != Vector3.INF)
	ok("the sign over it says that this was all of it, for now", m.below() == ["START AGAIN", "RIB STREET"], str(m.below()))
	var out: Vector3 = m.chest.way
	h.position = G.room.push_out(out + Vector3(0, 0, -2.4 if out.z > 0 else 2.4), h.radius)
	await _wait(0.2)
	h.move_to(out)
	await _wait(2.5)
	ok("and that is where it leads, no deeper than before", m.depth == deep and m.room_i == 0 and m.chest == null)

	# falling
	m.enter(4)
	m.counters = 5
	await _wait(0.2)
	h.dead = true
	m.fallen()
	await get_tree().create_timer(1.5, true, false, true).timeout
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	m._unhandled_input(e)
	await get_tree().create_timer(1.5, true, false, true).timeout
	ok("whoever falls down here starts again at the top of this level", m.room_i == 3 and m.depth == deep and m.state == m.St.PLAY and not G.hero.dead, "room %d depth %d" % [m.room_i, m.depth])
	ok("with its deeds counted from zero", m.deeds().counters == 0, str(m.deeds()))
	print("RESULT %s" % ("ALL PASS" if fails == 0 else "%d FAILED" % fails))
	get_tree().quit()
