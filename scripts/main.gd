extends Node3D
enum St {TITLE, PLAY, PICK, DEAD, WIN, GALLERY}   # PICK is unused; the numbers are read elsewhere
const PITCH := 48.0          # camera elevation in play; portraits (title, gallery) sit lower
const PITCH_LOW := 42.0
const RES := [720.0, 648.0, 576.0] # heights the 3D world may render at; the UI always draws at window resolution
const VIEW := 10.0           # metres of height on screen at zoom 1
## Each room: name, subtitle, theme, seed, waves of [kind, count]
const ROOMS := [
	{name = "GALLOWS ROW", sub = "I. WHERE THE CITY HANGS ITS SAINTS", theme = "street", seed = 0, waves = [[["thug", 7]], [["thug", 8], ["gunner", 3]], [["thug", 8], ["gunner", 2], ["brute", 1]]]},
	{name = "THE TALLOW MARKET", sub = "II. EVERYTHING HERE WAS SOMEONE", theme = "street", seed = 1, waves = [[["thug", 10], ["gunner", 3]], [["brute", 2], ["thug", 6]], [["thug", 12], ["gunner", 4], ["brute", 1]]]},
	{name = "CATHEDRAL OF RUST", sub = "III. HE STILL RINGS FOR THE DEAD", theme = "chapel", seed = 2, waves = [[["boss", 1]]]},
]
const RAR := Items.RAR       # hud reads this
const SAVE := "user://save.json"
const SIGHT := 9.0           # how far the arrow keys look for something to aim at
const GROW := 1.8            # enemy health per depth
const ROOM_K := [1.0, 1.35, 0.45]   # and per room; the hero no longer grows inside a dungeon
const CAST := [
	["hero", "THE GUTTERSAINT", "CANONISED BY MISTAKE. ARMED ON PURPOSE.", "hero_idle"],
	["thug", "GUTTERLING", "HUNGER WITH A NAILED CLUB", "thug_idle"],
	["gunner", "CHOIRMAN", "HE SINGS IN LEAD", "gunner_idle"],
	["brute", "THE TALLOWMAN", "MAKES CANDLES. DO NOT ASK FROM WHAT.", "brute_idle"],
	["boss", "THE SEXTON", "A DROWNED BISHOP WITH A BELL FOR A HEAD", "boss_idle"],
]
const SHOW := {"hero": ["slash1", "slash2", "slash3", "reap", "punch"], "thug": ["club"], "gunner": ["shoot"], "brute": ["slam", "charge"], "boss": ["sweep", "slam", "toll"]}

var state := St.TITLE
var depth := 1
var room_i := 0
var wave_i := 0
var wave_t := 0.0
var between := 0.0
var clock := 0.0
var aim := Vector3.ZERO
var paused := false
var wasd := false
var keys := true             # arrow keys, no mouse: the game aims, see _seek()
var prey: Foe = null         # what it is aiming at
var timers: Array = []
var bullets: Array = []
var stop_t := 0.0
var slow_t := 0.0
var last_us := 0
var res_i := 0
var pin := false               # true keeps the current world height
var pace_t := -5.0
var pace_bad := 0
var pace_n := 0
var pace_late := 0
var fixed_step := false     # staged captures: ignore the wall clock
var trauma := 0.0
var focus := Vector3.ZERO
var zoom := 1.0
var hold_t := 0.0
var hold_at := Vector3.ZERO
var tt := 0.0
var fade := 1.0
var fade_to := 0.0
var fade_cb := Callable()
var combo := 0
var combo_t := 0.0
var best := 0.0
var total := 0.0
var backs := 0.0
var kills := 0
var counters := 0
var staggers := 0            # boss only
var hits := 0                # times the hero was hurt
var flasks := 0              # flasks drunk
var rite_kills := 0          # foes that died to LAST RITES
var dodges := 0              # hits a dash carried the hero through
var mark := {}               # the counters above as they stood when this dungeon began
var dun_best := 0.0
var busy := false            # this press of the button already picked something up
var chest: Chest             # stands in the last room once the boss is dead
var post: ShaderMaterial      # vignette, hurt, flash, dark: a plain overlay
var shock: ColorRect          # colour split and ink: visible only while they run
var fl := 0.0
var fl_col := Color.WHITE
var hurt := 0.0
var dark := 0.0
var ink_t := 0.0
var splt := 0.0
var gal := 0
var gal_rig: Rig
var gal_t := 0.0
var bot = null
var env: Environment

