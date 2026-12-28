class_name Items
## Item data and all gear maths. Knows nothing about the scene, so tests can run it alone.
## The list itself lives in data/items.json. A piece of gear the player owns is a small
## dictionary: {uid, base, r, lv, roll, plus}; everything else is looked up from its base id.
const PATH := "res://data/items.json"
const SLOTS := ["blade", "helm", "armour", "gauntlets", "boots"]
const RARITY := ["common", "rare", "epic", "legendary"]
## Name, colour, and how much more the piece's main stat is worth.
const RAR := [["COMMON", Color("d9c7a4"), 1.0], ["RARE", Color("5cb4ff"), 1.10], ["EPIC", Color("c48cff"), 1.22], ["LEGENDARY", Color("ff9a2e"), 1.36]]
const KINDS := ["material", "stone", "chase", "gear", "tonic"]   # all but gear and tonics are kept as counts
const SOURCES := ["chest", "forge", "salvage", "both", "deed", "daily", "shop"]
## What a tonic from the shop can do: more luck with the chest, or a dash that comes back sooner. See Bag.tonic().
const TONIC := ["luck", "dash"]
## What a chase item's deed may ask for; Main.deeds() supplies the numbers.
const DEEDS := ["counters", "staggers", "back_pct", "hits", "flasks", "time", "best", "kills", "rite_kills", "dodges"]
const MAX_PLUS := 10
# what a try at the next plus takes: see The Form
const SALT := "grave_salt"   # always
const DUST := "ash"          # better odds
const WAGE := "wage"         # a failed try keeps the plus
## Gold is not in the item file: nothing asks for it yet.
const GOLD := {"id": "gold", "name": "GOLD", "kind": "coin", "rarity": "common", "txt": "THE TOWN PAYS BY THE HOLE", "r": 0, "tint": Color("f2b417")}
## What the Heart leaves whoever beats it at his highest level: the next one is open, for good. Of this one the "count" is its level.
const KEY := {"id": "mythic_stone", "name": "MYTHIC STONE", "kind": "key", "rarity": "legendary", "txt": "YOURS FOR GOOD. IT NEVER WEARS OUT", "r": 3}
# main stat by slot, before rarity, roll and level
const MAIN := {"blade": ["atk", 600.0], "gauntlets": ["atk", 250.0], "armour": ["hp", 350.0], "helm": ["hp", 150.0], "boots": ["hp", 100.0]}
const BASE_ATK := 400.0
const BASE_HP := 850.0
# levels: depth 1 drops 100 and up, every depth adds LV_DEPTH
const LV_START := 100
const LV_DEPTH := 20
const LV_SPREAD := 8
const ATK_GROW := 1.8        # main attack stat per depth of levels
const HP_GROW := 1.25
const ROLL := 0.08           # best and worst rolls, either side of 1
const FLOOR := -0.5          # the most any effect can be dragged down
## Every effect an item may carry: [label, what the hero has without gear, cap on the gear bonus].
const EFFECTS := {
	"atk": ["ATTACK", 0.0, 9.0], "hp": ["HEALTH", 0.0, 9.0],
	"crit": ["CRIT CHANCE", 0.20, 0.55], "crit_dmg": ["CRIT DAMAGE", 2.0, 9.0], "back": ["BACK ATTACK", 1.45, 9.0],
	"stagger": ["STAGGER", 1.0, 9.0], "cooldown": ["COOLDOWNS", 0.0, 0.40], "leech": ["LIFE PER HIT", 0.0, 0.10],
	"armour": ["DAMAGE TAKEN", 0.0, 0.50], "wrath": ["WRATH GAIN", 1.0, 9.0], "move": ["RUN SPEED", 1.0, 0.25],
	"dash": ["DASH RECHARGE", 0.0, 0.40], "flask": ["FLASK HEALING", 1.0, 9.0], "twin": ["SIX FEET AWAY, TWICE", 0.0, 1.0], "marrow": ["HEAVY CRITS EXPLODE", 0.0, 1.0],
	# rules: the item's own "rule" line explains them
	"execute": ["", 0.0, 1.0], "last_stand": ["", 0.0, 1.0], "stagger_reset": ["", 0.0, 1.0], "counter_wrath": ["", 0.0, 100.0],
	"counter_time": ["", 0.0, 2.0], "kneel_dmg": ["", 0.0, 1.0], "dash_burn": ["", 0.0, 5.0], "dash_extra": ["", 0.0, 2.0], "dash_back": ["", 0.0, 1.0],
}

static var defs := {}        # id -> definition
static var tables := {}
static var problems: PackedStringArray = []

# ------------------------------------------------------------------ data file
static func ready() -> void:
	if defs.is_empty():
		load_data(PATH)

