class_name Bag
extends RefCounted
## Everything the player owns, and the save file. Outlives the Hero, who is rebuilt every run.
signal changed               ## anything at all
signal weapon_changed        ## the worn blade, or its enchant level
const VERSION := 1
var path := ""               # empty = never touches the disk (bots, tests)
var items: Array = []        # gear not worn
var worn := {}               # slot -> gear
var mats := {}               # material or stone id -> count
var owed: Array = []         # a chest's contents not picked up yet: {gear} or {id, count}
var deepest := 1             # deepest dungeon unlocked
var start := 1               # depth the next run begins at
var day := 0                 # the last day a wage was paid, and how many that day
var paid := 0
# the town, and how deep he may go
var home := false            # he has been to town: from then on that is where a game starts
var stone := 0               # his best Mythic Stone. It opens its own level and all below it, and is never used up
var level := 0               # the mythic level he went down to last
var told := false            # somebody has explained to him what a mythic level is
var pack: Array = []         # tonics bought for the next way down
var using: Array = []        # and those that work now. Gone with the end of that way, however it ends
var date := func() -> int: return int(Time.get_unix_time_from_datetime_dict(Time.get_datetime_dict_from_system()) / 86400)   # today; tests bring their own
var next_uid := 1
var rng := RandomNumberGenerator.new()

func _init(file := "") -> void:
	Items.ready()
	rng.randomize()
	path = file
	if path == "" or not _load():
		_fresh()

func _fresh() -> void:
	items = []
	worn = {}
	mats = {}
	owed = []
	deepest = 1
	start = 1
	day = 0
	paid = 0
	home = false
	stone = 0
	level = 0
	told = false
	pack = []
	using = []
	for id: String in Items.tables.get("start", ["cleaver", "apron"]):
		if Items.defs.has(id):
			var it := Items.make(id, Items.LV_START)
			_own(it)
			worn[Items.def(it).slot] = it

func _own(it: Dictionary) -> void:
	it.uid = next_uid
	next_uid += 1

func _touch(blade := false) -> void:
	save()
	changed.emit()
	if blade:
		weapon_changed.emit()

# ------------------------------------------------------------------ gear
func worn_list() -> Array:
	return Items.SLOTS.filter(func(s): return worn.has(s)).map(func(s): return worn[s])

func stats() -> Dictionary:
	return Items.stats(worn_list())

## Stats as they would be with this piece on.
func stats_with(it: Dictionary) -> Dictionary:
	var w := worn.duplicate()
	w[Items.def(it).slot] = it
	return Items.stats(w.values())

func weapon() -> Dictionary:
	return worn.get("blade", {})

func weapon_plus() -> int:
	return weapon().get("plus", 0)

func is_worn(it: Dictionary) -> bool:
	return worn.values().any(func(w): return w.uid == it.uid)

func has(it: Dictionary) -> bool:
	return is_worn(it) or items.any(func(w): return w.uid == it.uid)

func equip(it: Dictionary) -> bool:
	var i := _find(it)
	if i < 0:
		return false
	var s: String = Items.def(it).slot
	var old: Variant = worn.get(s)
	worn[s] = items[i]
	if old == null:
		items.remove_at(i)
	else:
		items[i] = old
	_touch(s == "blade")
	return true

func unequip(s: String) -> bool:
	if not worn.has(s):
		return false
	items.append(worn[s])
	worn.erase(s)
	_touch(s == "blade")
	return true

func _find(it: Dictionary) -> int:
	for i in items.size():
		if items[i].uid == it.get("uid", -1):
			return i
	return -1

## Adds everything Items.roll_chest() returned at once.
func gain(loot: Dictionary) -> void:
	for it: Dictionary in loot.gear:
		_own(it)
		items.append(it)
	_add(loot.mats)
	_touch()

## A chest was earned. Its contents are owed until picked up, and saved, so nothing can lose them.
func owe(loot: Dictionary) -> void:
	for id in loot.mats:
		owed.append({"id": id, "count": loot.mats[id]})
	for it: Dictionary in loot.gear:
		owed.append({"gear": it})
	_touch()

## The chest while there is no gear: gold, and what the next try at THE FORM costs. The heart, beaten at the highest level he may go to, opens the next.
func pay(lv := 0, heart := false) -> void:
	owed.append_array(Items.payout(lv, rng, luck()))
	if _day_wage():
		owed.append({"id": Items.WAGE, "count": 1})
	if heart and lv >= stone:
		owed.append({"id": Items.KEY.id, "count": lv + 1})
	_touch()

# ------------------------------------------------------------------ the town
## What the tonics that work now add to this: "luck" or "dash".
func tonic(k: String) -> float:
	return using.reduce(func(a, id): return a + float(Items.defs[id].effects.get(k, 0.0)), 0.0)

## The chance of each thing in a chest to come twice.
func luck() -> float:
	return float(Items.tables.mythic.luck) + tonic("luck")