func _ready() -> void:
	randomize()
	G.main = self
	G.foes = []
	# bots get a bag of their own and never touch the player's save
	G.bag = Bag.new("" if Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--bot")) else SAVE)
	Art.build()
	Art.bake(self)
	Ink.bake(self)
	Forge.bake(self)
	get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.012, 0.010, 0.020)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.46, 0.44, 0.60)
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 0.95
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.adjustment_enabled = true
	env.adjustment_color_correction = Art.grade_lut()
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	G.cam = Camera3D.new()
	G.cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	G.cam.size = VIEW
	G.cam.near = 1.0
	G.cam.far = 90.0
	add_child(G.cam)
	G.cam.make_current()
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2, 2)
	q.mesh = qm
	var om := ShaderMaterial.new()
	om.shader = load("res://shaders/outline.gdshader")
	om.render_priority = -100
	q.material_override = om
	q.extra_cull_margin = 16000
	q.position.z = -5
	G.cam.add_child(q)
	G.fx = Fx.new()
	add_child(G.fx)
	G.sfx = Sfx.new()
	add_child(G.sfx)
	for i in 3:
		var l := CanvasLayer.new()
		l.layer = i
		add_child(l)
		match i:
			0:
				var cr := ColorRect.new()
				cr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
				post = ShaderMaterial.new()
				post.shader = load("res://shaders/grade.gdshader")
				cr.material = post
				l.add_child(cr)
				shock = cr.duplicate()
				shock.material = ShaderMaterial.new()
				shock.material.shader = load("res://shaders/shock.gdshader")
				l.add_child(shock)
				l.move_child(shock, 0)
			1:
				G.nums = DamageNumbers.new()
				l.add_child(G.nums)
			2:
				G.hud = Hud.new()
				l.add_child(G.hud)
	get_window().size_changed.connect(_fit)
	_fit()
	var over := CanvasLayer.new()
	over.layer = 3
	add_child(over)
	G.spoils = Spoils.new()
	over.add_child(G.spoils)
	G.panel = CharPanel.new()
	over.add_child(G.panel)
	G.hero = Hero.new()
	add_child(G.hero)
	load_room(0)
	G.hero.position = Vector3(-1.3, 0, -4.3)
	G.hero.yaw = PI * 1.12
	last_us = Time.get_ticks_usec()
	controls(true, false)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bot"):
			controls(false, false)
			bot = load("res://tools/bot.gd").new()
			add_child(bot)
			break

## The 3D world renders at RES lines whatever the window size; the window only decides how sharp the UI is.
func _fit() -> void:
	get_viewport().scaling_3d_scale = clampf(RES[res_i] / maxf(get_window().size.y, 1), 0.25, 1.0)

## If fights keep missing 60 FPS, render the world one step smaller. It never steps back up, so it cannot flicker.
## The first seconds of a room don't count (the GPU is still clocking up), and one bad spell is not enough.
func _pace(rdt: float) -> void:
	if pin or fixed_step or state != St.PLAY or res_i >= RES.size() - 1 or DisplayServer.get_name() == "headless":
		pace_t = -5.0
		pace_bad = 0
		return
	pace_t += rdt
	if pace_t < 0:
		return
	pace_n += 1
	if rdt > 0.0215:
		pace_late += 1
	if pace_t >= 4.0:
		pace_bad = pace_bad + 1 if pace_late > pace_n * 0.10 else 0
		if pace_bad >= 2:
			res_i += 1
			pace_bad = 0
			_fit()
		pace_t = 0.0
		pace_n = 0
		pace_late = 0

# ------------------------------------------------------------------ rooms & flow
func load_room(i: int) -> void:
	room_i = i
	for e in G.foes:
		e.queue_free()
	G.foes.clear()
	for b in bullets:
		b[0].queue_free()
	bullets.clear()
	timers.clear()
	if G.bag.deliver() > 0:
		G.hud.toast("THE LOOT YOU LEFT IS IN YOUR BAG")
	if chest:
		chest.clear()
		chest.queue_free()
		chest = null
	G.fx.clear()
	if G.room:
		G.room.queue_free()
	var r: Dictionary = ROOMS[i]
	G.room = Room.new()
	add_child(G.room)
	G.room.build(r.theme, r.seed)
	G.fx.weather(r.theme == "chapel")
	env.ambient_light_color = Color(0.46, 0.44, 0.60) if r.theme == "street" else Color(0.46, 0.46, 0.62)
	G.hero.position = Vector3(1.5, 0, 1.5)
	G.hero.goal = G.hero.position
	G.hero.moving = false
	G.hero.yaw = PI * 0.25
	G.hero.rig.stop()
	G.hero.lock = 0
	focus = G.hero.position
	wave_i = 0
	between = 1.8
	pace_t = -5.0

