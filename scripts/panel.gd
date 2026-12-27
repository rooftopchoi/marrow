class_name CharPanel
extends Control
## The character panel: worn gear, bag, comparison, forge, enchanting and deeds.
## _layout() decides where things are and what they do, _draw() paints them through Look,
## and _do() carries out clicks through G.bag. Coordinates come from size, never a fixed screen.
const COLS := 8
const CELL := 25.0
const ARROWS := {KEY_LEFT: Vector2.LEFT, KEY_RIGHT: Vector2.RIGHT, KEY_UP: Vector2.UP, KEY_DOWN: Vector2.DOWN}
var open := false
var tab := "BAG"
var pick: Dictionary = {}        # the selected piece, if it is one the player owns
var plan := ""                   # the selected recipe on the forge tab
var stone := ""                  # which stone the enchant button uses
var scroll := {"BAG": 0, "FORGE": 0}
var zones: Array = []            # [{r, act, arg}], topmost last
var mouse := Vector2.ZERO        # with the arrow keys: the middle of the chosen zone
var home := Vector2.ZERO         # where the arrow keys were in the list before they went to the buttons
var held: Dictionary = {}        # being dragged
var held_at := Vector2.ZERO
var sure := ""                   # a button waiting for its second click
var note := ""
var note_c := Color.WHITE
var note_t := 0.0
var t := 0.0
var us := 0
# regions, set by _layout()
var sheet := Rect2()
var left := Rect2()
var mid := Rect2()
var right := Rect2()

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	close()

func show_up() -> void:
	open = true
	visible = true
	mouse_filter = MOUSE_FILTER_STOP
	mouse = get_local_mouse_position()
	held = {}
	sure = ""
	note_t = 0.0
	if not pick.is_empty() and not G.bag.has(pick):
		pick = {}
	if G.main.keys:
		_enter_tab()
	G.sfx.play("clang", -14.0)

func close() -> void:
	open = false
	visible = false
	mouse_filter = MOUSE_FILTER_IGNORE
	held = {}

func _process(_dt: float) -> void: # the game is stopped while this is open, so use the wall clock
	var now := Time.get_ticks_usec()
	var d := minf((now - us) * 1e-6, 0.1)
	us = now
	if open:
		t += d
		note_t = maxf(0, note_t - d)
		_layout()
		queue_redraw()

func say(s: String, c: Color) -> void:
	note = s
	note_c = c
	note_t = 3.0

# ------------------------------------------------------------------ what to show
func _shown() -> Dictionary:
	var z := _under()
	if held.is_empty() and z.get("act", "") in ["piece", "worn"]:
		return z.arg if z.arg is Dictionary else {}
	return pick

func _bag_list() -> Array:
	var l: Array = G.bag.items.duplicate()
	l.sort_custom(func(a, b):
		var x := [Items.SLOTS.find(Items.def(a).slot), -a.r, -a.lv, a.uid]
		return x < [Items.SLOTS.find(Items.def(b).slot), -b.r, -b.lv, b.uid])
	return l

func _recipes() -> Array:
	var l := Items.of_kind("gear").filter(func(e): return e.has("recipe") and e.recipe.size())
	l.sort_custom(func(a, b): return [Items.SLOTS.find(a.slot), a.r, a.name] < [Items.SLOTS.find(b.slot), b.r, b.name])
	return l

func _counted() -> Array:
	var l := []
	for k in ["stone", "chase", "material"]:
		l.append_array(Items.of_kind(k))
	return l

func _stones() -> Array:
	return Items.of_kind("stone").filter(func(e): return G.bag.count(e.id) > 0)

func _precious(it: Dictionary) -> bool:
	return it.r >= 2 or it.plus > 0

# ------------------------------------------------------------------ layout
func _zone(r: Rect2, act: String, arg: Variant = null) -> Rect2:
	zones.append({r = r, act = act, arg = arg})
	return r

func _under() -> Dictionary:
	for i in range(zones.size() - 1, -1, -1):
		if zones[i].r.has_point(mouse):
			return zones[i]
	return {}

func _find(act: String, arg: Variant = null) -> Rect2:
	for z in zones:
		if z.act == act and (arg == null or typeof(z.arg) == typeof(arg) and z.arg == arg):
			return z.r
	return Rect2()

