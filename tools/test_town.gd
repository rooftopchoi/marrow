extends "res://tools/test_mouse.gd"
## The town and what hangs on it, with real clicks and keys: the shop, the way down, mythic levels, the stone, falling, and where a game begins.
## Started by the bot's --town flag, with --room=5. The rules of the chest and the save are in test_gear.gd.
var b: Bag

func _ready() -> void:
	m = G.main
	b = G.bag
	m.bot = null
	await _calm_town()
	for part: String in ["shopping", "asking", "winning", "falling", "beginning"]: # --only=winning,falling
		var args := OS.get_cmdline_user_args()
		if not Array(args).any(func(a): return a.begins_with("--only=") and not part in a.get_slice("=", 1).split(",")):
			await call("_" + part)
	print("RESULT %s" % ("ALL PASS" if fails == 0 else "%d FAILED" % fails))
	get_tree().quit()

## In town, freshly come, owning nothing but this much gold.
func _calm_town(gold := 0) -> void:
	b._fresh()
	b._add({"gold": gold})
	b.changed.emit()
	await _go(m.TOWN)

func _go(room: int) -> void:
	m.enter(room)
	h = G.hero
	h.recalc()
	await _until(func(): return m.fade <= 0)
	await _wait(0.3)

func _until(f: Callable, most := 12.0) -> bool:
	var t0 := Time.get_ticks_msec()
	var n := 0
	while not f.call() and n < most * 60.0 and Time.get_ticks_msec() - t0 < 40000:
		n += 1
		await get_tree().process_frame
	return f.call()

func _press(s: Board, z: String) -> void: # one click on something that is drawn there
	await _frames(3)
	if not s.zones.has(z):
		ok("%s is there to click" % z, false, str(s.zones.keys()))
		return
	await _click(s.zones[z].get_center(), MOUSE_BUTTON_LEFT)
	await _frames(2)

func _spot(k: String) -> Vector2:
	return _at(m.town.spots[k].p + Vector3(0, 1.2, 0))

func _shopping() -> void:
	await _calm_town(30)
	ok("the town: nobody to fight, and he is whole", m.town != null and G.foes.is_empty() and h.hp == h.max_hp and h.flasks == 3 and b.home)
	ok("every place he is sent to can be stood on", m.town.spots.values().all(func(s): return G.room.push_out(s.stand, h.radius).distance_to(s.stand) < 0.01))
	await _click(_spot("shop"))
	ok("a click on her is a walk", h.moving and not G.shop.open)
	ok("which ends at the counter, with the shop open", await _until(func(): return G.shop.open, 5.0))
	var c: float = m.clock
	await get_tree().create_timer(0.3, true, false, true).timeout
	ok("the game stands still behind it", m.clock - c < 0.02)
	ok("two things are for sale", Items.of_kind("tonic").size() == 2 and G.shop.zones.has("wishbone") and G.shop.zones.has("grease"))
	await _press(G.shop, "wishbone")
	ok("30 gold does not buy it", b.pack.is_empty() and b.count("gold") == 30)
	b._add({"gold": 100})
	await _press(G.shop, "wishbone")
	ok("130 does, and 90 are left", b.pack == ["wishbone"] and b.count("gold") == 90, str(b.pack))
	await _press(G.shop, "wishbone")
	ok("one is all he gets", b.pack == ["wishbone"] and b.count("gold") == 90)
	await _press(G.shop, "grease")
	ok("the other one as well", b.pack == ["wishbone", "grease"] and b.count("gold") == 50)
	ok("in town neither of them works yet", is_equal_approx(b.luck(), 0.10) and is_equal_approx(h.dash_wait, Hero.DASH.wait))
	await _press(G.shop, "leave")
	ok("BACK TO TOWN closes it", not G.shop.open and not G.busy())
	await _wait(0.4)
	ok("and it stays closed", not G.shop.open)
	await _tap(KEY_G)
	ok("the loot key goes to whatever is closest", await _until(func(): return G.shop.open, 3.0))
	await _tap(KEY_ESCAPE)
	ok("ESC closes it, and that is not a pause", not G.shop.open and not m.paused)
	await _click(_spot("down"))
	await _wait(0.3)
	await _click(_at(Room.at(-1.5, -4.0)))
	await _wait(2.6)
	ok("another click calls it off", not G.delve.open and m.town.want == "")

