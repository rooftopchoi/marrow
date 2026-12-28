class_name Altar
extends Control
## Bottom of the HUD: health over five plates, teeth for the dashes, bottles for the flasks. Reads Hero, changes nothing.
const SIZE := Vector2(304, 64)
const X := [-75.0, -45.0, -15.0, 15.0, 45.0, 75.0]    # the middles of the plates. Which skill lies where: Keys.row
const SIDE := 110.0                                    # dashes that far left of the middle, bottles that far right. All of it the same in altar.gdshader
const DIM := Color("a08c7c")
var mat := ShaderMaterial.new()
var words := Control.new()
var vpop := 0.0
var was_full := false

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	show_behind_parent = true
	mat.shader = load("res://shaders/altar.gdshader")
	mat.set_shader_parameter("size", SIZE)
	material = mat
	size = SIZE
	add_child(words)
	words.mouse_filter = MOUSE_FILTER_IGNORE
	words.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	words.draw.connect(_words)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color.WHITE)

func _process(dt: float) -> void:
	var h: Hero = G.hero
	visible = G.main.state in [G.main.St.PLAY, G.main.St.PICK, G.main.St.DEAD, G.main.St.WIN]
	if not visible or h == null:
		return
	var vs := get_parent_control().size
	position = Vector2(vs.x * 0.5 - SIZE.x * 0.5, vs.y - SIZE.y - 1)
	var cd := PackedFloat32Array()
	var pop := PackedFloat32Array()
	var who := PackedInt32Array()
	for k: String in Keys.row:
		cd.append(clampf(h.cds[k] / (h.sk[k].cd * h.cdr), 0, 1) if k != "V" and not (k == "F" and h.dig >= 0) else 0.0)
		pop.append(h.pop[k])
		who.append(Keys.SKILLS.find(k))
	var full := h.wrath >= 100.0
	vpop = 1.0 if full and not was_full else maxf(0, vpop - dt * 1.6)
	was_full = full
	mat.set_shader_parameter("cd", cd)
	mat.set_shader_parameter("pop", pop)
	mat.set_shader_parameter("who", who)
	mat.set_shader_parameter("dig", 0.0 if h.dig < 0 else (2.0 if h.ripe() else 1.0))
	mat.set_shader_parameter("vpop", vpop)
	mat.set_shader_parameter("wrath", h.wrath / 100.0)
	mat.set_shader_parameter("blue", (0.80 + 0.20 * sin(Time.get_ticks_msec() * 0.022)) if h.cds.E <= 0 and G.foes.any(func(e): return e.blue) else 0.0)
	mat.set_shader_parameter("hp", h.hp / h.max_hp)
	mat.set_shader_parameter("lag", h.hp_lag / h.max_hp)
	mat.set_shader_parameter("dash_max", h.dash_max)
	mat.set_shader_parameter("dash", h.dashes + (clampf(1.0 - h.dash_cd / h.dash_wait, 0, 0.98) if h.dashes < h.dash_max else 0.0))
	mat.set_shader_parameter("flask", Vector3(float(h.bottles[0]), float(h.bottles[1]), float(h.bottles[2])))
	mat.set_shader_parameter("low", 1.0 if h.hp < h.max_hp * 0.25 and not h.dead else 0.0)
	words.queue_redraw()

## The middle of a skill's plate, counted from the corner of the bar.
static func spot(k: String) -> Vector2:
	return Vector2(SIZE.x * 0.5 + X[Keys.row.find(k)], 42)

func _words() -> void:
	var h: Hero = G.hero
	var cx := SIZE.x * 0.5
	for k: String in Keys.row:
		var p := spot(k)
		var cd: float = h.cds[k] if k != "V" and not (k == "F" and h.dig >= 0) else 0.0
		if cd > 0:
			Ink.text(words, p + Vector2(0, -6.0), str(ceili(cd)), 12.0, Pal.CREAM, 1)
		var ready := cd <= 0 and (k != "V" or h.wrath >= 100)
		var key := Keys.short(k)
		Ink.text(words, p + Vector2(10.5 if key.length() < 2 else 13.5, 8.0), key, 6.8 if key.length() < 2 else 5.2, Pal.CREAM if ready else DIM, 1 if key.length() < 2 else 2)
	Ink.text(words, Vector2(cx, 12.6), "%s / %s" % [G.commas(int(h.hp)), G.commas(int(h.max_hp))], 6.2, Pal.CREAM, 1)
	Ink.text(words, Vector2(cx - SIDE, 51.0), Keys.short("dash"), 5.0, DIM, 1)
	for i in 3:
		Ink.text(words, Vector2(cx + SIDE + (i - 1) * 11.6, 51.4), Keys.short(str(i + 1)), 5.8 if Keys.short(str(i + 1)).length() < 2 else 3.6, Pal.CREAM if h.bottles[i] else DIM, 1)