func goto(cb: Callable) -> void:
	if fade_to < 1.0:
		fade_to = 1.0
		fade_cb = cb

func start_run() -> void:
	depth = G.bag.start
	total = 0
	backs = 0
	best = 0
	kills = 0
	counters = 0
	staggers = 0
	hits = 0
	flasks = 0
	rite_kills = 0
	dodges = 0
	clock = 0
	goto(func() -> void:
		var h := Hero.new()
		G.hero.queue_free()
		G.hero = h
		add_child(h)
		enter(0))

func enter(i: int) -> void:
	load_room(i)
	if i == 0:
		dun_best = 0
		for k in ["counters", "staggers", "hits", "flasks", "rite_kills", "dodges", "kills", "clock", "total", "backs"]:
			mark[k] = get(k)
	state = St.PLAY
	G.hud.announce(ROOMS[i].name, ROOMS[i].sub)
	G.sfx.play("bell", -8.0)

func power() -> float:
	return pow(GROW, depth - 1) * ROOM_K[room_i]

## How this dungeon was fought. Chase items ask about these; see Items.DEEDS.
func deeds() -> Dictionary:
	var d := {"best": dun_best, "time": clock - mark.get("clock", 0.0)}
	for k in ["counters", "staggers", "hits", "flasks", "rite_kills", "dodges", "kills"]:
		d[k] = get(k) - mark.get(k, 0)
	d.back_pct = (backs - mark.get("backs", 0.0)) / maxf(total - mark.get("total", 0.0), 1.0) * 100.0
	return d

func _spawn_wave() -> void:
	var w: Array = ROOMS[room_i].waves[wave_i]
	wave_i += 1
	for g in w:
		for i in g[1]:
			var a := randf() * TAU
			var p := Vector3(cos(a), 0, sin(a)) * randf_range(2.0, 7.0) - Vector3(1.5, 0, 1.5)
			if p.distance_to(G.hero.position) < 3.5:
				p = G.hero.position + (p - G.hero.position).normalized() * 4.5
			after(i * 0.10, spawn.bind(g[0], p))
	wave_t = 0

func spawn(k: String, p: Vector3) -> void:
	var e := Foe.new()
	add_child(e)
	e.setup(k, power(), 1.0 + (depth - 1) * 0.35)
	G.foes.append(e)
	if e.boss:
		p = Vector3(-2.5, 0, -2.5)
		e.yaw = PI * 1.25
		hold_t = 2.3
		hold_at = p
		G.hud.boss_intro("THE SEXTON", "BELLRINGER OF THE DROWNED PARISH")
		G.sfx.play("bell", 2.0)
		G.sfx.play("roar", 0.0)
		shake(0.7)
		G.fx.boom(p, 3.0)
	else:
		G.fx.fire(p + Vector3(0, 0.3, 0), Color(0.30, 0.05, 0.10), 4, 0.8, 0.5, 1.5)
		G.fx.ground(2, p, 0.9, Color(0.8, 0.06, 0.05), 0.6)
	e.position = G.room.push_out(p, e.radius)
	e.rotation.y = e.yaw

func killed(e: Foe) -> void:
	G.foes.erase(e)
	kills += 1
	if state == St.PLAY and G.foes.is_empty() and not e.boss and wave_i >= ROOMS[room_i].waves.size() and timers_quiet():
		slow(0.5)
		shake(0.3)

func timers_quiet() -> bool:
	return wave_t > 1.6