func _hot(act: String, arg: Variant = null) -> bool:
	return held.is_empty() and _find(act, arg).has_point(mouse)

func bag_rows() -> int:
	return maxi(2, int((mid.size.y - 24 - 18 - _mat_rows() * CELL) / CELL))

func _mat_rows() -> int:
	return ceili(_counted().size() / float(COLS))

func _layout() -> void:
	zones = []
	var w := minf(size.x - 12, 628)
	var foot := 12.0 if G.main.keys else 0.0 # room for the key list
	var h := minf(size.y - 12, 346) - foot
	sheet = Rect2(((size - Vector2(w, h + foot)) * 0.5).round(), Vector2(w, h))
	var y := sheet.position.y + 8
	var hh := h - 16
	left = Rect2(sheet.position.x + 8, y, 190, hh)
	mid = Rect2(left.end.x + 8, y, COLS * CELL, hh)
	right = Rect2(mid.end.x + 10, y, sheet.end.x - 8 - mid.end.x - 10, hh)
	_zone(Rect2(sheet.end.x - 16, sheet.position.y + 4, 12, 12), "close")
	for i in Items.SLOTS.size():
		var s: String = Items.SLOTS[i]
		_zone(Rect2(left.position + Vector2(1, 14 + i * 28), Vector2(left.size.x, 24)), "worn", G.bag.worn.get(s, s))
	for i in 3:
		_zone(Rect2(mid.position + Vector2(1 + i * 67, 1), Vector2(63, 14)), "tab", ["BAG", "FORGE", "DUNGEON"][i])
	var top := mid.position + Vector2(1, 23)
	if tab == "BAG":
		var l := _bag_list()
		var rows := bag_rows()
		scroll.BAG = clampi(scroll.BAG, 0, maxi(0, ceili(l.size() / float(COLS)) - rows))
		for i in rows * COLS:
			var k: int = i + scroll.BAG * COLS
			if k < l.size():
				_zone(Rect2(top + Vector2(i % COLS, i / COLS) * CELL, Vector2(22, 22)), "piece", l[k])
		var c := _counted()
		var my := mid.end.y - _mat_rows() * CELL + 1
		for i in c.size():
			_zone(Rect2(Vector2(top.x + (i % COLS) * CELL, my + (i / COLS) * CELL), Vector2(22, 22)), "mat", c[i].id)
	elif tab == "FORGE":
		var l := _recipes()
		var rows := int((mid.size.y - 24) / 24.0)
		scroll.FORGE = clampi(scroll.FORGE, 0, maxi(0, l.size() - rows))
		for i in mini(rows, l.size()):
			_zone(Rect2(top + Vector2(0, i * 24), Vector2(mid.size.x - 2, 21)), "recipe", l[i + scroll.FORGE].id)
	elif tab == "DUNGEON":
		_zone(Rect2(top, Vector2(22, 22)), "less")
		_zone(Rect2(Vector2(mid.end.x - 24, top.y), Vector2(22, 22)), "more")
		_zone(Rect2(top + Vector2(0, 28), Vector2(mid.size.x - 2, 16)), "go")
	_buttons()

func _buttons() -> void:
	var b := func(up: float, x: float, w: float, h: float, act: String) -> void:
		_zone(Rect2(right.position.x + 1 + x * (right.size.x - 2), right.end.y - up, w * (right.size.x - 2) - 3, h), act)
	if tab == "FORGE":
		if plan != "": b.call(24.0, 0.0, 1.0, 22.0, "forge")
		return
	if pick.is_empty() or not G.bag.has(pick):
		return
	b.call(24.0, 0.0, 0.5, 22.0, "equip")
	b.call(24.0, 0.5, 0.5, 22.0, "salvage")
	b.call(52.0, 0.0, 1.0, 22.0, "level")
	if Items.def(pick).slot == "blade":
		var l := _stones()
		if not l.any(func(e): return e.id == stone):
			stone = l[0].id if l.size() else ""
		b.call(80.0, 0.0, 1.0, 22.0, "enchant")
		if l.size() > 1:
			for i in l.size():
				_zone(Rect2(right.position.x + 1 + i * 24, right.end.y - 106, 20, 20), "stone", l[i].id)

