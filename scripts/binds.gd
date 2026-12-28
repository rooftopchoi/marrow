class_name KeyScreen
extends Control
## Where the player says which key does what. Opened from the title and from the pause screen; the rules are in keys.gd.
const ROW := 19.0
const W := 470.0
const H := 274.0
var open := false
var pick := ""               # waiting for a key for this one
var word := ""               # what just happened
var good := true
var t := 0.0
var zones: Array = []        # [Rect2, action], plus "reset" and "close"

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	visible = false

func show_up() -> void:
	open = true
	visible = true
	pick = ""
	word = ""
	G.sfx.play("ui", -8.0)

func close() -> void:
	open = false
	visible = false
	G.sfx.play("ui", -10.0)

func _process(dt: float) -> void:
	if open:
		t += dt / maxf(Engine.time_scale, 0.02) if Engine.time_scale > 0.0 else 0.016
		queue_redraw()

## Everything that is pressed while this is open is meant for this.
func _input(ev: InputEvent) -> void:
	if not open or not (ev is InputEventKey or ev is InputEventMouseButton):
		return
	get_viewport().set_input_as_handled()
	if not ev.pressed or ev is InputEventKey and ev.echo:
		return
	var c := Keys.code(ev)
	if pick != "":
		if c == KEY_ESCAPE:
			pick = ""
		elif Keys.usable(c):
			_give(c)
		return
	if c == KEY_ESCAPE:
		close()
	elif c == -MOUSE_BUTTON_LEFT:
		match at(ev.position):
			"": pass
			"close": close()
			"reset":
				Keys.reset()
				good = true
				word = "EVERYTHING IS BACK WHERE IT WAS"
				G.sfx.play("clang", -10.0)
			var a:
				pick = a
				word = ""
				G.sfx.play("ui", -8.0)

func _give(c: int) -> void:
	var a := pick
	pick = ""
	good = true
	var other := Keys.put(a, c)
	word = Keys.told(a, other)
	G.sfx.play("clang", -10.0)

func at(p: Vector2) -> String:
	for z: Array in zones:
		if z[0].has_point(p):
			return z[1]
	return ""

func _draw() -> void:
	zones = []
	var r := Rect2(((size - Vector2(W, H)) * 0.5).round(), Vector2(W, H))
	Look.sheet(self, r)
	var over := at_last
	Px.head(self, Vector2(r.get_center().x, r.position.y + 6), "KEYS", 0, 1.4)
	Look.text(self, Vector2(r.get_center().x, r.position.y + 34), "CLICK ONE, THEN PRESS THE KEY OR MOUSE BUTTON YOU WANT. A KEY THAT IS TAKEN IS TRADED.", Look.DIM, 1)
	var w := (W - 48) * 0.5
	var left := r.position + Vector2(18, 53)
	Look.text(self, left, "THE SKILLS, AS THEY STAND ON THE BAR", Look.HOT)
	for i in Keys.row.size():
		_line(Rect2(left + Vector2(0, 13 + i * ROW), Vector2(w, ROW - 2)), Keys.row[i], over)
	var right := left + Vector2(w + 12, 0)
	Look.text(self, right, "EVERYTHING ELSE", Look.HOT)
	var rest := Keys.shown().filter(func(a): return not a in Keys.SKILLS)
	for i in rest.size():
		_line(Rect2(right + Vector2(0, 13 + i * (ROW - 1.5)), Vector2(w, ROW - 3.5)), rest[i], over)
	var foot := r.end.y - 30
	for b: Array in [["reset", "AS IT WAS", 0.0], ["close", "DONE", w + 12]]:
		var q := Rect2(left.x + b[2], foot, w, 20)
		zones.append([q, b[0]])
		Look.button(self, q, b[1], true, over == b[0])
	if word != "":
		Look.para(self, left + Vector2(0, 13 + Keys.row.size() * ROW + 8), word, w, Look.GOOD if good else Look.BAD)
	at_last = at(get_local_mouse_position())

var at_last := ""

func _line(q: Rect2, a: String, over: String) -> void:
	zones.append([q, a])
	var on := pick == a
	Look.box(self, q, Pal.YEL if on else Look.EDGE, Look.LIT if on or over == a and pick == "" else Color("23161a"))
	var mid := q.position.y + (q.size.y - 9) * 0.5
	Look.text(self, Vector2(q.position.x + 8, mid), Keys.label(a), Look.STRONG if on or over == a else Look.BONE)
	if on:
		if int(t * 3.0) % 2 == 0:
			Look.text(self, Vector2(q.end.x - 7, mid), "PRESS A KEY. ESC: LEAVE IT", Look.HOT, 2)
		return
	cap(self, Vector2(q.end.x - 4, q.get_center().y), Keys.called(a), 2)

## A key, as wide as what is printed on it. al: 0 p is its left edge, 1 its middle, 2 its right edge. Returns the width.
static func cap(ci: CanvasItem, p: Vector2, s: String, al := 0, lit := false) -> float:
	var w := maxf(15.0, Px.width(s) + 9)
	var r := Rect2(p - Vector2(w * al * 0.5, 6.5), Vector2(w, 13))
	Plate.card(ci, r, Pal.YEL if lit else Pal.BLOOD, Pal.CREAM, 1.1, 3.0)
	Px.text(ci, Vector2(r.get_center().x, r.position.y + 2.2), s, Color.WHITE, 1, 1)
	return w
