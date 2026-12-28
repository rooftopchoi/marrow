class_name Hero
extends Node3D
## Every number of every skill. The code below and the tooltips (tip.gd) both read these, so they cannot disagree.
## Lengths in metres, times in seconds, dmg in times attack, stag in stagger. `wide` is measured from the middle out.
## again: the second press of the same key. It is on offer for `wait`; `at` give or take `tol` is the perfect moment for it.
const SK := {
	"Q": {name = "SIX FEET THROUGH", cd = 5.0, dmg = 3.4, stag = 9.0, speed = 34.0, time = 0.18, past = 1.2, wide = 1.35,
		again = {dmg = 3.0, stag = 8.0, wide = 1.6, wait = 1.6}},
	"W": {name = "BONE ORCHARD", cd = 8.0, dmg = 1.7, stag = 8.0, rows = 6, first = 1.6, gap = 1.25, wide = 1.35, grow = 0.12,
		again = {dmg = 2.4, stag = 8.0, wide = 1.9, wait = 2.0, at = 0.75, tol = 0.16, good = 2.0, good_wide = 2.6}},
	"E": {name = "LANTERN OUT", cd = 5.0, dmg = 2.6, stag = 12.0, reach = 2.7, deg = 130.0, speed = 15.0, time = 0.12,
		again = {dmg = 2.0, stag = 10.0, wide = 3.6, wait = 1.2, good = 3.0, down = 1.5}},
	"R": {name = "TURNING SOIL", cd = 13.0, dmg = 0.85, stag = 2.2, time = 1.55, tick = 0.098, wide = 3.1, drift = 4.8, end = 3.6, end_stag = 12.0, end_wide = 3.7,
		again = {time = 1.1, wide = 5.0, end = 8.0, end_stag = 26.0, end_wide = 6.0, wait = 1.55, at = 1.0, tol = 0.15}},
	"V": {name = "LAST RITES", cd = 1.0, dmg = 1.5, stag = 4.0, cuts = 14, wide = 6.3, far = 5.0, end = 16.0, end_stag = 40.0, end_wide = 6.6},
}
const DASH := {speed = 23.0, time = 0.19, safe = 0.34}
const SIP := 0.5             # how much of his health a bottle gives back
const NEAR := 1.9            # how close to a foe's edge he walks before he swings
const HOT := Pal.HOT
const COLD := Pal.COLD
var rig := Rig.new()
var cds := {"Q": 0.0, "W": 0.0, "E": 0.0, "R": 0.0, "V": 0.0}
var pop := {"Q": 0.0, "W": 0.0, "E": 0.0, "R": 0.0, "V": 0.0}
var radius := 0.4
var hp := 1200.0
var max_hp := 1200.0
var hp_lag := 1200.0
var bottles: Array[bool] = [true, true, true]  # what the 1, 2 and 3 keys drink
var flasks: int:                               # how many are full
	get: return bottles.count(true)
	set(v):
		for i in 3: bottles[i] = i < v
var wrath := 0.0
# gear-driven stats, all set by recalc()
var atk := 1000.0
var crit := 0.20
var crit_dmg := 2.0
var back := 1.45
var stag_mul := 1.0
var cdr := 1.0
var leech := 0.0
var taken := 1.0            # damage taken
var wrath_mul := 1.0
var run := 1.0
var dash_wait := 1.7        # seconds to win back a dash
var flask_mul := 1.0
var marrow := false
var twin := false
var rules := {}             # the rarer effects, see Items.EFFECTS
var dash_max := 2
var owed := 0.0             # THE SHADOW'S DEBT: time left to collect
var ilv := 100
var gear: Array = []        # worn pieces

var yaw := PI * 0.75
var goal := Vector3.ZERO
var moving := false
var vel := Vector3.ZERO     # forced motion (dashes, lunges)
var vel_t := 0.0
var lock := 0.0
var invuln := 0.0
var combo := 0
var combo_t := 0.0
var dashes := 2
var dash_cd := 0.0
var dash_t := 0.0
var dash_again := false
var dash_safe := 0.0        # the part of invuln that a dash paid for
var dodge_wait := 0.0
var rites_t := 0.0          # LAST RITES is doing the killing
var spin_t := 0.0
var spin_tick := 0.0
var saw: MeshInstance3D       # the disc of R
var look := 0                 # see arm()
var plus := 0
var eye: MeshInstance3D       # only on a +10
var bite := 0.0               # flares the disc when it cuts something
var deep := false             # R was pressed again at the right moment
var again := {}               # keys that do something when pressed again, see _offer()
var buf := ""
var buf_t := 0.0
var dead := false
var flash := 0.0
var step_t := 0.0
var scarves: Array = []     # the ends of the scarf
var scarf_mesh := ImmediateMesh.new()

func _ready() -> void:
	recalc()
	hp = max_hp
	hp_lag = hp
	G.bag.changed.connect(recalc)
	add_child(rig)
	rig.setup(Art.hero(), "hero_idle")
	rig.stride = 46
	var xr := ShaderMaterial.new()
	xr.shader = load("res://shaders/xray.gdshader")
	xr.render_priority = 5
	for part in rig.mis:
		part.material_overlay = xr
	for s in 2:
		var pts := []
		for i in 9:
			pts.append(position)
		scarves.append([pts, pts.duplicate()])
	var mi := MeshInstance3D.new()
	mi.mesh = scarf_mesh
	mi.top_level = true
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_rearm()
	G.bag.weapon_changed.connect(_rearm)

