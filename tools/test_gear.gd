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
	_purse()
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
	var b := _bag()
	var w := b.weapon()
	var stock := func(salt: int, dust := 0, wage := 0) -> void: b.mats = {Items.SALT: salt, Items.DUST: dust, Items.WAGE: wage}
	b.mats = {}
	ok("no salt, no attempt", b.enchant(w) == "")
	stock.call(9, 0, 0)
	ok("only blades can be enchanted", b.enchant(b.worn.armour) == "" and b.count(Items.SALT) == 9)
	ok("dust or a wage nobody has cannot be promised", b.enchant(w, true) == "" and not b.can_enchant(w, false, true) and b.count(Items.SALT) == 9)
	# the odds, with and without dust
	for dust in [false, true]:
		var bad := []
		for p in Items.MAX_PLUS:
			var won := 0
			for i in 4000:
				w.plus = p
				stock.call(1, 1)
				won += int(b.enchant(w, dust) == "win")
			var want := float(Items.tables.enchant["dust" if dust else "odds"][p])
			if absf(won / 4000.0 - want) > 0.03: bad.append("+%d %.1f%%, wanted %.0f%%" % [p + 1, won / 40.0, want * 100])
		ok("the odds are the ones on the form%s" % (", with dust" if dust else ""), bad.is_empty(), ", ".join(bad))
	# what each way of failing leaves behind
	var seen := [0]
	b.weapon_changed.connect(func() -> void: seen[0] += 1)
	var lose := func(p: int, dust: bool, wage: bool) -> String:
		for i in 9999:
			w.plus = p
			stock.call(5, 5, 5)
			seen[0] = 0
			var r := b.enchant(w, dust, wage)
			if r != "win": return r
		return "never failed"
	var low := range(1, 4).map(func(p): return lose.call(p, false, true) == "keep" and w.plus == p and b.count(Items.WAGE) == 5)
	ok("up to +3 a failed try costs only the materials, and never a wage", low.all(func(q): return q))
	var high := range(4, Items.MAX_PLUS).map(func(p): return lose.call(p, false, false) == "fall" and w.plus == 3)
	ok("above +3 it goes back to +3", high.all(func(q): return q))
	var held := range(4, Items.MAX_PLUS).map(func(p): return lose.call(p, true, true) == "saved" and w.plus == p)
	ok("a wage holds the plus", held.all(func(q): return q))
	ok("a try costs one of each thing put in", b.count(Items.SALT) == 4 and b.count(Items.DUST) == 4 and b.count(Items.WAGE) == 4)
	lose.call(6, false, true)
	var quiet: bool = seen[0] == 0
	lose.call(6, false, false)
	ok("the hero hears about losing a plus, and not about keeping one", quiet and seen[0] == 1)
	w.plus = Items.MAX_PLUS
	stock.call(1)
	ok("+%d is the limit" % Items.MAX_PLUS, b.enchant(w) == "" and b.count(Items.SALT) == 1)
	# how many tries a blade really takes, with dust every time and a wage whenever it helps
	var need := {5: [0.0, 0.0], 7: [0.0, 0.0], 9: [0.0, 0.0], 10: [0.0, 0.0]}
	for i in 1500:
		w.plus = 0
		stock.call(999, 999, 999)
		var done := {}
		while w.plus < Items.MAX_PLUS:
			b.enchant(w, true, true)
			if need.has(w.plus) and not done.has(w.plus):
				done[w.plus] = 1
				need[w.plus][0] += (999 - b.count(Items.SALT)) / 1500.0
				need[w.plus][1] += (999 - b.count(Items.WAGE)) / 1500.0
	print("      tries and wages, dust every time: %s" % ", ".join(need.keys().map(func(p): return "+%d after %.0f and %.0f" % [p, need[p][0], need[p][1]])))
	# the day's wage
	var day := [100]
	b.date = func() -> int: return day[0]
	b.deepest = 3
	var paid := range(5).map(func(_i): return b.open_chest(3).mats.get(Items.WAGE, 0))
	ok("the first three full chests of a day hold a wage", paid == [1, 1, 1, 0, 0] and b.wages_left() == 0, str(paid))
	day[0] += 1
	ok("tomorrow there are three again, but not in shallow chests", b.wages_left() == 3 and not b.open_chest(1).mats.has(Items.WAGE) and b.wages_left() == 3)
	var mv := Items.of_kind("stone").filter(func(e): return e.get("action", "") == "move")
	if mv.size():
		var to := _give(b, w.base)
		w.plus = 5
		b.mats[mv[0].id] = 1
		var done := b.move_enchant(to, mv[0].id)
		ok("an enchant moves whole, and leaves +0 behind", done and to.plus == 5 and b.weapon_plus() == 0 and b.count(mv[0].id) == 0)

