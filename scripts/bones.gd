class_name Bones
## The skill tree: ten points and what they buy. Rules and numbers only; teeth.gd draws it and takes the clicks.
## It is a mouth with four corners, one for each kind. In each of them one tooth hangs on the next, from the front to the back.
## S1 to S4 are good for everything, the rest belongs to the skill it is named after.
const POINTS := 10
const KINDS := {"dmg": "DAMAGE", "def": "DEFENCE", "life": "SURVIVAL", "use": "UTILITY"}
## on: what it hangs on. v: the one number it is about, written into `say` as `unit`.
## to: [whose number, which, how]. "hero" is what Hero.recalc() reads, a letter is that skill in Hero.SK. "+" adds v, "x" raises it by that share.
const LIST := {
	"S1": {on = "", kind = "life", name = "GOOD MARROW", say = "{v} MORE HEALTH.", v = 0.20, unit = "%", to = ["hero", ["hp"], "x"]},
	"S2": {on = "", kind = "dmg", name = "STRONG BACK", say = "EVERYTHING YOU DO HITS {v} HARDER.", v = 0.10, unit = "%", to = ["hero", ["atk"], "x"]},
	"S3": {on = "", kind = "def", name = "OILED COAT", say = "YOU TAKE {v} LESS DAMAGE.", v = 0.15, unit = "%", to = ["hero", ["armour"], "+"]},
	"S4": {on = "E2", kind = "use", name = "SPARE TOOTH", say = "{v} MORE DASH BEFORE YOU RUN OUT.", v = 1.0, unit = "", to = ["hero", ["dash_extra"], "+"]},
	"Q1": {on = "", kind = "use", name = "DEEPER THAN SIX", say = "THE CUT FLIES {v} FURTHER.", v = 4.0, unit = "m", to = ["Q", ["reach"], "+"]},
	"Q2": {on = "R1", kind = "dmg", name = "NOTHING STAYS BURIED", say = "AT THE END OF ITS WAY THE CUT TURNS ROUND AND COMES BACK, FOR {v} OF THE DAMAGE.", v = 0.60, unit = "%", to = ["Q", ["back"], "+"]},
	"W1": {on = "S2", kind = "dmg", name = "GOOD SOIL", say = "THE RIBS HIT {v} HARDER.", v = 0.30, unit = "%", to = ["W", ["dmg"], "x"]},
	"W2": {on = "R2", kind = "def", name = "PICKET FENCE", say = "WHEN THE RIBS HIT ANYONE, YOU TAKE {v} LESS DAMAGE FOR 4 SECONDS.", v = 0.30, unit = "%", to = ["W", ["guard"], "+"]},
	"E1": {on = "S1", kind = "life", name = "WARM HANDS", say = "A PUNCH THAT LANDS GIVES BACK {v} OF YOUR HEALTH. A COUNTER GIVES THREE TIMES THAT.", v = 0.05, unit = "%", to = ["E", ["heal"], "+"]},
	"E2": {on = "V1", kind = "use", name = "LIGHT IN THE EYES", say = "WHOEVER YOU COUNTER STAYS ON THE GROUND {v} LONGER.", v = 0.50, unit = "%", to = ["hero", ["counter_time"], "+"]},
	"R1": {on = "W1", kind = "dmg", name = "WET CLAY", say = "EVERY TURN AND THE LAST CUT HIT {v} HARDER.", v = 0.25, unit = "%", to = ["R", ["dmg", "end"], "x"]},
	"R2": {on = "S3", kind = "def", name = "DUST IN THE AIR", say = "WHILE YOU TURN YOU TAKE {v} LESS DAMAGE.", v = 0.50, unit = "%", to = ["R", ["guard"], "+"]},
	"F1": {on = "Q1", kind = "use", name = "STEADY HANDS", say = "THE YELLOW MARK IS {v} WIDER.", v = 0.50, unit = "%", to = ["F", ["tol"], "x"]},
	"F2": {on = "Q2", kind = "dmg", name = "AFTERSHOCK", say = "A SECOND AFTER THE QUAKE THE GROUND BREAKS AGAIN, FOR {v} OF THE DAMAGE.", v = 0.40, unit = "%", to = ["F", ["again"], "+"]},
	"V1": {on = "F1", kind = "use", name = "SHORT MOURNING", say = "WRATH FILLS {v} FASTER.", v = 0.30, unit = "%", to = ["hero", ["wrath"], "+"]},
	"V2": {on = "E1", kind = "life", name = "THE WAKE", say = "BURYING THEM GIVES BACK {v} OF YOUR HEALTH.", v = 0.35, unit = "%", to = ["V", ["heal"], "+"]},
}
static var lit: Array = []   # what has been bought, in the order it was bought
static var path := ""        # empty: never touches the disk (bots, tests)

static func start(file: String) -> void:
	path = file
	lit = []
	if path == "" or not FileAccess.file_exists(path):
		return
	var j := JSON.new()
	var d = j.data if j.parse(FileAccess.get_file_as_string(path)) == OK else null
	if d is Dictionary and d.get("lit") is Array:
		take(d.lit)

## Lights these from scratch, as far as the rules allow.
static func take(ids: Array) -> void:
	lit = []
	for id in ids:
		if id is String and can(id):
			lit.append(id)

static func save() -> void:
	if path == "":
		return
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"lit": lit}, "\t"))

static func left() -> int:
	return POINTS - lit.size()

static func has(id: String) -> bool:
	return id in lit

## Is it next in line, whether or not there is a point for it?
static func open(id: String) -> bool:
	return LIST.has(id) and not has(id) and (LIST[id].on == "" or has(LIST[id].on))

static func can(id: String) -> bool:
	return open(id) and left() > 0

static func learn(id: String) -> bool:
	if not can(id):
		return false
	lit.append(id)
	save()
	return true

## What is lit and hangs on this one.
static func holds(id: String) -> Array:
	return lit.filter(func(k): return LIST[k].on == id)

static func forget(id: String) -> bool:
	if not has(id) or holds(id).size():
		return false
	lit.erase(id)
	save()
	return true

static func reset() -> void:
	lit = []
	save()

## Which skill it belongs to; "" for the four that are good for everything.
static func skill(id: String) -> String:
	return id[0] if id[0] != "S" else ""

static func words(id: String) -> String:
	var d: Dictionary = LIST[id]
	var v := "%d%%" % roundi(d.v * 100.0) if d.unit == "%" else ("%d M" % roundi(d.v) if d.unit == "m" else "ONE")
	return d.say.replace("{v}", v)

static func _into(s: Dictionary, d: Dictionary) -> void:
	for k: String in d.to[1]:
		s[k] = float(s.get(k, 0.0)) * (1.0 + d.v) if d.to[2] == "x" else float(s.get(k, 0.0)) + d.v

## The hero's own numbers, with what is lit.
static func hero(s: Dictionary) -> Dictionary:
	s = s.duplicate()
	for id: String in lit:
		if LIST[id].to[0] == "hero":
			_into(s, LIST[id])
	s.hp = roundf(s.hp)
	return s

## Every number of every skill, with what is lit.
static func skills() -> Dictionary:
	var out: Dictionary = Hero.SK.duplicate(true)
	for id: String in lit:
		if LIST[id].to[0] != "hero":
			_into(out[LIST[id].to[0]], LIST[id])
	return out
