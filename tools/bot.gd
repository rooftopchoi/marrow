extends Node
## Dev tool. Plays by itself for balance logs and screenshots.
##   -- --bot [--room=N] [--shots=SEC] [--secs=N] [--tag=x] [--gallery] [--gear=N]
var shots := 0.0
var secs := 60.0
var room := 0
var tag := "s"
var gal := false
var gear := 0
var t := 0.0
var st := 0.0
var n := 0
var think := 0.0
var started := false
var jump := false
var lus := 0
var testing := false
var worst: Array = []
var ms: Array = []

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("--shots="): shots = v.to_float()
		elif a.begins_with("--secs="): secs = v.to_float()
		elif a.begins_with("--room="): room = v.to_int()
		elif a.begins_with("--tag="): tag = v
		elif a.begins_with("--gear="): gear = v.to_int()
		elif a == "--gallery": gal = true

func _process(dt: float) -> void:
	var m = G.main
	var r := minf(dt / maxf(Engine.time_scale, 0.01), 0.1)
	t += r
	st += r
	if t > 3:
		var us := Time.get_ticks_usec()
		var q := (us - lus) * 1e-6
		if lus > 0 and st > 0.05:
			ms.append(q)
			if q > 0.034: worst.append("%.1fs:%dms" % [t, q * 1000])
		lus = us
	if shots > 0 and st > shots:
		st = 0
		n += 1
		get_viewport().get_texture().get_image().save_png("res://shots/%s%02d.png" % [tag, n])
	if t > secs:
		_end("TIMEUP")
		return
	if not started:
		if t > (1.4 if shots > 0 else 0.1):
			started = true
			if gal:
				m.gallery(true)
			else:
				m.start_run()
				jump = room > 0 or gear > 0
		return
	if jump and m.state == 1 and m.fade_to == 0:
		jump = false
		for i in maxi(gear, room):
			m.room_i = mini(i, 2)
			m._offer()
			G.hud.pick_t = 1
			m.fade_to = 0
			m.pick(0)
		m.fade_to = 0.0
		m.fade_cb = Callable()
		m.enter(room)
		if "--wrath" in OS.get_cmdline_user_args():
			G.hero.wrath = 100
		if "--check" in OS.get_cmdline_user_args():
			m.after(5.5, func() -> void: G.foes[0].hp = G.foes[0].max_hp * 0.5)
		for a in OS.get_cmdline_user_args(): # --force=sanctuary,bluesweep,litany : stage boss attacks on a timer
			if a.begins_with("--force="):
				var l := a.get_slice("=", 1).split(",")
				for i in l.size():
					m.after(5.0 + i * 4.2, func() -> void:
						var b: Foe = G.foes[0]
						b.broken = 0
						b.cd = 6.0
						if l[i] == "sanctuary": b._sanctuary()
						else: b._ai_boss(0.0, l[i]))
		if "--pick" in OS.get_cmdline_user_args():
			m.after(1.0, m._offer)
		return
	if gal:
		if shots > 0 and m.state == 5 and t > 4 + m.gal * 3.0 and m.gal < 4:
			m._show(m.gal + 1)
		return
	if m.state == 3:
		_end("DIED")
		return
	if m.state == 2 and G.hud.pick_t > (1.2 if shots > 0 else 0.4):
		print("picked %s  atk %d  t=%d" % [m.cards[0].id, G.hero.atk, m.clock])
		m.pick(0)
		if m.room_i == 2: _end("CLEARED DEPTH")
		return
	if m.state != 1: return
	if "--mech" in OS.get_cmdline_user_args():
		if not jump and not testing and m.fade <= 0:
			testing = true
			_mech()
		return
	think -= dt
	if think > 0: return
	think = 0.07
	var h: Hero = G.hero
	var best = null
	var bd := 1e9
	for e in G.foes:
		var d: float = e.position.distance_to(h.position)
		if d < bd:
			bd = d
			best = e
		if e.act == "sanctuary" and e.safe.size():
			var g: Vector3 = e.safe[0] if e.safe[0].distance_to(h.position) < e.safe[1].distance_to(h.position) else e.safe[1]
			h.move_to(g)
			return
		if e.blue and d < 3.4 + e.radius and h.cds.E <= 0 and G.flat(h.position - e.position).normalized().dot(e.fwd()) > 0.6 and randf() < 0.5:
			m.aim = e.position
			h.cast("E", m.aim)
			return
		if e.act in ["slam", "sweep", "toll", "charge"] and e.act_t < 1.1 and d < 4.5 and h.dashes > 0 and randf() < 0.25:
			m.aim = h.position + (h.position - e.position).normalized() * (5 if e.act != "toll" else -5) + Fx.rdir()
			h.dash(m.aim)
			return
	if best == null: return
	m.aim = best.position
	if h.hp < h.max_hp * 0.4 and h.flasks > 0: h.flask()
	elif h.wrath >= 100: h.cast("V", m.aim)
	elif bd < 5 and h.cds.R <= 0: h.cast("R", m.aim)
	elif bd < 6 and h.cds.W <= 0: h.cast("W", m.aim)
	elif bd < 6 and h.cds.Q <= 0: h.cast("Q", m.aim)
	elif bd < 1.9 + best.radius: h.attack(m.aim)
	else: h.move_to(m.aim)

