class_name Hero
extends Node3D
## Every number of every skill. The code below and the tooltips (tip.gd) both read these, so they cannot disagree.
## Lengths in metres, times in seconds, dmg in times attack, stag in stagger. `wide` is measured from the middle out.
## What says 0 here does nothing until the skill tree (bones.gd) raises it. In a game always read `sk`, which is this with the tree on top.
## F is held down: the bar fills for `full`, and letting go `at`, give or take `tol`, is the perfect moment.
const SK := {
	"Q": {name = "SIX FEET AWAY", cd = 5.0, dmg = 3.4, stag = 9.0, speed = 24.0, reach = 11.0, wide = 1.5, wait = 0.10, back = 0.0},
	"W": {name = "BONE ORCHARD", cd = 8.0, dmg = 1.7, stag = 8.0, rows = 6, first = 1.6, gap = 1.25, wide = 1.35, grow = 0.12, guard = 0.0, hold = 4.0},
	"E": {name = "LANTERN OUT", cd = 5.0, dmg = 2.6, stag = 12.0, reach = 2.7, deg = 130.0, speed = 15.0, time = 0.12, heal = 0.0},
	"R": {name = "TURNING SOIL", cd = 13.0, dmg = 0.85, stag = 2.2, time = 1.55, tick = 0.098, wide = 3.1, drift = 4.8, end = 3.6, end_stag = 12.0, end_wide = 3.7, guard = 0.0},
	"F": {name = "BREAKING GROUND", cd = 9.0, dmg = 2.6, stag = 16.0, reach = 6.5, time = 0.42, high = 2.3, wide = 2.1,
		at = 1.5, tol = 0.13, full = 2.1, brace = 0.5, end = 10.0, end_stag = 60.0, end_wide = 6.2, rings = 3, gap = 0.09, again = 0.0},
	"V": {name = "LAST RITES", cd = 1.0, dmg = 1.5, stag = 4.0, cuts = 14, wide = 6.3, far = 5.0, end = 16.0, end_stag = 40.0, end_wide = 6.6, heal = 0.0},
}
const DASH := {speed = 23.0, time = 0.19, safe = 0.50, wait = 2.21} # safe: nothing hurts him for so long, and that outlasts the dash itself
const SIP := 0.5             # how much of his health a bottle gives back
const NEAR := 1.9            # how close to a foe's edge he walks before he swings
const HOT := Pal.HOT
const COLD := Pal.COLD
var rig := Rig.new()
var cds := {"Q": 0.0, "W": 0.0, "E": 0.0, "R": 0.0, "F": 0.0, "V": 0.0} # skills go by the letter they started on; which key that is now: see Keys
var pop := {"Q": 0.0, "W": 0.0, "E": 0.0, "R": 0.0, "F": 0.0, "V": 0.0}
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
var dash_wait := 2.21       # seconds to win back a dash
var flask_mul := 1.0
var marrow := false
var sk := {}                # SK, with what is lit in the skill tree
var guard_t := 0.0          # W took hold of somebody: he takes less for so long
var guard_p := 0.0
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
var tail := 0.0              # the last part of a swing: he cannot strike yet, but his feet are free
var combo_t := 0.0
var dashes := 2
var dash_cd := 0.0
var dash_t := 0.0
var dash_again := false
var dash_safe := 0.0        # the part of invuln that a dash paid for
var pale := false            # and he looks it
var dodge_wait := 0.0
var cuts: Array = []        # Q, on its way: [node, place, direction, metres to go, who has been hit, until the next spark, where the scar has got to, the whole way, its share of the damage]
var rites_t := 0.0          # LAST RITES is doing the killing
var spin_t := 0.0
var spin_tick := 0.0
var saw: MeshInstance3D       # the disc of R
var look := 0                 # see arm()
var plus := 0
var eye: MeshInstance3D       # only on a +10
var bite := 0.0               # flares the disc when it cuts something
var dig := -1.0               # seconds since F went down, as shown by the bar. -1: he is not at it
var dig_go := false           # the key has been let go
var dig_down := false         # he has landed and the hammer is in the ground
var dig_far := 0.0            # how far this leap goes
var dig_tick := 0.0
var dug := [0.0, "", 9.0]     # how the last one went: where the bar stood, what it was ("good", "soon", "late"), how long ago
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
	rig.stride = 50
	rig.runs = "hero_run"
	var xr := ShaderMaterial.new()
	xr.shader = load("res://shaders/xray.gdshader")
	xr.render_priority = 5
	for part in rig.mis:
		if part != rig.j["w"]: # what is stuck in the ground is not behind a wall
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

