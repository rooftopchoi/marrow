extends Node3D
enum St {TITLE, PLAY, PICK, DEAD, WIN, GALLERY, TALE}   # PICK is unused; the numbers are read elsewhere. TALE: the opening
const PITCH := 48.0          # camera elevation in play; portraits (title, gallery) sit lower
const PITCH_LOW := 42.0
const PITCH_TITLE := 9.0     # the title looks along the ground at the horizon
const RES := [720.0, 648.0, 576.0] # heights the 3D world may render at; the UI always draws at window resolution
const VIEW := 15.4           # metres of height on screen at zoom 1
## Each room: name, subtitle, theme, seed, waves of [kind, count]. door: where the hero comes in, if not the usual place
const ROOMS := [
	{name = "RIB STREET", sub = "I. MIND THE THIRD RIB", theme = "street", seed = 0, waves = [[["thug", 7]], [["thug", 8], ["gunner", 3]], [["thug", 8], ["gunner", 2], ["brute", 1]]]},
	{name = "MOLAR SQUARE", sub = "II. MARKET DAY, EVERY DAY, STILL", theme = "square", seed = 1, waves = [[["thug", 10], ["gunner", 3]], [["brute", 2], ["thug", 6]], [["thug", 12], ["gunner", 4], ["brute", 1]]]},
	{name = "THE JAW", sub = "III. IT IS NOT CLOSED FOR THE NIGHT", theme = "jaw", seed = 2, waves = [[["boss", 1]]]},
	{name = "THE GULLET", sub = "IV. EVERYTHING IT EVER SWALLOWED", theme = "gullet", seed = 3, waves = [[["clot", 6], ["thug", 5]], [["clot", 5], ["thug", 5], ["gunner", 4]], [["clot", 7], ["gunner", 2], ["brute", 2]]]},
	{name = "THE FOURTH CHAMBER", sub = "V. SOMETHING IS STILL GOING IN HERE", theme = "heart", seed = 4, door = Vector3(5.2, 0, 5.2), waves = [[["heart", 1]]]},
	{name = "HOLLOW TOOTH", sub = "THE LAST TOWN WITH ITS LIGHTS ON", theme = "town", seed = 5, door = Vector3(-0.6, 0, -0.6), waves = []},
]
const LEVELS := [0, 3]       # the rooms a level begins in. Each level ends in a boss and a chest, and counts its own deeds
const LAST := 4              # the last room of the last level
const TOWN := 5              # where both levels lead. The way down from there is for the player to choose: Town, Delve. With gear there is no town
## Boss: name, what is said when it appears, what is said when it is gone
const BOSS := {
	"boss": ["THE LEFT HAND", "IT HAS BEEN FEELING AROUND FOR YOU", "THE HAND HAS LET GO"],
	"heart": ["THE HEART", "NOBODY HAS TOLD IT", "SOMEBODY TOLD IT"],
}
const RAR := Items.RAR       # hud reads this
const SAVE := "user://save.json"
const PURSE := "user://purse.json"   # the same file without gear: gold, materials and how good the hammer is
const KEYS := "user://keys.json"
const BONES := "user://tree.json"
const GROW := 1.8            # enemy health per depth
const ROOM_K := [1.0, 1.35, 0.45, 1.45, 0.45, 1.0]   # and per room; the hero no longer grows inside a dungeon
const CAST := [
	["hero", "THE GRAVEDIGGER", "PAID BY THE HOLE. THIS ONE IS FOR A GOD.", "hero_idle"],
	["thug", "CANDLE-HEAD", "STAYED FOR THE VIGIL. STILL HERE.", "thug_idle"],
	["gunner", "THE BELLOWS NUN", "HER CROSSBOW USED TO BREATHE", "gunner_idle"],
	["brute", "THE MOLAR", "PULLED ITSELF OUT. HOLDS A GRUDGE.", "brute_idle"],
	["boss", "THE LEFT HAND", "NOBODY HAS FOUND THE RIGHT ONE", "boss_idle"],
	["clot", "THE CLOT", "IT ONLY WANTS TO GO HOME", "idle"],
	["heart", "THE HEART", "IT NEVER STOPPED. NOBODY LIKED TO SAY", "idle"],
]
const SHOW := {"hero": ["slash1", "slash2", "slash3", "reap", "punch"], "thug": ["club"], "gunner": ["shoot"], "brute": ["slam", "charge"], "boss": ["sweep", "slam", "toll"], "clot": ["burst"], "heart": ["swell", "cough"]}

