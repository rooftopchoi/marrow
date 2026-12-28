extends Node
## Drives the character panel with real mouse and key events. Started by the bot's --ui flag.
var fails := 0
var p: CharPanel
var b: Bag

func ok(what: String, good: bool, note := "") -> void:
	if not good: fails += 1
	print("%s  %s  %s" % ["PASS" if good else "FAIL", what, note])

func _frames(n := 2) -> void:
	for i in n: await get_tree().process_frame

func _key(k: Key) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = true
	get_viewport().push_input(e, true)
	await _frames()

func _move(at: Vector2, down := false) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	get_viewport().push_input(e, true)
	await _frames(1)

func _press(at: Vector2, down: bool, btn := MOUSE_BUTTON_LEFT, twice := false) -> void:
	var e := InputEventMouseButton.new()
	e.position = at
	e.global_position = at
	e.button_index = btn
	e.pressed = down
	e.double_click = twice
	get_viewport().push_input(e, true)
	await _frames(1)

func _click(r: Rect2, btn := MOUSE_BUTTON_LEFT, twice := false) -> void:
	await _move(r.get_center())
	await _press(r.get_center(), true, btn, twice)
	await _press(r.get_center(), false, btn)
	await _frames()

func _drag(a: Vector2, z: Vector2) -> void:
	await _move(a)
	await _press(a, true)
	await _move(a + Vector2(9, 0), true)
	await _move(z, true)
	await _press(z, false)
	await _frames()

func _at(it: Dictionary) -> Rect2:
	for z in p.zones:
		if z.arg is Dictionary and z.arg.uid == it.uid: return z.r
	return Rect2()

func _want(f: Callable) -> Dictionary:
	for z in p.zones:
		if z.act == "piece" and f.call(z.arg): return z.arg
	ok("the sample bag has a piece for this step", false)
	return {uid = -1, r = 0}