static func load_data(path: String) -> bool:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not v is Dictionary:
		problems = ["%s is missing or is not valid JSON" % path]
		push_error(problems[0])
		return false
	use(v)
	for p in problems:
		push_error("items: " + p)
	return problems.is_empty()

## Installs a parsed item file. Broken entries are reported and left out.
static func use(d: Dictionary) -> void:
	defs = {}
	problems = []
	tables = d.get("tables", {})
	for it: Variant in d.get("items", []):
		if not it is Dictionary:
			problems.append("an entry is not an object")
			continue
		if it.get("away", false): # put away for now: not in the game, still in the file
			continue
		var bad := _check_item(it)
		if defs.has(it.get("id", "")):
			bad.append("the id is used twice")
		if bad.is_empty():
			var e: Dictionary = it.duplicate(true)
			e.r = RARITY.find(e.rarity)
			defs[e.id] = e
		for b in bad:
			problems.append("%s: %s" % [it.get("id", "?"), b])
	_check_tables()
	defs[GOLD.id] = GOLD
	defs[KEY.id] = KEY

## The colour of its name.
static func tint(e: Dictionary) -> Color:
	return e.get("tint", RAR[e.r][1])

static func _check_item(it: Dictionary) -> PackedStringArray:
	var bad: PackedStringArray = []
	for k in ["id", "name", "kind", "rarity"]:
		if not it.get(k) is String or it[k] == "":
			bad.append("%s is missing" % k)
	if bad.size():
		return bad
	if not it.kind in KINDS: bad.append("unknown kind '%s'" % it.kind)
	if not it.rarity in RARITY: bad.append("unknown rarity '%s'" % it.rarity)
	if not it.get("source", "chest") in SOURCES: bad.append("unknown source '%s'" % it.source)
	for k in ["name", "txt", "rule"]:
		for ch: String in str(it.get(k, "")).to_upper():
			if ch != " " and not Px.KEYS.contains(ch):
				bad.append("%s uses '%s', which the font does not have" % [k, ch])
	if it.kind == "gear":
		if not it.get("slot", "") in SLOTS: bad.append("unknown slot '%s'" % it.get("slot", ""))
		var fx: Variant = it.get("effects", {})
		if not fx is Dictionary:
			bad.append("effects is not an object")
		else:
			for k in fx:
				if not EFFECTS.has(k): bad.append("unknown effect '%s'" % k)
				elif EFFECTS[k][0] == "" and it.get("rule", "") == "": bad.append("effect '%s' needs a rule line" % k)
				elif not (fx[k] is float or fx[k] is int): bad.append("effect '%s' is not a number" % k)
	if it.kind == "tonic" and (float(it.get("price", 0)) <= 0 or it.get("effects", {}).is_empty() or it.effects.keys().any(func(k): return not k in TONIC)):
		bad.append("a tonic needs a price and an effect the game knows")
	if it.has("deed"):
		var q: Variant = it.deed
		if not q is Dictionary or not q.get("stat", "") in DEEDS or not (q.has("min") or q.has("max")):
			bad.append("the deed needs a known stat and a min or max")
	return bad

static func _check_tables() -> void:
	for k in ["chest", "salvage", "level_up", "enchant"]:
		if not tables.get(k) is Dictionary:
			problems.append("table '%s' is missing" % k)
			tables[k] = {}
	var costs := {}
	for id in defs:
		if defs[id].has("recipe"):
			costs["recipe of " + id] = defs[id].recipe
	for t in [["salvage", tables.salvage], ["level_up", tables.level_up.get("cost", {})], ["salvage_slot", tables.get("salvage_slot", {})]]:
		for k in t[1]:
			costs["%s %s" % [t[0], k]] = t[1][k]
	for k in costs:
		for m in costs[k]:
			if not defs.has(m) or defs[m].kind == "gear":
				problems.append("%s uses unknown material '%s'" % [k, m])
	for k in ["odds", "dust", "bonus"]:
		if tables.enchant.get(k, []).size() != MAX_PLUS:
			problems.append("enchant needs %d numbers for '%s'" % [MAX_PLUS, k])
	for id in [SALT, DUST, WAGE]:
		if not defs.has(id):
			problems.append("enchanting needs '%s'" % id)
	for s in SLOTS:
		if of_kind("gear").filter(func(e): return e.slot == s and drops(e, 1)).is_empty():
			problems.append("no %s can drop at depth 1" % s)

static func of_kind(kind: String) -> Array:
	return defs.values().filter(func(e): return e.kind == kind)

static func drops(e: Dictionary, depth: int) -> bool:
	return e.get("source", "chest") in ["chest", "both"] and int(e.get("min_depth", 1)) <= depth

# ------------------------------------------------------------------ one piece of gear
static func make(id: String, lv: int, roll := 0.5, plus := 0) -> Dictionary:
	return {uid = 0, base = id, r = defs[id].r, lv = lv, roll = roll, plus = plus}