func _rearm() -> void:
	arm(G.bag.weapon_plus())

## Which blade he carries, by enchant level: Art.tier() has the steps.
func arm(level: int) -> void:
	plus = level
	var l := Art.tier(plus)
	if l > look and is_inside_tree() and G.fx:
		G.fx.star(rig.j["w"].global_position, HOT, 1.2)
	look = l
	rig.j["w"].mesh = Art.blade(plus)
	if (l >= 5) != (eye != null):
		if eye:
			eye.queue_free()
			eye = null
		else:
			eye = MeshInstance3D.new()
			eye.mesh = Art.eye()
			eye.position = Art.EYE
			rig.j["w"].add_child(eye)

## From +7 the blade is a jaw. The third blow of the combo closes it.
func _snap() -> void:
	if look < 3:
		return
	rig.j["w"].mesh = Art.blade(plus, true)
	G.sfx.play("clang", -14.0)
	G.main.after(0.2, func() -> void: rig.j["w"].mesh = Art.blade(plus))

## The eye watches whoever is closest, as far as the camera can still see it.
func _watch() -> void:
	if eye == null or not visible:
		return
	var at := eye.global_position
	var to := fwd()
	var near := 14.0
	for e in G.foes:
		var d: float = e.position.distance_to(position)
		if not e.dead and d < near:
			near = d
			to = (e.position + Vector3(0, 0.9, 0) - at).normalized()
	var way: Vector3 = to * 0.8 + (G.cam.global_position - at).normalized()
	if way.length() > 0.1 and absf(way.normalized().y) < 0.99:
		eye.global_basis = Basis.looking_at(way)

## Sparks off a gilt edge: a few glints, never a cloud.
func _glint(dt: float) -> void:
	if look == 0 or not visible or randf() > dt * [0.0, 5.0, 14.0, 16.0, 20.0, 24.0][look] * (2.5 if look > 3 and lock > 0 else 1.0):
		return
	var w: Transform3D = rig.j["w"].global_transform
	G.fx._emit(G.fx.spk, w * Vector3(0, 0.05, randf_range(-1.9, -0.7)), Vector3(randf_range(-0.3, 0.3), randf_range(0.8, 1.8), randf_range(-0.3, 0.3)),
		HOT if look == 1 else Color.WHITE, 0.11, 0.04, 0.7, 0.8, -0.5)

## Reads the worn gear. Nothing is ever added on top, so swapping a piece is always clean.
func recalc() -> void:
	var s: Dictionary = G.bag.stats()
	gear = G.bag.worn_list()
	ilv = s.ilv
	atk = s.atk
	max_hp = s.hp
	hp = minf(hp, max_hp)
	crit = s.crit
	crit_dmg = s.crit_dmg
	back = s.back
	stag_mul = s.stagger
	cdr = 1.0 - s.cooldown
	leech = s.leech
	taken = 1.0 - s.armour
	wrath_mul = s.wrath
	run = s.move
	dash_wait = 1.7 * (1.0 - s.dash)
	flask_mul = s.flask
	twin = s.twin > 0
	marrow = s.marrow > 0
	rules = s
	dash_max = 2 + int(s.dash_extra)
	dashes = mini(dashes, dash_max)
	if dashes < dash_max and dash_cd <= 0:
		dash_cd = dash_wait

func fwd() -> Vector3:
	return G.dir_of(yaw)

func face(p: Vector3) -> void:
	var d := G.flat(p - position)
	if d.length() > 0.15:
		yaw = G.yaw_of(d)
		rotation.y = yaw

func move_to(p: Vector3) -> void:
	goal = G.flat(G.room.push_out(p, radius)) # nobody can stand inside a wall, so never try to
	moving = true

func lunge(d: Vector3, sp: float, t: float) -> void:
	vel = d * sp
	vel_t = t

func can_act() -> bool:
	return not dead and lock <= 0 and spin_t <= 0

func _hit(list: Array, mult: float, o := {}) -> int:
	if hp < max_hp * 0.35:
		mult *= 1.0 + rules.last_stand
	for e in list:
		e.hurt(atk * mult, o)
	if list.size():
		wrath = minf(100.0, wrath + minf(list.size(), 4) * o.get("w", 0.3) * 2.0 * wrath_mul)
		if leech > 0:
			hp = minf(max_hp, hp + max_hp * leech * 0.1 * list.size())
	return list.size()