# ------------------------------------------------------------------ input
func key(k: int) -> void:
	_layout()
	if ARROWS.has(k):
		_step(ARROWS[k])
	elif k == KEY_TAB:
		tab = ["BAG", "FORGE", "DUNGEON"][(["BAG", "FORGE", "DUNGEON"].find(tab) + 1) % 3]
		_enter_tab()
		G.sfx.play("ui", -8.0)
	elif k in [KEY_ENTER, KEY_SPACE, KEY_E]:
		var z := _under()
		var act: String = z.get("act", "")
		if act != sure:
			sure = ""
		if act in ["piece", "worn"]:
			if not z.arg is Dictionary:
				return
			pick = z.arg
			if k == KEY_E:
				_do("equip")
			else:
				home = mouse
				_layout()
				mouse = _find("equip").get_center()
				G.sfx.play("ui", -10.0)
		elif act == "recipe":
			_do(act, z.arg)
			home = mouse
			_layout()
			mouse = _find("forge").get_center()
		elif act != "":
			_do(act, z.arg)
			if act == "salvage" and pick.is_empty():
				mouse = home
		_layout()
		_settle()

func _enter_tab() -> void:
	_layout()
	for act in {"BAG": ["piece", "worn"], "FORGE": ["recipe"], "DUNGEON": ["go"]}[tab]:
		if _find(act) != Rect2():
			mouse = _find(act).get_center()
			break
	home = mouse
	_settle()

func _choices() -> Array:
	return zones.filter(func(z): return z.act != "close") # ESC does that

## The list may have changed under the arrow keys: stay on the nearest thing.
func _settle() -> void:
	if _under().is_empty():
		var l := _choices()
		l.sort_custom(func(a, b): return a.r.get_center().distance_to(mouse) < b.r.get_center().distance_to(mouse))
		mouse = l[0].r.get_center()

## To the nearest zone that way. Lists longer than the page scroll at their first and last row.
func _step(d: Vector2) -> void:
	var from := _under()
	var act: String = from.get("act", "")
	sure = ""
	if act in ["piece", "recipe"] and d.y != 0:
		var row: Array = zones.filter(func(z): return z.act == act).map(func(z): return z.r.position.y)
		var was: int = scroll[tab]
		if from.r.position.y == (row.max() if d.y > 0 else row.min()):
			scroll[tab] = maxi(0, was + int(d.y))
			_layout() # keeps it within the list
			if scroll[tab] != was:
				return _settle()
	if d == Vector2.LEFT and act in ["equip", "level", "enchant", "forge"]:
		mouse = home
		return _settle()
	var a: Rect2 = from.get("r", Rect2(mouse, Vector2.ZERO))
	var along := 0 if d.x != 0 else 1
	var across := 1 - along
	var least := INF
	var to := mouse
	for z in _choices():
		var b: Rect2 = z.r
		var ahead := b.position[along] - a.end[along] if d[along] > 0 else a.position[along] - b.end[along]
		if ahead <= -2:
			continue
		var miss := maxf(a.position[across] - b.end[across], b.position[across] - a.end[across])
		var far := ahead + absf(a.get_center()[across] - b.get_center()[across]) * 0.2
		if miss > 0: # not straight ahead: only if nothing else is
			far += 1000.0 + miss * 3.0
		if far < least:
			least = far
			to = b.get_center()
	if to != mouse:
		if act in ["piece", "worn", "recipe"]:
			home = mouse
		mouse = to
		G.sfx.play("ui", -18.0)

func _gui_input(ev: InputEvent) -> void:
	if G.main.keys: # the pointer is hidden; a brushed touchpad must not move the choice
		return
	if ev is InputEventMouse:
		mouse = ev.position
	if ev is InputEventMouseMotion:
		if held.is_empty() and ev.button_mask & MOUSE_BUTTON_MASK_LEFT and held_at != Vector2.INF and mouse.distance_to(held_at) > 5 and not pick.is_empty():
			held = pick
		return
	if not ev is InputEventMouseButton:
		return
	accept_event()
	if ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if ev.pressed and scroll.has(tab):
			scroll[tab] = maxi(0, scroll[tab] + (1 if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1))
		return
	var z := _under()
	if ev.button_index == MOUSE_BUTTON_LEFT and not ev.pressed:
		if held.size():
			_drop()
		held_at = Vector2.INF
		return
	if not ev.pressed:
		return
	held_at = Vector2.INF
	var act: String = z.get("act", "")
	if act != sure:
		sure = ""
	if act in ["piece", "worn"] and z.arg is Dictionary:
		pick = z.arg
		if ev.button_index == MOUSE_BUTTON_RIGHT or ev.double_click:
			_do("equip")
		elif ev.button_index == MOUSE_BUTTON_LEFT:
			held_at = mouse
			G.sfx.play("ui", -10.0)
	elif ev.button_index == MOUSE_BUTTON_LEFT and act != "":
		_do(act, z.arg)

