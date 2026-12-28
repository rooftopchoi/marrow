extends Node
## Dev tool. Plays by itself for balance logs and screenshots.
##   -- --bot [--room=N] [--shots=SEC] [--secs=N] [--tag=x] [--gallery] [--depth=N] [--gear=N]
##   --panel=BAG|FORGE|DUNGEON [--worn] opens the character panel, --chest skips to the chest, --ui tests the panel, --form the enchanting screen, --rules the item rules,
##   --mouse real clicks and keys, the tooltips, the leap and the key screen, --heart the boss of the second level, --town the town and mythic levels with --room=5.
##      --mythic=3 fights at that mythic level
##   --wear=ID,ID puts on exactly those pieces at the depth's level
##   --title, --dead, --pause or --keys saves that screen and quits. --tale saves the opening twice a second, --lesson plays the first cards of the lesson with real clicks and keys and saves each, --lesson --second the skills and the way in
##   --gear=N opens N chests of every depth above first and spends the loot sensibly
##   --force=A,B stages boss attacks on a timer: bluesweep, sanctuary, ... or, in room 4, beat, race, cough, jets, clots, clock
##   -- --bot --room=N --stage=Q,W,E,R,F,V,LMB,crowd,boss,edge,ui,tips,num,arms,run,drag,cut,dash,tree,loot,digger,form,form2 --tag=x,
##      and with --room=5 town, shop, delve, stone   same seed, foes and frames every run; --plus=N for another hammer
var shots := 0.0
var secs := 60.0
var room := 0
var tag := "s"
var gal := false
var gear := 0
var depth := 1
var linger := 0.0 # --chest: seconds to stand by the open chest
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
## Frames to save after each staged cast, at 60 a second (run with --fixed-fps 60).
const STAGE := {
	"Q": [3, 7, 10, 14, 20, 28, 40], "W": [8, 16, 20, 28, 40, 64], "E": [3, 6, 9, 13, 20, 34],
	"R": [6, 18, 40, 100, 112, 126], "F": [6, 14, 21, 27, 60, 88, 92, 97, 102, 108, 116, 134], "V": [24, 60, 90, 128, 150, 176], "LMB": [6, 9, 27, 46, 50, 58],
	"crowd": [30, 44, 58, 72, 90, 110], "boss": [20, 40, 62, 80, 96, 120],
	"edge": [1, 2, 3, 4],
	"ui": [1, 2, 3, 4, 5, 6],
	"num": [18, 20, 22, 25, 30, 40],
}
var stage: PackedStringArray = []
var in_room := -1
var mark := 1.5              # when he will let go of the leap this time
var plus := -1                 # --plus=7 : the hammer looks like a +7 in a staged picture

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("--shots="): shots = v.to_float()
		elif a.begins_with("--secs="): secs = v.to_float()
		elif a.begins_with("--room="): room = v.to_int()
		elif a.begins_with("--plus="): plus = v.to_int()
		elif a.begins_with("--tag="): tag = v
		elif a.begins_with("--gear="): gear = v.to_int()
		elif a.begins_with("--depth="): depth = v.to_int()
		elif a == "--gallery": gal = true
		elif a.begins_with("--stage="):
			stage = v.split(",")
			G.main.fixed_step = true
			seed(11)