# ------------------------------------------------------------------ basic combo
## step: how far he may lunge, so that he does not end up behind what he is hitting.
func attack(at: Vector3, step := INF) -> void:
	if not can_act():
		if lock < 0.14 and spin_t <= 0 and (buf_t <= 0 or buf in ["", "LMB"]): # holding attack never eats a queued skill or flask
			buf = "LMB"
			buf_t = 0.12
		return
	face(at)
	moving = false
	combo = (combo + 1) % 3 if combo_t > 0 else 0
	combo_t = 0.8
	var p := position + Vector3(0, 0.95, 0)
	lunge(fwd(), clampf(step / 0.10, 0.0, 5.0 if combo < 2 else 7.5), 0.10)
	if combo < 2:
		lock = 0.25
		rig.play("slash1" if combo == 0 else "slash2")
		G.main.after(0.07, func() -> void:
			if dead: return
			G.sfx.play("slash", -7.0)
			G.fx.slash(position + Vector3(0, 0.95, 0) + fwd() * 0.3, yaw, HOT, 2.5, 200, 0.20, 0.18 if combo == 0 else -0.18, 0.42, combo == 1)
			if _hit(G.cone(position, yaw, 2.6, 190), 1.0 + combo * 0.15, {w = 0.32, stag = 2.0, kb = 2.6}):
				G.main.hitstop(0.045)
				G.main.shake(0.12))
	else:
		lock = 0.44
		rig.play("slash3")
		G.main.after(0.16, func() -> void:
			if dead: return
			G.sfx.play("heavy", -4.0)
			_snap()
			var q := position + fwd() * 1.6
			G.fx.chop(position + Vector3(0, 1.0, 0) + fwd() * 0.3, yaw, HOT, 2.6, 0.24)
			G.fx.ring(q, HOT, 2.5, 0.3)
			G.fx.crack(q, HOT, 1.7)
			G.fx.chunks(q, Pal.STONE, 7, 7.0, 0.15)
			G.fx.sparks(q, Pal.SPARK, 14, 10.0, Vector3.UP, 0.9)
			G.main.shake(0.3)
			if _hit(G.circle(q, 1.9), 2.3, {w = 0.6, stag = 6.0, kb = 3.0, up = 5.0}):
				G.main.hitstop(0.085))

func cast(k: String, at: Vector3) -> void:
	if dead:
		return
	if k == "V" and wrath < 100.0:
		G.sfx.play("deny", -14.0)
		return
	if again.has(k):
		return _again(k, at)
	if cds[k] > 0:
		if cds[k] < 0.35:
			buf = k
			buf_t = 0.4
		else:
			G.sfx.play("deny", -16.0)
		return
	if not can_act():
		buf = k
		buf_t = 0.45
		return
	cds[k] = SK[k].cd * cdr
	buf = ""
	face(at)
	moving = false
	match k:
		"Q":
			_reaper(not twin)
			if twin:
				G.main.after(0.42, func() -> void:
					if not dead:
						lock = 0
						face(G.main.aim)
						_reaper())
		"W": _grave()
		"E": _rebuke()
		"R": _requiem()
		"V":
			rites_t = 2.1 # its last blow lands at 1.95
			_rites(at)

## The same key does something more for a while. act(perfect) carries it out. free: even in the middle of something else.
func _offer(k: String, free: bool, act: Callable, where := Vector3.INF, trees := []) -> void:
	var s: Dictionary = SK[k].again
	again[k] = {t = 0.0, end = s.wait, at = s.get("at", -1.0), tol = s.get("tol", 0.0), free = free, act = act, where = where, trees = trees}

## Is this the moment?
func ripe(k: String) -> bool:
	return again.has(k) and again[k].at >= 0 and absf(again[k].t - again[k].at) <= again[k].tol

func _again(k: String, at: Vector3) -> void:
	var g: Dictionary = again[k]
	if not g.free and not can_act():
		buf = k
		buf_t = 0.45
		return
	var good := ripe(k)
	again.erase(k)
	buf = ""
	pop[k] = 1.0
	if not g.free:
		face(at)
		moving = false
	g.act.call(good)

## Another place: nothing from the last one can be finished here.
func forget() -> void:
	again.clear()
	_unspin()

func dash(at: Vector3) -> void:
	if dead or dashes <= 0:
		return
	if dash_t > 0: # second press mid-dash is queued, never eaten
		dash_again = true
		return
	dash_t = 0.15
	dashes -= 1
	if dash_cd <= 0:
		dash_cd = dash_wait
	face(at)
	_unspin()
	lock = 0.0
	moving = false
	invuln = maxf(invuln, DASH.safe)
	dash_safe = DASH.safe
	lunge(fwd(), DASH.speed, DASH.time)
	rig.play("dash")
	G.sfx.play("dash", -8.0)
	G.fx.dust(position, 5, 0.6)
	if rules.dash_back > 0:
		owed = 1.5
	if rules.dash_burn > 0:
		_burn(position)

## CINDER STEPS: whatever the dash passed through catches fire.
func _burn(a: Vector3) -> void:
	for i in 4:
		G.main.after(0.04 + i * 0.045, func() -> void: G.fx.puffs(position + Vector3(0, 0.2, 0), Pal.FLAME, 3, 0.7, 0.5, 1.2))
	G.main.after(0.20, func() -> void:
		var b := position
		_hit(G.foes.filter(func(e): return not e.dead and Geometry3D.get_closest_point_to_segment(G.flat(e.position), a, b).distance_to(G.flat(e.position)) < 0.9 + e.radius), rules.dash_burn, {w = 0.3, stag = 2.0, kb = 0.5, from = a, burn = true}))

## i: which bottle. The first full one if it is not said.
func flask(i := -1) -> void:
	if i < 0:
		i = bottles.find(true)
	if dead or i < 0 or hp >= max_hp:
		return
	if not bottles[i]:
		G.sfx.play("deny", -14.0)
		return
	if not can_act():
		buf = str(i + 1)
		buf_t = 0.45
		return
	bottles[i] = false
	G.main.flasks += 1
	lock = 0.5
	moving = false
	rig.play("drink")
	G.sfx.play("level", -10.0)
	G.main.after(0.25, func() -> void:
		if dead: return
		var gain := sip()
		hp = minf(max_hp, hp + gain)
		G.nums.word(position + Vector3(0, 2.2, 0), "+%d" % int(gain), 1, 0.8)
		G.fx.sparks(position + Vector3(0, 0.8, 0), HOT, 22, 4.0, Vector3.UP, 0.7, 0.07, 0.8)
		G.fx.ring(position, HOT, 1.8, 0.4))