func _drop() -> void:
	var it := held
	held = {}
	if G.bag.is_worn(it):
		if mid.has_point(mouse):
			_do("equip")
	elif left.has_point(mouse):
		_do("equip")

func _do(act: String, arg: Variant = null) -> void:
	var b: Bag = G.bag
	match act:
		"close":
			close()
		"tab":
			tab = arg
			G.sfx.play("ui", -8.0)
		"stone":
			stone = arg
			G.sfx.play("ui", -8.0)
		"recipe":
			plan = arg
			G.sfx.play("ui", -8.0)
		"less", "more":
			b.set_start(b.start + (1 if act == "more" else -1))
			G.sfx.play("ui", -8.0)
		"go":
			if G.main.state == 1 and sure != "go": # leaves the current run
				sure = "go"
				return
			sure = ""
			close()
			G.main.start_run()
		"equip":
			if b.is_worn(pick):
				b.unequip(Items.def(pick).slot)
				G.sfx.play("dash", -12.0)
			elif b.equip(pick):
				G.sfx.play("clang", -6.0)
		"salvage":
			if b.is_worn(pick):
				return _no("TAKE IT OFF FIRST")
			if _precious(pick) and sure != "salvage":
				sure = "salvage"
				return
			sure = ""
			var got := b.salvage(pick)
			pick = {}
			say("SALVAGED: " + _cost_words(got), Look.BONE)
			G.sfx.play("break", -10.0)
		"level":
			if pick.lv >= Items.top_level(b.deepest):
				return _no("IT CAN GO HIGHER AT THE NEXT DEPTH")
			if not b.level_up(pick):
				return _no("NOT ENOUGH MATERIALS")
			say("LEVEL %d" % pick.lv, Look.GOOD)
			G.sfx.play("clang", -4.0)
		"forge":
			var it := b.forge(plan)
			if it.is_empty():
				return _no("NOT ENOUGH MATERIALS")
			pick = it
			say("FORGED. IT IS IN YOUR BAG", Look.GOOD)
			G.sfx.play("clang", -2.0)
			G.sfx.play("level", -8.0)
		"enchant":
			_enchant()

func _enchant() -> void:
	var b: Bag = G.bag
	if stone == "":
		return _no("ENCHANT STONES COME FROM CHESTS")
	if Items.defs[stone].get("action", "") == "move":
		var n := b.weapon_plus()
		if not b.move_enchant(pick, stone):
			return _no("PICK A BLADE IN THE BAG, BELOW +%d" % n if n > 0 else "THE WORN BLADE HAS NO ENCHANT")
		say("THE ENCHANT MOVED. THIS BLADE IS NOW +%d" % n, Look.GOOD)
		G.sfx.play("counter", -4.0)
		return
	match b.enchant(pick, stone):
		-1: _no("THIS BLADE CANNOT GO HIGHER" if pick.plus >= Items.MAX_PLUS else "THAT STONE DOES NOT WORK HERE")
		0:
			say("IT FAILED. THE BLADE HOLDS, THE NEXT TRY IS LIKELIER", Look.BAD)
			G.sfx.play("break", -4.0)
		1:
			say("THE BLADE IS NOW +%d" % pick.plus, Look.HOT)
			G.sfx.play("counter", -2.0)
			G.sfx.play("level", -4.0)

func _no(s: String) -> void:
	say(s, Look.BAD)
	G.sfx.play("deny", -8.0)

func _cost_words(c: Dictionary) -> String:
	return ", ".join(c.keys().map(func(m): return "%d %s" % [c[m], Items.defs[m].name])) if c.size() else "NOTHING"

