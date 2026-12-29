class_name Keys
## Which key or mouse button does what. The player sets this on the key screen (binds.gd) or by dragging an icon on the bar (lift.gd); it is kept in user://keys.json.
## Codes: a key is its physical keycode, a mouse button is minus its number. Two things never share a key: they trade.
## Skills are called by the letter they started on ("Q" is always SIX FEET AWAY), whatever key they are on now.
const SKILLS := ["Q", "W", "E", "R", "F", "V"]
const LIST := {              # what it is called on the key screen, and where it starts out
	"Q": ["", KEY_Q], "W": ["", KEY_W], "E": ["", KEY_E], "R": ["", KEY_R], "F": ["", KEY_F], "V": ["", KEY_V],
	"go": ["WALK / ATTACK", -MOUSE_BUTTON_RIGHT], "swing": ["SWING ON THE SPOT", -MOUSE_BUTTON_LEFT], "dash": ["DASH", KEY_SPACE],
	"1": ["BOTTLE ONE", KEY_1], "2": ["BOTTLE TWO", KEY_2], "3": ["BOTTLE THREE", KEY_3],
	"loot": ["CHEST AND LOOT", KEY_G], "bag": ["SKILL TREE", KEY_I], "form": ["BETTER HAMMER", KEY_H], "mute": ["SOUND ON / OFF", KEY_M], "full": ["FULL SCREEN", KEY_F11],
}
const SPARE := [KEY_H, KEY_B, KEY_N, KEY_J, KEY_K, KEY_L, KEY_Y, KEY_U, KEY_O, KEY_P, KEY_T, KEY_C, KEY_X, KEY_Z, KEY_A, KEY_S, KEY_D]
const MICE := {1: ["LEFT CLICK", "LMB"], 2: ["RIGHT CLICK", "RMB"], 3: ["MIDDLE CLICK", "MMB"], 8: ["MOUSE 4", "M4"], 9: ["MOUSE 5", "M5"]}
const SHORT := {"SPACE": "SPACE", "ESCAPE": "ESC", "CTRL": "CTRL", "BACKSPACE": "BACK", "ENTER": "ENTER", "CAPSLOCK": "CAPS", "PAGEUP": "PGUP", "PAGEDOWN": "PGDN", "DELETE": "DEL", "INSERT": "INS",
	"BRACKETLEFT": "[", "BRACKETRIGHT": "]", "SEMICOLON": "SEMI", "APOSTROPHE": "'", "COMMA": ",", "PERIOD": ".", "SLASH": "/", "BACKSLASH": "BSL", "MINUS": "-", "EQUAL": "EQ", "QUOTELEFT": "TICK"}
static var of := {}          # action: code
static var row: Array = []   # the skills in the order of their plates
static var path := ""        # empty: never touches the disk (bots, tests)

static func start(file: String) -> void:
	path = file
	reset(false)
	if path == "" or not FileAccess.file_exists(path):
		return
	var j := JSON.new()
	var d = j.data if j.parse(FileAccess.get_file_as_string(path)) == OK else null
	if d is Dictionary:
		var seen := {}
		for a: String in LIST: # a file somebody has been in: a key that is no key, or is there twice, is left where it started
			var c := int(d[a]) if d.get(a) is float else 0
			if usable(c) and not seen.has(c):
				seen[c] = a
				of[a] = c
		for a: String in LIST: # an action that is newer than the file, and somebody has its key already
			if not d.has(a) and seen.has(of[a]):
				for c: int in SPARE:
					if not of.values().has(c):
						of[a] = c
						break
		for a: String in LIST:
			if LIST.keys().any(func(b): return b != a and of[b] == of[a]):
				reset(false)
				break
	_sort()

static func reset(keep := true) -> void:
	for a: String in LIST:
		of[a] = LIST[a][1]
	_sort()
	if keep:
		save()

static func save() -> void:
	if path == "":
		return
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(of, "\t"))

## Can this be given to something? ESC always means "leave", and the wheel cannot be held.
static func usable(c: int) -> bool:
	return c != KEY_ESCAPE and (c > 0 or MICE.has(-c))

## Gives a this key. Whatever had it gets the old one of a. Returns that other action, or "".
static func put(a: String, c: int) -> String:
	var other := ""
	for b: String in of:
		if b != a and of[b] == c:
			other = b
			of[b] = of[a]
	of[a] = c
	_sort()
	save()
	return other if other in shown() else ""

## What to tell the player after put().
static func told(a: String, other: String) -> String:
	var s := "%s IS ON %s NOW" % [label(a), called(a)]
	return s if other == "" else s + ", AND %s ON %s" % [label(other), called(other)]

## The plates stand where their keys were at first. So a skill that moves from Q to W moves on the bar as well.
static func _sort() -> void:
	row = []
	var rest := SKILLS.filter(func(a): return not SKILLS.any(func(b): return LIST[b][1] == of[a]))
	for b: String in SKILLS:
		var here := SKILLS.filter(func(a): return of[a] == LIST[b][1])
		row.append(here[0] if here.size() else "")
	rest.sort_custom(func(a, b): return of[a] < of[b]) # so that two on new keys change places as well when they trade
	for i in row.size():
		if row[i] == "":
			row[i] = rest.pop_front()

static func code(ev: InputEvent) -> int:
	if ev is InputEventKey:
		return ev.physical_keycode if ev.physical_keycode != 0 else ev.keycode
	return -ev.button_index if ev is InputEventMouseButton else 0

## What this key or button is for, or "".
static func act(ev: InputEvent) -> String:
	var c := code(ev)
	for a: String in of:
		if of[a] == c:
			return a
	return ""

static func down(a: String) -> bool:
	var c: int = of[a]
	return Input.is_mouse_button_pressed(-c) if c < 0 else Input.is_physical_key_pressed(c)

static func label(a: String) -> String:
	if a == "bag" and G.gear:
		return "CHARACTER"
	return Hero.SK[a].name if a in SKILLS else LIST[a][0]

## What the player is told about. With gear on, the character panel does what THE FORM does without.
static func shown() -> Array:
	return LIST.keys().filter(func(a): return a != "form" or not G.gear)

## The key's name, as printed on the player's own keyboard.
static func called(a: String) -> String:
	return MICE[-of[a]][0] if of[a] < 0 else short(a)

## The same, short enough for the corner of a plate.
static func short(a: String) -> String:
	var c: int = of[a]
	if c < 0:
		return MICE[-c][1]
	var k := c
	if not DisplayServer.get_name() in ["headless", "web"]: # a browser does not say what is printed on the keys
		k = DisplayServer.keyboard_get_keycode_from_physical(c)
	for q: int in [k, c]: # a letter the lettering does not have is called what an English keyboard calls it
		var s := OS.get_keycode_string(q).to_upper().replace(" ", "")
		if s.begins_with("KP"):
			s = "N" + SHORT.get(s.substr(2), s.substr(2))
		s = SHORT.get(s, s)
		if s != "" and Array(s.split("")).all(func(ch): return ch in Px.KEYS):
			return s
	return "KEY"