func _asking() -> void:
	await _calm_town(200)
	h.position = Room.at(0, -2.0)
	h.goal = h.position
	await _wait(0.4)
	await _click(_at(Room.at(0, 3.0)))
	ok("walking up to the way down is enough", await _until(func(): return G.delve.open, 4.0))
	ok("the first time he is told what a mythic level is", not b.told)
	await _wait_real(1.4)
	await _press(G.delve, "ok")
	ok("once", b.told and G.delve.open)
	await _frames(3)
	ok("he begins at mythic 0", G.delve.pick == 0 and b.stone == 0)
	await _press(G.delve, "leave")
	await _wait(0.6)
	ok("STAY IN TOWN: he stands there and it does not ask again", not G.delve.open and m.room_i == m.TOWN)
	await _click(_at(Room.at(0, -1.0)))
	await _wait(1.6)
	await _click(_spot("down"), MOUSE_BUTTON_LEFT)
	ok("until he has been away. The other button will do", await _until(func(): return G.delve.open, 4.0))
	await _press(G.delve, "lv1")
	ok("he may look at mythic 1", G.delve.pick == 1)
	await _press(G.delve, "go")
	ok("but it is shut", G.delve.open and m.room_i == m.TOWN and m.fade_to == 0)
	await _tap(KEY_DOWN)
	ok("and nothing below it can be picked", G.delve.pick == 1)
	await _tap(KEY_UP)
	ok("the arrows go through them", G.delve.pick == 0)
	b.buy("wishbone")
	b.buy("grease")
	await _press(G.delve, "go")
	ok("GO DOWN leads to the Gullet", await _until(func(): return m.room_i == 3 and m.fade <= 0) and m.mythic == 0 and m.town == null)
	ok("the wishbone works: %d%% luck" % roundi(b.luck() * 100), is_equal_approx(b.luck(), 0.15) and b.pack.is_empty())
	ok("so does the grease: a dash comes back 5% sooner", is_equal_approx(h.dash_wait, Hero.DASH.wait * 0.95), "%.3f" % h.dash_wait)
	h.dashes = h.dash_max
	h.dash(h.position + Vector3(3, 0, 0))
	var t0: float = G.fx.now
	await _until(func(): return h.dashes == h.dash_max, 6.0)
	ok("measured", absf(G.fx.now - t0 - Hero.DASH.wait * 0.95) < 0.12, "%.2f s" % (G.fx.now - t0))

func _wait_real(s: float) -> void: # for the screens that stand in front of a game that stands still
	for i in int(s * 60.0): await get_tree().process_frame