# ------------------------------------------------------------------ drawing
func _draw() -> void:
	if not open or zones.is_empty():
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.008, 0.015, 0.72))
	Look.sheet(self, sheet)
	_draw_left()
	for s in ["BAG", "FORGE", "DUNGEON"]:
		Look.tab(self, _find("tab", s), s, tab == s, _hot("tab", s))
	match tab:
		"BAG": _draw_bag()
		"FORGE": _draw_forge()
		"DUNGEON": _draw_dungeon()
	_draw_right()
	Look.text(self, _find("close").position + Vector2(3, 2), "X", Color.WHITE if _hot("close") else Look.DIM)
	if G.main.keys:
		var on := _under()
		if on.size(): # the arrow keys' pointer
			draw_rect(on.r.grow(2.0), Color(0.03, 0.02, 0.05), false, 3.0)
			draw_rect(on.r.grow(2.0), Color("ffd98a").lerp(Color.WHITE, 0.5 + 0.5 * sin(t * 7.0)), false, 1.4)
		Look.text(self, Vector2(size.x * 0.5, sheet.end.y + 6), "ARROWS CHOOSE    ENTER SELECT    E WEAR OR TAKE OFF    TAB NEXT PAGE    ESC CLOSE", Look.BONE, 1)
	if note_t > 0:
		var r := Rect2(sheet.get_center().x - Px.width(note) * 0.5 - 8, sheet.end.y - 9, Px.width(note) + 16, 15)
		Look.box(self, r, note_c)
		Look.text(self, r.position + Vector2(8, 3), note, note_c)
	if held.size():
		Look.cell(self, Rect2(mouse - Vector2(11, 11), Vector2(22, 22)), Items.def(held), true)

func _draw_left() -> void:
	var p := left.position
	Look.text(self, p + Vector2(0, 1), "THE GUTTERSAINT", Color.WHITE)
	var s: Dictionary = G.bag.stats()
	Look.text(self, Vector2(left.end.x, p.y + 1), "ITEM LEVEL %d" % s.ilv, Look.HOT, 2)
	for z in zones:
		if z.act != "worn":
			continue
		var r := Rect2(z.r.position, Vector2(24, 24))
		var x: Vector2 = r.position + Vector2(30, 3)
		if z.arg is Dictionary:
			var it: Dictionary = z.arg
			var c: Color = Items.RAR[it.r][1]
			Look.cell(self, r, Items.def(it), z.r.has_point(mouse), pick.get("uid") == it.uid)
			Look.text(self, x, Look.fit(Items.title(it), 160), c.lightened(0.2))
			Look.text(self, x + Vector2(0, 10), "LV %d  %s" % [it.lv, _main_words(it)], Look.DIM)
		else:
			var fits: bool = held.size() and Items.def(held).slot == z.arg
			Look.cell(self, r, {}, fits, false, false, z.arg)
			Look.text(self, x + Vector2(0, 5), "NO %s" % z.arg, Look.HOT if fits else Color("454563"))
	var y := p.y + 160
	Look.rule(self, Vector2(p.x, y - 5), left.size.x)
	var keys: Array = Items.EFFECTS.keys().filter(func(k): return not Items.is_rule(k) and (not k in ["twin", "marrow"] or s[k] > 0))
	var gap := minf(13.0, (left.end.y - y) / keys.size())
	for i in keys.size():
		Look.text(self, Vector2(p.x, y + i * gap), Items.label(keys[i]), Look.DIM)
		Look.text(self, Vector2(left.end.x, y + i * gap), Items.show_stat(keys[i], s[keys[i]]), Color.WHITE if s[keys[i]] != Items.stats([])[keys[i]] else Look.BONE, 2)

func _main_words(it: Dictionary) -> String:
	var k: String = Items.MAIN[Items.def(it).slot][0]
	return "%s %s" % [G.commas(int(Items.main_value(it))), Items.label(k)]