var state := St.TITLE
var depth := 1                # with gear: how deep. Without it stays at 1, and this counts:
var mythic := 0              # how much harder he wanted it, from the way down in town to the Heart
var won := false             # the boss is down: nothing hurts him any more
var town: Town = null        # the people and the doors of the town, while he is there
var room_i := 0
var wave_i := 0
var wave_t := 0.0
var between := 0.0
var clock := 0.0
var aim := Vector3.ZERO
var paused := false
var over: Foe = null         # the foe under the pointer
var prey: Foe = null         # the foe that was clicked: he walks up to it and swings
var hold := ""               # what the walking button has been doing since it went down: "", "walk", "hunt" or "done"
var swings := false          # the other button went down to swing, not to pick something up
var waits := false           # that button is still down, but he was sent somewhere: he goes on swinging once he is there
var press := Vector2.ZERO    # where on the screen the walking button went down
var tale: Tale = null        # the opening, while it plays
var lesson: Lesson = null    # outside, on the dummy; nothing comes until it is over
var first := 0               # the room a new game begins in; --room=N without --bot, for trying things out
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
var chest: Chest             # stands where the boss did
var post: ShaderMaterial      # hurt, flash, dark: a plain overlay
var shock: ColorRect          # colours out of register, and three inks for Last Rites: visible only while they run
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
	var alone := Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--bot"))
	G.gear = Array(OS.get_cmdline_user_args()).any(func(a): return a.get_slice("=", 0) in ["--items", "--rules", "--ui", "--form", "--chest", "--panel", "--gear", "--wear"])
	G.bag = Bag.new("" if alone else (SAVE if G.gear else PURSE))
	Keys.start("" if alone else KEYS)
	Bones.start("" if alone else BONES)
	Art.build()
	Ink.bake(self)
	get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Pal.INK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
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
	q.material_override = Art.pen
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
	G.tree = TeethScreen.new()
	over.add_child(G.tree)
	G.form = Form.new()
	over.add_child(G.form)
	G.shop = Shop.new()
	over.add_child(G.shop)
	G.delve = Delve.new()
	over.add_child(G.delve)
	G.binds = KeyScreen.new()
	over.add_child(G.binds)
	G.hero = Hero.new()
	add_child(G.hero)
	load_room(0, "title")
	G.hero.position = Room.at(1.5, -3.6)
	G.hero.yaw = PI * 0.35
	focus = Room.at(0, 0, 3.35)
	zoom = 9.0 / VIEW
	last_us = Time.get_ticks_usec()
	if OS.has_feature("web"):
		G.fx.warm()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--room="):
			first = clampi(a.get_slice("=", 1).to_int(), 0, ROOMS.size() - 1)
		if a.begins_with("--mythic="):
			mythic = maxi(0, a.get_slice("=", 1).to_int())
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bot"):
			first = 0 # the bot goes there by itself
			bot = load("res://tools/bot.gd").new()
			add_child(bot)
			break

## The 3D world renders at RES lines whatever the window size; the window only decides how sharp the UI is.
## In a browser the page keeps the whole picture that small, words and all, and stretches it: the engine's own scaling costs half the frames there.
func _fit() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.get_interface("window").marrow_lines(int(RES[res_i]))
		return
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
func load_room(i: int, instead := "") -> void: # instead: "title" or "yard", with room i behind it only in name
	room_i = i
	for e in G.foes:
		e.queue_free()
	G.foes.clear()
	for b in bullets:
		b[0].queue_free()
	bullets.clear()
	timers.clear()
	prey = null
	over = null
	if hold != "":
		hold = "done"
	won = false
	if town:
		town.queue_free()
		town = null
	var had: int = G.bag.stone
	if G.bag.deliver() > 0:
		G.hud.toast("WHAT YOU LEFT IS IN YOUR BAG" if G.gear else ("WHAT YOU LEFT CAME ALONG" if G.bag.stone == had else "WHAT YOU LEFT CAME ALONG, AND A MYTHIC STONE WITH IT"))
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
	G.room.build(r.theme if instead == "" else instead, r.seed)
	G.hero.position = r.get("door", Vector3(1.5, 0, 1.5))
	G.hero.goal = G.hero.position
	G.hero.moving = false
	G.hero.forget()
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

