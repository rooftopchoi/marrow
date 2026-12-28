class_name Board
extends Control
## What the shop and the way down have in common: a sheet in the middle of the screen, laid out on 640 by 360, with things on it to click.
## The game stands still behind it, so it keeps its own time.
const SHEET := Rect2(24, 22, 592, 316)
var open := false
var t := 0.0
var us := 0
var hot := ""                # what the pointer is on
var zones := {}              # name: Rect2 on the screen. Filled while drawing
var note := ""               # what was said last, and how long ago
var note_t := 9.0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false

func show_up() -> void:
	open = true
	visible = true
	mouse_filter = MOUSE_FILTER_STOP
	t = 0.0
	hot = ""
	zones = {}
	note = ""
	us = Time.get_ticks_usec()
	G.sfx.play("paper", -8.0)

func close() -> void:
	open = false
	visible = false
	mouse_filter = MOUSE_FILTER_IGNORE
	G.sfx.play("ui", -10.0)

func say(s: String) -> void:
	note = s
	note_t = 0.0

func corner() -> Vector2:
	return ((size - Vector2(640, 360)) * 0.5).round()

func at(p: Vector2) -> String:
	for k: String in zones:
		if zones[k].has_point(p):
			return k
	return ""

func _process(_dt: float) -> void:
	if not open:
		return
	var now := Time.get_ticks_usec()
	var d := minf((now - us) * 1e-6, 0.1) if not G.main.fixed_step else 1.0 / 60.0
	us = now
	t += d
	note_t += d
	hot = at(G.main.pointer())
	_step(d)
	queue_redraw()

func _gui_input(ev: InputEvent) -> void:
	if not ev is InputEventMouseButton:
		return
	accept_event()
	if not ev.pressed:
		return
	if ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		turn(-1 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
	elif ev.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		press(at(ev.position))

## A key went down while this is open. a: what that key is for in the game.
func key(k: int, a: String) -> void:
	if k == KEY_ESCAPE or a == "loot":
		close()
	elif k in [KEY_UP, KEY_LEFT]:
		turn(-1)
	elif k in [KEY_DOWN, KEY_RIGHT]:
		turn(1)
	elif k in [KEY_ENTER, KEY_KP_ENTER]:
		press("go")

# what each of them does in its own way
func _step(_d: float) -> void:
	pass

func press(_k: String) -> void:
	pass

func turn(_by: int) -> void:
	pass
