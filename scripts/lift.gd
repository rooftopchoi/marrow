class_name Lift
extends Control
## Taking an icon off the bar with the left button and putting it down on another one: the two trade keys, in the middle of a game.
## A click alone does nothing, so that nobody changes a key by accident. The key screen (binds.gd) does the same and more.
const FAR := 5.0             # how far it must be pulled before it comes off
var held := ""               # what is in his hand, by its name in Keys.LIST
var onto := ""               # what it is held over
var off := false             # it has left its place
var from := Vector2.ZERO
var at := Vector2.ZERO
var said := ""               # what has just been traded
var said_t := 9.0
var face := ColorRect.new()

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/held.gdshader")
	face.material = m
	face.size = Vector2(36, 36)
	face.mouse_filter = MOUSE_FILTER_IGNORE
	face.visible = false
	add_child(face)

func _may() -> bool:
	return G.main.state == G.main.St.PLAY and G.main.fade_to == 0 and not G.binds.open and not G.busy()

## What lies here, by its name in Keys.LIST.
func _under(p: Vector2) -> String:
	return G.hud.tip.at(p).replace("DASH", "dash")

## Its place on the bar, the way the shader counts them.
static func slot(a: String) -> int:
	return -1 if a == "" else (6 if a == "dash" else (Keys.row.find(a) if a in Keys.SKILLS else 6 + a.to_int()))

func _input(ev: InputEvent) -> void:
	if ev is InputEventKey:
		if held != "" and ev.pressed and ev.physical_keycode == KEY_ESCAPE: # he thought better of it
			get_viewport().set_input_as_handled()
			held = ""
		return
	if not ev is InputEventMouse:
		return
	var left: bool = ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT
	if held == "":
		if left and ev.pressed and _may() and _under(ev.position) != "":
			get_viewport().set_input_as_handled() # not a swing
			held = _under(ev.position)
			from = ev.position
			at = from
			off = false
			onto = ""
		return
	at = ev.position
	off = off or at.distance_to(from) > FAR
	onto = _under(at) if off else ""
	if onto == held:
		onto = ""
	if left and not ev.pressed:
		get_viewport().set_input_as_handled()
		if onto != "":
			_trade()
		held = ""

func _trade() -> void:
	var a := held
	var b := Keys.put(a, Keys.of[onto])
	for k: String in [a, b]:
		if k in Keys.SKILLS:
			G.hero.pop[k] = 1.0
	said = Keys.told(a, b)
	said_t = 0.0
	G.sfx.play("clang", -10.0)

func _process(dt: float) -> void:
	said_t += dt / maxf(Engine.time_scale, 0.02)
	if held != "" and (not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or not _may()):
		held = ""
	if held == "":
		off = false
		onto = ""
	face.visible = off
	if off:
		face.position = at - face.size * 0.5
		face.material.set_shader_parameter("what", Keys.SKILLS.find(held) if held in Keys.SKILLS else (6 if held == "dash" else 7))
		face.material.set_shader_parameter("on", 1.0 if onto != "" else 0.0)
	var bar: ShaderMaterial = G.hud.altar.mat
	bar.set_shader_parameter("lifted", slot(held) if off else -1)
	bar.set_shader_parameter("onto", slot(onto))
	queue_redraw()

func _draw() -> void:
	if off and held != "":
		var s := "PUT IT ON ANOTHER ONE" if onto == "" else "%s ON %s, %s ON %s" % [Keys.label(held), Keys.called(onto), Keys.label(onto), Keys.called(held)]
		_say(s, Vector2(at.x, minf(at.y - 38, size.y - Altar.SIZE.y - 20)), Pal.YEL if onto != "" else Pal.PLASTER, Look.STRONG if onto != "" else Look.BONE)
	elif said_t < 2.4 and _may():
		_say(said, Vector2(size.x * 0.5, size.y - Altar.SIZE.y - 40), Pal.PLASTER, Look.GOOD) # clear of the bar of the leap

func _say(s: String, p: Vector2, edge: Color, c: Color) -> void:
	var w := Px.width(s) + 16
	var r := Rect2(clampf(p.x - w * 0.5, 4, size.x - w - 4), p.y, w, 16)
	Plate.card(self, r, Color("140b10"), edge, 1.4, 4.0)
	Px.text(self, Vector2(r.get_center().x, r.position.y + 3.6), s, c, 1, 1)