## The room the present level began in.
func level() -> int:
	return LEVELS.filter(func(l): return l <= room_i).max()

## Where the pointer is. A bot that plays in a window has one of its own, so that it leaves the real one alone.
var bots := Vector2.INF
func pointer() -> Vector2:
	return get_viewport().get_mouse_position() if bots == Vector2.INF else bots

## Where he is, for the corner of the screen.
func place() -> String:
	return Lesson.PLACE[0] if lesson else ROOMS[room_i].name

## ENTER GAME: the opening, then the lesson, then the street. Whoever has been to town begins there, unless he asks for the opening `again`.
## --room=N goes straight to that room.
func begin(again := false) -> void:
	hold = "done"
	if first > 0 or G.bag.home and not again and not G.gear:
		start_run(first if first > 0 else TOWN)
		return
	goto(func() -> void:
		G.hero.visible = false
		state = St.TALE
		tale = Tale.new()
		add_child(tale))

## Nothing has been done yet.
func _fresh() -> void:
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

## at: which room to begin in. Whoever falls on a lower level goes back to the top of that level, at the same depth.
## school: first the lesson, outside. It ends by calling this again.
func start_run(at := 0, same_depth := false, school := false) -> void:
	if not same_depth:
		depth = G.bag.start
	goto(func() -> void:
		_fresh()
		if tale:
			tale.queue_free()
			tale = null
		if lesson:
			lesson.queue_free()
			lesson = null
		var h := Hero.new()
		G.hero.queue_free()
		G.hero = h
		add_child(h)
		if not school:
			enter(at)
			return
		load_room(at, "yard")
		state = St.PLAY
		lesson = Lesson.new()
		G.hud.add_child(lesson)
		G.hud.announce(Lesson.PLACE[0], Lesson.PLACE[1])
		G.sfx.play("bell", -8.0))

func enter(i: int) -> void:
	if i < LEVELS[-1] or i == TOWN:
		mythic = 0
	load_room(i)
	if i == TOWN:
		_arrive()
	if i in LEVELS or mark.is_empty():
		_mark()
	state = St.PLAY
	G.hud.announce(ROOMS[i].name, ROOMS[i].sub)
	G.sfx.play("bell", -8.0)

## Home: whole again, bottles full, and nothing that comes for him.
func _arrive() -> void:
	G.bag.surface()
	var h: Hero = G.hero
	h.hp = h.max_hp
	h.flasks = 3
	h.dashes = h.dash_max
	town = Town.new()
	add_child(town)

## From town to the heart, at this mythic level.
func dive(lv: int) -> void:
	if fade_to > 0 or state != St.PLAY:
		return
	G.bag.dive(lv)
	goto(func() -> void:
		_fresh()
		mythic = G.bag.level
		enter(LEVELS[-1]))

## What a level is measured from.
func _mark() -> void:
	dun_best = 0
	for k in ["counters", "staggers", "hits", "flasks", "rite_kills", "dodges", "kills", "clock", "total", "backs"]:
		mark[k] = get(k)

func power() -> float:
	return pow(GROW, depth - 1) * ROOM_K[room_i] * Items.harder(mythic)[0]

## How this level was fought. Chase items ask about these; see Items.DEEDS.
func deeds() -> Dictionary:
	var d := {"best": dun_best, "time": clock - mark.get("clock", 0.0)}
	for k in ["counters", "staggers", "hits", "flasks", "rite_kills", "dodges", "kills"]:
		d[k] = get(k) - mark.get(k, 0)
	d.back_pct = (backs - mark.get("backs", 0.0)) / maxf(total - mark.get("total", 0.0), 1.0) * 100.0
	return d

## A room with a boss is left through the chest, not by itself.
func has_boss() -> bool:
	var w: Array = ROOMS[room_i].waves
	return w.size() > 0 and BOSS.has(w[-1][0][0])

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
	var e: Foe = Heart.new() if k == "heart" else (Dummy.new() if k == "dummy" else Foe.new())
	add_child(e)
	e.setup(k, power(), (1.0 + (depth - 1) * 0.35) * Items.harder(mythic)[1])
	G.foes.append(e)
	if e.boss:
		p = Heart.SEAT if k == "heart" else Vector3(-2.5, 0, -2.5)
		e.yaw = PI * 1.25
		hold_t = 2.3
		hold_at = p
		G.hud.boss_intro(BOSS[k][0], BOSS[k][1])
		G.sfx.play("bell", 2.0)
		G.sfx.play("roar", 0.0)
		shake(0.7)
		G.fx.boom(p, 3.0)
	else:
		G.fx.puffs(p + Vector3(0, 0.3, 0), Pal.INK, 4, 0.8, 0.5, 1.5)
		G.fx.ground(2, p, 0.9, Pal.BONE, 0.6)
	e.position = G.room.push_out(p, e.radius) if not e.rooted else p
	e.rotation.y = e.yaw
	e.settle()

