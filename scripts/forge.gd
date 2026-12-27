class_name Forge
extends Control
## A forged iron frame, or a channel of liquid, for any rectangle in HUD units.
##   var f := Forge.panel(); add_child(f); f.fit(Rect2(20, 20, 300, 200)); f.rim(Color.ORANGE, 0.8)
##   var b := Forge.channel(); add_child(b); b.fit(Rect2(155, 22, 330, 10)); b.pour(0.7, 0.8, deep, fill, under)
## It draws behind its parent, so the parent's own _draw() lands on top.
## For many small frames there is Forge.box(): the same iron, baked once and cut into nine pieces.
const PAD := 9.0
var mat := ShaderMaterial.new()
const SIDE := 58.0            # the baked frame, padding included
const EDGE := 21.0            # how much of it belongs to a corner
static var skins := {}        # name -> texture, empty when headless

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

static func bake(host: Node) -> void:
	if DisplayServer.get_name() == "headless" or skins.size():
		return
	var jobs := {"thorns": {thorns = 1}, "plain": {thorns = 0}, "rim": {thorns = 0, hollow = 1.0, tint = Color.WHITE}, "thornrim": {thorns = 1, hollow = 1.0, tint = Color.WHITE}}
	for n: String in jobs:
		var vp := SubViewport.new()
		vp.size = Vector2i.ONE * int(SIDE * 6)
		vp.disable_3d = true
		vp.transparent_bg = true
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		var r := ColorRect.new()
		r.size = vp.size
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/forge.gdshader")
		m.set_shader_parameter("noise_t", Art.noise)
		m.set_shader_parameter("size", Vector2.ONE * SIDE)
		for k: String in jobs[n]:
			m.set_shader_parameter(k, jobs[n][k])
		r.material = m
		vp.add_child(r)
		host.add_child(vp)
		jobs[n] = vp
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	for n: String in jobs:
		var im: Image = jobs[n].get_texture().get_image()
		im.generate_mipmaps()
		skins[n] = ImageTexture.create_from_image(im)
		jobs[n].queue_free()

## Draws a baked frame round `r` from any _draw(). k: how heavy the iron is (1 for a window, 0.4 for a cell).
static func box(ci: CanvasItem, r: Rect2, skin: String, k: float, c := Color.WHITE) -> void:
	var t: Texture2D = skins.get(skin)
	if t == null:
		return
	r = r.grow(PAD * k)
	var e := minf(EDGE * k, minf(r.size.x, r.size.y) * 0.5)
	var px := t.get_width() / SIDE
	var xs := [r.position.x, r.position.x + e, r.end.x - e, r.end.x]
	var ys := [r.position.y, r.position.y + e, r.end.y - e, r.end.y]
	var us := [0.0, EDGE * px, (SIDE - EDGE) * px, SIDE * px]
	for i in 9:
		var x := i % 3
		var y := i / 3
		var d := Rect2(xs[x], ys[y], xs[x + 1] - xs[x], ys[y + 1] - ys[y])
		if d.size.x > 0.01 and d.size.y > 0.01:
			ci.draw_texture_rect_region(t, d, Rect2(us[x], us[y], us[x + 1] - us[x], us[y + 1] - us[y]), c)