func _draw_bag() -> void:
	var top := mid.position + Vector2(1, 23)
	var l := _bag_list()
	for z in zones:
		if z.act == "piece":
			var it: Dictionary = z.arg
			Look.cell(self, z.r, Items.def(it), z.r.has_point(mouse), pick.get("uid") == it.uid, held.get("uid") == it.uid)
			if it.plus > 0:
				Look.corner(self, z.r, "+%d" % it.plus, Look.HOT)
		elif z.act == "mat":
			var n: int = G.bag.count(z.arg)
			Look.cell(self, z.r, Items.defs[z.arg], z.r.has_point(mouse), false, n == 0)
			if n > 0:
				Look.corner(self, z.r, str(n) if n < 1000 else "999")
	for i in bag_rows() * COLS: # empty places
		if i + scroll.BAG * COLS >= l.size():
			Look.cell(self, Rect2(top + Vector2(i % COLS, i / COLS) * CELL, Vector2(22, 22)), {})
	var my := mid.end.y - _mat_rows() * CELL - 11
	Look.text(self, Vector2(top.x, my), "MATERIALS")
	var more := ceili(l.size() / float(COLS)) - bag_rows()
	if more > 0:
		Look.text(self, Vector2(mid.end.x - 3, my), "MORE GEAR BELOW" if G.main.keys else "WHEEL: MORE GEAR", Look.HOT, 2)

func _draw_forge() -> void:
	var l := _recipes()
	if l.is_empty():
		Look.text(self, mid.position + Vector2(1, 24), "NOTHING TO FORGE YET", Look.DIM)
	for z in zones:
		if z.act == "recipe":
			var e: Dictionary = Items.defs[z.arg]
			var can: bool = G.bag.can_pay(e.recipe)
			var on: bool = z.r.has_point(mouse) or plan == z.arg
			Look.box(self, z.r, Look.HOT if plan == z.arg else (Look.BONE if on else Look.EDGE))
			Look.icon(self, Rect2(z.r.position + Vector2(1, 0), Vector2(21, 21)), e.slot, Items.RAR[e.r][1])
			Look.text(self, z.r.position + Vector2(25, 6), Look.fit(e.name, 150), Items.RAR[e.r][1].lightened(0.2) if can else Look.DIM)
			if can:
				Look.text(self, Vector2(z.r.end.x - 3, z.r.position.y + 6), "OK", Look.GOOD, 2)
	var seen := zones.filter(func(z): return z.act == "recipe").size()
	if l.size() > seen:
		Look.text(self, Vector2(mid.get_center().x, mid.end.y - 11), ("%d-%d OF %d" if G.main.keys else "WHEEL: %d-%d OF %d") % [scroll.FORGE + 1, scroll.FORGE + seen, l.size()], Look.HOT, 1)

func _draw_dungeon() -> void:
	var b: Bag = G.bag
	var p := mid.position + Vector2(1, 23)
	var w := mid.size.x - 2
	Look.button(self, _find("less"), "-", b.start > 1, _hot("less"))
	Look.button(self, _find("more"), "+", b.start < b.deepest, _hot("more"))
	Look.text(self, p + Vector2(w * 0.5, 2), "START AT DEPTH %d" % b.start, Color.WHITE, 1)
	Look.text(self, p + Vector2(w * 0.5, 13), "DEEPEST REACHED: %d" % b.deepest, Look.DIM, 1)
	Look.button(self, _find("go"), ("LEAVE THIS RUN? ENTER AGAIN" if G.main.keys else "LEAVE THIS RUN? CLICK AGAIN") if sure == "go" else "DESCEND NOW", true, _hot("go"))
	var y := 50.0
	var deeds: bool = Items.tables.chest.get("deeds", false)
	var least: int = b.deepest - int(Items.tables.chest.get("full_within", 9999))
	if b.pays(b.start):
		Look.text(self, p + Vector2(0, y), "THIS DEPTH PAYS IN FULL", Look.GOOD)
	else:
		Look.text(self, p + Vector2(0, y), "SHALLOW: ONE PIECE OF GEAR ONLY", Look.BAD)
	if least > 1:
		Look.text(self, p + Vector2(0, y + 10), "FULL CHESTS FROM DEPTH %d DOWN" % least, Look.DIM)
	y += 26
	if not deeds:
		return
	Look.text(self, p + Vector2(0, y), "DEEDS: ONE PAYS OUT PER CHEST", Look.BONE)
	y += 13
	var playing: bool = G.main.state == 1
	var now: Dictionary = G.main.deeds() if playing else {}
	var on: bool = not playing or b.pays(G.main.depth)
	var list := Items.of_kind("chase").filter(func(e): return e.has("deed"))
	var gap := minf(29.0, (mid.end.y - p.y - y) / maxi(1, list.size()))
	for e: Dictionary in list:
		var r := Rect2(p + Vector2(0, y), Vector2(20, 20))
		Look.cell(self, r, e, r.has_point(mouse), false, b.lacks(e.id))
		if b.count(e.id) > 0:
			Look.corner(self, r, str(b.count(e.id)))
		var x := r.position + Vector2(25, 1)
		var lines := Look.lines_of(e.deed.get("txt", ""), w - 25)
		var c := Look.GOOD if on and playing and Items.deed_met(e.deed, now) else (Color.WHITE if on else Look.DIM)
		for i in lines.size():
			Look.text(self, x + Vector2(0, i * 10), lines[i], c)
		if playing:
			var s := "NOW %d" % now.get(e.deed.stat, 0)
			if lines.size() == 1:
				Look.text(self, x + Vector2(0, 10), s, Look.DIM)
			elif Px.width(lines[-1] + "  " + s) < w - 25:
				Look.text(self, x + Vector2(Px.width(lines[-1] + "  "), 10), s, Look.DIM)
		y += gap