## Which hammer he carries, by enchant level: Art.tier() has the steps.
func arm(level: int) -> void:
	plus = level
	var l := Art.tier(plus)
	if l > look and is_inside_tree() and G.fx:
		G.fx.star(rig.j["w"].global_position, HOT, 1.2)
	look = l
	rig.j["w"].mesh = Art.hammer(plus)
	if (l >= 5) != (eye != null):
		if eye:
			eye.queue_free()
			eye = null
		else:
			eye = MeshInstance3D.new()
			eye.mesh = Art.eye()
			eye.position = Art.EYE
			rig.j["w"].add_child(eye)

## From +7 both axe heads are jaws. The third blow of the combo closes them.
func _snap() -> void:
	if look < 3:
		return
	rig.j["w"].mesh = Art.hammer(plus, true)
	G.sfx.play("clang", -14.0)
	G.main.after(0.2, func() -> void: rig.j["w"].mesh = Art.hammer(plus))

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
	G.fx._emit(G.fx.spk, w * Vector3(randf_range(-0.5, 0.5), 0.05, -Art.HAMMER + randf_range(-0.3, 0.3)), Vector3(randf_range(-0.3, 0.3), randf_range(0.8, 1.8), randf_range(-0.3, 0.3)),
		HOT if look == 1 else Color.WHITE, 0.11, 0.04, 0.7, 0.8, -0.5)

## Reads what he starts with (or wears, with items on) and the skill tree. Always from scratch, so taking something back is clean.
func recalc() -> void:
	var s: Dictionary = Bones.hero(G.bag.stats())
	sk = Bones.skills()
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
	dash_wait = DASH.wait * (1.0 - s.dash - G.bag.tonic("dash"))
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
	return not dead and lock <= 0 and spin_t <= 0 and dig < 0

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
## He was sent somewhere: a swing that was only waiting for its turn is off.
func enough() -> void:
	if buf == "LMB":
		buf = ""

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
		tail = 0.13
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
		tail = 0.20
		rig.play("slash3")
		G.main.after(0.16, func() -> void:
			if dead: return
			G.sfx.play("heavy", -4.0)
			_snap()
			var q := position + fwd() * 1.6
			G.fx.chop(position + Vector3(0, 1.0, 0) + fwd() * 0.3, yaw, HOT, 2.6, 0.24)
			G.fx.ring(q, HOT, 2.5, 0.3)
			var under := position + fwd() * 2.3 # where the head comes down
			G.fx.crack(under, HOT, 1.7)
			G.fx.chunks(under, Pal.STONE, 7, 7.0, 0.15)
			G.fx.sparks(under, Pal.SPARK, 14, 10.0, Vector3.UP, 0.9)
			G.main.shake(0.3)
			if _hit(G.circle(q, 1.9), 2.3, {w = 0.6, stag = 6.0, kb = 3.0, up = 5.0}):
				G.main.hitstop(0.085))

func cast(k: String, at: Vector3) -> void:
	if dead:
		return
	if k == "V" and wrath < 100.0:
		G.sfx.play("deny", -14.0)
		return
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
	cds[k] = sk[k].cd * cdr
	buf = ""
	face(at)
	moving = false
	match k:
		"Q":
			_send()
			if twin:
				G.main.after(0.26, func() -> void:
					if not dead:
						lock = 0
						face(G.main.aim)
						_send(true))
		"W": _grave()
		"E": _rebuke()
		"R": _requiem()
		"F": _leap(at)
		"V":
			rites_t = 2.1 # its last blow lands at 1.95
			_rites(at)

## Another place: nothing from the last one can be finished here.
func forget() -> void:
	_unspin()
	_undig()
	cuts.clear()
	guard_t = 0.0
	dug = [0.0, "", 9.0]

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
	_undig()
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

## PICKET FENCE: a ring of bone round his feet for as long as it holds.
func _fenced(dt: float) -> void:
	if guard_t <= 0:
		return
	guard_t -= dt
	guard_p -= dt
	if guard_p <= 0:
		guard_p = 0.45
		G.fx.ring(position, Pal.BONE, 1.0, 0.45)