func _ready() -> void:
	var m = G.main
	p = G.panel
	b = G.bag
	for e in G.foes: e.queue_free()
	G.foes.clear()
	m.wave_i = 99
	m.wave_t = -999.0
	Samples.fill(b)
	ok("the hero follows the bag", G.hero.atk == b.stats().atk and G.hero.max_hp == b.stats().hp)
	await _key(KEY_I)
	ok("I opens the panel", p.open and p.visible)
	var c0: float = m.clock
	var combo: int = G.hero.combo
	await _frames(20)
	await _click(Rect2(4, 4, 2, 2))
	await _key(KEY_Q)
	ok("the game waits and ignores combat keys", m.clock == c0 and G.hero.cds.Q == 0 and G.hero.combo == combo)

	var it := _want(func(i): return Items.def(i).slot == "blade")
	await _click(_at(it))
	ok("a click selects", p.pick.get("uid") == it.uid and not b.is_worn(it))
	var guess := b.stats_with(it)
	await _click(p._find("equip"))
	ok("EQUIP does what the comparison said", b.is_worn(it) and b.stats() == guess and G.hero.atk == guess.atk)
	it = _want(func(i): return Items.def(i).slot == "helm")
	await _click(_at(it), MOUSE_BUTTON_RIGHT)
	ok("right-click equips", b.is_worn(it))
	it = _want(func(i): return Items.def(i).slot == "boots")
	await _click(_at(it), MOUSE_BUTTON_LEFT, true)
	ok("double-click equips", b.is_worn(it))
	it = _want(func(i): return Items.def(i).slot == "armour")
	await _drag(_at(it).get_center(), p.left.get_center())
	ok("dragging to the left equips", b.is_worn(it) and p.held.is_empty())
	await _drag(_at(it).get_center(), p.mid.get_center())
	ok("dragging back takes it off", not b.is_worn(it) and b.has(it))
	G.hero.hp = 100.0
	await _click(_at(it), MOUSE_BUTTON_RIGHT)
	ok("changing armour does not heal", G.hero.hp <= 100.0)
	it = _want(func(i): return Items.def(i).slot == "armour")
	if it.uid >= 0:
		await _drag(_at(it).get_center(), p.right.get_center())
		ok("dropping it nowhere changes nothing", not b.is_worn(it) and b.has(it))

	it = _want(func(i): return i.r == 0)
	await _click(_at(it))
	await _click(p._find("salvage"))
	ok("a common piece is salvaged at once", not b.has(it) and p.pick.is_empty())
	it = _want(func(i): return i.r >= 2)
	await _click(_at(it))
	await _click(p._find("salvage"))
	ok("an epic asks first", b.has(it) and p.sure == "salvage")
	await _click(p._find("tab", "BAG"))
	await _click(p._find("salvage"))
	ok("clicking elsewhere cancels the question", b.has(it))
	await _click(p._find("salvage"))
	ok("the second click salvages", not b.has(it))
	await _click(_at(b.weapon()))
	await _click(p._find("salvage"))
	ok("worn gear cannot be salvaged", b.weapon().size() > 0)

	it = b.weapon()
	it.lv = 100
	await _click(p._find("level"))
	ok("RAISE adds levels", it.lv == 100 + Items.level_step(), str(it.lv))
	it.plus = 6
	b.mats["knot"] = 1
	var other := Items.make(it.base, 100)
	b._own(other)
	b.items.append(other)
	await _frames()
	await _click(_at(other))
	await _click(p._find("move"))
	ok("MOVE carries the enchant over and uses the knot", other.plus == 6 and it.plus == 0 and b.count("knot") == 0)
	await _click(_at(it))
	ok("without a knot there is no MOVE", p._find("move").size.x == 0)
	await _click(p._find("enchant"))
	ok("ENCHANT opens the form", p.form.open)
	await _key(KEY_ESCAPE)
	await _click(p._find("tab", "FORGE"))
	for e in p._recipes():
		for q in e.recipe: b.mats[q] = 99
	await _frames()
	var r := p._recipes()[0] as Dictionary
	await _click(p._find("recipe", r.id))
	var n := b.items.size()
	await _click(p._find("forge"))
	ok("FORGE makes the chosen piece", b.items.size() == n + 1 and b.items[-1].base == r.id)
	await _click(p._find("tab", "DUNGEON"))
	b.set_start(3)
	await _click(p._find("more"))
	ok("the start cannot go past the deepest depth", b.start == b.deepest and b.deepest == 3)
	for i in 4: await _click(p._find("less"))
	ok("nor below 1", b.start == 1)
	await _click(p._find("go"))
	ok("leaving a run asks first", p.open and p.sure == "go")
	await _click(p._find("tab", "DUNGEON"))
	await _click(p._find("more"))

	# the window never shows less than 640x360 (stretch aspect "expand"); the layout holds at other shapes, with an empty bag and with a huge one
	var bad := []
	for bag_size in [0, 200]:
		b.items = b.items.slice(0, bag_size)
		while b.items.size() < bag_size:
			var x := Items.make(Items.of_kind("gear")[b.items.size() % Items.of_kind("gear").size()].id, 100)
			b._own(x)
			b.items.append(x)
		for s: Vector2 in [Vector2(640, 360), Vector2(840, 360), Vector2(640, 480), Vector2(1000, 420)]:
			for tb in ["BAG", "FORGE", "DUNGEON"]:
				p.set_anchors_preset(Control.PRESET_TOP_LEFT)
				p.size = s
				p.tab = tb
				p.pick = b.weapon()
				p.scroll = {"BAG": 999, "FORGE": 0}
				p._layout()
				for i in p.zones.size():
					var a: Rect2 = p.zones[i].r
					if not p.sheet.encloses(a) or a.size.x <= 0: bad.append("%s %s %s outside" % [s, tb, p.zones[i].act])
					for j in i:
						if a.intersects(p.zones[j].r): bad.append("%s %s %s over %s" % [s, tb, p.zones[i].act, p.zones[j].act])
	ok("nothing overlaps or leaves the panel at any size", bad.is_empty(), "%d: %s" % [bad.size(), ", ".join(bad.slice(0, 4))])
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	await _key(KEY_ESCAPE)
	c0 = m.clock
	await _frames(10)
	ok("ESC closes it and the game goes on, not paused", not p.open and not m.paused and m.clock > c0)
	await _key(KEY_I)
	p.tab = "DUNGEON"
	await _frames()
	await _click(p._find("go"))
	await _click(p._find("go"))
	await _frames(90)
	ok("DESCEND NOW starts at the chosen depth", not p.open and m.depth == 2 and m.room_i == 0 and G.hero.atk == b.stats().atk)
	print("RESULT %s" % ("ALL PASS" if fails == 0 else "%d FAILED" % fails))
	get_tree().quit()