func _process(dt: float) -> void:
	var m = G.main
	var r := minf(dt / maxf(Engine.time_scale, 0.01), 0.1)
	if G.panel.open: r = 1.0 / 60.0 # the panel stops the game clock, not the bot's
	t += r
	st += r
	for w: String in ["title", "dead", "pause", "keys", "tale", "lesson"]: # --title, --dead, --pause: one picture of that screen
		if "--" + w in OS.get_cmdline_user_args():
			if t > 2.0 and not testing:
				testing = true
				_screen(w)
			return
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
		print("STUCK? hero %s goal %s moving %s lock %.1f foes %d chest %s" % [G.hero.position, G.hero.goal, G.hero.moving, G.hero.lock, G.foes.size(), [m.chest.position, m.chest.opened, m.chest.way] if m.chest else "none"])
		_end("TIMEUP")
		return
	if not started:
		if t > (1.4 if shots > 0 else 0.1):
			started = true
			if gal:
				m.gallery(true)
			else:
				m.start_run()
				jump = room > 0 or gear > 0 or depth > 1 or Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--wear="))
		return
	if jump and m.state == 1 and m.fade_to == 0:
		if plus >= 0: G.hero.arm(plus)
		jump = false
		G.bag.deepest = depth
		m.depth = depth
		for d in range(1, maxi(2, depth)): # the chests a player would have opened on the way here
			G.bag.deepest = mini(d + 1, depth)
			for i in gear:
				G.bag.gain(G.bag.open_chest(d))
				Shopper.spend(G.bag)
		for a in OS.get_cmdline_user_args(): # --wear=teeth,eye[,...] : exactly this outfit, at this depth's level
			if a.begins_with("--wear="):
				G.bag.worn.clear()
				for id in a.get_slice("=", 1).split(","):
					var it := Items.make(id, Items.LV_START + (depth - 1) * Items.LV_DEPTH + 4)
					G.bag._own(it)
					G.bag.worn[Items.def(it).slot] = it
				G.bag.changed.emit()
			if a.begins_with("--tree="): # --tree=S1,Q1[,...] : this much of the skill tree is lit
				Bones.take(a.get_slice("=", 1).split(","))
		G.hero.recalc()
		G.hero.hp = G.hero.max_hp
		m.fade_to = 0.0
		m.fade_cb = Callable()
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--mythic="): m.mythic = a.get_slice("=", 1).to_int()
		m.enter(room)
		if "--wrath" in OS.get_cmdline_user_args():
			G.hero.wrath = 100
		if "--check" in OS.get_cmdline_user_args():
			m.after(5.5, func() -> void: G.foes[0].hp = G.foes[0].max_hp * 0.5)
		if "--chest" in OS.get_cmdline_user_args(): # skip the fight and go straight to the loot
			linger = 12.0
			m.wave_i = 99
			G.bag.owe(G.bag.open_chest(m.depth, {"counters": 3, "staggers": 2}))
			m.after(1.0, func() -> void: m.drop_chest(Vector3(-0.5, 0, 2.5)))
		for a in OS.get_cmdline_user_args(): # --panel=BAG|FORGE|DUNGEON : a full bag, panel open, for screenshots
			if a.begins_with("--panel="):
				Samples.fill(G.bag)
				G.panel.show_up()
				G.panel.tab = a.get_slice("=", 1)
				G.panel.pick = G.bag.weapon() if "--worn" in OS.get_cmdline_user_args() else G.panel._bag_list()[1]
				G.panel.plan = G.panel._recipes()[-1].id if G.panel.tab == "FORGE" and G.panel._recipes().size() else ""
		for a in OS.get_cmdline_user_args(): # --force=sanctuary,bluesweep,litany : stage boss attacks on a timer
			if a.begins_with("--force="):
				var l := a.get_slice("=", 1).split(",")
				for i in l.size():
					m.after(5.0 + i * 4.2, func() -> void:
						var b: Foe = G.foes[0]
						b.broken = 0
						b.cd = 6.0
						if b is Heart: b._choose(l[i])
						elif l[i] == "sanctuary": b._sanctuary()
						else: b._ai_boss(0.0, l[i]))
		return
	if gal:
		if shots > 0 and m.state == 5 and t > 4 + m.gal * 3.0 and m.gal < m.CAST.size() - 1:
			m._show(m.gal + 1)
		return
	if m.state == 3 and not testing:
		_end("DIED")
		return
	if m.room_i != in_room:
		if in_room >= 0: print("ROOM %d done t=%d hp %d%% flasks %d" % [in_room, m.clock, h_pct(), G.hero.flasks])
		in_room = m.room_i
	if m.town and room != m.TOWN and not testing:
		_end("BACK IN TOWN")
		return
	if m.depth > depth and not testing:
		_end("CLEARED DEPTH")
		return
	if m.state != 1: return
	if "--mech" in OS.get_cmdline_user_args():
		if not jump and not testing and m.fade <= 0:
			testing = true
			_mech()
		return
	for q in ["panel", "form", "rules", "mouse", "heart", "town"]: # --ui, --form, --rules, --mouse, --heart and --town hand over to a test
		if ("--ui" if q == "panel" else "--" + q) in OS.get_cmdline_user_args():
			if not jump and not testing and m.fade <= 0:
				testing = true
				add_child(load("res://tools/test_%s.gd" % q).new())
			return
	if stage.size():
		if not jump and not testing and m.fade <= 0:
			testing = true
			_stage()
		return
	var h: Hero = G.hero
	if h.dig >= mark:
		h.let_go()
	think -= dt
	if think > 0: return
	think = 0.07
	var best = null
	var bd := 1e9
	if G.foes.any(func(e): return e is Heart):
		return _fight_heart(h, G.foes.filter(func(e): return e is Heart)[0])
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
	if best == null:
		if m.chest and m.chest.ready_to_open():
			m.chest.nearest()
		elif m.chest and m.chest.want == null and m.chest.t > linger and m.chest.drops.any(func(d): return d.landed):
			m.chest.nearest()
		elif m.chest and m.chest.way != Vector3.INF and m.chest.t > linger and m.chest.drops.is_empty():
			h.move_to(m.chest.way)
		return
	_blows(h, best, bd)