func boss_down(e: Foe) -> void:
	slow(1.4)
	ink(0.35)
	shake(1.0)
	flash(Color(1, 0.9, 0.75), 0.9)
	hold_t = 3.4
	hold_at = e.position
	G.sfx.play("bell", 3.0)
	for i in 12:
		after(0.2 + i * 0.13, func() -> void:
			var o := Fx.rdir() * 1.6
			if is_instance_valid(e):
				G.fx.boom(e.position + Vector3(o.x, 0, o.z), randf_range(1.2, 2.2))
				G.fx.gib(e.position + Vector3(o.x, 1.5 + absf(o.y), o.z), 1.0)
				G.sfx.play("boom", -4.0)
				shake(0.4))
	after(1.9, func() -> void:
		if is_instance_valid(e):
			G.fx.gib(e.chest(), 3.0)
			G.fx.boom(e.position, 5.0)
			e.queue_free()
		G.sfx.play("boom", 2.0)
		flash(Color(1, 0.6, 0.3), 0.8)
		shake(1.0))
	after(2.6, func() -> void:
		G.hud.announce("THE BELL IS SILENT", "SPOILS OF THE SEXTON")
		G.sfx.play("level", -2.0))
	G.bag.owe(G.bag.open_chest(depth, deeds())) # before the next depth unlocks
	G.bag.unlock(depth + 1)
	var at := e.position
	after(2.3, func() -> void: drop_chest(at))

func drop_chest(p: Vector3) -> void:
	p = Vector3(clampf(p.x, -5.0, 5.0), 0, clampf(p.z, -5.0, 5.0))
	if p.distance_to(G.flat(G.hero.position)) < 1.6: # not on anyone's head
		p += (p - G.flat(G.hero.position) + Vector3(0.01, 0, 0)).normalized() * 1.6
	chest = Chest.new()
	add_child(chest)
	chest.setup(p)

## On to the next room, or down a depth after the last one. A breather heals a little.
func advance() -> void:
	if fade_to > 0 or state != St.PLAY:
		return
	goto(func() -> void:
		var h: Hero = G.hero
		h.hp = minf(h.max_hp, h.hp + h.max_hp * 0.35)
		h.flasks = mini(3, h.flasks + 1)
		if room_i + 1 >= ROOMS.size():
			depth += 1
			enter(0)
		else:
			enter(room_i + 1))

func fallen() -> void:
	state = St.DEAD
	G.hud.end_t = 0
	slow(1.2)
	ink(0.5)
	G.sfx.play("bell", 0.0)

func gallery(on: bool) -> void:
	goto(func() -> void:
		if on:
			load_room(2)
			state = St.GALLERY
			G.hero.position = Vector3(0, -50, 0)
			G.hero.visible = false
			_show(0)
		else:
			gal_rig.queue_free()
			state = St.TITLE
			G.hero.visible = true
			load_room(0)
			G.hero.position = Vector3(-1.3, 0, -4.3)
			G.hero.yaw = PI * 1.12)

func _show(i: int) -> void:
	gal = posmod(i, CAST.size())
	if gal_rig and is_instance_valid(gal_rig):
		gal_rig.queue_free()
	var c: Array = CAST[gal]
	gal_rig = Rig.new()
	add_child(gal_rig)
	gal_rig.setup(Art.hero() if c[0] == "hero" else Art.foe(c[0]), c[3])
	gal_rig.scale = Vector3.ONE * (1.75 if c[0] == "boss" else 1.0)
	gal_t = -1.4
	gal_rig.rotation.y = PI * 1.25 - 0.5
	G.fx.ring(Vector3.ZERO, Color(1.1, 0.4, 0.08), 3.0, 0.5)
	G.sfx.play("clang", -8.0)

# ------------------------------------------------------------------ feel
func after(t: float, f: Callable) -> void:
	timers.append([t, f, f.get_object_id()])

func hitstop(d: float) -> void:
	stop_t = maxf(stop_t, d)

func slow(d: float) -> void:
	slow_t = maxf(slow_t, d)

func shake(a: float) -> void:
	trauma = clampf(maxf(trauma, a), 0, 1)

func flash(c: Color, a: float) -> void:
	fl_col = c
	fl = maxf(fl, a)

func ink(d: float) -> void:
	ink_t = d

func split(a: float) -> void:
	splt = maxf(splt, a)

func tally(a: float, back: bool) -> void:
	combo += 1
	combo_t = 2.2
	total += a
	best = maxf(best, a)
	dun_best = maxf(dun_best, a)
	if back:
		backs += a

## Only a few small fry may swing at once; keeps hordes readable.
func token() -> bool:
	var n := 0
	for e in G.foes:
		if e.act != "" and not e.big:
			n += 1
	return n < 3 + depth