func killed(e: Foe) -> void:
	G.foes.erase(e)
	if prey == e:
		prey = null
	if over == e:
		over = null
	kills += 1
	if state == St.PLAY and G.foes.is_empty() and not e.boss and wave_i >= ROOMS[room_i].waves.size() and timers_quiet():
		slow(0.5)
		shake(0.3)

func timers_quiet() -> bool:
	return wave_t > 1.6

func boss_down(e: Foe) -> void:
	var farewell: String = BOSS[e.kind][2]
	won = true
	slow(1.4)
	ink(0.35)
	shake(1.0)
	flash(Pal.CREAM, 0.9)
	hold_t = 3.4
	hold_at = e.position
	G.sfx.play("bell", 3.0)
	for i in 12:
		after(0.2 + i * 0.13, func() -> void:
			var o := Fx.rdir() * 1.6
			if is_instance_valid(e):
				G.fx.boom(e.position + Vector3(o.x, 0, o.z), randf_range(1.2, 2.2))
				G.fx.shatter(e.position + Vector3(o.x, 1.5 + absf(o.y), o.z), 1.0)
				G.sfx.play("boom", -4.0)
				shake(0.4))
	after(1.9, func() -> void:
		if is_instance_valid(e):
			G.fx.shatter(e.chest(), 3.0)
			G.fx.boom(e.position, 5.0)
			e.queue_free()
		G.sfx.play("boom", 2.0)
		flash(Pal.CREAM, 0.8)
		shake(1.0))
	after(2.6, func() -> void:
		G.hud.announce("LAID TO REST", farewell)
		G.sfx.play("level", -2.0))
	var at := e.position
	if G.gear:
		G.bag.owe(G.bag.open_chest(depth, deeds())) # before the next depth unlocks
		if room_i == LAST:
			G.bag.unlock(depth + 1)
	else:
		G.bag.pay(mythic, e.kind == "heart")
	after(2.3, func() -> void: drop_chest(at))

func drop_chest(p: Vector3) -> void:
	p = Vector3(clampf(p.x, -5.0, 5.0), 0, clampf(p.z, -5.0, 5.0))
	if p.distance_to(G.flat(G.hero.position)) < 1.6: # not on anyone's head
		p += (p - G.flat(G.hero.position) + Vector3(0.01, 0, 0)).normalized() * 1.6
	chest = Chest.new()
	add_child(chest)
	chest.setup(p)

## Where the way out of this room leads: [what to call it, what is there].
func below() -> Array:
	var to := onward()
	if to == TOWN:
		return ["BACK TO TOWN" if G.bag.home else "INTO TOWN", ROOMS[TOWN].name]
	return ["GO DOWN", ROOMS[to].name] if to > 0 else ["DESCEND", "DEPTH %d" % (depth + 1)]

## The room behind that way out. A boss has the town behind it; with gear there is no town, and after the last room it starts over, a depth deeper.
func onward() -> int:
	return TOWN if not G.gear and has_boss() else (room_i + 1) % (LAST + 1)

## Where whoever fell gets up again. The chest he was after stays where it is.
func back() -> int:
	return level() if G.gear or room_i < LEVELS[-1] else TOWN

## On to the next room. A breather heals a little.
func advance() -> void:
	if fade_to > 0 or state != St.PLAY:
		return
	goto(func() -> void:
		var h: Hero = G.hero
		h.hp = minf(h.max_hp, h.hp + h.max_hp * 0.35)
		h.refill()
		depth += int(G.gear and room_i == LAST) # they only grow as long as he can
		enter(onward()))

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
			G.room.flood()
			state = St.GALLERY
			G.hero.position = Vector3(0, -50, 0)
			G.hero.visible = false
			_show(0)
		else:
			gal_rig.queue_free()
			state = St.TITLE
			G.hero.visible = true
			load_room(0, "title")
			G.hero.position = Room.at(1.5, -3.6)
			G.hero.yaw = PI * 0.35)