## What one bottle gives back.
func sip() -> float:
	return max_hp * minf(1.0, SIP * flask_mul)

## One empty bottle is full again.
func refill() -> void:
	if false in bottles:
		bottles[bottles.find(false)] = true

# ------------------------------------------------------------------ skills
func _reaper(last := true) -> void:
	var s: Dictionary = SK.Q
	lock = 0.40
	invuln = maxf(invuln, 0.30)
	rig.play("reap")
	G.sfx.play("rev", -5.0)
	var a := position
	var d := fwd()
	var y := yaw
	lunge(d, s.speed, s.time)
	G.fx.dust(position, 4, 0.7)
	for i in 4:
		G.main.after(0.02 + i * 0.045, func() -> void:
			G.fx.sparks(position + Vector3(0, 0.1, 0), Pal.SPARK, 5, 9.0, -d + Vector3.UP * 0.5, 0.35))
	G.main.after(0.17, func() -> void:
		var b := position
		var n := _along(a, b + d * s.past, s.wide)
		if last:
			G.main.after(0.12, func() -> void:
				if not dead: _offer("Q", false, func(_good: bool) -> void: _back(a, b)))
		# the wound arrives after him: one tear the length of the dash, and a furrow that stays hot
		G.fx.rip(a + Vector3(0, 0.75, 0) - d * 0.6, b + Vector3(0, 0.75, 0) + d * 1.4, HOT, 0.95, 0.34)
		G.fx.furrow(a, b + d * 1.2, HOT, 1.1, 2.0)
		G.sfx.play("heavy", -3.0)
		if n.size():
			_hit(n, s.dmg, {w = 0.7, stag = s.stag, kb = 1.0, up = 4.0, from = a})
			for e in n.slice(0, 4):
				G.fx.cut(e.chest(), HOT, 1.2)
			G.main.hitstop(0.10)
			G.main.shake(0.35)
			G.main.split(0.5))

## Everyone within w of the line from a to b.
func _along(a: Vector3, b: Vector3, w: float) -> Array:
	return G.foes.filter(func(e): return not e.dead and Geometry3D.get_closest_point_to_segment(G.flat(e.position), G.flat(a), G.flat(b)).distance_to(G.flat(e.position)) < w + e.radius)

## Q again: back to where the dash began, and what was buried in the furrow comes up.
func _back(a: Vector3, b: Vector3) -> void:
	var s: Dictionary = SK.Q.again
	var from := G.flat(position)
	var d := G.flat(a) - from
	face(a)
	lock = 0.42
	invuln = maxf(invuln, 0.34)
	rig.play("reap")
	G.sfx.play("rev", -5.0)
	G.fx.dust(position, 4, 0.7)
	lunge(d.normalized(), d.length() / 0.18, 0.18)
	for i in 6:
		G.main.after(0.03 + i * 0.03, func() -> void:
			var p := b.lerp(a, (i + 0.5) / 6.0)
			G.fx.spike(G.flat(p), PI * 0.25, randf_range(0.7, 0.95), 0.55)
			G.fx.chunks(p, Pal.STONE, 4, 8.0, 0.16))
	G.main.after(0.19, func() -> void:
		if dead: return
		G.fx.rip(from + Vector3(0, 0.75, 0), a + Vector3(0, 0.75, 0) + d.normalized() * 0.8, HOT, 1.15, 0.36)
		G.fx.boom(a, 1.7)
		G.fx.ring(a, HOT, 3.2, 0.35)
		G.sfx.play("boom", -4.0)
		G.main.shake(0.45)
		var n := _along(a, b, s.wide)
		for e in _along(from, a, s.wide):
			if not e in n: n.append(e)
		if _hit(n, s.dmg, {w = 0.8, stag = s.stag, kb = 0.8, up = 8.5, from = from}):
			G.main.hitstop(0.10)
			G.main.split(0.6))

func _grave() -> void:
	var s: Dictionary = SK.W
	lock = 0.58
	rig.play("grave")
	invuln = maxf(invuln, 0.15)
	var d := fwd()
	var o := position
	var y := yaw
	G.main.after(0.24, func() -> void:
		if dead: return
		G.sfx.play("boom", -4.0)
		G.main.shake(0.45)
		G.fx.chop(position + Vector3(0, 1.0, 0), y, HOT, 2.6)
		G.fx.furrow(o + d * 0.8, o + d * 9.0, HOT, 1.5, 2.2)
		var rows: int = s.rows
		var spots := range(rows).map(func(i: int) -> Vector3: return o + d * (s.first + i * s.gap))
		var trees := []
		G.main.after(rows * 0.055, func() -> void:
			if not dead: _offer("W", true, func(good: bool) -> void: _shake(spots, trees, good), o + d * (s.first + s.gap * (rows - 1) * 0.5), trees))
		for i in rows:
			G.main.after(i * 0.055, func() -> void:
				var p: Vector3 = spots[i]
				for c in 1 + i / 2:
					var q := p + Vector3(-d.z, 0, d.x) * (c - i / 2 * 0.5) * 0.95
					trees.append(G.fx.spike(q, PI * 0.25, randf_range(0.85, 1.05) + i * 0.17, SK.W.again.wait + (rows - i) * 0.055)) # broad side to the camera
					G.fx.chunks(q, Pal.STONE, 3, 7.0, 0.15)
				G.fx.dust(p, 2, 0.7)
				if i == rows - 1: # the row that counts: tallest rib, the only shock ring
					G.fx.ring(p, HOT, 3.2, 0.35)
				G.sfx.play("clang", -9.0)
				if _hit(G.circle(p, s.wide + i * s.grow), s.dmg, {w = 0.55, stag = s.stag, kb = 0.6, up = 7.5}):
					G.main.hitstop(0.035)
				G.main.shake(0.2)))