func shoot(p: Vector3, v: Vector3, d: float) -> void:
	var m := MeshInstance3D.new()
	var k := Kit.new()
	k.mat(Color(1, 0.75, 0.3), 0, 0.3, 1.0).blob(Vector3.ZERO, Vector3(0.13, 0.13, 0.22), 7, 5)
	m.mesh = Art._once("bullet", func() -> Mesh: return k.mesh(Art.toon))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.position = p
	m.rotation.y = G.yaw_of(v)
	bullets.append([m, v, d, 2.2])

# ------------------------------------------------------------------ input
func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed:
		match state:
			St.TITLE:
				if ev.button_index == MOUSE_BUTTON_LEFT:
					if G.hud.gal_btn.has_point(ev.position):
						gallery(true)
					else:
						start_run()
			St.GALLERY:
				_show(gal + (1 if ev.button_index == MOUSE_BUTTON_LEFT else -1))
	elif ev is InputEventKey and ev.pressed and (not ev.echo or G.panel.open and ev.physical_keycode in CharPanel.ARROWS):
		_key(ev.physical_keycode)

func _key(k: int) -> void:
	if k == KEY_M:
		G.sfx.toggle()
	if k == KEY_F11:
		var w := get_window()
		w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
	if G.panel.open:
		if k in [KEY_I, KEY_C, KEY_ESCAPE]:
			G.panel.close()
		elif keys:
			G.panel.key(k)
		return
	if k in [KEY_I, KEY_C] and state in [St.TITLE, St.PLAY, St.DEAD] and not paused and fade_to == 0:
		G.panel.show_up()
		return
	match state:
		St.TITLE:
			if k in [KEY_ENTER, KEY_SPACE]:
				start_run()
			elif k == KEY_G:
				gallery(true)
			elif k == KEY_TAB:
				next_controls()
		St.GALLERY:
			if k in [KEY_RIGHT, KEY_D, KEY_SPACE]:
				_show(gal + 1)
			elif k in [KEY_LEFT, KEY_A]:
				_show(gal - 1)
			elif k in [KEY_ESCAPE, KEY_ENTER, KEY_G]:
				gallery(false)
		St.DEAD:
			if k in [KEY_ENTER, KEY_SPACE] and G.hud.end_t > 1.2:
				start_run()
		St.PLAY:
			if k == KEY_ESCAPE:
				paused = not paused
			if paused:
				return
			if k == KEY_TAB:
				next_controls()
			var map := {KEY_Q: "Q", KEY_W: "W", KEY_E: "E", KEY_R: "R", KEY_V: "V"}
			if wasd:
				map = {KEY_1: "Q", KEY_2: "W", KEY_3: "E", KEY_4: "R", KEY_V: "V"}
			if map.has(k):
				G.hero.cast(map[k], aim)
			elif k == KEY_SPACE or keys and k == KEY_D: # many keyboards drop SPACE while two arrows are held
				G.hero.dash(dash_to())
			elif k == KEY_F:
				G.hero.flask()
			elif (k == KEY_G or keys and k == KEY_ENTER) and chest:
				chest.nearest()

## Arrow keys, then mouse, then WASD and mouse.
func next_controls() -> void:
	controls(wasd, not wasd and not keys)
	G.hud.toast("ARROWS MOVE, A ATTACKS, SKILLS ON Q W E R" if keys else ("WASD MOVE, SKILLS ON 1 2 3 4" if wasd else "MOUSE MOVE, SKILLS ON Q W E R"))

func controls(arrows: bool, letters: bool) -> void:
	keys = arrows
	wasd = letters
	prey = null
	G.hero.wish = Vector3.ZERO
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if keys else Input.MOUSE_MODE_VISIBLE

func dash_to() -> Vector3:
	if (wasd or keys) and G.hero.wish != Vector3.ZERO:
		return G.hero.position + G.hero.wish * 5
	return G.hero.position + G.hero.fwd() * 5 if keys else aim

## Where a spinning hero drifts: the arrows steer him, otherwise he follows the aim.
func drift_to() -> Vector3:
	return dash_to() if keys and G.hero.wish != Vector3.ZERO else aim