func _show(i: int) -> void:
	gal = posmod(i, CAST.size())
	if gal_rig and is_instance_valid(gal_rig):
		gal_rig.queue_free()
	var c: Array = CAST[gal]
	gal_rig = Art.rig(c[0])
	add_child(gal_rig)
	gal_rig.setup(Art.hero() if c[0] == "hero" else Art.foe(c[0]), c[3])
	gal_rig.scale = Vector3.ONE * (1.75 if c[0] == "boss" else 1.0) * Rig.size(c[0]) * (1.5 if c[0] == "clot" else 1.0)
	gal_t = -1.4
	gal_rig.rotation.y = PI * 1.25 - 0.5
	G.fx.ring(Vector3.ZERO, Pal.HOT, 3.0, 0.5)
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
	return n < 3 + depth + mythic / 3

func shoot(p: Vector3, v: Vector3, d: float) -> void:
	var m := MeshInstance3D.new()
	var k := Kit.new()
	k.mat(Pal.RED, 0, 1, 1.0).horn(Vector3(0, 0, -0.10), Vector3(0, 0, -0.25), Vector3(0, 0, -0.42), 0.13, 8, 2) # a tooth, thrown hard
	k.mat(Pal.CREAM, 0, 1, 1.0).horn(Vector3(0, 0, -0.10), Vector3(0, 0, 0.18), Vector3(0, 0, 0.44), 0.13, 8, 3)
	m.mesh = Art._once("bullet", func() -> Mesh: return k.mesh(Art.toon))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.position = p
	m.rotation.y = G.yaw_of(v)
	bullets.append([m, v, d, 2.2])

# ------------------------------------------------------------------ input
func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed:
		var a := Keys.act(ev)
		if a in ["bag", "form", "mute", "full"] and (state == St.PLAY and not paused or ev.button_index > MOUSE_BUTTON_RIGHT): # these work anywhere, but not in place of a click on a button
			_key(0, a)
			return
		match state:
			St.TITLE:
				if ev.button_index == MOUSE_BUTTON_LEFT and fade_to == 0:
					match G.hud.button_at(ev.position):
						"enter": begin()
						"again": begin(true)
						"keys": G.binds.show_up()
						"who": gallery(true)
			St.TALE:
				tale.skip()
			St.GALLERY:
				_show(gal + (1 if ev.button_index == MOUSE_BUTTON_LEFT else -1))
			St.DEAD:
				if ev.button_index == MOUSE_BUTTON_LEFT and G.hud.end_t > 1.2 and fade_to == 0:
					hold = "done"
					start_run(back(), back() > 0)
			St.PLAY:
				if paused:
					if ev.button_index == MOUSE_BUTTON_LEFT:
						match G.hud.button_at(ev.position):
							"on": paused = false
							"keys": G.binds.show_up()
							"tree": G.tree.show_up()
					return
				if fade_to != 0:
					return
				if lesson and lesson.click(ev.position):
					return
				if ev.button_index == MOUSE_BUTTON_LEFT and G.hud.badge.has_point(ev.position):
					G.tree.show_up()
					return
				if ev.button_index == MOUSE_BUTTON_LEFT and G.hud.badge2.has_point(ev.position):
					G.form.show_up()
					return
				_act(a, ev.position)
	elif ev is InputEventKey and ev.pressed and not ev.echo:
		_key(ev.physical_keycode, Keys.act(ev))

## One of the player's keys or buttons went down in the middle of a game. Letting go of one is noticed in _held().
func _act(a: String, p: Vector2) -> void:
	if lesson and lesson.gone:
		return
	if (a in Keys.SKILLS or a == "dash") and hold == "": # a single click on a foe is forgotten; a held one is not
		prey = null
	match a:
		"go":
			order(p)
		"swing":
			aim = ground_at(p)
			swings = not (chest and chest.click(aim, p) or town and town.click(p)) # loot does not mind which button, and neither do people
			waits = false
			if swings:
				prey = null
				G.hero.attack(aim)
		"dash":
			G.hero.dash(aim)
		"1", "2", "3":
			G.hero.flask(a.to_int() - 1)
		"loot":
			if chest:
				prey = null
				chest.nearest()
			elif town:
				town.nearest()
		_:
			if a in Keys.SKILLS:
				G.hero.cast(a, aim)