## W again: the ribs burst where they stand. A moment after they stop growing they are ripe.
func _shake(spots: Array, trees: Array, good: bool) -> void:
	var s: Dictionary = SK.W.again
	var r: float = s.good_wide if good else s.wide
	if can_act():
		rig.play("punch")
		lock = 0.20
	for t: Array in trees:
		if is_instance_valid(t[0]):
			G.fx.chunks(t[3] + Vector3(0, 1.0, 0), Pal.BONE, 5 if good else 3, 11.0 if good else 8.0, 0.24)
			t[1] = t[2] + 0.2 # gone, but for the splinters
	var line: Vector3 = (spots[-1] - spots[0]).normalized()
	for i in spots.size():
		var p: Vector3 = spots[i]
		if i % 2:
			G.fx.boom(p, 1.7 if good else 1.0)
		if good:
			for q: float in [-1.0, 1.0]:
				var side := line.rotated(Vector3.UP, q * (0.9 + i * 0.08))
				G.fx.rip(p + Vector3(0, 0.6, 0), p + side * (r + 1.0) + Vector3(0, 0.9, 0), HOT, 0.42, 0.30)
	G.sfx.play("break", -3.0)
	G.sfx.play("boom", 0.0 if good else -5.0)
	G.main.shake(0.7 if good else 0.4)
	if good:
		_perfect("RIPE!", spots[spots.size() / 2] + Vector3(0, 2.4, 0))
	var n := G.foes.filter(func(e): return not e.dead and spots.any(func(p): return G.flat(e.position - p).length() <= r + e.radius))
	if _hit(n, s.dmg * (s.good if good else 1.0), {w = 0.95 if good else 0.6, stag = s.stag * (s.good if good else 1.0), kb = 2.0, up = 10.0 if good else 7.0}):
		G.main.hitstop(0.13 if good else 0.07)

## The right key at the right moment: three inks, a white word, and time stands still for a blink.
func _perfect(what: String, p: Vector3) -> void:
	G.nums.word(p, what, 1, 1.35, 1.0)
	G.main.ink(0.12)
	G.main.split(0.8)
	G.main.slow(0.22)
	G.main.flash(Pal.CREAM, 0.35)
	G.sfx.play("counter", -5.0)
	G.sfx.play("level", -9.0)

func _rebuke() -> void:
	var s: Dictionary = SK.E
	lock = 0.34
	invuln = maxf(invuln, 0.26)
	rig.play("punch")
	lunge(fwd(), s.speed, s.time)
	G.fx.inward(position + fwd() * 0.9 + Vector3(0, 1.0, 0), COLD, 8, 1.3, 0.09)
	G.main.after(0.09, func() -> void:
		if dead: return
		var p := position + fwd() * 1.3 + Vector3(0, 0.95, 0)
		G.sfx.play("heavy", -5.0)
		G.fx.halo(p + fwd() * 0.6 + Vector3(0, 0.75, 0), yaw, COLD, 2.1, 0.36)
		G.fx.crack(position + fwd() * 1.6, COLD, 1.5, 1.1)
		G.fx.sparks(p, COLD, 14, 14.0, fwd(), 0.35)
		var was: int = G.main.counters
		if _hit(G.cone(position, yaw, s.reach, s.deg), s.dmg, {w = 0.6, stag = s.stag, kb = 8.0, up = 3.0, counter = true}):
			G.main.hitstop(0.09)
			G.main.shake(0.35)
			var countered: bool = G.main.counters > was
			_offer("E", false, func(_good: bool) -> void: _high(countered)))

## E again, once it has hit something: the lamp held high. After a counter it is the whole sermon.
func _high(countered: bool) -> void:
	var s: Dictionary = SK.E.again
	var c := COLD if countered else HOT
	lock = 0.46
	invuln = maxf(invuln, 0.34)
	rig.play("lamp")
	G.fx.inward(position + Vector3(0, 2.3, 0), c, 14, 2.4, 0.13)
	G.main.after(0.14, func() -> void:
		if dead: return
		G.sfx.play("counter" if countered else "glint", -3.0)
		G.sfx.play("boom", -2.0 if countered else -7.0)
		G.fx.halo(position + Vector3(0, 2.2, 0), yaw, c, 3.0 if countered else 2.1, 0.40)
		G.fx.ring(position, c, s.wide * 1.3, 0.40)
		if countered:
			G.fx.beam(position, c, 1.1, 14.0, 0.45)
			for i in 9:
				var o := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 9.0)
				G.fx.rip(position + o * 0.8 + Vector3(0, 0.8, 0), position + o * (s.wide + 1.2) + Vector3(0, 0.8, 0), c, 0.40, 0.32)
			G.main.split(0.8)
			G.main.ink(0.10)
		G.main.shake(0.7 if countered else 0.35)
		var l := G.circle(position, s.wide)
		if _hit(l, s.dmg * (s.good if countered else 1.0), {w = 0.95 if countered else 0.6, stag = s.stag, kb = 9.0, up = 5.0}):
			G.main.hitstop(0.12 if countered else 0.06)
		if countered:
			for e in l:
				if is_instance_valid(e) and e.broken > 0: e.broken += s.down)