func h_pct() -> int:
	return int(G.hero.hp / G.hero.max_hp * 100)

func _blows(h: Hero, best: Foe, bd: float) -> void:
	var m = G.main
	m.aim = best.position
	if h.hp < h.max_hp * 0.4 and h.flasks > 0: h.flask()
	elif h.wrath >= 100: h.cast("V", m.aim)
	elif bd < 5 and h.cds.R <= 0: h.cast("R", m.aim)
	elif bd < Hero.SK.F.reach and h.cds.F <= 0:
		mark = Hero.SK.F.at + randfn(0.0, 0.08) # about as well as somebody who watches the bar
		h.cast("F", m.aim)
	elif bd < 6 and h.cds.W <= 0: h.cast("W", m.aim)
	elif bd < 9 and h.cds.Q <= 0: h.cast("Q", m.aim)
	elif bd < 1.9 + best.radius: h.attack(m.aim)
	else: h.move_to(m.aim)

## The fourth chamber: gaps, clots, arteries, and then the heart itself.
func _fight_heart(h: Hero, e: Heart) -> void:
	var m = G.main
	if e.spawn_t > 0:
		return
	var v := G.flat(h.position - e.position)
	var d := v.length()
	var on := func(a: float, r: float) -> Vector3: return G.flat(e.position) + G.dir_of(a) * r
	for w: Array in e.waves: # a ring about to arrive: through it, unless he stands in the gap
		if d > w[1] - 0.6 and d < w[1] + 1.5 and absf(angle_difference(G.yaw_of(v), w[3])) > Heart.GAP * 0.8:
			if h.dashes > 0 and randf() < 0.55:
				m.aim = e.position
				h.dash(m.aim)
				return
	if e.act in ["beat", "race"] and e.waves.size() + e.tele.size() > 0: # walk to the gap, and stay there until the ring is past
		var next: float = e.waves[-1][3] if e.waves.size() else e.tele[0].rotation.y
		h.move_to(on.call(next, clampf(d, 3.2, 5.0)))
		if absf(angle_difference(G.yaw_of(v), next)) > 0.25:
			return
	if e.arm_t > 0 or e.act == "clock":
		h.move_to(on.call(e.arm_yaw + PI * 0.5 + e.arm_way * 0.3, 3.4))
		if absf(angle_difference(G.yaw_of(v), e.arm_yaw + PI * 0.5)) > 0.8 and absf(angle_difference(G.yaw_of(v), e.arm_yaw - PI * 0.5)) > 0.8:
			return
	if e.act == "jets" and randf() < 0.6:
		for i in 12:
			if e._on_ray(G.yaw_of(v), 12.0) and e.tele.any(func(q): return is_instance_valid(q) and absf(angle_difference(q.rotation.y, G.yaw_of(v))) < 0.25):
				h.move_to(on.call(G.yaw_of(v) + TAU / 12.0, d))
				return
	if e.blue and h.cds.E <= 0 and d < 2.6 + e.radius and e.is_frontal() and randf() < 0.5:
		m.aim = e.position
		h.cast("E", m.aim)
		return
	if e.act == "cough":
		if e.blue and h.cds.E <= 0:
			h.move_to(e.position + e.fwd() * (e.radius + 1.6))
			h.face(e.position)
			return
		if absf(angle_difference(G.yaw_of(v), e.yaw)) < 1.2 and h.dashes > 0 and randf() < 0.3:
			m.aim = h.position + v.normalized().rotated(Vector3.UP, 1.5) * 5.0
			h.dash(m.aim)
			return
	var best: Foe = e
	if e.broken <= 0:
		var l: Array = G.foes.filter(func(f): return f.errand == e and f.position.distance_to(e.position) < 6.0)
		if l.is_empty(): l = e.veins.filter(func(f): return is_instance_valid(f) and not f.dead)
		l.sort_custom(func(a, b): return a.position.distance_to(h.position) < b.position.distance_to(h.position))
		if l.size(): best = l[0]
	_blows(h, best, best.position.distance_to(h.position))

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
	for c: Array in [["LIGHTS OUT", "dash", false], ["LIGHTS OUT", "skill", true], ["THE GRIP", "dash", false], ["THE GRIP", "skill", true]]: # what gets him through the two big ones
		b._cancel()
		b.check = -1.0
		b.broken = 0.0
		b.stag = 0.0
		b.cd = 999.0
		h.hp = h.max_hp
		h.position = Vector3(0, 0, 4)
		h.goal = h.position
		h.lock = 0.0
		h.dash_t = 0.0
		h.dashes = 2
		h.invuln = 0.0
		h.dash_safe = 0.0
		if c[0] == "THE GRIP": b._stagger_check()
		else: b._sanctuary()
		var left := func() -> float: return b.check if c[0] == "THE GRIP" else b.act_t - 0.9
		while left.call() > 0.25: await get_tree().process_frame
		b.safe.clear() # nowhere to stand
		h.hp = h.max_hp
		if c[1] == "dash": h.dash(Vector3(9, 0, 4))
		else: h.invuln = 0.5
		await _wait(60)
		print("%s and a %s: hurt %s  %s" % [c[0], c[1], h.hp < h.max_hp, "PASS" if (h.hp < h.max_hp) == c[2] else "FAIL"])
	get_tree().quit()