## For as long as a dash keeps him safe he is all one pale colour, so that the player can see when it ends.
func _untouched() -> void:
	var on := dash_safe > 0 and not dead
	if on != pale:
		pale = on
		rig.param("glow", Vector4(Pal.CREAM.r, Pal.CREAM.g, Pal.CREAM.b, 0.72 if on else 0.0))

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

## Gives back this share of his health.
func _mend(part: float) -> void:
	var gain := minf(max_hp - hp, max_hp * part)
	if gain < 1.0 or dead:
		return
	hp += gain
	G.nums.word(position + Vector3(0, 2.2, 0), "+%d" % int(gain), 1, 0.8)
	G.fx.sparks(position + Vector3(0, 0.8, 0), HOT, 12, 3.5, Vector3.UP, 0.6, 0.07, 0.8)

## One empty bottle is full again.
func refill() -> void:
	if false in bottles:
		bottles[bottles.find(false)] = true

# ------------------------------------------------------------------ skills
## SIX FEET AWAY: he swings, and the cut goes on without him.
func _send(flip := false) -> void:
	var s: Dictionary = sk.Q
	lock = 0.32
	rig.play("send2" if flip else "send")
	G.sfx.play("rev", -8.0)
	G.main.after(s.wait, func() -> void:
		if dead: return
		var d := fwd()
		var o := G.flat(position) + d * 0.8
		var far := _open(o, d, s.reach - 0.8)
		G.fx.slash(position + Vector3(0, 0.9, 0), yaw, HOT, 2.5, 170, 0.20, 0.12, 0.5, flip)
		G.fx.dust(position, 3, 0.6)
		G.sfx.play("slash", -1.0)
		G.sfx.play("heavy", -7.0)
		G.main.shake(0.22)
		cuts.append([G.fx.crescent(o, yaw, HOT, s.wide * 1.12, far / s.speed + 0.10, flip), o, d, far, [], 0.0, o, far, 1.0]))

## How far a cut gets before a house or the edge of the place stops it. It goes over anything smaller.
func _open(o: Vector3, d: Vector3, far: float) -> float:
	var l := 0.0
	while l < far:
		var p := o + d * l
		if maxf(absf(p.x), absf(p.z)) > Room.R + 0.6 or G.room.solids.any(func(w): return w[1] >= 0.6 and G.flat(p - w[0]).length() < w[1]):
			break
		l += 0.25
	return minf(l, far)

## The cuts on their way. Each goes through everyone, and hits everyone once.
func _fly(dt: float) -> void:
	var s: Dictionary = sk.Q
	for i in range(cuts.size() - 1, -1, -1):
		var c: Array = cuts[i]
		var was: Vector3 = c[1]
		var step: float = minf(s.speed * dt, c[3])
		c[1] += c[2] * step
		c[3] -= step
		c[5] -= dt
		if is_instance_valid(c[0]):
			c[0].position += c[2] * step
		if c[5] <= 0: # what it throws up on the way
			c[5] = 0.035
			var side: Vector3 = Vector3(-c[2].z, 0, c[2].x) * float(s.wide)
			for q: float in [-0.8, 0.8]:
				G.fx.sparks(c[1] + side * q + Vector3(0, 0.15, 0), Pal.SPARK, 2, 7.0, -c[2] + Vector3.UP * 0.6, 0.4)
			G.fx.chunks(c[1] + side * randf_range(-0.7, 0.7), Pal.STONE, 1, 5.0, 0.13)
			G.fx.light(c[1], 4.6, 0.14)
		if c[1].distance_to(c[6]) > 1.8 or c[3] <= 0: # the scar it leaves, a stretch at a time
			G.fx.furrow(c[6] - c[2] * 0.3, c[1], HOT, 0.8, 1.3)
			c[6] = c[1]
		var n: Array = _along(was, c[1], s.wide).filter(func(e): return not e in c[4])
		if n.size():
			if c[4].is_empty():
				G.main.hitstop(0.06)
				G.main.split(0.4)
			c[4].append_array(n)
			for e in n.slice(0, 4):
				G.fx.cut(e.chest(), HOT, 1.3)
			G.sfx.play("heavy", -5.0)
			G.main.shake(0.28)
			_hit(n, s.dmg * c[8], {by = "Q", w = 0.7, stag = s.stag * c[8], kb = 1.6, up = 4.0, from = c[1] - c[2] * 2.0})
		if c[3] <= 0 and s.back > 0 and c[8] == 1.0 and c[7] > 1.0: # NOTHING STAYS BURIED
			var home: Vector3 = -c[2]
			G.fx.ring(c[1], HOT, 1.8, 0.25)
			G.sfx.play("slash", -4.0)
			cuts[i] = [G.fx.crescent(c[1], G.yaw_of(home), HOT, s.wide * 1.12, c[7] / s.speed + 0.10, true), c[1], home, c[7], [], 0.0, c[1], c[7], s.back]
		elif c[3] <= 0:
			G.fx.star(c[1] + Vector3(0, 0.6, 0), HOT, 0.9)
			G.fx.chunks(c[1], Pal.STONE, 6, 7.0, 0.18)
			G.fx.dust(c[1], 3, 0.7)
			cuts.erase(c)