func _draw_right() -> void:
	var p := right.position
	var w := right.size.x
	Look.rule(self, Vector2(right.position.x - 5, right.position.y), 1)
	draw_rect(Rect2(right.position.x - 6, right.position.y, 1, right.size.y), Look.RUST)
	var z := _under()
	if z.get("act", "") == "mat" and held.is_empty():
		return _draw_mat(Items.defs[z.arg])
	if tab == "FORGE":
		var id: String = z.arg if z.get("act", "") == "recipe" else plan
		if id == "":
			Look.para(self, p, "PICK A RECIPE.", w)
			return
		var e: Dictionary = Items.defs[id]
		var y := 5.0 + _draw_piece(Items.make(id, Items.LV_START + (G.bag.deepest - 1) * Items.LV_DEPTH + Items.LV_SPREAD / 2 + e.r * 2), true)
		Look.text(self, p + Vector2(0, y + 4), "NEEDS", Look.BONE)
		for m in e.recipe:
			y += 11
			var got: bool = G.bag.count(m) >= int(e.recipe[m])
			Look.text(self, p + Vector2(0, y + 5), Look.fit(Items.defs[m].name, w - 44), Look.DIM)
			Look.text(self, Vector2(right.end.x, p.y + y + 5), "%d/%d" % [G.bag.count(m), e.recipe[m]], Look.GOOD if got else Look.BAD, 2)
		if plan != "":
			Look.button(self, _find("forge"), "FORGE" if plan == id else "FORGE " + Look.fit(Items.defs[plan].name, 130), G.bag.can_pay(Items.defs[plan].recipe), _hot("forge"))
		return
	var it := _shown()
	if it.is_empty() or not G.bag.has(it):
		Look.para(self, p, "CHOOSE A PIECE TO COMPARE IT." if G.main.keys else "CLICK A PIECE TO COMPARE IT. DRAG IT, DOUBLE-CLICK OR RIGHT-CLICK TO WEAR IT.", w - 14)
	else:
		_draw_piece(it)
	if not pick.is_empty() and G.bag.has(pick):
		_draw_buttons()

func _draw_mat(e: Dictionary) -> void:
	var p := right.position
	var y := Look.para(self, p, e.name, right.size.x - 14, Items.RAR[e.r][1].lightened(0.2)) * 10
	Look.text(self, p + Vector2(0, y), "%s %s" % [Items.RARITY[e.r], {"material": "MATERIAL", "stone": "ENCHANT ITEM", "chase": "CHASE ITEM"}[e.kind]], Look.DIM)
	Look.text(self, p + Vector2(0, y + 10), "YOU HAVE %d" % G.bag.count(e.id), Color.WHITE)
	y += 26
	y += Look.para(self, p + Vector2(0, y), e.get("txt", ""), right.size.x, Look.BONE) * 10 + 6
	if e.has("deed") and Items.tables.chest.get("deeds", false):
		y += Look.para(self, p + Vector2(0, y), "DEED: " + e.deed.get("txt", ""), right.size.x, Look.GOOD) * 10 + 6
	var uses := _recipes().filter(func(q): return q.recipe.has(e.id))
	if uses.size():
		Look.text(self, p + Vector2(0, y), "USED TO FORGE")
		for i in mini(uses.size(), 12):
			Look.text(self, p + Vector2(0, y + 11 + i * 10), Look.fit(uses[i].name, right.size.x), Items.RAR[uses[i].r][1])