func _chest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var tiers := [0, 0, 0, 0]
	var salt := []
	for i in 5: salt.append([])
	var lv_bad := 0
	for i in 4000:
		var c := Items.roll_chest(1 + i % 5, rng)
		for g: Dictionary in c.gear:
			tiers[g.r] += 1
			var lo: int = 100 + (i % 5) * 20
			if g.lv < lo or g.lv > Items.top_level(1 + i % 5) or not Items.drops(Items.def(g), 1 + i % 5): lv_bad += 1
		salt[i % 5].append(c.mats.get(Items.SALT, 0))
	ok("drops stay inside their depth's levels", lv_bad == 0)
	ok("every full chest holds salt, and deeper ones hold more", range(5).all(func(d): return salt[d].min() == mini(d + 1, 4) and salt[d].max() == mini(d + 1, 4)))
	var n: int = tiers.reduce(func(a, q): return a + q, 0)
	print("      per chest: %.1f pieces (%s)" % [n / 4000.0, ", ".join(range(4).map(func(r): return "%s %.0f%%" % [Items.RARITY[r], tiers[r] * 100.0 / n]))])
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
		var got: String = Items.roll_chest(1, rng, all, func(id): return not own.has(id)).deed
		if got != "" and not own.has(got): paid += 1
		own[got] = 1
	ok("deeds pay out what the player lacks first", paid == can or not Items.tables.chest.get("deeds", false), "%d of %d" % [paid, can])
	var leak := 0
	for i in 2000:
		var c := Items.roll_chest(1, rng, all, Callable(), false)
		if c.mats.size() or c.deed != "" or c.gear.size() != int(Items.tables.chest.get("shallow_pieces", 1)): leak += 1
	ok("a shallow chest holds its one piece and nothing else", leak == 0)
	var b := _bag()
	b.deepest = 4
	ok("the two deepest dungeons pay in full", b.pays(4) and b.pays(3) and not b.pays(2))
	for e: Dictionary in Items.of_kind("chase").slice(0, 1):
		var had := b.lacks(e.id)
		_give(b, Items.of_kind("gear").filter(func(q): return q.get("recipe", {}).has(e.id))[0].id)
		ok("owning the forged legendary counts as having its chase item", had and not b.lacks(e.id))
	ok("what was put away stays in the file and out of the game", not Items.defs.has("gold_tooth") and not Items.defs.has("promise"))