## Everyone within w of the line from a to b.
func _along(a: Vector3, b: Vector3, w: float) -> Array:
	return G.foes.filter(func(e): return not e.dead and Geometry3D.get_closest_point_to_segment(G.flat(e.position), G.flat(a), G.flat(b)).distance_to(G.flat(e.position)) < w + e.radius)

func _grave() -> void:
	var s: Dictionary = sk.W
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
		for i in rows:
			G.main.after(i * 0.055, func() -> void:
				var p: Vector3 = spots[i]
				for c in 1 + i / 2:
					var q := p + Vector3(-d.z, 0, d.x) * (c - i / 2 * 0.5) * 0.95
					G.fx.spike(q, PI * 0.25, randf_range(0.85, 1.05) + i * 0.17) # broad side to the camera
					G.fx.chunks(q, Pal.STONE, 3, 7.0, 0.15)
				G.fx.dust(p, 2, 0.7)
				if i == rows - 1: # the row that counts: tallest rib, the only shock ring
					G.fx.ring(p, HOT, 3.2, 0.35)
				G.sfx.play("clang", -9.0)
				if _hit(G.circle(p, s.wide + i * s.grow), s.dmg, {by = "W", w = 0.55, stag = s.stag, kb = 0.6, up = 7.5}):
					G.main.hitstop(0.035)
					if s.guard > 0:
						guard_t = s.hold
						guard_p = 0.0
				G.main.shake(0.2)))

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
	var s: Dictionary = sk.E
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
		var before: int = G.main.counters
		if _hit(G.cone(position, yaw, s.reach, s.deg), s.dmg, {by = "E", w = 0.6, stag = s.stag, kb = 8.0, up = 3.0, counter = true}):
			_mend(s.heal * (3.0 if G.main.counters > before else 1.0))
			G.main.hitstop(0.09)
			G.main.shake(0.35))

func _requiem() -> void:
	spin_t = sk.R.time
	spin_tick = 0.12
	invuln = maxf(invuln, 0.3)
	rig.play("spin")
	rig.param("heat", 2.2)
	G.sfx.play("engine", -3.0)
	saw = G.fx.whirl(position + Vector3(0, 0.95, 0), HOT, 3.2, 1.62)

## The disc and the heat go with the spin, however it ended.
func _unspin() -> void:
	if spin_t > 0:
		rig.param("heat", 1.0)
	spin_t = 0.0
	if is_instance_valid(saw):
		saw.queue_free()

func _spin(dt: float) -> void:
	var s: Dictionary = sk.R
	spin_t -= dt
	spin_tick -= dt
	rotation.y += dt * 24.0
	var d := G.flat(G.main.aim - position)
	if d.length() > 0.8:
		position += d.normalized() * dt * s.drift
	if spin_tick <= 0:
		spin_tick = s.tick
		var o := Vector3(sin(rotation.y), 0, cos(rotation.y))
		G.fx.sparks(position + o * (s.wide - 0.4) + Vector3(0, 0.15, 0), Pal.SPARK, 6, 10.0, o.cross(Vector3.UP) + Vector3.UP * 0.35, 0.3)
		G.sfx.play("slash", -10.0)
		if _hit(G.circle(position, s.wide), s.dmg, {by = "R", w = 0.26, stag = s.stag, kb = -1.2}):
			G.main.hitstop(0.018)
			G.main.shake(0.12)
			bite = 1.0
	if is_instance_valid(saw):
		bite = maxf(0, bite - dt * 9.0)
		saw.position = position + Vector3(0, 0.95, 0)
		saw.set_instance_shader_parameter("arg", bite)
	if spin_t <= 0:
		_unspin()
		rig.param("heat", 1.0)
		rotation.y = yaw
		lock = 0.35
		rig.play("slash3", 1.4)
		G.main.after(0.1, func() -> void:
			G.fx.boom(position + fwd() * 0.8, 2.6)
			G.fx.slash(position + Vector3(0, 0.8, 0), yaw, HOT, 3.8, 340, 0.28, 0.0, 0.5)
			G.sfx.play("boom", -2.0)
			G.main.shake(0.6)
			if _hit(G.circle(position, s.end_wide), s.end, {by = "R", w = 0.85, stag = s.end_stag, kb = 7.0, up = 7.0}):
				G.main.hitstop(0.11))