## With no pointer, aim at the foe he is heading for or facing. It stays on one foe until another is clearly better.
func _seek() -> Vector3:
	var h := G.flat(G.hero.position)
	var held: bool = G.hero.wish != Vector3.ZERO
	var d: Vector3 = G.hero.wish if held else G.hero.fwd()
	var least := INF
	var found: Foe = null
	for e: Foe in G.foes:
		var v := G.flat(e.position) - h
		var far := v.length() - e.radius
		if e.dead or e.spawn_t > 0 or far > SIGHT:
			continue
		var s := far + (1.0 - v.normalized().dot(d)) * (4.0 if held else 1.5) - (0.8 if e == prey else 0.0)
		if s < least:
			least = s
			found = e
	prey = found
	return G.flat(found.position) if found else h + d * 4.0

## Directions on the screen, turned to match the camera.
func _steer(l: Key, r: Key, u: Key, d: Key) -> Vector3:
	var x := float(Input.is_physical_key_pressed(r)) - float(Input.is_physical_key_pressed(l))
	var y := float(Input.is_physical_key_pressed(u)) - float(Input.is_physical_key_pressed(d))
	return (Vector3(1, 0, -1) * x + Vector3(-1, 0, -1) * y).normalized()

func ground_at(m: Vector2) -> Vector3:
	var o := G.cam.project_ray_origin(m)
	var d := G.cam.project_ray_normal(m)
	return o + d * (-o.y / d.y)

func _held() -> void:
	if bot:
		return
	if keys:
		G.hero.wish = _steer(KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN)
		aim = _seek()
		if chest and chest.want and G.hero.wish.dot(chest.want.position - G.hero.position) < 0: # walking away calls the errand off
			G.hero.moving = false
			chest.want = null
		if Input.is_physical_key_pressed(KEY_A):
			G.hero.attack(aim)
		return
	aim = ground_at(get_viewport().get_mouse_position())
	if wasd:
		G.hero.wish = _steer(KEY_A, KEY_D, KEY_W, KEY_S)
	elif Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		G.hero.move_to(aim)
		if chest:
			chest.want = null
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		busy = false
	elif not busy:
		busy = chest != null and chest.click(aim, get_viewport().get_mouse_position())
		if not busy:
			G.hero.attack(aim)

# ------------------------------------------------------------------ frame
func _process(dt: float) -> void:
	var us := Time.get_ticks_usec()
	var rdt := minf((us - last_us) * 1e-6, 0.1)
	last_us = us
	if fixed_step or DisplayServer.get_name() == "headless":
		rdt = dt / maxf(Engine.time_scale, 0.01)
	_pace(rdt)
	stop_t = maxf(0, stop_t - rdt)
	slow_t = maxf(0, slow_t - rdt)
	var ts := 1.0
	if paused or G.panel.open:
		ts = 0.0
	elif stop_t > 0:
		ts = 0.04
	elif slow_t > 0:
		ts = 0.32
	Engine.time_scale = ts
	tt += rdt
	var due := []
	for i in range(timers.size() - 1, -1, -1):
		timers[i][0] -= dt
		if timers[i][0] <= 0:
			due.push_front(timers[i])
			timers.remove_at(i)
	for d: Array in due: # ask for the owner by id: is_valid() reads the memory of a deleted owner, which may hold something else by now
		if is_instance_id_valid(d[2]):
			d[1].call()
	combo_t -= dt
	if combo_t <= 0:
		combo = 0
	_bullets(dt)
	if fade != fade_to:
		fade = move_toward(fade, fade_to, rdt * 3.0)
		if fade >= 1.0 and fade_cb.is_valid():
			var cb := fade_cb
			fade_cb = Callable()
			cb.call()
			fade_to = 0.0
	match state:
		St.PLAY:
			clock += dt
			wave_t += dt
			if not paused and not G.panel.open:
				_held()
			if G.foes.is_empty() and timers_quiet():
				between -= dt
				if between <= 0:
					if wave_i < ROOMS[room_i].waves.size():
						between = 1.1
						_spawn_wave()
					elif ROOMS[room_i].theme != "chapel":
						advance()
		St.GALLERY:
			gal_t += dt
			gal_rig.rotation.y += dt * 0.38
			if gal_t > 0 and not gal_rig.busy():
				var l: Array = SHOW[CAST[gal][0]]
				gal_rig.play(l[int(gal_t * 7.0) % l.size()], 0.8)
				gal_t = -1.6
			gal_rig.update(dt, 0)
	_camera(rdt)
	fl = move_toward(fl, 0, rdt * 4.0)
	hurt = move_toward(hurt, 0, rdt * 2.2)
	splt = move_toward(splt, 0, rdt * 3.5)
	dark = move_toward(dark, 0, rdt * 0.9)
	ink_t = maxf(0, ink_t - rdt)
	post.set_shader_parameter("flash", Color(fl_col, fl if fl > 0.15 else 0.0))
	post.set_shader_parameter("hurt", maxf(hurt, 0.4 if G.hero.hp < G.hero.max_hp * 0.25 and state == St.PLAY else 0.0))
	shock.visible = splt > 0.02 or ink_t > 0
	if shock.visible:
		shock.material.set_shader_parameter("split", splt)
		shock.material.set_shader_parameter("ink", 1.0 if ink_t > 0 else 0.0)
	post.set_shader_parameter("dark", maxf(maxf(dark * 0.7, 0.75 if paused or G.panel.open else 0.0), 0.6 if state == St.DEAD else 0.0))