static func def(it: Dictionary) -> Dictionary:
	return defs[it.base]

static func title(it: Dictionary) -> String:
	return def(it).name + (" +%d" % it.plus if it.plus > 0 else "")

static func bonus(plus: int) -> float:
	return float(tables.enchant.bonus[plus - 1]) if plus > 0 else 0.0

## The attack or health printed on the piece.
static func main_value(it: Dictionary) -> float:
	var m: Array = MAIN[def(it).slot]
	var g := ATK_GROW if m[0] == "atk" else HP_GROW
	return roundf(m[1] * RAR[it.r][2] * lerpf(1.0 - ROLL, 1.0 + ROLL, it.roll) * pow(g, float(it.lv - LV_START) / LV_DEPTH) * (1.0 + bonus(it.plus)))

## Highest level a drop can have at this depth; also the ceiling for raising levels.
static func top_level(depth: int) -> int:
	return LV_START + (depth - 1) * LV_DEPTH + LV_SPREAD + (RARITY.size() - 1) * 2

# ------------------------------------------------------------------ mythic levels, while there is no gear
## How much more health they have down there, and how much harder they hit.
static func harder(level: int) -> Array:
	return [pow(tables.mythic.health, level), pow(tables.mythic.damage, level)]

## Grave Salt and Tooth Dust in the chest of this level, on average, of each. What is left over is the chance of one more.
static func stuff(level: int) -> float:
	return tables.mythic.stuff + tables.mythic.stuff_up * level

const HEAPS := 4
## The least and the most gold in one of its heaps.
static func heap(level: int) -> Array:
	return tables.mythic.gold.map(func(g): return roundi(g * (1.0 + tables.mythic.gold_up * level)))

## What a chest holds, one entry for each thing that flies out of it. luck: the chance of each heap, each salt and each dust to come twice.
static func payout(level: int, rng: RandomNumberGenerator, luck := 0.0) -> Array:
	var out := []
	var extra := []
	var g := heap(level)
	for i in HEAPS:
		var n := rng.randi_range(g[0], g[1])
		out.append({"id": "gold", "count": n})
		if rng.randf() < luck: extra.append({"id": "gold", "count": n, "lucky": true})
	for id: String in [DUST, SALT]:
		var n := int(stuff(level) + 0.001)
		n += int(rng.randf() < stuff(level) - n)
		out.append({"id": id, "count": n})
		var more := range(n).filter(func(_i): return rng.randf() < luck).size()
		if more: extra.append({"id": id, "count": more, "lucky": true})
	return out + extra

## Hero stats for a set of worn pieces. The only place gear turns into numbers.
static func stats(worn: Array) -> Dictionary:
	var s := {"atk": BASE_ATK, "hp": BASE_HP, "ilv": 0.0}
	var sum := {}
	for it: Dictionary in worn:
		s[MAIN[def(it).slot][0]] += main_value(it)
		s.ilv += float(it.lv) / SLOTS.size()
		var fx: Dictionary = def(it).get("effects", {})
		for k in fx:
			sum[k] = sum.get(k, 0.0) + float(fx[k])
	for k in EFFECTS:
		var b := clampf(sum.get(k, 0.0), FLOOR, EFFECTS[k][2])
		if k in ["atk", "hp"]:
			s[k] = roundf(s[k] * (1.0 + b))
		else:
			s[k] = maxf(EFFECTS[k][1] + b, FLOOR if k in ["cooldown", "armour", "dash"] else 0.0)
	s.ilv = int(s.ilv)
	return s

# ------------------------------------------------------------------ words for the panel
const LESS := ["cooldown", "armour", "dash"]   # these are printed as reductions

static func is_rule(k: String) -> bool:
	return EFFECTS[k][0] == ""

static func label(k: String) -> String:
	return EFFECTS[k][0]

## A total, as in "CRIT CHANCE 28%".
static func show_stat(k: String, v: float) -> String:
	if k in ["atk", "hp"]:
		return G.commas(int(v))
	if k in ["twin", "marrow"]:
		return "YES" if v > 0 else "NO"
	if k == "leech":
		return "%.1f%%" % (v * 10.0)
	return ("-" if k in LESS and v > 0 else "+" if k in LESS and v < 0 else "") + "%d%%" % roundi(absf(v) * 100.0)

## A change, as in "+8%". v is always "more of the good thing" when positive.
static func show_change(k: String, v: float) -> String:
	if k in ["atk", "hp"] and absf(v) >= 1.5:
		return ("+" if v > 0 else "-") + G.commas(int(absf(v)))
	if k in ["twin", "marrow"]:
		return "GAINED" if v > 0 else "LOST"
	var s := "+" if (v > 0) != (k in LESS) else "-"
	return s + ("%.1f%%" % (absf(v) * 10.0) if k == "leech" else "%d%%" % roundi(absf(v) * 100.0))