## BREAKING GROUND. One long movement on one held key: up, down with the hammer first, and then wait for it.
func _leap(at: Vector3) -> void:
	var s: Dictionary = sk.F
	dig = 0.0
	dig_go = false
	dig_down = false
	dig_tick = 0.0
	dug = [0.0, "", 9.0]
	dig_far = minf(G.flat(at - position).length(), s.reach)
	vel_t = 0.0
	invuln = maxf(invuln, s.time + 0.10)
	rig.play("leap")
	G.sfx.play("dash", -5.0)
	G.sfx.play("rev", -9.0)
	G.fx.dust(position, 6, 0.8)
	G.fx.ring(position, HOT, 1.5, 0.25)

## The key came up. In the air that means a leap and nothing more.
func let_go() -> void:
	if dig >= 0:
		dig_go = true

## Is this the moment?
func ripe() -> bool:
	return dig >= 0 and absf(dig - sk.F.at) <= sk.F.tol

func _dig(dt: float) -> void:
	var s: Dictionary = sk.F
	var was := ripe()
	dig += dt
	if not dig_down:
		var p := minf(dig / s.time, 1.0)
		rig.position.y = s.high * 4.0 * p * (1.0 - p)
		position += fwd() * dig_far * minf(dt, s.time - (dig - dt)) / s.time
		if p >= 1.0:
			_land()
		return
	if ripe() and not was:
		G.sfx.play("glint", -6.0)
	if dig_go or dig >= s.full:
		var how := "good" if ripe() else ("soon" if dig < s.at else "late")
		var at := dig
		_undig()
		dug = [at, how, 0.0]
		if how == "good":
			_quake()
		else:
			_pull(how)
		return
	dig_tick -= dt
	if dig_tick <= 0: # the ground is already working loose, further out every time
		dig_tick = 0.13
		var k := clampf(dig / s.at, 0.0, 1.0)
		var o := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(0.8, 1.2 + s.end_wide * 0.6 * k)
		G.fx.chunks(position + o, Pal.STONE, 2, 3.0 + 4.0 * k, 0.12)
		G.fx.dust(position + o, 1, 0.45)
		G.fx.crack(position + o * 0.6, HOT, 0.6 + 0.8 * k, 0.7)
		G.sfx.play("clang", -26.0 + 10.0 * k)
		G.main.shake(0.12 + 0.16 * k)

func _land() -> void:
	var s: Dictionary = sk.F
	dig_down = true
	rig.position.y = 0.0
	rig.play("plant")
	position = G.room.push_out(position, radius)
	G.fx.chop(position + Vector3(0, 1.0, 0), yaw, HOT, 2.4)
	G.fx.boom(position + fwd() * 1.7, 1.5)
	G.sfx.play("heavy", -3.0)
	G.sfx.play("boom", -6.0)
	G.main.shake(0.45)
	if _hit(G.circle(position, s.wide), s.dmg, {by = "F", w = 0.65, stag = s.stag, kb = 2.5, up = 5.0}):
		G.main.hitstop(0.06)
	if dig_go: # only a leap
		_undig()
		lock = 0.22
		rig.play("land")

## Too early or too late: the hammer comes out and that is all.
func _pull(how: String) -> void:
	lock = 0.30
	rig.play("land")
	G.nums.word(position + Vector3(0, 2.5, 0), "TOO SOON" if how == "soon" else "TOO LATE", 0, 0.8, 0.8)
	G.fx.chunks(position + fwd() * 1.8, Pal.STONE, 6, 6.0, 0.16)
	G.fx.dust(position, 3, 0.6)
	G.sfx.play("deny", -8.0)

## On the moment: the ground goes, in rings, starting from him. Each ring hits what it reaches, once.
func _quake() -> void:
	var s: Dictionary = sk.F
	var c := G.flat(position)
	lock = 0.55
	invuln = maxf(invuln, 0.55)
	rig.play("quake")
	_perfect("GROUND BROKEN", c + Vector3(0, 2.8, 0))
	G.fx.beam(c, HOT, 1.2, 14.0, 0.45)
	_rings(c, 1.0)
	if s.again > 0: # AFTERSHOCK
		G.main.after(1.0, func() -> void:
			if not dead: _rings(c, s.again))