## Without gear: what a chest pays, and that none of it gets lost.
func _purse() -> void:
	var b := _bag()
	for d in [0, 1, 2, 5, 10, 20]:
		var got := {}
		for q: Dictionary in Items.payout(d, b.rng): got[q.id] = got.get(q.id, 0) + q.count
		var n := Items.stuff(d)
		var g := Items.heap(d)
		var fits := func(k: String) -> bool: return got[k] >= int(n + 0.001) and got[k] <= ceili(n - 0.001)
		ok("mythic %d pays %d to %d gold and %.1f of each material" % [d, g[0] * Items.HEAPS, g[1] * Items.HEAPS, n], got.size() == 3 and got.gold >= g[0] * Items.HEAPS and got.gold <= g[1] * Items.HEAPS and fits.call(Items.SALT) and fits.call(Items.DUST), str(got))
	ok("every level pays more than the one before", range(1, 30).all(func(d): return Items.heap(d)[0] > Items.heap(d - 1)[0] and Items.stuff(d) > Items.stuff(d - 1) and Items.harder(d)[0] > Items.harder(d - 1)[0]))
	for lucky in [0.0, 0.10, 0.15]:
		var plain := 0
		var twice := 0
		for i in 4000:
			for q: Dictionary in Items.payout(0, b.rng, lucky):
				if q.has("lucky"): twice += 1
				else: plain += 1
		ok("%d%% luck doubles that many of the things in a chest" % roundi(lucky * 100), plain == 24000 and absf(float(twice) / plain - lucky) < 0.01, "%.1f%%" % (100.0 * twice / plain))
	b.pack = ["wishbone"]
	b.stone = 3
	b.dive(5)
	ok("a way down goes no deeper than the stone, and takes the shopping along", b.level == 3 and b.pack.is_empty() and is_equal_approx(b.luck(), 0.15))
	b.surface()
	ok("which is used up afterwards", is_equal_approx(b.luck(), 0.10) and b.home)
	b.stone = 0
	var day := [500]
	b.date = func() -> int: return day[0]
	var other := {}
	var wages := []
	for i in 2000:
		if i % 5 == 0: day[0] += 1
		b.owed = []
		b.pay(i % 40)
		wages.append(b.owed.filter(func(q): return q.get("id", "") == Items.WAGE).size())
		for q: Dictionary in b.owed:
			if q.has("gear") or not q.id in ["gold", Items.SALT, Items.DUST, Items.WAGE]: other[str(q)] = true
	ok("2000 chests hold nothing but gold and what enchanting takes", other.is_empty(), str(other.keys()))
	ok("three of the five chests of each day hold a wage", range(400).all(func(d): return wages.slice(d * 5, d * 5 + 5) == [1, 1, 1, 0, 0]))
	for f in [TMP, TMP + ".tmp"]:
		if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	var a := Bag.new(TMP)
	a.pay(0, true)
	a.pack = ["grease"]
	a.home = true
	a.save()
	var salt: int = a.owed.reduce(func(n, q): return n + (q.count if q.id == Items.SALT else 0), 0)
	var kept := Bag.new(TMP)
	ok("a game left before the chest is open loses nothing", a.owed.size() >= 8 and kept.owed.is_empty() and kept.count("gold") >= 40 and kept.count(Items.SALT) == salt and kept.count(Items.WAGE) == 1)
	ok("not even the stone, and what he bought is still packed", a.stone == 0 and kept.stone == 1 and kept.pack == ["grease"] and kept.home and kept.count(Items.KEY.id) == 0)
	ok("and the wage of that day stays counted", kept.wages_left() == 2)
	kept.enchant(kept.weapon())
	var later := Bag.new(TMP)
	ok("the hammer and the gold are still there next time", later.weapon_plus() == 1 and later.count("gold") == kept.count("gold") and later.count("gold") > 0 and later.count(Items.SALT) == salt - 1)

func _saves() -> void:
	for f in [TMP, TMP + ".tmp"]:
		if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	var a := Bag.new(TMP)
	a.gain(Items.roll_chest(3, a.rng))
	a.equip(a.items[0])
	a.weapon().plus = 3
	a.unlock(4)
	a.open_chest(4)
	a.save()
	var b := Bag.new(TMP)
	ok("a save comes back the same", b.stats() == a.stats() and b.weapon_plus() == 3 and b.deepest == 4 and b.wages_left() == 2 and b.mats == a.mats and b.items.size() == a.items.size())
	var loot := b.open_chest(4)
	b.owe(loot)
	var was := b.items.size()
	b.collect(b.owed[-1])
	ok("a picked-up thing leaves the floor and joins the bag", b.items.size() == was + 1)
	b.collect({gear = loot.gear[0]})
	ok("it cannot be picked up twice", b.items.size() == was + 1)
	var q := Bag.new(TMP)
	ok("quitting with loot on the floor keeps all of it", q.items.size() == was + loot.gear.size() and loot.mats.keys().all(func(k): return q.count(k) == a.count(k) + loot.mats[k]) and q.wages_left() == 1 and q.owed.is_empty())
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
	ok("damaged entries are repaired or dropped", c.items.size() == b.items.size() + 1 and c.items[-1].plus == Items.MAX_PLUS and c.items[-1].roll == 0.0 and not c.mats.has("iron_that_never_was"))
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
