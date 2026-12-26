class_name Forge
extends Control
## A forged iron frame, or a channel of liquid, for any rectangle in HUD units.
##   var f := Forge.panel(); add_child(f); f.fit(Rect2(20, 20, 300, 200)); f.rim(Color.ORANGE, 0.8)
##   var b := Forge.channel(); add_child(b); b.fit(Rect2(155, 22, 330, 10)); b.pour(0.7, 0.8, deep, fill, under)
## It draws behind its parent, so the parent's own _draw() lands on top.
const PAD := 9.0
var mat := ShaderMaterial.new()

static func panel() -> Forge:
	return Forge.new()

static func channel() -> Forge:
	var f := Forge.new()
	f.mat.set_shader_parameter("kind", 1)
	return f

func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	show_behind_parent = true
	mat.shader = load("res://shaders/forge.gdshader")
	mat.set_shader_parameter("noise_t", Art.noise)
	material = mat

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE)

## `r` is the inside of the frame; the iron grows outward from it.
func fit(r: Rect2) -> void:
	r = r.grow(PAD)
	if r.size != size:
		mat.set_shader_parameter("size", r.size)
		size = r.size
		queue_redraw()
	position = r.position

func rim(c: Color, strength: float) -> void:
	mat.set_shader_parameter("tint", Color(c, strength))

func pour(value: float, lag: float, deep: Color, fill: Color, under: Color) -> void:
	mat.set_shader_parameter("value", value)
	mat.set_shader_parameter("lag", lag)
	mat.set_shader_parameter("deep", deep)
	mat.set_shader_parameter("fill", fill)
	mat.set_shader_parameter("under", under)