## part: how much of the damage. The first time it is all of it.
func _rings(c: Vector3, part: float) -> void:
	var s: Dictionary = sk.F
	var hit := []
	for i in 9: # the cracks run ahead of it
		var o := Vector3.FORWARD.rotated(Vector3.UP, TAU * (i + randf_range(-0.2, 0.2)) / 9.0)
		G.fx.furrow(c + o * 0.7, c + o * (s.end_wide + randf_range(-0.6, 0.5)), HOT, 1.3, 2.6)
	for n: int in s.rings:
		G.main.after(0.02 + n * s.gap, func() -> void:
			if dead: return
			var r: float = s.end_wide * (n + 1.0) / s.rings
			var many := 5 + n * 4
			for i in many:
				var a := TAU * (i + 0.5 * (n % 2)) / many
				var o := Vector3.FORWARD.rotated(Vector3.UP, a)
				var q := c + o * (r - 0.75)
				if G.room.push_out(q, 0.1).distance_to(q) > 0.05: # not through a wall
					continue
				G.fx.heave(q, G.yaw_of(o), randf_range(0.75, 1.0) * (0.72 + 0.22 * n), 0.75 - n * 0.06)
				if i % 2 == 0:
					G.fx.chunks(q, Pal.STONE, 3, 8.5, 0.20)
					G.fx.puffs(q + Vector3(0, 0.3, 0), Pal.DUST, 1, 0.9, 0.5, 2.0)
			G.fx.ring(c, HOT, r * 1.15, 0.32)
			G.fx.crack(c, HOT, r * 0.8, 2.6)
			G.sfx.play("boom", 1.0 - n * 2.0)
			G.main.shake(1.0 - n * 0.15)
			var l := G.circle(c, r).filter(func(e): return not e in hit)
			hit.append_array(l)
			if _hit(l, s.end * part, {by = "F", w = 1.0, stag = s.end_stag * part, kb = 4.0, up = 10.0, from = c}):
				G.main.hitstop(0.10 if n == 0 else 0.05))

## The hammer is out of the ground, however that came about.
func _undig() -> void:
	dig = -1.0
	dig_go = false
	dig_down = false
	rig.position.y = 0.0

## Awakening: three inks, while the hammer works.
func _rites(at: Vector3) -> void:
	var s: Dictionary = sk.V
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
			_hit(G.circle(c, s.wide), s.dmg, {by = "V", w = 0.4, stag = s.stag, kb = -0.6, up = 2.0}))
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
		_hit(G.circle(c, s.end_wide), s.end, {by = "V", w = 1.0, stag = s.end_stag, kb = 6.0, up = 11.0})
		_mend(s.heal)
		G.main.hitstop(0.16))

func wound(a: float, from: Vector3) -> bool:
	if G.main.won: # what was still in the air when the boss went down does not take the chest away from him
		return false
	if invuln > 0 or dead:
		if dash_safe > 0 and dodge_wait <= 0 and not dead:
			dodge_wait = DASH.safe
			G.main.dodges += 1
			G.nums.word(position + Vector3(0, 2.4, 0), "DODGED", 1, 0.8, 0.7)
			G.sfx.play("glint", -8.0)
		return false
	a *= taken * (sk.F.brace if dig_down else 1.0) * (1.0 - sk.R.guard if spin_t > 0 else 1.0) * (1.0 - sk.W.guard if guard_t > 0 else 1.0)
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
	if lock <= 0 and spin_t <= 0 and dig < 0:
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
	if lock <= 0:
		tail = 0.0
	invuln = maxf(0, invuln - dt)
	dash_safe = maxf(0, dash_safe - dt)
	dodge_wait = maxf(0, dodge_wait - dt)
	rites_t = maxf(0, rites_t - dt)
	owed = maxf(0, owed - dt)
	combo_t = maxf(0, combo_t - dt)
	buf_t = maxf(0, buf_t - dt)
	dug[2] += dt
	_fenced(dt)
	_fly(dt)
	_untouched()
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
	elif dig >= 0:
		_dig(dt)
	elif can_act() or moving and lock <= tail and not dead: # once the blow is out he can walk out of a swing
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