static func show_effect(k: String, v: float) -> String:
	return label(k) if k in ["twin", "marrow"] else "%s %s" % [show_change(k, v), label(k)]

## Stats that differ: [[key, difference]], attack and health first.
static func diff(now: Dictionary, then: Dictionary) -> Array:
	var out := []
	for k in EFFECTS.keys().filter(func(q): return not is_rule(q)):
		var d: float = then[k] - now[k]
		if absf(d) >= (1.0 if k in ["atk", "hp"] else 0.0005):
			out.append([k, d])
	return out

# ------------------------------------------------------------------ chests and costs
static func _weighted(rng: RandomNumberGenerator, list: Array, w: Callable) -> Variant:
	var sum := 0.0
	for e in list: sum += w.call(e)
	var x := rng.randf() * sum
	for e in list:
		x -= w.call(e)
		if x <= 0: return e
	return list.back()

static func roll_gear(depth: int, rng: RandomNumberGenerator, not_slots := []) -> Dictionary:
	var pool := of_kind("gear").filter(func(e): return drops(e, depth))
	var fresh := pool.filter(func(e): return not e.slot in not_slots)
	if fresh.size(): pool = fresh
	var odds: Dictionary = tables.chest.get("rarity", {"common": 1})
	var tiers := RARITY.filter(func(r): return pool.any(func(e): return e.rarity == r) and float(odds.get(r, 0)) > 0)
	if tiers.is_empty():
		tiers = [pool[0].rarity]
	var tier: String = _weighted(rng, tiers, func(r): return float(odds.get(r, 1)))
	var e: Dictionary = _weighted(rng, pool.filter(func(q): return q.rarity == tier), func(q): return float(q.get("weight", 1.0)))
	return make(e.id, LV_START + (depth - 1) * LV_DEPTH + rng.randi_range(0, LV_SPREAD) + e.r * 2, rng.randf())

## What a dungeon chest holds: {gear: [pieces], mats: {id: count}, deed: id or ""}.
## done holds this dungeon's deed numbers,
## lacks says which chase items the player could still use: a deed pays those out first.
## full is false in a shallow dungeon, well above the player's deepest: a little gear, nothing else.
static func roll_chest(depth: int, rng: RandomNumberGenerator, done := {}, lacks := Callable(), full := true) -> Dictionary:
	var out := {gear = [], mats = {}, deed = "", full = full}
	var n: Array = tables.chest.get("pieces", [2, 3])
	if not full:
		n = [tables.chest.get("shallow_pieces", 1), tables.chest.get("shallow_pieces", 1)]
	for i in rng.randi_range(int(n[0]), int(n[1])):
		out.gear.append(roll_gear(depth, rng, out.gear.map(func(g): return def(g).slot)))
	if not full:
		return out
	for e: Dictionary in defs.values():
		var c: Dictionary = e.get("chest", {})
		if e.kind != "gear" and c.size() and int(c.get("min_depth", 1)) <= depth and rng.randf() < float(c.get("chance", 0)):
			out.mats[e.id] = rng.randi_range(int(c.get("min", 1)), int(c.get("max", 1))) + mini(depth - 1, int(c.get("deeper", 0)))
	if tables.chest.get("deeds", false):
		var met := of_kind("chase").filter(func(e): return e.has("deed") and deed_met(e.deed, done))
		var lacking := met.filter(func(e): return not lacks.is_valid() or lacks.call(e.id))
		if lacking.size():
			met = lacking
		if met.size():
			out.deed = met[rng.randi() % met.size()].id
			out.mats[out.deed] = out.mats.get(out.deed, 0) + 1
	return out

static func deed_met(q: Dictionary, done: Dictionary) -> bool:
	return done.has(q.stat) and done[q.stat] >= float(q.get("min", -INF)) and done[q.stat] <= float(q.get("max", INF))

static func salvage_yield(it: Dictionary) -> Dictionary:
	var out := {}
	for t: Dictionary in [tables.salvage.get(def(it).rarity, {}), tables.get("salvage_slot", {}).get(def(it).slot, {})]:
		for m in t:
			out[m] = out.get(m, 0) + int(t[m])
	return out

static func level_cost(it: Dictionary) -> Dictionary:
	return tables.level_up.get("cost", {}).get(def(it).rarity, {})

static func level_step() -> int:
	return int(tables.level_up.get("step", 5))

## Chance of the next plus, with or without Tooth Dust.
static func odds(plus: int, dust := false) -> float:
	return float(tables.enchant["dust" if dust else "odds"][plus]) if plus < MAX_PLUS else 0.0

## Where a failed try leaves a blade that nobody paid for.
static func falls_to(plus: int) -> int:
	return mini(plus, int(tables.enchant.get("falls_to", 0)))