func _requiem() -> void:
	spin_t = SK.R.time
	spin_tick = 0.12
	deep = false
	_offer("R", true, _deeper)
	invuln = maxf(invuln, 0.3)
	rig.play("spin")
	rig.param("heat", 2.2)
	G.sfx.play("engine", -3.0)
	saw = G.fx.whirl(position + Vector3(0, 0.95, 0), HOT, 3.2, 1.62)

## R again while he turns. Once, and only as the ring closes: twice as wide, longer, and the ground gives way at the end.
func _deeper(good: bool) -> void:
	if spin_t <= 0:
		return
	if not good:
		G.nums.word(position + Vector3(0, 2.5, 0), "TOO SOON" if spin_t > SK.R.time - SK.R.again.at else "TOO LATE", 0, 0.7, 0.8)
		G.sfx.play("deny", -8.0)
		return
	var s: Dictionary = SK.R.again
	deep = true
	spin_t = s.time
	invuln = maxf(invuln, 0.5)
	if is_instance_valid(saw):
		saw.queue_free()
	saw = G.fx.whirl(position + Vector3(0, 0.95, 0), HOT, s.wide + 0.1, spin_t + 0.07)
	rig.play("spin")
	rig.param("heat", 3.0)
	_perfect("DEEPER!", position + Vector3(0, 2.6, 0))
	G.sfx.play("engine", 0.0)
	G.main.hitstop(0.10)
	G.main.shake(0.6)
	G.fx.ring(position, HOT, s.wide * 1.2, 0.45)
	for i in 9:
		var q := position + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 9.0) * 3.4
		G.main.after(i * 0.03, func() -> void:
			G.fx.spike(G.room.push_out(G.flat(q), 0.2), PI * 0.25, randf_range(0.75, 1.0), s.time)
			G.fx.chunks(q, Pal.STONE, 3, 8.0, 0.16))

## The disc and the heat go with the spin, however it ended.
func _unspin() -> void:
	if spin_t > 0 or deep:
		rig.param("heat", 1.0)
	spin_t = 0.0
	deep = false
	again.erase("R")
	if is_instance_valid(saw):
		saw.queue_free()

func _spin(dt: float) -> void:
	var s: Dictionary = SK.R
	var wide: float = s.again.wide if deep else s.wide
	spin_t -= dt
	spin_tick -= dt
	rotation.y += dt * 24.0
	var d := G.flat(G.main.aim - position)
	if d.length() > 0.8:
		position += d.normalized() * dt * s.drift
	if spin_tick <= 0:
		spin_tick = s.tick
		var o := Vector3(sin(rotation.y), 0, cos(rotation.y))
		G.fx.sparks(position + o * (wide - 0.4) + Vector3(0, 0.15, 0), Pal.SPARK, 6, 10.0, o.cross(Vector3.UP) + Vector3.UP * 0.35, 0.3)
		G.sfx.play("slash", -10.0)
		if _hit(G.circle(position, wide), s.dmg, {w = 0.26, stag = s.stag, kb = -2.6 if deep else -1.2}):
			G.main.hitstop(0.018)
			G.main.shake(0.2 if deep else 0.12)
			bite = 1.0
	if is_instance_valid(saw):
		bite = maxf(0, bite - dt * 9.0)
		saw.position = position + Vector3(0, 0.95, 0)
		saw.set_instance_shader_parameter("arg", bite)
	if spin_t <= 0:
		var good := deep
		_unspin()
		rotation.y = yaw
		lock = 0.35
		rig.play("slash3", 1.4)
		if good:
			_collapse()
			return
		G.main.after(0.1, func() -> void:
			G.fx.boom(position + fwd() * 0.8, 2.6)
			G.fx.slash(position + Vector3(0, 0.8, 0), yaw, HOT, 3.8, 340, 0.28, 0.0, 0.5)
			G.sfx.play("boom", -2.0)
			G.main.shake(0.6)
			if _hit(G.circle(position, s.end_wide), s.end, {w = 0.85, stag = s.end_stag, kb = 7.0, up = 7.0}):
				G.main.hitstop(0.11))

## How a perfect R ends: headstones come down all round him and the ground breaks between them.
func _collapse() -> void:
	var s: Dictionary = SK.R.again
	lock = 0.55
	invuln = maxf(invuln, 0.5)
	var c := G.flat(position)
	for i in 7:
		var o := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 7.0 + 0.2)
		G.main.after(0.02 + i * 0.012, func() -> void: G.fx.fall(c + o * 3.9, PI * 0.25 + randf_range(-0.4, 0.4), randf_range(1.0, 1.25), 0.13, 0.9))
	G.main.after(0.18, func() -> void:
		if dead: return
		G.fx.beam(c, HOT, 1.5, 14.0, 0.45)
		G.fx.boom(c, 3.2)
		for i in 7:
			var o := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 7.0 + 0.2)
			G.fx.furrow(c + o * 0.9, c + o * 6.0, HOT, 1.5, 2.2)
			G.fx.chunks(c + o * 3.9, Pal.STONE, 4, 9.0, 0.22)
		G.fx.ring(c, HOT, s.end_wide * 1.25, 0.55)
		G.fx.ring(c, HOT, s.end_wide * 0.7, 0.35)
		G.sfx.play("boom", 2.0)
		G.sfx.play("bell", -6.0)
		G.main.flash(Pal.CREAM, 0.6)
		G.main.split(1.0)
		G.main.shake(1.0)
		if _hit(G.circle(c, s.end_wide), s.end, {w = 1.0, stag = s.end_stag, kb = 6.0, up = 10.0}):
			G.main.hitstop(0.15))