func can_buy(id: String) -> bool:
	return not id in pack and count("gold") >= int(Items.defs[id].price)

## One of each for one way down.
func buy(id: String) -> bool:
	if not can_buy(id):
		return false
	_add({"gold": -int(Items.defs[id].price)})
	pack.append(id)
	_touch()
	return true

## Down to the heart. What he bought starts to work, and is used up from here on: it does not come back with him.
func dive(lv: int) -> void:
	level = clampi(lv, 0, stone)
	using = pack
	pack = []
	_touch()

## He is in town again, with a chest or without.
func surface() -> void:
	using = []
	home = true
	_touch()

## Moves one owed thing into the bag.
func collect(what: Dictionary) -> void:
	for i in owed.size():
		if is_same(owed[i], what):
			owed.remove_at(i)
			_receive(what)
			_touch()
			return

## Moves everything still owed into the bag. Returns how many things that was.
func deliver() -> int:
	var n := owed.size()
	for w: Dictionary in owed:
		_receive(w)
	owed = []
	if n > 0:
		_touch()
	return n

func _receive(what: Dictionary) -> void:
	if what.has("gear"):
		_own(what.gear)
		items.append(what.gear)
	elif what.id == Items.KEY.id:
		stone = maxi(stone, what.count)
	else:
		_add({what.id: what.count})

func unlock(depth: int) -> void:
	if depth > deepest:
		deepest = depth
		start = depth
		_touch()

func set_start(depth: int) -> void:
	start = clampi(depth, 1, deepest)
	_touch()

## Dungeons well above the deepest one are shallow: their chests hold next to nothing.
func pays(depth: int) -> bool:
	return depth >= deepest - int(Items.tables.chest.get("full_within", 9999))

## No copy of this chase item, nor of what it forges.
func lacks(id: String) -> bool:
	return count(id) == 0 and not (items + worn.values()).any(func(it): return Items.def(it).get("recipe", {}).has(id))

func open_chest(depth: int, done := {}) -> Dictionary:
	var loot := Items.roll_chest(depth, rng, done, lacks, pays(depth))
	if pays(depth) and _day_wage():
		loot.mats[Items.WAGE] = 1
	return loot

## The town pays for the first three graves of a day. True if this chest is one of them, and then it is counted.
func _day_wage() -> bool:
	if wages_left() == 0:
		return false
	paid = paid + 1 if day == date.call() else 1
	day = date.call()
	return true

## How many more chests hold a day's wage before midnight.
func wages_left() -> int:
	return maxi(0, int(Items.tables.enchant.get("wages", 0)) - (paid if day == date.call() else 0))

# ------------------------------------------------------------------ crafting
func count(id: String) -> int:
	return mats.get(id, 0)

func can_pay(cost: Dictionary) -> bool:
	return cost.size() > 0 and cost.keys().all(func(m): return count(m) >= int(cost[m]))

func _add(m: Dictionary, k := 1) -> void:
	for id in m:
		mats[id] = count(id) + int(m[id]) * k
		if mats[id] <= 0:
			mats.erase(id)

## Breaks a piece that is not worn. Returns the materials gained.
func salvage(it: Dictionary) -> Dictionary:
	var i := _find(it)
	if i < 0:
		return {}
	var got := Items.salvage_yield(it)
	items.remove_at(i)
	_add(got)
	_touch()
	return got

func forge(id: String) -> Dictionary:
	var cost: Dictionary = Items.defs[id].get("recipe", {})
	if not can_pay(cost):
		return {}
	_add(cost, -1)
	var it := Items.make(id, Items.LV_START + (deepest - 1) * Items.LV_DEPTH + rng.randi_range(0, Items.LV_SPREAD) + Items.defs[id].r * 2, rng.randf())
	_own(it)
	items.append(it)
	_touch()
	return it

func can_level(it: Dictionary) -> bool:
	return it.lv < Items.top_level(deepest) and can_pay(Items.level_cost(it))

func level_up(it: Dictionary) -> bool:
	if not has(it) or not can_level(it):
		return false
	_add(Items.level_cost(it), -1)
	it.lv = mini(it.lv + Items.level_step(), Items.top_level(deepest))
	_touch()
	return true

func can_enchant(it: Dictionary, dust := false, wage := false) -> bool:
	return Items.def(it).slot == "blade" and it.plus < Items.MAX_PLUS and count(Items.SALT) > 0 and (not dust or count(Items.DUST) > 0) and (not wage or count(Items.WAGE) > 0)

## Would a failed try cost this blade anything a wage could save?
static func at_risk(it: Dictionary) -> bool:
	return it.plus < Items.MAX_PLUS and Items.falls_to(it.plus) < it.plus

