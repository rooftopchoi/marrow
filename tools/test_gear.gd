extends SceneTree
## Rules of the item model, without the game around it. Prints PASS or FAIL per rule.
##   godot --headless --path . --script res://tools/test_gear.gd
const TMP := "user://test_gear.json"
var fails := 0

func ok(what: String, good: bool, note := "") -> void:
	if not good: fails += 1
	print("%s  %s  %s" % ["PASS" if good else "FAIL", what, note])

func _init() -> void:
	Items.ready()
	ok("item file has no errors", Items.problems.is_empty(), "\n      ".join(Items.problems))
	print("      %d items: %s" % [Items.defs.size(), ", ".join(Items.KINDS.map(func(k): return "%d %s" % [Items.of_kind(k).size(), k]))])
	_every_item()
	_bad_data()
	_equip()
	_crafting()
	_enchant()
	_chest()
	_form()
	_saves()
	print("RESULT %s" % ("ALL PASS" if fails == 0 else "%d FAILED" % fails))
	quit(mini(fails, 1))

func _bag() -> Bag:
	var b := Bag.new()
	b.rng.seed = 7
	return b

func _give(b: Bag, id: String, lv := 100, plus := 0) -> Dictionary:
	var it := Items.make(id, lv, 0.5, plus)
	b._own(it)
	b.items.append(it)
	return it

## Each piece goes on, changes exactly the stats it names, and comes off without a trace.
func _every_item() -> void:
	var bad := []
	for e: Dictionary in Items.of_kind("gear"):
		var b := _bag()
		b.worn.clear()
		var bare := b.stats()
		var it := _give(b, e.id)
		b.equip(it)
		var on := b.stats()
		for k: String in Items.EFFECTS:
			var want := float(e.get("effects", {}).get(k, 0))
			if k == Items.MAIN[e.slot][0]:
				if absf(on[k] - roundf((bare[k] + Items.main_value(it)) * (1.0 + want))) > 1.0: bad.append("%s: %s" % [e.id, k])
			elif k in ["atk", "hp"]:
				if absf(on[k] - roundf(bare[k] * (1.0 + want))) > 1.0: bad.append("%s: %s" % [e.id, k])
			elif not is_equal_approx(on[k] - bare[k], want): bad.append("%s: %s is %s, wanted %s" % [e.id, k, on[k] - bare[k], want])
		b.unequip(e.slot)
		if b.stats() != bare: bad.append("%s: leaves something behind" % e.id)
	ok("every piece does what it says, on and off", bad.is_empty(), ", ".join(bad))

func _bad_data() -> void:
	var good: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Items.PATH))
	var n := Items.defs.size()
	var d := good.duplicate(true)
	d.items.append({"id": "x1", "name": "X", "kind": "gear", "slot": "tail", "rarity": "common"})
	d.items.append({"id": "x2", "name": "X", "kind": "gear", "slot": "helm", "rarity": "common", "effects": {"luck": 1}})
	d.items.append({"id": "x3", "name": "X_Y", "kind": "material", "rarity": "common"})
	d.items.append({"name": "X"})
	d.items.append("nonsense")
	d.items.append(d.items[0].duplicate())
	Items.use(d)
	ok("broken entries are reported and left out", Items.defs.size() == n and Items.problems.size() >= 6, "%d problems" % Items.problems.size())
	Items.use(good)

func _equip() -> void:
	var b := _bag()
	var seen := [0, 0]
	b.changed.connect(func() -> void: seen[0] += 1)
	b.weapon_changed.connect(func() -> void: seen[1] += 1)
	var first := b.stats()
	ok("a new player starts near 1000 attack and 1200 health", absf(first.atk - 1000) < 50 and absf(first.hp - 1200) < 60, "%d / %d" % [first.atk, first.hp])
	var blade: String = Items.of_kind("gear").filter(func(e): return e.slot == "blade")[-1].id
	var helm: String = Items.of_kind("gear").filter(func(e): return e.slot == "helm")[0].id
	var old := b.weapon()
	var it := _give(b, blade, 140)
	var guess := b.stats_with(it)
	b.equip(it)
	ok("the comparison matches what equipping does", guess == b.stats())
	ok("the old blade goes back in the bag", b.items.size() == 1 and b.items[0].uid == old.uid)
	for i in 50:
		b.equip(b.items[0])
	b.equip(old)
	ok("swapping back and forth changes nothing", b.stats() == first and b.items.size() == 1)
	seen[1] = 0
	b.equip(_give(b, helm))
	ok("only the blade fires weapon_changed", seen[1] == 0 and seen[0] > 50)
	b.equip(it)
	ok("changing blade fires weapon_changed once", seen[1] == 1)
	b.unequip("blade")
	ok("no blade reads as +0", b.weapon_plus() == 0 and b.weapon().is_empty())
	ok("something not owned cannot be worn", not b.equip(Items.make(blade, 100)))