func _bullets(dt: float) -> void:
	for i in range(bullets.size() - 1, -1, -1):
		var b: Array = bullets[i]
		b[3] -= dt
		b[0].position += b[1] * dt
		var gone: bool = b[3] <= 0
		if G.flat(b[0].position - G.hero.position).length() < 0.5 and not G.hero.dead:
			gone = G.hero.wound(b[2], b[0].position - b[1]) or gone
		if gone:
			G.fx.star(b[0].position, Color(1.2, 0.6, 0.1), 0.5)
			b[0].queue_free()
			bullets.remove_at(i)

func _camera(rdt: float) -> void:
	trauma = maxf(0, trauma - rdt * 2.3)
	hold_t = maxf(0, hold_t - rdt)
	var want := focus
	var z := 1.0
	match state:
		St.TITLE:
			want = Vector3(-3.6 + sin(tt * 0.2) * 0.25, 0, -4.4 + cos(tt * 0.17) * 0.25)
			z = 0.67
		St.GALLERY:
			want = Vector3(0, 0, 0)
			z = 0.69 if gal == 4 else 0.39
		_:
			want = G.hero.position + (aim - G.hero.position).limit_length(8) * 0.14
			if hold_t > 0:
				want = hold_at
				z = 0.76
			for e in G.foes:
				if e.boss:
					want = want.lerp(e.position + Vector3(-0.9, 0, -0.9), 0.45)
					z = 1.20 if hold_t <= 0 else 0.76
			want = Vector3(clampf(want.x, -6.4, 5.8), 0, clampf(want.z, -6.4, 5.8))
			# never let the hero sink behind the skill bar, even in the front corner
			var low: float = (G.hero.position.x + G.hero.position.z - want.x - want.z) * 0.5 - 0.25 * VIEW * z / (sqrt(2.0) * sin(deg_to_rad(PITCH)))
			if hold_t <= 0 and low > 0:
				want += Vector3(low, 0, low)
	focus = focus.lerp(want, 1.0 - exp(-rdt * 5.5))
	zoom = lerpf(zoom, z, 1.0 - exp(-rdt * 3.5))
	if absf(zoom - z) < 0.003:
		zoom = z
	G.cam.size = VIEW * zoom
	var s := trauma * trauma
	var px: float = G.cam.size / RES[res_i]
	var sh: float = 9.0 * RES[res_i] / 360.0 * s
	var at := focus + Vector3(0, 0.35 if state != St.GALLERY else (1.8 if gal == 4 else 0.75), 0)
	var el := deg_to_rad(PITCH_LOW if state in [St.TITLE, St.GALLERY] else PITCH)
	G.cam.basis = Basis.looking_at(-Vector3(cos(el) * sqrt(0.5), sin(el), cos(el) * sqrt(0.5)), Vector3.UP)
	# snap to whole texels so static art never shimmers
	var b := G.cam.basis
	var x := roundf(at.dot(b.x) / px + sin(tt * 71.0) * sh) * px
	var y := roundf(at.dot(b.y) / px + sin(tt * 57.0 + 1.7) * sh) * px
	G.cam.position = b.x * x + b.y * y + b.z * (at.dot(b.z) + 34.0)

func _exit_tree() -> void:
	Engine.time_scale = 1.0
	G.bag = null