## One try at the next plus. Returns what happened: "win", "keep" (nothing lost), "saved" (the wage held it), "fall", or ""
## if it could not be tried. All of it is decided and saved here, before anybody sees a stamp.
func enchant(it: Dictionary, dust := false, wage := false) -> String:
	wage = wage and at_risk(it) # never spent where it could not help
	if not has(it) or not can_enchant(it, dust, wage):
		return ""
	var won := rng.randf() < Items.odds(it.plus, dust)
	_add({Items.SALT: 1}, -1)
	if dust: _add({Items.DUST: 1}, -1)
	if wage: _add({Items.WAGE: 1}, -1)
	var was: int = it.plus
	var end := "win" if won else ("keep" if not at_risk(it) else ("saved" if wage else "fall"))
	if won: it.plus += 1
	elif end == "fall": it.plus = Items.falls_to(it.plus)
	_touch(it.plus != was and is_worn(it))
	return end

func can_move(to: Dictionary, stone: String) -> bool:
	return count(stone) > 0 and Items.defs[stone].get("action", "") == "move" and Items.def(to).slot == "blade" and not is_worn(to) and weapon_plus() > to.plus

## Uses one stone to carry the worn blade's enchant over to another blade.
func move_enchant(to: Dictionary, stone: String) -> bool:
	if not has(to) or not can_move(to, stone):
		return false
	_add({stone: 1}, -1)
	to.plus = weapon_plus()
	weapon().plus = 0
	_touch(true)
	return true

# ------------------------------------------------------------------ save file
func save() -> void:
	if path == "":
		return
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		push_warning("could not write the save: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify({version = VERSION, deepest = deepest, start = start, day = day, paid = paid, mats = mats, items = items, worn = worn, owed = owed,
		home = home, stone = stone, level = level, told = told, pack = pack}, "\t"))
	var ok := f.get_error() == OK
	f.close()
	if ok: # the old save is replaced only by a complete new one
		DirAccess.rename_absolute(path + ".tmp", path)

func _load() -> bool:
	for p: String in [path, path + ".tmp"]:
		if not FileAccess.file_exists(p):
			continue
		var js := JSON.new()
		if js.parse(FileAccess.get_file_as_string(p)) == OK and js.data is Dictionary and _num(js.data, "version", 0) == VERSION:
			_read(js.data)
			return true
		if p == path: # keep a save we cannot read, in case it can be rescued
			push_warning("the save could not be read; starting fresh and keeping the old file")
			DirAccess.rename_absolute(p, "%s.broken-%d" % [path, Time.get_unix_time_from_system()])
	return false

func _num(d: Dictionary, k: String, other: float) -> float:
	var v: Variant = d.get(k)
	return float(v) if v is float or v is int else other

func _dict(v: Variant) -> Dictionary:
	return v if v is Dictionary else {}

func _read(d: Dictionary) -> void:
	deepest = clampi(int(_num(d, "deepest", 1)), 1, 999)
	start = clampi(int(_num(d, "start", deepest)), 1, deepest)
	day = int(_num(d, "day", 0))
	paid = clampi(int(_num(d, "paid", 0)), 0, 99)
	home = d.get("home") is bool and d.home
	told = d.get("told") is bool and d.told
	stone = clampi(int(_num(d, "stone", 0)), 0, 999)
	level = clampi(int(_num(d, "level", 0)), 0, stone)
	if d.get("pack") is Array:
		for id: Variant in d.pack:
			if id is String and Items.defs.get(id, {}).get("kind", "") == "tonic" and not id in pack: pack.append(id)
	var m := _dict(d.get("mats"))
	for id in m:
		var n := int(_num(m, id, 0))
		if n > 0:
			mats[id] = n
	var w := _dict(d.get("worn"))
	for s in w:
		var it := _piece(w[s])
		if it.is_empty():
			continue
		s = Items.def(it).slot
		if worn.has(s): items.append(it)
		else: worn[s] = it
	var l: Variant = d.get("items")
	if l is Array:
		for v: Variant in l:
			var it := _piece(v)
			if it.size(): items.append(it)
	var o: Variant = d.get("owed")
	if o is Array: # the game was closed before this was picked up
		for v: Variant in o:
			var x := _dict(v)
			if x.has("gear"):
				var it := _piece(x.gear)
				if it.size(): items.append(it)
			elif x.get("id") is String and _num(x, "count", 0) > 0:
				_receive({"id": x.id, "count": int(_num(x, "count", 0))})

## One saved piece, checked. Gear that no longer exists in the game comes back as materials.
func _piece(v: Variant) -> Dictionary:
	var d := _dict(v)
	var id := str(d.get("base", ""))
	if not Items.defs.has(id) or Items.defs[id].kind != "gear":
		if d.size():
			_add(Items.tables.salvage.get(Items.RARITY[clampi(int(_num(d, "r", 0)), 0, 3)], {}))
		return {}
	var slot: String = Items.defs[id].slot
	var it := Items.make(id, clampi(int(_num(d, "lv", 100)), 1, 99999), clampf(_num(d, "roll", 0.5), 0, 1), clampi(int(_num(d, "plus", 0)), 0, Items.MAX_PLUS if slot == "blade" else 0))
	_own(it)
	return it