## Asserts the counter and dash rules with everything else frozen out.
func _mech() -> void:
	var m = G.main
	var h: Hero = G.hero
	for e in G.foes: e.queue_free()
	G.foes.clear()
	m.wave_i = 99
	m.wave_t = 0.0
	m.spawn("boss", Vector3.ZERO)
	var b: Foe = G.foes[0]
	b.spawn_t = 0.0
	b.rig.stop()
	var cases := [["front, facing him", 0.0, true, true], ["45 deg off front", 0.78, true, true], ["side", PI / 2, true, false], ["behind", PI, true, false], ["front, looking away", 0.0, false, false], ["front, not glowing", 0.0, true, false]]
	for i in cases.size():
		var c: Array = cases[i]
		b._cancel()
		b.broken = 0
		b.stag = 0
		b.check = -1
		b.hp = b.max_hp
		b.act = "test"
		b.act_t = 9.0
		if i != 5: b._open_counter(1.0)
		h.position = b.position + b.fwd().rotated(Vector3.UP, c[1]) * 2.4
		h.face(b.position if c[2] else h.position * 2 - b.position)
		var before: int = m.counters
		b.hurt(1000.0, {counter = true, w = 0.6})
		var got: bool = m.counters > before
		print("COUNTER %-22s expected %s got %s  %s" % [c[0], c[3], got, "PASS" if got == c[3] else "FAIL"])
	b._cancel()
	b._open_counter(1.0)
	var t0: float = G.fx.now
	while b.blue: await get_tree().process_frame
	print("GLOW lasts %.2fs" % (G.fx.now - t0))
	h.dead = false
	h.dashes = 2
	h.dash_cd = 0
	h.lock = 0
	var p0 := h.position
	m.aim = Vector3(0, 0, 0)
	h.dash(m.aim); h.dash(m.aim)
	for i in 20: await get_tree().process_frame
	h.dash(m.aim)
	print("DASH double-tap used %d of 2, third press blocked: %s" % [2 - h.dashes, h.dashes == 0 and h.dash_t <= 0])
	get_tree().quit()

func _end(s: String) -> void:
	var m = G.main
	ms.sort()
	print("RESULT %s room %d wave %d t=%d hp %d/%d flasks %d counters %d best %d back%% %d kills %d fps_avg %.0f fps_1pct %.0f" % [s, m.room_i, m.wave_i, m.clock, G.hero.hp, G.hero.max_hp, G.hero.flasks, m.counters, m.best, m.backs / maxf(m.total, 1) * 100, m.kills, ms.size() / maxf(ms.reduce(func(a, b): return a + b, 0.0), 0.01), 1.0 / maxf(ms[int(ms.size() * 0.99)] if ms.size() else 1.0, 0.001)])
	print("hitches ", worst.slice(0, 24))
	get_tree().quit()