func _crafting() -> void:
	var b := _bag()
	ok("worn gear cannot be salvaged", b.salvage(b.weapon()).is_empty() and b.worn.has("blade"))
	var e: Dictionary = Items.of_kind("gear").filter(func(q): return q.has("recipe"))[0]
	ok("forging needs the materials", b.forge(e.id).is_empty())
	for m in e.recipe: b.mats[m] = int(e.recipe[m])
	var it := b.forge(e.id)
	ok("forging makes that item and spends exactly the recipe", it.get("base") == e.id and b.mats.is_empty())
	var got := b.salvage(it)
	ok("salvage gives materials and removes the piece", got.size() > 0 and b.items.is_empty() and b.mats == got)
	ok("a piece cannot be salvaged twice", b.salvage(it).is_empty() and b.mats == got)
	var w := b.weapon()
	for m in Items.level_cost(w): b.mats[m] = 999
	var n := 0
	while b.level_up(w): n += 1
	ok("levels stop at the ceiling", w.lv == Items.top_level(1) and n > 0, "level %d after %d" % [w.lv, n])
	var loop := []
	for q: Dictionary in Items.of_kind("gear").filter(func(q): return q.has("recipe")):
		var y := Items.salvage_yield(Items.make(q.id, 100))
		if q.recipe.keys().all(func(m): return y.get(m, 0) >= int(q.recipe[m])): loop.append(q.id)
	ok("forging then salvaging never pays for itself", loop.is_empty(), ", ".join(loop))

func _enchant() -> void:
	var stone: String = Items.of_kind("stone").filter(func(e): return Items.usable(e) and float(e.get("odds_add", 0)) == 0)[0].id
	var b := _bag()
	ok("no stone, no attempt", b.enchant(b.weapon(), stone) == -1)
	b.mats[stone] = 9
	ok("only blades take stones", b.enchant(b.worn.armour, stone) == -1 and b.count(stone) == 9)
	# odds, measured on blades with no failures behind them
	for p in Items.MAX_PLUS:
		var won := 0
		for i in 4000:
			b.weapon().plus = p
			b.weapon().fails = 0
			b.mats[stone] = 1
			won += b.enchant(b.weapon(), stone)
		var want := float(Items.tables.enchant.odds[p])
		ok("+%d succeeds %d%% of the time" % [p + 1, want * 100], absf(won / 4000.0 - want) < 0.03, "%.1f%%" % (won / 40.0))
	# a failure never lowers the blade, and helps the next try
	b.weapon().plus = 4
	b.weapon().fails = 0
	b.mats[stone] = 100
	var o := Items.odds(b.weapon(), stone)
	var r := 1
	while r == 1:
		b.weapon().plus = 4
		b.weapon().fails = 0
		r = b.enchant(b.weapon(), stone)
	ok("failing keeps the level and raises the next chance", b.weapon().plus == 4 and is_equal_approx(Items.odds(b.weapon(), stone), minf(1, o + float(Items.tables.enchant.get("fail_add", 0)))))
	b.weapon().plus = Items.MAX_PLUS
	ok("+%d is the limit" % Items.MAX_PLUS, b.enchant(b.weapon(), stone) == -1)
	# how many stones a blade really takes
	var need := {3: 0.0, 5: 0.0}
	for i in 2000:
		b.weapon().plus = 0
		b.weapon().fails = 0
		var used := 0
		while b.weapon().plus < 5:
			b.mats[stone] = 1
			b.enchant(b.weapon(), stone)
			used += 1
			if b.weapon().plus == 3 and b.weapon().fails == 0 and not need.has(-i - 1):
				need[3] += used / 2000.0
				need[-i - 1] = 1
		need[5] += used / 2000.0
	print("      stones needed on average: %.1f for +3, %.1f for +5" % [need[3], need[5]])
	var mv := Items.of_kind("stone").filter(func(e): return e.get("action", "") == "move")
	if mv.size():
		var to := _give(b, b.weapon().base)
		b.mats[mv[0].id] = 1
		ok("a moving stone is not an enchant stone", b.enchant(to, mv[0].id) == -1)
		var done := b.move_enchant(to, mv[0].id)
		ok("an enchant moves whole, and leaves +0 behind", done and to.plus == 5 and b.weapon_plus() == 0 and b.count(mv[0].id) == 0)