func _key(k: int, a: String) -> void:
	if state == St.TALE:
		if not a in ["mute", "full"]:
			tale.skip()
	if a == "mute":
		G.sfx.toggle()
	if a == "full":
		var w := get_window()
		w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
	for s: Control in [G.shop, G.delve]:
		if s.open:
			s.key(k, a)
			return
	if G.form.open: # in front of the character panel, if that is open as well
		G.form.key(k, a)
		return
	if G.busy():
		var top: Control = G.panel if G.panel.open else G.tree
		if k == KEY_ESCAPE or a == "bag":
			top.close()
		return
	if a == "form" and G.hud.knows_form() and not paused and fade_to == 0:
		G.form.show_up()
		return
	if a == "bag" and state in [St.TITLE, St.PLAY, St.DEAD] and not paused and fade_to == 0:
		(G.panel if G.gear else G.tree).show_up()
		return
	match state:
		St.TITLE:
			if k in [KEY_ENTER, KEY_SPACE] and fade_to == 0:
				begin()
		St.GALLERY:
			if k == KEY_SPACE:
				_show(gal + 1)
			elif k in [KEY_ESCAPE, KEY_ENTER]:
				gallery(false)
		St.DEAD:
			if k in [KEY_ENTER, KEY_SPACE] and G.hud.end_t > 1.2:
				start_run(back(), back() > 0)
		St.PLAY:
			if k == KEY_ESCAPE:
				paused = not paused
			if paused or fade_to != 0:
				return
			_act(a, pointer())

## The walking button went down. Loot first, then a foe, then the ground. The newest order counts: it always ends the swinging,
## and a click in the middle of swinging is a way out, so it never picks a foe.
func order(p: Vector2) -> void:
	aim = ground_at(p)
	hold = "done"
	if G.hud.tip.at(p) != "": # reading about a skill is not walking off the bottom of the screen
		return
	var out := swings or waits
	waits = out
	swings = false
	prey = null
	press = p
	G.hero.enough()
	if chest and chest.click(aim, p) or town and town.click(p):
		return
	if chest:
		chest.want = null
	if town:
		town.want = ""
	prey = null if out else foe_at(p)
	hold = "hunt" if prey else "walk"
	if prey == null:
		G.hero.move_to(aim)
		G.fx.ring(G.flat(aim), Pal.BONE, 0.6, 0.28)

## The foe under this point of the screen: the one it is nearest to the middle of, for its size.
func foe_at(p: Vector2) -> Foe:
	var u: float = get_viewport().get_visible_rect().size.y / G.cam.size # pixels to a metre
	var best: Foe = null
	var least := 1.0
	for e: Foe in G.foes:
		if e.dead or e.boss and e.spawn_t > 0:
			continue
		var a := G.cam.unproject_position(e.position)
		var b := G.cam.unproject_position(e.position + Vector3(0, e.tall, 0))
		var d := Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) / ((e.radius + 0.35) * u)
		if d < least:
			least = d
			best = e
	return best

## The next one for a button that is still held down after its foe fell.
func _next(p: Vector3) -> Foe:
	var best: Foe = null
	var least := 2.6
	for e: Foe in G.foes:
		var d := G.flat(e.position).distance_to(p) - e.radius
		if not e.dead and d < least:
			least = d
			best = e
	return best

func ground_at(m: Vector2) -> Vector3:
	var o := G.cam.project_ray_origin(m)
	var d := G.cam.project_ray_normal(m)
	return o + d * (-o.y / d.y)

func _held() -> void:
	if bot:
		return
	var h: Hero = G.hero
	var at := pointer()
	aim = ground_at(at)
	over = foe_at(at)
	if not is_instance_valid(prey) or prey.dead:
		prey = null
	if h.dig >= 0 and not Keys.down("F"):
		h.let_go()
	if not Keys.down("go"):
		hold = ""
	elif hold == "hunt" and prey == null:
		prey = over if over else _next(aim)
		if prey == null:
			hold = "walk"
	elif hold == "hunt" and over != prey and at.distance_to(press) > 24.0 and G.flat(aim - prey.position).length() > prey.radius + 1.4: # the player has pulled the pointer away from it
		prey = over
		press = at
		if prey == null:
			hold = "walk"
			h.enough()
	if hold == "walk":
		h.move_to(aim)
	if not Keys.down("swing"):
		swings = false
		waits = false
	elif waits and hold == "" and prey == null and not h.moving:
		swings = true
		waits = false
	if swings: # swing where he stands
		if hold != "hunt":
			prey = null
		h.attack(aim)
	elif prey:
		_hunt(h)

