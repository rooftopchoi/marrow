extends "res://tools/test_panel.gd"
## Fills in Form 9 with real clicks and keys. Started by the bot's --form flag.
var f: Form

func _zone(z: String) -> Rect2:
	return f.get_global_transform_with_canvas() * f.spot(z)

func _stock(salt: int, dust: int, wage: int) -> void:
	b.mats.merge({Items.SALT: salt, Items.DUST: dust, Items.WAGE: wage}, true)
	f._idle()

## Signs, and returns how many frames it took until the form was free again.
func _try(win: bool, rush := false) -> int:
	Samples.luck(b, win, Items.odds(f.it.plus, f.dust))
	await _click(_zone("go"))
	if rush: await _click(_zone("go"))
	var n := 0
	while f.busy() and n < 1500:
		n += 1
		await _frames(1)
	return n

func _ready() -> void:
	p = G.panel
	b = G.bag
	f = p.form
	Samples.fill(b)
	var w := b.weapon()
	w.plus = 0
	b.mats[Items.SALT] = 5
	await _key(KEY_I)
	await _click(_at(w))
	await _click(p._find("enchant"))
	ok("the panel's button opens the form with that blade", f.open and f.it.uid == w.uid and p.open)
	await _key(KEY_ESCAPE)
	ok("escape puts the form away and leaves the panel", not f.open and p.open)
	await _click(p._find("enchant"))
	await _click(_zone("leave"))
	ok("so does LEAVE", not f.open and p.open)
	await _click(p._find("enchant"))

	f.dust = true
	_stock(9, 9, 9)
	await _click(_zone("dust"))
	var off := not f.dust
	await _click(_zone("dust"))
	ok("a click ticks and unticks the dust", off and f.dust)
	await _click(_zone("wage"))
	ok("no wage is taken where nothing can be lost", not f.wage)

	Samples.luck(b, true, 1.0)
	await _click(_zone("go"))
	ok("signing takes the salt and the dust and decides at once", f.busy() and w.plus == 1 and b.count(Items.SALT) == 8 and b.count(Items.DUST) == 8)
	ok("but the page still shows the old plus", f._shown() == 0)
	await _key(KEY_ESCAPE)
	await _click(_zone("leave"))
	ok("nobody leaves while the Hand is over the page", f.open and w.plus == 1 and b.count(Items.SALT) == 8)
	while f.busy(): await _frames(1)
	ok("then the page shows the new one", f._shown() == 1 and f.phase == "idle")

	w.plus = 6
	b.weapon_changed.emit()
	_stock(9, 9, 9)
	var long := await _try(true)
	ok("a win from +6 is +7, and in his hands", w.plus == 7 and f.res == "" and G.hero.plus == 7 and G.hero.look == 3)
	w.plus = 6
	_stock(9, 9, 9)
	var short := await _try(true, true)
	ok("a click hurries it", short < long * 0.7, "%d frames, %d in a hurry" % [long, short])
	w.plus = 8
	_stock(9, 9, 9)
	await _click(_zone("wage"))
	ok("the wage can be ticked from +4 up", f.wage)
	await _try(false, true)
	ok("a refusal with a wage keeps the plus and costs the wage", w.plus == 8 and b.count(Items.WAGE) == 8 and f.wage)
	await _click(_zone("wage"))
	await _try(false, true)
	ok("without one it is back to +3", w.plus == 3 and b.count(Items.WAGE) == 8 and G.hero.plus == 3 and G.hero.look == 1)
	w.plus = 2
	_stock(9, 0, 0)
	ok("ticks go when the last one is spent", not f.dust and not f.wage)
	await _try(false, true)
	ok("below +4 a refusal costs nothing but salt", w.plus == 2 and b.count(Items.SALT) == 8)
	_stock(0, 9, 9)
	await _click(_zone("go"))
	ok("no salt, no signature", not f.busy() and w.plus == 2)
	w.plus = 9
	_stock(9, 9, 9)
	f.dust = true
	Samples.luck(b, true, Items.odds(9, true))
	await _key(KEY_ENTER)
	await _key(KEY_SPACE)
	while f.busy(): await _frames(1)
	ok("enter signs, space hurries: +10, with an eye", w.plus == 10 and G.hero.eye != null)
	await _click(_zone("go"))
	ok("there is nothing after +10", not f.busy() and b.count(Items.SALT) == 8)
	w.plus = 0
	b.weapon_changed.emit()
	await _frames()
	ok("and the eye goes with the plus", G.hero.eye == null)

	# the page fits, and its buttons answer, at every shape the window can have
	var bad := []
	for s: Vector2 in [Vector2(640, 360), Vector2(840, 360), Vector2(640, 480), Vector2(1000, 420)]:
		p.set_anchors_preset(Control.PRESET_TOP_LEFT)
		p.size = s
		await _frames(3)
		for z: String in Form.ZONES:
			if not Rect2(Vector2.ZERO, s).encloses(_zone(z)): bad.append("%s at %s" % [z, s])
		_stock(9, 9, 9)
		var was := f.dust
		await _click(_zone("dust"))
		if f.dust == was: bad.append("dust does not answer at %s" % s)
	ok("it fits at four window shapes", bad.is_empty(), str(bad))
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _frames()
	await _key(KEY_I)
	await _key(KEY_I)
	ok("I closes the form, then the panel, and the game goes on", not f.open and not p.open and Engine.time_scale > 0)
	print("ALL PASS" if fails == 0 else "%d FAILED" % fails)
	get_tree().quit(fails)