func _chest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var tiers := [0, 0, 0, 0]
	var stones := 0
	var dry := 0
	var worst := 0
	var lv_bad := 0
	for i in 4000:
		var c := Items.roll_chest(1 + i % 5, rng, {}, dry)
		for g: Dictionary in c.gear:
			tiers[g.r] += 1
			var lo: int = 100 + (i % 5) * 20
			if g.lv < lo or g.lv > Items.top_level(1 + i % 5) or not Items.drops(Items.def(g), 1 + i % 5): lv_bad += 1
		if Items.has_stone(c.mats):
			stones += 1
			dry = 0
		else:
			dry += 1
			worst = maxi(worst, dry)
	ok("drops stay inside their depth's levels", lv_bad == 0)
	ok("a dry chest is followed by one with a stone", worst <= int(Items.tables.chest.get("stone_dry_max", 9999)), "longest run %d" % worst)
	var n: int = tiers.reduce(func(a, q): return a + q, 0)
	print("      per chest: %.1f pieces (%s), stone in %.0f%%" % [n / 4000.0, ", ".join(range(4).map(func(r): return "%s %.0f%%" % [Items.RARITY[r], tiers[r] * 100.0 / n])), stones / 40.0])
	var bad := []
	for e: Dictionary in Items.of_kind("chase").filter(func(q): return q.has("deed")):
		var q: Dictionary = e.deed
		var hit := {q.stat: q.get("min", q.get("max", 0))}
		var miss := {q.stat: q.get("min", 0) - 1 if q.has("min") else q.max + 1}
		if not Items.deed_met(q, hit) or Items.deed_met(q, miss) or Items.deed_met(q, {}): bad.append(e.id)
		if Items.tables.chest.get("deeds", false) and Items.roll_chest(1, rng, hit).deed == "": bad.append(e.id + " (no drop)")
	ok("deeds are met only when they should be", bad.is_empty(), ", ".join(bad))
	var all := {}
	var own := {}
	for e: Dictionary in Items.of_kind("chase").filter(func(q): return q.has("deed")):
		all[e.deed.stat] = clampf(all.get(e.deed.stat, 0), e.deed.get("min", -INF), e.deed.get("max", INF))
	var paid := 0
	var can := Items.of_kind("chase").filter(func(e): return e.has("deed") and Items.deed_met(e.deed, all)).size()
	for i in can:
		var got: String = Items.roll_chest(1, rng, all, 0, func(id): return not own.has(id)).deed
		if got != "" and not own.has(got): paid += 1
		own[got] = 1
	ok("deeds pay out what the player lacks first", paid == can or not Items.tables.chest.get("deeds", false), "%d of %d" % [paid, can])
	var early := 0
	for i in 500:
		for id in Items.roll_chest(1, rng, {}, 9).mats:
			if int(Items.defs[id].get("chest", {}).get("min_depth", 1)) > 1: early += 1
	var leak := 0
	for i in 2000:
		var c := Items.roll_chest(1, rng, all, 9, Callable(), false)
		if c.mats.size() or c.deed != "" or c.gear.size() != int(Items.tables.chest.get("shallow_pieces", 1)): leak += 1
	ok("a shallow chest holds its one piece and nothing else", leak == 0)
	var b := _bag()
	b.deepest = 4
	ok("the two deepest dungeons pay in full", b.pays(4) and b.pays(3) and not b.pays(2))
	b.dry = 1
	b.gain(b.open_chest(1))
	ok("a shallow chest does not count as a dry one", b.dry == 1)
	for e: Dictionary in Items.of_kind("chase").slice(0, 1):
		var had := b.lacks(e.id)
		_give(b, Items.of_kind("gear").filter(func(q): return q.get("recipe", {}).has(e.id))[0].id)
		ok("owning the forged legendary counts as having its chase item", had and not b.lacks(e.id))
	ok("nothing drops above its depth, even after a dry chest", early == 0)