func _screen(w: String) -> void:
	var m = G.main
	if w in ["tale", "lesson"]:
		m.fixed_step = true
		if w == "tale":
			m.begin()
			var i := 0
			while m.tale == null: await get_tree().process_frame
			while m.tale:
				await _wait(30)
				i += 1
				get_viewport().get_texture().get_image().save_png("res://shots/%s_tale%02d.png" % [tag, i])
		else:
			m.start_run(0, false, true)
			while m.lesson == null or m.fade > 0: await get_tree().process_frame
			await _wait(150)
			var play = load("res://tools/test_mouse.gd").new()
			play.snap = tag + "_L"
			m.bot = null
			m.add_child(play)
			return
		get_tree().quit()
		return
	if w == "keys":
		G.binds.show_up()
		G.binds.pick = "Q"
		G.binds._give(KEY_W)
		G.binds.pick = "go"
		await get_tree().create_timer(0.5, true, false, true).timeout
	elif w != "title":
		m.start_run()
		await get_tree().create_timer(2.5, true, false, true).timeout
		if w == "dead":
			G.hero.dead = true
			m.fallen()
		else:
			m.paused = true
		await get_tree().create_timer(2.2, true, false, true).timeout
	get_viewport().get_texture().get_image().save_png("res://shots/%s_%s.png" % [tag, w])
	get_tree().quit()

func _wait(frames: int) -> void:
	for i in frames: await get_tree().process_frame

func _dummy(k: String, p: Vector3, freeze := true) -> Foe:
	G.main.spawn(k, p)
	var e: Foe = G.foes[-1]
	e.position = p
	e.spawn_t = 0.0
	e.rig.param("dissolve", 0.0)
	e.rig.stop()
	e.yaw = G.yaw_of(G.hero.position - p)
	e.rotation.y = e.yaw
	if freeze:
		e.speed = 0.0
		e.cd = 999.0
	return e

## Every state of the skill bar: ready, cooling, ready again, counter window, full Wrath, hurt with 1-4 keys.
func _ui() -> void:
	var m = G.main
	var h: Hero = G.hero
	for e in G.foes: e.queue_free()
	G.foes.clear()
	m.wave_i = 99
	m.wave_t = -99.0
	G.hud.ann_t = 9.0
	m.spawn("brute", h.position + Vector3(-2.2, 0, -2.2))
	var b: Foe = G.foes[0]
	b.speed = 0.0
	b.cd = 999.0
	await _wait(50)
	for i in 6:
		h.hp = h.max_hp * [1.0, 0.82, 0.82, 0.64, 0.64, 0.18][i]
		h.hp_lag = h.max_hp * [1.0, 0.95, 0.82, 0.64, 0.64, 0.34][i]
		h.wrath = [0.0, 35.0, 62.0, 80.0, 100.0, 100.0][i]
		h.dashes = [2, 1, 1, 2, 2, 0][i]
		h.dash_cd = [0.0, 0.9, 0.3, 0.0, 0.0, 1.2][i]
		h.flasks = [3, 3, 2, 2, 1, 0][i]
		for k in h.cds: h.cds[k] = 0.0
		if i == 1 or i == 5:
			h.cds.Q = 3.4
			h.cds.W = 7.2
			h.cds.E = 1.2
			h.cds.R = 12.3
		if i == 2:
			h.cds.Q = 0.02
			h.cds.W = 3.9
		if i == 3: b._open_counter(1.0)
		await _wait(8 if i != 4 else 40)
		get_viewport().get_texture().get_image().save_png("res://shots/%s_ui%d.png" % [tag, i + 1])

