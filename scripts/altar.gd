class_name Altar
extends Control
## Bottom of the HUD: health, skills, Wrath, dashes and flasks as one piece. Reads Hero, changes nothing.
const SIZE := Vector2(272, 64)
const AT := {"Q": Vector2(-62, 32), "W": Vector2(-33, 30), "E": Vector2(33, 30), "R": Vector2(62, 32)}
const BONE := Color("dfcfa8")
const DIM := Color("8d8478")
var mat := ShaderMaterial.new()
var words := Control.new()
var vpop := 0.0
var was_full := false

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	show_behind_parent = true
	mat.shader = load("res://shaders/altar.gdshader")
	mat.set_shader_parameter("noise_t", Art.noise)
	mat.set_shader_parameter("size", SIZE)
	material = mat
	size = SIZE
	add_child(words)
	words.mouse_filter = MOUSE_FILTER_IGNORE
	words.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	words.draw.connect(_words)
	_forge()

## The iron never changes, so it is painted once at high resolution.
func _forge() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var vp := SubViewport.new()
	vp.size = Vector2i(SIZE * 6)
	vp.disable_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var r := ColorRect.new()
	r.size = vp.size
	var m: ShaderMaterial = mat.duplicate()
	m.set_shader_parameter("bake", true)
	r.material = m
	vp.add_child(r)
	add_child(vp)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var im := vp.get_texture().get_image()
	im.generate_mipmaps()
	mat.set_shader_parameter("iron_t", ImageTexture.create_from_image(im))
	vp.queue_free()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color.WHITE)

func _process(dt: float) -> void:
	var h: Hero = G.hero
	visible = G.main.state in [G.main.St.PLAY, G.main.St.PICK, G.main.St.DEAD, G.main.St.WIN]
	if not visible or h == null:
		return
	var vs := get_parent_control().size
	position = Vector2(vs.x * 0.5 - SIZE.x * 0.5, vs.y - SIZE.y - 1)
	var cd := Vector4.ZERO
	var pop := Vector4.ZERO
	var i := 0
	for k: String in AT:
		cd[i] = clampf(h.cds[k] / (Hero.SK[k].cd * h.cdr), 0, 1)
		pop[i] = h.pop[k]
		i += 1
	var full := h.wrath >= 100.0
	vpop = 1.0 if full and not was_full else maxf(0, vpop - dt * 1.6)
	was_full = full
	mat.set_shader_parameter("cd", cd)
	mat.set_shader_parameter("pop", pop)
	mat.set_shader_parameter("vpop", vpop)
	mat.set_shader_parameter("wrath", h.wrath / 100.0)
	mat.set_shader_parameter("blue", (0.80 + 0.20 * sin(Time.get_ticks_msec() * 0.022)) if h.cds.E <= 0 and G.foes.any(func(e): return e.blue) else 0.0)
	mat.set_shader_parameter("hp", h.hp / h.max_hp)
	mat.set_shader_parameter("lag", h.hp_lag / h.max_hp)
	var most: int = h.get("dash_max") if "dash_max" in h else 2
	var wait: float = h.get("dash_wait") if "dash_wait" in h else 1.7
	mat.set_shader_parameter("dash_max", most)
	mat.set_shader_parameter("dash", h.dashes + (clampf(1.0 - h.dash_cd / wait, 0, 0.98) if h.dashes < most else 0.0))
	mat.set_shader_parameter("flask", float(h.flasks))
	mat.set_shader_parameter("low", 1.0 if h.hp < h.max_hp * 0.25 and not h.dead else 0.0)
	words.queue_redraw()

func _words() -> void:
	var h: Hero = G.hero
	var cx := SIZE.x * 0.5
	var i := 0
	for k: String in AT:
		var p: Vector2 = AT[k] + Vector2(cx, 0)
		var cd: float = h.cds[k]
		if cd > 0:
			Ink.text(words, p + Vector2(0, -6.5), str(ceili(cd)), 12.0, Color("fff2d2"), 1)
		Ink.text(words, p + Vector2(0, 11.5), str(i + 1) if G.main.wasd else k, 6.6, BONE if cd <= 0 else DIM, 1)
		i += 1
	Ink.text(words, Vector2(cx, 40.0), "V", 6.6, Color("ffd98a") if h.wrath >= 100 else DIM, 1)
	Ink.text(words, Vector2(cx, 51.3), "%s / %s" % [G.commas(int(h.hp)), G.commas(int(h.max_hp))], 5.6, Color("f4e6cc"), 1)
	Ink.text(words, Vector2(cx - 91, 44.6), "SPACE", 4.6, DIM, 1)
	Ink.text(words, Vector2(cx + 95, 45.4), "F", 5.2, DIM, 1)