## Without gear: what a chest pays, and THE FORM.
func _form() -> void:
	var b := _bag()
	ok("without Grave Salt nobody can ask", b.ask(false) == -1 and b.weapon_plus() == 0)
	b.mats = {"grave_salt": 1}
	ok("nor with Tooth Dust he has not got", b.ask(true) == -1 and b.count("grave_salt") == 1)
	for dust: bool in [false, true]:
		for p in Items.MAX_PLUS:
			var won := 0
			var wrong := 0
			for i in 4000:
				b.weapon().plus = p
				b.mats = {"grave_salt": 1, "ash": 1}
				var r := b.ask(dust)
				won += r
				if b.weapon_plus() != (p + 1 if r else mini(p, Items.FALL)) or b.count("grave_salt") != 0 or b.count("ash") != int(not dust): wrong += 1
			var want := Items.form_odds(p, dust)
			ok("+%d %s: %d%%, and it costs and ends where it should" % [p + 1, "with dust" if dust else "with salt", roundi(want * 100)], absf(won / 4000.0 - want) < 0.03 and wrong == 0, "%.1f%%, %d wrong" % [won / 40.0, wrong])
	b.weapon().plus = Items.MAX_PLUS
	b.mats = {"grave_salt": 1, "ash": 1}
	ok("+%d is the end of it" % Items.MAX_PLUS, b.ask(true) == -1 and b.count("grave_salt") == 1)
	for d in [1, 5, 12]:
		var got := {}
		for q: Dictionary in Items.wages(d, b.rng): got[q.id] = got.get(q.id, 0) + q.count
		ok("depth %d pays gold, Grave Salt and Tooth Dust" % d, got.size() == 3 and got.gold >= 40 * d and got.gold <= 64 * d and got.grave_salt >= 1 and got.ash == got.grave_salt, str(got))
	var other := {}
	for d in range(1, 41):
		for i in 50:
			for q: Dictionary in Items.wages(d, b.rng):
				if q.has("gear") or not q.id in ["gold", "grave_salt", "ash"]: other[str(q)] = true
	ok("2000 chests hold nothing but gold and what enchanting takes", other.is_empty(), str(other.keys()))
	for f in [TMP, TMP + ".tmp"]:
		if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	var a := Bag.new(TMP)
	a.pay(1)
	var kept := Bag.new(TMP)
	ok("a game left before the chest is open loses nothing", a.owed.size() == 6 and kept.owed.is_empty() and kept.count("gold") >= 40 and kept.count("grave_salt") == 1)
	kept.ask(false)
	var later := Bag.new(TMP)
	ok("the hammer and the gold are still there next time", later.weapon_plus() == 1 and later.count("gold") == kept.count("gold") and later.count("gold") > 0 and later.count("grave_salt") == 0)

func _saves() -> void:
	for f in [TMP, TMP + ".tmp"]:
		if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	var a := Bag.new(TMP)
	a.gain(Items.roll_chest(3, a.rng))
	a.equip(a.items[0])
	a.weapon().plus = 3
	a.weapon().fails = 2
	a.unlock(4)
	a.dry = 1
	a.save()
	var b := Bag.new(TMP)
	ok("a save comes back the same", b.stats() == a.stats() and b.weapon_plus() == 3 and b.weapon().fails == 2 and b.deepest == 4 and b.dry == 1 and b.mats == a.mats and b.items.size() == a.items.size())
	var loot := b.open_chest(4)
	b.owe(loot)
	var was := b.items.size()
	b.collect(b.owed[-1])
	ok("a picked-up thing leaves the floor and joins the bag", b.items.size() == was + 1)
	b.collect({gear = loot.gear[0]})
	ok("it cannot be picked up twice", b.items.size() == was + 1)
	var q := Bag.new(TMP)
	ok("quitting with loot on the floor keeps all of it", q.items.size() == was + loot.gear.size() and loot.mats.keys().all(func(k): return q.count(k) == a.count(k) + loot.mats[k]) and q.owed.is_empty())
	b.deliver()
	ok("so does walking out", b.items.size() == q.items.size() and b.mats == q.mats and b.deliver() == 0)
	b.gain({gear = [Items.make(b.weapon().base, 100)], mats = {}})
	var ids := (b.items + b.worn_list()).map(func(i): return i.uid)
	ok("no two pieces share an id after loading", ids.all(func(u): return ids.count(u) == 1))
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TMP))
	d.items.append({"base": "gone_from_the_game", "r": 0})
	d.items.append("nonsense")
	d.items.append({"base": b.weapon().base, "lv": "x", "plus": 99, "roll": -4})
	d.mats["iron_that_never_was"] = "many"
	_write(JSON.stringify(d))
	var c := Bag.new(TMP)
	ok("damaged entries are repaired or dropped", c.items.size() == b.items.size() + 1 and c.items[-1].plus == 5 and c.items[-1].roll == 0.0 and not c.mats.has("iron_that_never_was"))
	for junk in ["", "{", "[]", "{\"version\": 99}"]:
		_write(junk)
		var e := Bag.new(TMP)
		var kept := Array(DirAccess.get_files_at("user://")).filter(func(f): return f.begins_with("test_gear.json.broken"))
		ok("an unreadable save starts fresh and is kept: '%s'" % junk, e.weapon_plus() == 0 and e.worn.size() > 0 and e.items.is_empty() and kept.size() > 0)
		for f in kept: DirAccess.remove_absolute("user://" + f)
	a.save()
	DirAccess.rename_absolute(TMP, TMP + ".tmp")
	ok("a save interrupted while swapping files is recovered", Bag.new(TMP).weapon_plus() == 3)
	for f in [TMP, TMP + ".tmp"]:
		if FileAccess.file_exists(f): DirAccess.remove_absolute(f)

func _write(s: String) -> void:
	var f := FileAccess.open(TMP, FileAccess.WRITE)
	f.store_string(s)
	f.close()