func _form(list: Array) -> void:
	var b: Bag = G.bag
	Samples.fill(b)
	var w := b.weapon()
	var f: Form = G.form
	for c: Array in list:
		w.plus = c[1]
		b.mats.merge({Items.SALT: 24, Items.DUST: 18, Items.WAGE: 6}, true)
		f.wage = c[0] == "saved"
		f.dust = true
		f.show_up(w)
		Samples.luck(b, c[0] == "win", Items.odds(w.plus, true))
		var sheet := Image.create(1920, 1080, false, Image.FORMAT_RGBA8)
		await _wait(4)
		var at := 0
		for q: Array in [["idle", 0.0], ["load", 0.4], ["rite", 0.6], ["rite", 3.5], ["hush", 0.4], ["out", 0.06], ["out", 0.32], ["out", 0.95], ["out", 1.9]]:
			if at == 1: f.sign_it()
			while f.phase != q[0] or f.t < q[1]: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			if at in [0, 7]: im.save_png("res://shots/%s_page_%s%d_%d.png" % [tag, c[0], c[1], at])
			im.convert(Image.FORMAT_RGBA8)
			im.resize(640, 360, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(im, Rect2i(0, 0, 640, 360), Vector2i(at % 3 * 640, at / 3 * 360))
			at += 1
		sheet.save_png("res://shots/%s_form_%s%d.png" % [tag, c[0], c[1]])
		while f.busy(): await get_tree().process_frame
		f.close()

func _town(s: String) -> void:
	var m = G.main
	var h: Hero = G.hero
	var b: Bag = G.bag
	var snap := func(n: String) -> void:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://shots/%s_%s.png" % [tag, n])
	G.hud.ann_t = 9.0
	m.bots = Vector2(4, 4)
	b._add({"gold": 63, Items.SALT: 1, Items.DUST: 1})
	match s:
		"town":
			for q: Array in [[0, 0.85], [-4.2, 0.2], [4.6, 1.2], [0, 3.6], [-6, -4], [6, -4], [0, -9]]:
				h.position = Room.at(q[0], q[1])
				h.goal = h.position
				m.aim = Vector3.ZERO
				m.town.armed = false
				m.focus = h.position
				await _wait(70)
				n += 1
				await snap.call("town%d" % n)
		"shop":
			G.shop.show_up()
			await _wait(30)
			await snap.call("shop1")
			m.bots = G.shop.zones.wishbone.get_center()
			await _wait(6)
			await snap.call("shop2")
			G.shop.press("wishbone")
			await _wait(14)
			await snap.call("shop3")
			await _wait(80)
			G.shop.press("grease")
			await _wait(20)
			await snap.call("shop4")
			G.shop.close()
			await _wait(20)
			await snap.call("shop5")
		"delve":
			G.delve.show_up()
			await _wait(80)
			await snap.call("delve0")
			G.delve.press("ok")
			await _wait(30)
			await snap.call("delve1")
			G.delve.turn(1)
			await _wait(40)
			await snap.call("delve2")
			b.stone = 7
			b.pack = ["wishbone", "grease"]
			G.delve.show_up()
			G.delve._choose(6)
			await _wait(60)
			await snap.call("delve3")
			G.delve._choose(7)
			await _wait(60)
			await snap.call("delve4")
			G.delve.press("go")
			await _wait(260)
			await snap.call("delve5")
			h = G.hero
			for e in G.foes: e.dmg = 5000.0
			while not h.dead: await get_tree().process_frame
			for i in 700: await get_tree().process_frame
			await snap.call("delve6")
		"stone":
			b.stone = 2
			b.using = ["wishbone"]
			m.enter(4)
			m.mythic = 2
			m.wave_i = 99
			await _wait(60)
			G.hud.ann_t = 9.0
			for i in 40: # until something comes twice
				b.owed = []
				b.pay(2, true)
				if b.owed.filter(func(q): return q.has("lucky")).size() > 1: break
			h.position = Room.at(0, -5.0)
			h.goal = h.position
			m.drop_chest(Room.at(0, 0))
			while not m.chest.ready_to_open(): await _wait(5)
			m.chest.open()
			while m.chest.way == Vector3.INF:
				await _wait(14)
				n += 1
				await snap.call("stone%d" % n)
			for d in m.chest.drops.filter(func(q): return q.id == Items.KEY.id): m.chest.take(d)
			await _wait(40)
			await snap.call("stone_b")
			m.load_room(0, "title")
			m.state = m.St.TITLE
			b.home = true
			await _wait(120)
			await snap.call("stone_c")

## Plays each skill on the same frozen crowd and saves the same frames, for before/after sheets.
func _stage() -> void:
	var m = G.main
	var h: Hero = G.hero
	if plus >= 0: h.arm(plus)
	for s in stage:
		if s == "ui":
			await _ui()
			continue
		if s == "tips": # every tooltip
			for e in G.foes: e.queue_free()
			G.foes.clear()
			m.wave_i = 99
			m.wave_t = -99.0
			h.flasks = 2
			await _wait(200)
			for k in ["Q", "W", "E", "R", "F", "V", "DASH", "2", "3"]:
				G.hud.tip.pin = k
				await _wait(4)
				get_viewport().get_texture().get_image().save_png("res://shots/%s_tip%s.png" % [tag, k])
			G.hud.tip.pin = ""
			continue
		if s in ["form", "form2"]: # a try on Form 9 of every kind, nine moments on a sheet
			await _form([["win", 6], ["fall", 8], ["saved", 8]] if s == "form" else [["keep", 2], ["win", 9], ["win", 5]])
			continue
		if s == "arms": # the six looks of the weapon: in play, then up close in the gallery, then side by side
			var levels := [0, 3, 5, 7, 9, 10]
			_dummy("brute", h.position + Vector3(-3.0, 0, 1.5))
			for close in [false, true]:
				if close:
					m.gallery(true)
					while not is_instance_valid(m.gal_rig): await get_tree().process_frame
				var sheet := Image.create(1920, 720, false, Image.FORMAT_RGBA8)
				for i in 6:
					if close:
						G.hud.visible = false
						m.gal_rig.j["w"].mesh = Art.hammer(levels[i])
						if i == 5: # the eye is a thing of its own
							var g := MeshInstance3D.new()
							g.mesh = Art.eye()
							g.position = Art.EYE
							m.gal_rig.j["w"].add_child(g)
							g.global_basis = G.cam.global_basis * Basis(Vector3.UP, PI)
					else: h.arm(levels[i])
					await _wait(40)
					var im := get_viewport().get_texture().get_image()
					im.convert(Image.FORMAT_RGBA8)
					if close: im.resize(640, 360, Image.INTERPOLATE_LANCZOS)
					sheet.blit_rect(im, Rect2i(0 if close else 380, 0 if close else 160, 640, 360), Vector2i(i % 3 * 640, i / 3 * 360))
				sheet.save_png("res://shots/%s_arms%d.png" % [tag, 2 if close else 1])
			m.gal_rig.visible = false
			for i in 8: # broad side to the camera, four at a time; the last two have their jaws shut
				if i == 4:
					await _wait(10)
					get_viewport().get_texture().get_image().save_png("res://shots/%s_arms3.png" % tag)
					get_tree().call_group("arms", "queue_free")
				var mi := MeshInstance3D.new()
				mi.add_to_group("arms")
				mi.mesh = Art.hammer(levels[[0, 1, 2, 3, 4, 5, 3, 5][i]], i > 5)
				mi.basis = Basis(G.cam.global_basis.x, G.cam.global_basis.z, -G.cam.global_basis.y)
				mi.scale = Vector3.ONE * 0.62
				mi.position = G.cam.global_basis.x * (i % 4 - 1.5) * 1.75 + G.cam.global_basis.y * 0.35
				m.add_child(mi)
				if i in [5, 7]:
					var e := MeshInstance3D.new()
					e.mesh = Art.eye()
					e.position = Art.EYE
					mi.add_child(e)
					e.global_basis = G.cam.global_basis * Basis(Vector3.UP, PI).scaled(Vector3.ONE * 0.62)
			await _wait(10)
			get_viewport().get_texture().get_image().save_png("res://shots/%s_arms4.png" % tag)
			continue
		if s == "digger": # him in the gallery, turned round, and how he stands, runs and strikes
			m.gallery(true)
			while not is_instance_valid(m.gal_rig): await get_tree().process_frame
			await _wait(20)
			var g: Rig = m.gal_rig
			G.hud.ann_t = 9.0
			G.hud.visible = false
			g.runs = "hero_run"
			g.scale = Vector3.ONE * 1.25
			var see := [["", PI * 1.25 - 0.35], ["", PI * 1.25 + 0.8], ["", PI * 0.25 + 0.5], ["", PI * 1.25 - 1.5], ["run", PI * 1.25 - 0.7], ["slash1", PI * 1.25 - 0.5], ["slash3", PI * 1.25 - 0.7], ["punch", PI * 1.25 - 0.4]]
			for i in see.size():
				m.gal_t = -99.0
				if see[i][0] == "run":
					for f in 40:
						g.update(1.0 / 60.0, 1.0, 12.5)
						g.rotation.y = see[i][1]
						await get_tree().process_frame
				elif see[i][0] != "":
					g.play(see[i][0])
				for f in 12 if see[i][0] != "run" else 1:
					g.rotation.y = see[i][1]
					await get_tree().process_frame
				get_viewport().get_texture().get_image().save_png("res://shots/%s_digger%d.png" % [tag, i])
			G.hud.visible = true
			continue
		if s == "tree": # the skill tree: untouched, half way, and spent, with the pointer on something
			G.hud.ann_t = 9.0
			await _wait(30)
			get_viewport().get_texture().get_image().save_png("res://shots/%s_tree0.png" % tag)
			G.tree.show_up()
			await get_tree().create_timer(0.08, true, false, true).timeout # the mouth on its way
			get_viewport().get_texture().get_image().save_png("res://shots/%s_treeo.png" % tag)
			await get_tree().create_timer(0.5, true, false, true).timeout
			var sets := [[[], ""], [["S1", "Q1", "S2", "W1", "R1"], "E1"], [["S2", "W1", "R1", "Q2", "F2", "Q1", "F1", "S3", "S1", "E1"], "F2"], [["S1"], "V2"], [["S2", "W1"], "Q2"]]
			for i in sets.size():
				Bones.take(sets[i][0])
				h.recalc()
				m.bots = G.tree.spot(sets[i][1]) if sets[i][1] != "" else Vector2(4, 4)
				for f in 12: await get_tree().process_frame
				get_viewport().get_texture().get_image().save_png("res://shots/%s_tree%d.png" % [tag, i + 1])
			G.tree._learn("Q1") # a filling runs in, and out again
			for i in 4:
				await get_tree().create_timer(0.09, true, false, true).timeout
				get_viewport().get_texture().get_image().save_png("res://shots/%s_treef%d.png" % [tag, i])
			G.tree._forget("Q1")
			await get_tree().create_timer(0.2, true, false, true).timeout
			get_viewport().get_texture().get_image().save_png("res://shots/%s_treeg.png" % tag)
			G.tree.close()
			m.bots = Vector2.INF
			Bones.take([])
			h.recalc()
			continue
		if s in ["town", "shop", "delve", "stone"]: # with --room=5: the town from a few places, the two screens in every state, the chest with the stone and the title after that
			await _town(s)
			continue
		if s == "loot": # the chest and what falls out of it
			for e in G.foes: e.queue_free()
			G.foes.clear()
			m.wave_i = 99
			m.wave_t = -99.0
			G.hud.ann_t = 9.0
			var snap := func(n: String) -> void:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("res://shots/%s_%s.png" % [tag, n])
			h.position = Vector3(2.0, 0, 1.0)
			h.goal = h.position
			G.bag.pay(1)
			m.drop_chest(Vector3(-0.6, 0, -1.0))
			await _wait(60)
			await snap.call("loot0")
			m.chest.open()
			for i in 4:
				await _wait([22, 25, 40, 70][i])
				await snap.call("loot%d" % (i + 1))
			continue
		if s in ["cut", "dash"]: # Q or the dash, with nobody in the way
			for e in G.foes: e.queue_free()
			G.foes.clear()
			m.wave_i = 99
			m.wave_t = -99.0
			h.position = Vector3(-4, 0, 0)
			await _wait(200)
			m.aim = Vector3(9, 0, -1)
			if s == "cut": h.cast("Q", m.aim)
			else: h.dash(m.aim)
			for i in 6:
				await _wait(5)
				if s == "dash" and i == 2: h.wound(10.0, Vector3.ZERO)
				get_viewport().get_texture().get_image().save_png("res://shots/%s_%s%d.png" % [tag, s, i + 1])
			continue
		if s == "drag": # an icon on its way from one place of the bar to another
			G.hud.ann_t = 9.0
			var o := Vector2(G.hud.size.x * 0.5, G.hud.size.y - Altar.SIZE.y - 1)
			var way := [Tip.place("Q"), Tip.place("Q") + Vector2(12, -20), Tip.place("R"), Tip.place("R"), Tip.place("2")]
			for i in 5:
				var ev: InputEventMouse = InputEventMouseButton.new() if i in [0, 3] else InputEventMouseMotion.new()
				if i in [0, 3]:
					ev.button_index = MOUSE_BUTTON_LEFT
					ev.pressed = i == 0
				ev.position = get_viewport().get_final_transform() * (o + way[i])
				ev.global_position = ev.position
				Input.parse_input_event(ev)
				await _wait(6)
				get_viewport().get_texture().get_image().save_png("res://shots/%s_drag%d.png" % [tag, i + 1])
			Keys.reset()
			continue
		if s == "run": # the run: in play, then up close from four sides
			G.hud.ann_t = 9.0
			await _wait(20)
			for i in 6:
				h.move_to(h.position + Vector3(4, 0, [0, 0, 0, 3, 3, 3][i]))
				await _wait(5)
				get_viewport().get_texture().get_image().save_png("res://shots/%s_run%d.png" % [tag, i + 1])
			m.gallery(true)
			while not is_instance_valid(m.gal_rig): await get_tree().process_frame
			m.gal_rig.visible = false
			var four: Array[Rig] = []
			for i in 4:
				var r := Rig.new()
				m.add_child(r)
				r.setup(Art.hero(), "hero_idle")
				r.stride = h.rig.stride
				r.runs = h.rig.runs
				r.position = G.cam.global_basis.x * (i * 2.5 - 3.4) + Vector3(0, -0.4, 0)
				r.rotation.y = [0.6, -1.0, 2.2, PI + 0.5][i]
				r.scale = Vector3.ONE * 0.8
				four.append(r)
			for i in 6:
				for f in 5:
					for r in four: r.update(1.0 / 60.0, 1.0, 12.5)
					await _wait(1)
				if i > 1: get_viewport().get_texture().get_image().save_png("res://shots/%s_run%d.png" % [tag, i + 5])
			continue
		if s == "edge": # hero in each corner of the room, to check what the camera shows past the walls
			for i in 4:
				h.position = Vector3(9.0 if i % 2 else -9.0, 0, 9.0 if i > 1 else -9.0)
				m.aim = h.position * 2.0
				await _wait(90)
				get_viewport().get_texture().get_image().save_png("res://shots/%s_edge%d.png" % [tag, i + 1])
			continue
		seed(11)
		for e in G.foes: e.queue_free()
		G.foes.clear()
		G.fx.clear()
		m.wave_i = 99
		m.wave_t = -99.0
		m.hold_t = 0.0
		G.hud.ann_t = 9.0
		h.dead = false
		h.visible = true
		h.hp = h.max_hp
		h.position = Vector3(1.2, 0, 1.2)
		h.yaw = PI * 0.25
		h.moving = false
		m.aim = Vector3(-2.2, 0, -2.2)
		m.focus = h.position
		for k in h.cds: h.cds[k] = 0.0
		var f := Vector3(-1, 0, -1).normalized()
		var r := Vector3(1, 0, -1).normalized()
		if s == "boss":
			_dummy("boss", h.position + f * 3.6)
			m.hold_t = 0.0
			G.hud.intro_t = 9.0
		else:
			for i in 7:
				_dummy("thug" if m.room_i != 3 else "clot", h.position + f * (2.0 + (i % 3) * 1.3) + r * ((i % 4) - 1.5) * 0.95)
			_dummy("brute", h.position + f * 4.6 + r * 1.6)
		if s == "crowd":
			_dummy("gunner", h.position + f * 6.0 - r * 2.5)
			for i in 6: _dummy("thug", h.position + r * (2.6 if i % 2 else -2.6) + f * (i * 0.7 - 1.0))
		await _wait(50)
		match s:
			"LMB": h.attack(m.aim)
			"crowd":
				G.foes[7]._ai_brute(0.0)
				for i in 3: G.foes[i]._ai_thug(0.0)
				h.cast("R", m.aim)
			"boss":
				G.foes[0]._ai_boss(0.0, "bluesweep")
				m.after(0.4, func() -> void: h.cast("W", m.aim))
			"num": # one heavy swing with guaranteed crits, frame by frame
				h.crit = 1.0
				h.cast("W", m.aim)
			"V":
				h.wrath = 100.0
				h.cast("V", m.aim)
			"F": h.cast("F", h.position + f * 2.6)
			_: h.cast(s, m.aim)
		var c := 0
		for i in STAGE[s].size():
			while c < STAGE[s][i]:
				if s == "LMB" and h.can_act() and c < 50: h.attack(m.aim)
				if s == "F" and h.dig >= Hero.SK.F.at: h.let_go()
				await get_tree().process_frame
				c += 1
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://shots/%s_%s%d.png" % [tag, s, i + 1])
		await _wait(80)
		if s == "num": h.crit = 0.2
	get_tree().quit()

func _end(s: String) -> void:
	var m = G.main
	ms.sort()
	print("RESULT %s depth %d room %d wave %d t=%d atk %d hp %d/%d flasks %d counters %d best %d back%% %d kills %d fps_avg %.0f fps_1pct %.0f" % [s, depth, m.room_i, m.wave_i, m.clock, G.hero.atk, G.hero.hp, G.hero.max_hp, G.hero.flasks, m.counters, m.best, m.backs / maxf(m.total, 1) * 100, m.kills, ms.size() / maxf(ms.reduce(func(a, b): return a + b, 0.0), 0.01), 1.0 / maxf(ms[int(ms.size() * 0.99)] if ms.size() else 1.0, 0.001)])
	print("hitches ", worst.slice(0, 24))
	get_tree().quit()