## Awakening: three inks, while the spade works.
func _rites(at: Vector3) -> void:
	var s: Dictionary = SK.V
	wrath = 0
	lock = 2.2
	invuln = 2.7
	rig.play("raise")
	rig.param("heat", 3.0)
	G.hud.banner("LAST RITES")
	G.main.slow(0.5)
	G.main.dark = 1.0
	G.sfx.play("charge", -3.0)
	var c := position + G.flat(at - position).limit_length(s.far)
	G.fx.ground(2, c, 6.0, HOT, 2.4)
	for i in 6:
		G.main.after(i * 0.07, func() -> void: G.fx.inward(position + Vector3(0, 2.4, 0), HOT, 9, 3.0, 0.25))
	G.main.after(0.55, func() -> void:
		G.main.ink(1.15)
		visible = false
		G.sfx.play("ult", 0.0))
	for i: int in s.cuts:
		G.main.after(0.60 + i * 0.075, func() -> void:
			var a := randf() * TAU
			var o := Vector3(cos(a), 0, sin(a))
			position = c - o * 4.0
			var side := Vector3(-o.z, 0, o.x) * randf_range(-2.5, 2.5) + Vector3(0, randf_range(0.5, 1.6), 0)
			G.fx.rip(c + side - o * 6.5, c + side + o * 6.5, Pal.SPARK, randf_range(0.35, 0.7), 0.24)
			G.sfx.play("slash", -6.0)
			G.main.shake(0.25)
			_hit(G.circle(c, s.wide), s.dmg, {w = 0.4, stag = s.stag, kb = -0.6, up = 2.0}))
	G.main.after(1.78, func() -> void:
		visible = true
		position = G.room.push_out(c + Vector3(2.0, 0, 2.0), radius)
		face(c)
		rig.play("slash3")
		rig.param("heat", 1.0))
	G.main.after(1.81, func() -> void: G.fx.fall(c, PI * 0.25, 2.9, 0.14, 0.95))
	G.main.after(1.95, func() -> void:
		G.main.ink(0.0)
		G.main.flash(Pal.CREAM, 0.9)
		G.main.shake(1.0)
		G.main.split(1.0)
		G.sfx.play("boom", 2.0)
		# one stone, one shaft of light, and a cross dug into the ground
		var u := Vector3(1, 0, 1).normalized()
		G.fx.beam(c, HOT, 1.9, 16.0, 0.55)
		G.fx.boom(c, 3.6)
		G.fx.ring(c, HOT, 8.0, 0.6)
		G.fx.furrow(c + u * 5.0, c - u * 7.0, HOT, 2.4, 3.0)
		G.fx.furrow(c + u * 2.0 - Vector3(u.z, 0, -u.x) * 3.8, c + u * 2.0 + Vector3(u.z, 0, -u.x) * 3.8, HOT, 2.4, 3.0)
		_hit(G.circle(c, s.end_wide), s.end, {w = 1.0, stag = s.end_stag, kb = 6.0, up = 11.0})
		G.main.hitstop(0.16))

func wound(a: float, from: Vector3) -> bool:
	if invuln > 0 or dead:
		if dash_safe > 0 and dodge_wait <= 0 and not dead:
			dodge_wait = 0.4
			G.main.dodges += 1
		return false
	a *= taken
	hp -= a
	G.main.hits += 1
	flash = 1.0
	invuln = 0.45
	G.nums.hit(position + Vector3(0, 1.9, 0), a, false, 2, 0.4)
	G.main.hurt = 1.0
	G.main.shake(0.45)
	G.main.hitstop(0.06)
	G.sfx.play("hurt", -3.0)
	G.fx.sparks(position + Vector3(0, 1, 0), Pal.BLOOD, 12, 8.0, G.flat(position - from).normalized() + Vector3.UP * 0.4, 0.7, 0.09)
	if lock <= 0 and spin_t <= 0:
		rig.play("hurt")
		lock = 0.18
		moving = false
		lunge(G.flat(position - from).normalized(), 5.0, 0.1)
	if hp <= 0:
		hp = 0
		dead = true
		forget()
		rig.play("flat", 0.4)
		G.main.fallen()
	return true