func _winning() -> void:
	await _calm_town()
	b.told = true
	for lv in 2:
		b.pack = ["wishbone"]
		m.dive(lv)
		await _until(func(): return m.room_i == 3 and m.fade <= 0)
		ok("mythic %d it is" % lv, m.mythic == lv)
		var had: int = b.stone
		await _go(4)
		ok("in the chamber as well", m.mythic == lv)
		await _until(func(): return not G.foes.is_empty(), 8.0)
		var e: Foe = G.foes[0]
		await _until(func(): return e.spawn_t <= 0) # until then it cannot be hurt
		h.position = Room.at(0, -7.0)
		h.goal = h.position
		e.hp = 1.0
		e.hurt(1e6)
		ok("with the heart gone nothing hurts him any more", m.won and not h.wound(1e6, h.position + Vector3.RIGHT) and not h.dead)
		ok("the stone of mythic %d is his at once, in case he leaves" % (lv + 1), b.owed.any(func(q): return q.get("id", "") == Items.KEY.id and q.count == lv + 1) and b.stone == had, str(b.owed.map(func(q): return q.get("id", ""))))
		ok("a chest comes", await _until(func(): return m.chest != null and m.chest.ready_to_open(), 14.0))
		ok("its sign leads home", m.below() == ["BACK TO TOWN", "HOLLOW TOOTH"], str(m.below()))
		m.chest.open()
		await _until(func(): return m.chest.way != Vector3.INF, 14.0)
		ok("and the stone lies there with its number on it", m.chest.drops.any(func(d): return d.id == Items.KEY.id and d.title() == "MYTHIC STONE %d" % (lv + 1)) or b.stone == lv + 1)
		for i in 12:
			if m.chest.drops.is_empty(): break
			await _tap(KEY_G)
			await _wait(0.8)
		ok("picked up, it opens the next level", b.stone == lv + 1 and b.owed.is_empty(), "stone %d" % b.stone)
		m.advance()
		await _until(func(): return m.room_i == m.TOWN and m.fade <= 0)
		h = G.hero
		ok("back in town, whole, and what he bought is used up", m.town != null and m.mythic == 0 and b.using.is_empty() and b.pack.is_empty() and h.hp == h.max_hp and h.flasks == 3)
		G.delve.show_up()
		await _frames(3)
		ok("the way down shows him the new one first", G.delve.pick == lv + 1)
		await _tap(KEY_ESCAPE)
	b.pay(0, true)
	ok("beating an old level again brings no stone", not b.owed.any(func(q): return q.get("id", "") == Items.KEY.id))
	b.deliver()
	# the same foe, two levels apart
	var hp := []
	var dmg := []
	for lv in [0, 2]:
		m.dive(lv)
		await _until(func(): return m.room_i == 3 and m.fade <= 0)
		m.spawn("thug", Vector3.ZERO)
		hp.append(G.foes[-1].max_hp)
		dmg.append(G.foes[-1].dmg)
		await _go(m.TOWN)
	var k := Items.harder(2)
	ok("two levels down the same candle-head has %d%% more health and hits %d%% harder" % [roundi((k[0] - 1) * 100), roundi((k[1] - 1) * 100)], is_equal_approx(hp[1] / hp[0], k[0]) and is_equal_approx(dmg[1] / dmg[0], k[1]), "%s %s" % [hp, dmg])
	m.dive(7)
	await _until(func(): return m.room_i == 3 and m.fade <= 0)
	ok("nobody gets past his stone", m.mythic == b.stone, "asked for 7, got %d" % m.mythic)

func _falling() -> void:
	await _calm_town(77)
	b.told = true
	b.stone = 2
	b.pack = ["grease"]
	m.dive(2)
	await _until(func(): return m.room_i == 3 and m.fade <= 0)
	var mats: Dictionary = b.mats.duplicate()
	await _go(4)
	G.hero.dead = true
	m.fallen()
	await _wait_real(150)
	await _click(Vector2(320, 200), MOUSE_BUTTON_LEFT)
	ok("whoever falls wakes up in town", await _until(func(): return m.room_i == m.TOWN and m.fade <= 0) and m.state == m.St.PLAY and not G.hero.dead)
	ok("without the chest, and with everything he had", b.owed.is_empty() and m.chest == null and b.mats == mats and b.stone == 2)
	ok("what he had bought is gone", b.using.is_empty() and b.pack.is_empty() and is_equal_approx(G.hero.dash_wait, Hero.DASH.wait))

func _beginning() -> void:
	for home in [true, false]:
		if m.lesson: # from the time before
			m.lesson.queue_free()
			m.lesson = null
		b._fresh()
		b.home = home
		m.first = 0
		m.load_room(0, "title")
		m.state = m.St.TITLE
		await _frames(6)
		ok("the title %s" % ("offers the beginning again" if home else "has one way in for whoever is new"), G.hud.btns.has("again") == home)
		await _click(G.hud.btns.enter.get_center(), MOUSE_BUTTON_LEFT)
		if home:
			ok("ENTER GAME takes him to town", await _until(func(): return m.town != null and m.fade <= 0) and m.tale == null and m.lesson == null)
			m.load_room(0, "title")
			m.state = m.St.TITLE
			await _frames(6)
			await _click(G.hud.btns.again.get_center(), MOUSE_BUTTON_LEFT)
		ok("the story%s" % (", if he asks for it" if home else " comes first"), await _until(func(): return m.tale != null))
		await _until(func(): return m.fade <= 0)
		await _tap(KEY_SPACE)
		await _until(func(): return m.lesson != null and m.fade <= 0)
	# the Left Hand leads there
	m.lesson.queue_free()
	m.lesson = null
	await _go(2)
	ok("behind the Left Hand lies the town, not the Gullet", m.below() == ["INTO TOWN", "HOLLOW TOOTH"] and m.onward() == m.TOWN and m.back() == 0)
	m.advance()
	ok("and that is where he comes out", await _until(func(): return m.town != null and m.fade <= 0) and b.home, "room %d" % m.room_i)