## Everything about one piece, then what wearing it would change. Returns the height used.
func _draw_piece(it: Dictionary, about := false) -> float:
	var p := right.position
	var w := right.size.x
	var e := Items.def(it)
	var c: Color = Items.RAR[it.r][1]
	var y := Look.para(self, p, Items.title(it), w - 14, c.lightened(0.2)) * 10.0
	Look.text(self, p + Vector2(0, y), "%s %s  LEVEL %s%d" % [e.rarity, e.slot, "ABOUT " if about else "", it.lv], Look.DIM)
	y += 14
	Look.text(self, p + Vector2(0, y), "+" + _main_words(it), Color.WHITE)
	y += 11
	for k in e.get("effects", {}).keys().filter(func(q): return not Items.is_rule(q)):
		Look.text(self, p + Vector2(0, y), Items.show_effect(k, e.effects[k]), Look.GOOD if e.effects[k] > 0 else Look.BAD)
		y += 11
	if e.get("rule", "") != "" and e.get("needs", "") == "": # never promise what is not built
		y += Look.para(self, p + Vector2(0, y), e.rule, w, Look.HOT) * 10 + 2
	if e.get("txt", "") != "":
		y += Look.para(self, p + Vector2(0, y + 2), e.txt, w) * 10 + 5
	Look.rule(self, p + Vector2(0, y + 1), w)
	y += 6
	if G.bag.is_worn(it):
		Look.text(self, p + Vector2(0, y), "YOU ARE WEARING THIS", Look.BONE)
		return y + 11
	var d := Items.diff(G.bag.stats(), G.bag.stats_with(it))
	Look.text(self, p + Vector2(0, y), "IF YOU WEAR IT" if d.size() else "WEARING IT CHANGES NOTHING", Look.BONE)
	y += 11
	for q: Array in d:
		Look.text(self, p + Vector2(0, y), Items.label(q[0]), Look.DIM)
		Look.text(self, Vector2(right.end.x, p.y + y), Items.show_change(q[0], q[1]), Look.GOOD if q[1] > 0 else Look.BAD, 2)
		y += 10
	return y

func _draw_buttons() -> void:
	var b: Bag = G.bag
	var on := b.is_worn(pick)
	Look.button(self, _find("equip"), "TAKE OFF" if on else "EQUIP", true, _hot("equip"))
	Look.button(self, _find("salvage"), "REALLY?" if sure == "salvage" else "SALVAGE", not on, _hot("salvage"))
	var top := Items.top_level(b.deepest)
	var cost := Items.level_cost(pick)
	Look.button(self, _find("level"), "RAISE TO LEVEL %d" % mini(pick.lv + Items.level_step(), top) if pick.lv < top else "HIGHEST LEVEL FOR NOW", b.can_level(pick), _hot("level"), Look.fit(_cost_words(cost), right.size.x) if pick.lv < top else "")
	if Items.def(pick).slot != "blade":
		return
	for z in zones:
		if z.act == "stone":
			Look.cell(self, z.r, Items.defs[z.arg], z.r.has_point(mouse), stone == z.arg)
			Look.corner(self, z.r, str(b.count(z.arg)))
	var r := _find("enchant")
	if stone == "":
		Look.button(self, r, "ENCHANT", false, false, "NO STONES. CHESTS HOLD THEM")
	elif Items.defs[stone].get("action", "") == "move":
		Look.button(self, r, "MOVE +%d HERE" % b.weapon_plus(), b.can_move(pick, stone), _hot("enchant"), Look.fit(Items.defs[stone].name, right.size.x - 8))
	elif pick.plus >= Items.MAX_PLUS:
		Look.button(self, r, "ENCHANTED TO THE LIMIT", false, false)
	else:
		Look.button(self, r, "ENCHANT TO +%d:  %d%%" % [pick.plus + 1, roundi(Items.odds(pick, stone) * 100)], b.can_enchant(pick, stone), _hot("enchant"), Look.fit("%s (%d LEFT)" % [Items.defs[stone].name, b.count(stone)], right.size.x - 8))