func _process(dt: float) -> void:
	_glint(dt)
	_watch()
	for k in cds:
		var b: float = cds[k]
		cds[k] = maxf(0, b - dt)
		if b > 0 and cds[k] <= 0 and k != "V":
			pop[k] = 1.0
		pop[k] = maxf(0, pop[k] - dt * 3.0)
	lock = maxf(0, lock - dt)
	invuln = maxf(0, invuln - dt)
	dash_safe = maxf(0, dash_safe - dt)
	dodge_wait = maxf(0, dodge_wait - dt)
	rites_t = maxf(0, rites_t - dt)
	owed = maxf(0, owed - dt)
	combo_t = maxf(0, combo_t - dt)
	buf_t = maxf(0, buf_t - dt)
	for k: String in again.keys():
		var g: Dictionary = again[k]
		var was := ripe(k)
		g.t += dt
		if ripe(k) != was: # the ribs turn yellow for exactly as long as the moment lasts
			for t: Array in g.trees:
				if is_instance_valid(t[0]): t[0].set_instance_shader_parameter("glow", Vector4(HOT.r, HOT.g, HOT.b, 0.0 if was else 1.0))
			if not was: G.sfx.play("glint", -12.0)
		if g.t > g.end:
			again.erase(k)
	flash = maxf(0, flash - dt * 7)
	hp_lag = move_toward(hp_lag, hp, dt * max_hp * 0.35)
	dash_t = maxf(0, dash_t - dt)
	if dash_again and dash_t <= 0:
		dash_again = false
		dash(G.main.aim)
	if dash_cd > 0:
		dash_cd -= dt
		if dash_cd <= 0:
			dashes = mini(dash_max, dashes + 1)
			dash_cd = dash_wait if dashes < dash_max else 0.0
	if buf != "" and buf_t > 0 and can_act():
		var k := buf
		buf = ""
		if k == "LMB":
			G.main.swing()
		elif k in ["1", "2", "3"]:
			flask(k.to_int() - 1)
		else:
			cast(k, G.main.aim)
	var going := 0.0
	if vel_t > 0:
		vel_t -= dt
		position += vel * dt
	elif spin_t > 0:
		_spin(dt)
	elif can_act():
		var d := Vector3.ZERO
		if moving:
			d = G.flat(goal - position)
			if d.length() < 0.12:
				moving = false
				d = Vector3.ZERO
		if d != Vector3.ZERO:
			going = 1.0
			var step: Vector3 = G.room.around(position, d, radius)
			yaw = lerp_angle(yaw, G.yaw_of(step), minf(1, dt * 18))
			position += step * minf(6.4 * run * dt, d.length())
			if rig.busy() and rig.ct > 0.2:
				rig.stop()
			step_t += dt
			if step_t > 0.13:
				step_t = 0
				G.fx.sparks(position - fwd() * 1.1 + Vector3(0, 0.05, 0), Pal.SPARK, 2, 3.5, -fwd() + Vector3.UP * 0.5, 0.4, 0.05, 0.25)
				if randf() < 0.4:
					G.fx.dust(position, 1, 0.35)
	if spin_t <= 0:
		rotation.y = lerp_angle(rotation.y, yaw, minf(1, dt * 24))
	if G.room:
		position = G.room.push_out(position, radius)
	rig.update(dt, going, 12.5)
	rig.param("flash", flash)
	_scarf(dt)

func _scarf(dt: float) -> void:
	scarf_mesh.clear_surfaces()
	if not visible or dt <= 0:
		return
	var tr: Transform3D = rig.j.head.global_transform
	var t := Time.get_ticks_msec() * 0.001
	scarf_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in 2:
		var pts: Array = scarves[s][0]
		var old: Array = scarves[s][1]
		var anchor: Vector3 = rig.j.head.global_transform * Vector3(0.06 - 0.12 * s, -0.04, 0.22)
		if pts[0].distance_to(anchor) > 3.0:
			for i in 9:
				pts[i] = anchor
				old[i] = anchor
		pts[0] = anchor
		var bk := tr.basis.z.normalized()
		var seg := 0.125 - 0.02 * s
		for i in range(1, 9):
			var v: Vector3 = (pts[i] - old[i]) * 0.90
			old[i] = pts[i]
			var wind := Vector3(-0.8, 0.25 + 0.5 * sin(t * 5.0 + i * 0.9 + s * 2.0), 0.6 + 0.6 * sin(t * 3.3 + i * 0.7 + s)) * 3.2
			pts[i] += v + (Vector3(0, -6.0, 0) + wind + bk * 3.5) * dt * dt * 2.2
			pts[i].y = maxf(pts[i].y, 0.08)
		for it in 3:
			for i in range(1, 9):
				var d: Vector3 = pts[i] - pts[i - 1]
				pts[i] = pts[i - 1] + d.normalized() * seg if d.length() > 0.001 else pts[i - 1] + bk * seg
		var side := Vector3(0, 1.0, 0) + tr.basis.x.normalized() * 0.25
		for i in 8:
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			var dir := (b - a).normalized()
			var n := dir.cross(side).normalized()
			var wv := n.cross(dir).normalized()
			var wa := 0.075 + 0.006 * i
			var wb := 0.075 + 0.006 * (i + 1)
			var fold := sin(t * 6.0 - i * 1.1)
			var c := Pal.YEL if fold > -0.2 else Pal.YEL2
			for lay in 2: # a wider strip of ink underneath makes the outline
				var e := 0.026 * (1 - lay)
				var up := (G.cam.global_basis.z * 0.02) * lay
				scarf_mesh.surface_set_color(c if lay else Pal.INK)
				var tip := dir * e
				for q: Vector3 in [a - wv * (wa + e) - tip, a + wv * (wa + e) - tip, b - wv * (wb + e) + tip, a + wv * (wa + e) - tip, b + wv * (wb + e) + tip, b - wv * (wb + e) + tip]:
					scarf_mesh.surface_add_vertex(q + up)
	scarf_mesh.surface_end()