## Walk up to the clicked foe and swing. One click is one swing; holding keeps swinging.
func _hunt(h: Hero) -> void:
	var p := G.flat(prey.position)
	if p.distance_to(h.position) > Hero.NEAR + prey.radius:
		h.move_to(p)
	elif h.can_act():
		swing()
		if hold != "hunt":
			prey = null
	elif hold == "hunt":
		swing() # queued

## At the foe he is after, or else toward the pointer.
func swing() -> void:
	if is_instance_valid(prey) and not prey.dead:
		var p := G.flat(prey.position)
		G.hero.attack(p, p.distance_to(G.flat(G.hero.position)) - prey.radius - 0.8)
	else:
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
	if paused or G.busy():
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
			if not paused and not G.busy() and not (lesson and lesson.gone):
				_held()
			if lesson == null and town == null and G.foes.is_empty() and timers_quiet():
				between -= dt
				if between <= 0:
					if wave_i < ROOMS[room_i].waves.size():
						between = 1.1
						_spawn_wave()
					elif not has_boss():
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
	post.set_shader_parameter("dark", maxf(maxf(dark * 0.3, 0.75 if paused or G.busy() else 0.0), 0.6 if state == St.DEAD else 0.0))

func _bullets(dt: float) -> void:
	for i in range(bullets.size() - 1, -1, -1):
		var b: Array = bullets[i]
		b[3] -= dt
		b[0].position += b[1] * dt
		var gone: bool = b[3] <= 0
		if G.flat(b[0].position - G.hero.position).length() < 0.5 and not G.hero.dead:
			gone = G.hero.wound(b[2], b[0].position - b[1]) or gone
		if gone:
			G.fx.star(b[0].position, Pal.FOEHIT, 0.5)
			b[0].queue_free()
			bullets.remove_at(i)

func _camera(rdt: float) -> void:
	trauma = maxf(0, trauma - rdt * 2.3)
	hold_t = maxf(0, hold_t - rdt)
	var want := focus
	var z := 1.0
	match state:
		St.TITLE:
			want = Room.at(sin(tt * 0.2) * 0.25, 0, 3.35 + sin(tt * 0.15) * 0.08)
			z = 9.0 / VIEW # pictures are framed in metres, however far away the fights are seen from
		St.GALLERY:
			want = Vector3(0, 0, 0)
			z = (6.9 if BOSS.has(CAST[gal][0]) else 3.9) / VIEW
		St.TALE:
			want = tale.eye
			z = tale.wide / VIEW
			focus = want
			zoom = z
		_:
			want = G.hero.position + (aim - G.hero.position).limit_length(8) * 0.14
			if hold_t > 0:
				want = hold_at
				z = 0.76
			for e in G.foes:
				if e.boss:
					want = want.lerp(e.position + Vector3(-0.9, 0, -0.9), 0.45)
					z = 1.20 if hold_t <= 0 else 0.76
			if lesson and hold_t <= 0: # he and the dummy, in the part of the picture that the card leaves free
				want = want.lerp(lesson.dummy.position, 0.0 if lesson.last() else 0.45) + Room.at(-2.6, 0.0)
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
	var at := focus + Vector3(0, {St.GALLERY: 1.8 if BOSS.has(CAST[gal][0]) else 0.75, St.TALE: 0.0}.get(state, 0.35), 0)
	var el := deg_to_rad({St.TITLE: PITCH_TITLE, St.GALLERY: PITCH_LOW, St.TALE: tale.pitch if tale else 0.0}.get(state, PITCH))
	G.cam.basis = Basis.looking_at(-Vector3(cos(el) * sqrt(0.5), sin(el), cos(el) * sqrt(0.5)), Vector3.UP)
	# snap to whole texels so static art never shimmers
	var b := G.cam.basis
	var x := roundf(at.dot(b.x) / px + sin(tt * 71.0) * sh) * px
	var y := roundf(at.dot(b.y) / px + sin(tt * 57.0 + 1.7) * sh) * px
	G.cam.position = b.x * x + b.y * y + b.z * (at.dot(b.z) + 34.0)

func _exit_tree() -> void:
	Engine.time_scale = 1.0
	G.bag = null
