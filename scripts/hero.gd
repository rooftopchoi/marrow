class_name Hero
extends Node3D
const SK := {
	"Q": {name = "GUTTER REAPER", cd = 5.0, desc = "DASH CLEAN THROUGH THEM"},
	"W": {name = "GRAVE RISER", cd = 8.0, desc = "SWORDS ERUPT. HEAVY STAGGER"},
	"E": {name = "SAINT'S REBUKE", cd = 5.0, desc = "COUNTER A BLUE GLOW HEAD-ON"},
	"R": {name = "ENGINE REQUIEM", cd = 13.0, desc = "REV THE BLADE AND SPIN"},
	"V": {name = "LAST RITES", cd = 1.0, desc = "NEEDS A FULL WRATH GAUGE"},
}
const HOT := Color(1.2, 0.42, 0.08)
const COLD := Color(0.55, 0.85, 1.2)
var rig := Rig.new()
var cds := {"Q": 0.0, "W": 0.0, "E": 0.0, "R": 0.0, "V": 0.0}
var pop := {"Q": 0.0, "W": 0.0, "E": 0.0, "R": 0.0, "V": 0.0}
var radius := 0.4
var hp := 1200.0
var max_hp := 1200.0
var hp_lag := 1200.0
var flasks := 3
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
var saw: MeshInstance3D       # the disc of Engine Requiem
var look := 0                 # see arm()
var bite := 0.0               # flares the disc when it cuts something
var buf := ""
var buf_t := 0.0
var dead := false
var flash := 0.0
var step_t := 0.0
var wish := Vector3.ZERO    # WASD mode
var scarves: Array = []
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

## Which blade he carries, by enchant level: 0-2, 3-4, 5.
func arm(plus: int) -> void:
	var l := 2 if plus >= 5 else (1 if plus >= 3 else 0)
	if l > look and is_inside_tree() and G.fx:
		G.fx.star(rig.j["w"].global_position, HOT, 1.2)
	look = l
	rig.j["w"].mesh = Art.blade(l)

## Heat rising off a +3 or +5 blade: a few embers, never a cloud.
func _smoulder(dt: float) -> void:
	if look == 0 or not visible or randf() > dt * [0.0, 5.0, 14.0][look]:
		return
	var w: Transform3D = rig.j["w"].global_transform
	G.fx._emit(G.fx.spk, w * Vector3(0, 0.05, randf_range(-1.9, -0.7)), Vector3(randf_range(-0.3, 0.3), randf_range(0.8, 1.8), randf_range(-0.3, 0.3)),
		Color(1.3, 0.55, 0.12) if look == 1 else Color(1.4, 1.0, 0.5), 0.05, 0.02, 0.7, 0.8, -0.5)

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
	goal = G.flat(p)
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
func attack(at: Vector3) -> void:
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
	lunge(fwd(), 5.0 if combo < 2 else 7.5, 0.10)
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
			var q := position + fwd() * 1.6
			G.fx.chop(position + Vector3(0, 1.0, 0) + fwd() * 0.3, yaw, HOT, 2.6, 0.24)
			G.fx.ring(q, HOT, 2.5, 0.3)
			G.fx.crack(q, HOT, 1.7)
			G.fx.chunks(q, Color(0.13, 0.12, 0.16, 0), 7, 7.0, 0.15)
			G.fx.sparks(q, Color(1.3, 0.8, 0.2), 14, 10.0, Vector3.UP, 0.9)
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
	cds[k] = SK[k].cd * cdr
	buf = ""
	face(at)
	moving = false
	match k:
		"Q":
			_reaper()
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
	spin_t = 0
	lock = 0.0
	moving = false
	invuln = maxf(invuln, 0.34)
	dash_safe = 0.34
	lunge(fwd(), 23.0, 0.19)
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
		G.main.after(0.04 + i * 0.045, func() -> void: G.fx.fire(position + Vector3(0, 0.2, 0), Color(0.9, 0.28, 0.04), 3, 0.7, 0.5, 1.2))
	G.main.after(0.20, func() -> void:
		var b := position
		_hit(G.foes.filter(func(e): return not e.dead and Geometry3D.get_closest_point_to_segment(G.flat(e.position), a, b).distance_to(G.flat(e.position)) < 0.9 + e.radius), rules.dash_burn, {w = 0.3, stag = 2.0, kb = 0.5, from = a, burn = true}))

func flask() -> void:
	if dead or flasks <= 0 or hp >= max_hp:
		return
	if not can_act():
		buf = "F"
		buf_t = 0.45
		return
	flasks -= 1
	G.main.flasks += 1
	lock = 0.5
	moving = false
	rig.play("drink")
	G.sfx.play("level", -10.0)
	G.main.after(0.25, func() -> void:
		if dead: return
		var gain := max_hp * minf(1.0, 0.5 * flask_mul)
		hp = minf(max_hp, hp + gain)
		G.nums.word(position + Vector3(0, 2.2, 0), "+%d" % int(gain), 1, 0.8)
		G.fx.sparks(position + Vector3(0, 0.8, 0), Color(1.2, 0.7, 0.15), 22, 4.0, Vector3.UP, 0.7, 0.07, 0.8)
		G.fx.ring(position, HOT, 1.8, 0.4))

# ------------------------------------------------------------------ skills
func _reaper() -> void:
	lock = 0.40
	invuln = maxf(invuln, 0.30)
	rig.play("reap")
	G.sfx.play("rev", -5.0)
	var a := position
	var d := fwd()
	var y := yaw
	lunge(d, 34.0, 0.18)
	G.fx.dust(position, 4, 0.7)
	for i in 4:
		G.main.after(0.02 + i * 0.045, func() -> void:
			G.fx.sparks(position + Vector3(0, 0.1, 0), Color(1.3, 0.8, 0.2), 5, 9.0, -d + Vector3.UP * 0.5, 0.35))
	G.main.after(0.17, func() -> void:
		var b := position
		var n := G.foes.filter(func(e): return not e.dead and Geometry3D.get_closest_point_to_segment(G.flat(e.position), a, b + d * 1.2).distance_to(G.flat(e.position)) < 1.35 + e.radius)
		# the wound arrives after him: one tear the length of the dash, and a furrow that stays hot
		G.fx.rip(a + Vector3(0, 0.75, 0) - d * 0.6, b + Vector3(0, 0.75, 0) + d * 1.4, HOT, 0.95, 0.34)
		G.fx.furrow(a, b + d * 1.2, HOT, 1.1, 2.0)
		G.fx.light(a.lerp(b, 0.6) + Vector3(0, 1, 0), HOT, 5.0, 6.0, 0.25)
		G.sfx.play("heavy", -3.0)
		if n.size():
			_hit(n, 3.4, {w = 0.7, stag = 9.0, kb = 1.0, up = 4.0, from = a})
			for e in n.slice(0, 4):
				G.fx.cut(e.chest(), Color(1.3, 0.8, 0.5), 0.8)
			G.main.hitstop(0.10)
			G.main.shake(0.35)
			G.main.split(0.5))

func _grave() -> void:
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
		for i in 6:
			G.main.after(i * 0.055, func() -> void:
				var p: Vector3 = o + d * (1.6 + i * 1.25)
				for s in 1 + i / 2:
					var q := p + Vector3(-d.z, 0, d.x) * (s - i / 2 * 0.5) * 0.95
					G.fx.spike(q, PI * 0.25, randf_range(0.85, 1.05) + i * 0.17) # broad side to the camera
					G.fx.chunks(q, Color(0.13, 0.12, 0.16, 0), 3, 7.0, 0.15)
				G.fx.dust(p, 2, 0.7)
				if i == 5: # the row that counts: tallest swords, the only shock ring
					G.fx.ring(p, HOT, 3.2, 0.35)
					G.fx.light(p + Vector3(0, 1.2, 0), HOT, 5.0, 6.0, 0.3)
				G.sfx.play("clang", -9.0)
				if _hit(G.circle(p, 1.35 + i * 0.12), 1.7, {w = 0.55, stag = 8.0, kb = 0.6, up = 7.5}):
					G.main.hitstop(0.035)
				G.main.shake(0.2)))

func _rebuke() -> void:
	lock = 0.34
	invuln = maxf(invuln, 0.26)
	rig.play("punch")
	lunge(fwd(), 15.0, 0.12)
	G.fx.inward(position + fwd() * 0.9 + Vector3(0, 1.0, 0), COLD, 8, 1.3, 0.09)
	G.main.after(0.09, func() -> void:
		if dead: return
		var p := position + fwd() * 1.3 + Vector3(0, 0.95, 0)
		G.sfx.play("heavy", -5.0)
		G.fx.halo(p + fwd() * 0.6 + Vector3(0, 0.75, 0), yaw, COLD, 2.1, 0.36)
		G.fx.crack(position + fwd() * 1.6, COLD, 1.5, 1.1)
		G.fx.sparks(p, COLD, 14, 14.0, fwd(), 0.35)
		G.fx.light(p + Vector3(0, 0.8, 0), COLD, 2.5, 5.0, 0.2)
		if _hit(G.cone(position, yaw, 2.7, 130), 2.6, {w = 0.6, stag = 12.0, kb = 8.0, up = 3.0, counter = true}):
			G.main.hitstop(0.09)
			G.main.shake(0.35))

func _requiem() -> void:
	spin_t = 1.55
	spin_tick = 0.12
	invuln = maxf(invuln, 0.3)
	rig.play("spin")
	rig.param("heat", 2.2)
	G.sfx.play("engine", -3.0)
	saw = G.fx.saw(position + Vector3(0, 0.95, 0), HOT, 3.2, 1.62)

func _spin(dt: float) -> void:
	spin_t -= dt
	spin_tick -= dt
	rotation.y += dt * 24.0
	var d := G.flat(G.main.drift_to() - position)
	if d.length() > 0.8:
		position += d.normalized() * dt * 4.8
	if spin_tick <= 0:
		spin_tick = 0.098
		var o := Vector3(sin(rotation.y), 0, cos(rotation.y))
		G.fx.sparks(position + o * 2.7 + Vector3(0, 0.15, 0), Color(1.3, 0.8, 0.2), 6, 10.0, o.cross(Vector3.UP) + Vector3.UP * 0.35, 0.3)
		G.sfx.play("slash", -10.0)
		if _hit(G.circle(position, 3.1), 0.85, {w = 0.26, stag = 2.2, kb = -1.2}):
			G.main.hitstop(0.018)
			G.main.shake(0.12)
			bite = 1.0
	if is_instance_valid(saw):
		bite = maxf(0, bite - dt * 9.0)
		saw.position = position + Vector3(0, 0.95, 0)
		saw.set_instance_shader_parameter("arg", bite)
	if spin_t <= 0:
		rig.param("heat", 1.0)
		rotation.y = yaw
		lock = 0.35
		rig.play("slash3", 1.4)
		G.main.after(0.1, func() -> void:
			G.fx.boom(position + fwd() * 0.8, 2.6)
			G.fx.slash(position + Vector3(0, 0.8, 0), yaw, HOT, 3.8, 340, 0.28, 0.0, 0.5)
			G.sfx.play("boom", -2.0)
			G.main.shake(0.6)
			if _hit(G.circle(position, 3.7), 3.6, {w = 0.85, stag = 12.0, kb = 7.0, up = 7.0}):
				G.main.hitstop(0.11))

## Awakening: the world drops to three colours while the blade works.
func _rites(at: Vector3) -> void:
	wrath = 0
	lock = 2.2
	invuln = 2.7
	rig.play("raise")
	rig.param("heat", 3.0)
	G.hud.banner("LAST RITES")
	G.main.slow(0.5)
	G.main.dark = 1.0
	G.sfx.play("charge", -3.0)
	var c := position + G.flat(at - position).limit_length(5.0)
	G.fx.ground(2, c, 6.0, HOT, 2.4)
	for i in 6:
		G.main.after(i * 0.07, func() -> void: G.fx.inward(position + Vector3(0, 2.4, 0), HOT, 9, 3.0, 0.25))
	G.main.after(0.55, func() -> void:
		G.main.ink(1.15)
		visible = false
		G.sfx.play("ult", 0.0))
	for i in 14:
		G.main.after(0.60 + i * 0.075, func() -> void:
			var a := randf() * TAU
			var o := Vector3(cos(a), 0, sin(a))
			position = c - o * 4.0
			var side := Vector3(-o.z, 0, o.x) * randf_range(-2.5, 2.5) + Vector3(0, randf_range(0.5, 1.6), 0)
			G.fx.rip(c + side - o * 6.5, c + side + o * 6.5, Color(1.3, 1.2, 1.0), randf_range(0.35, 0.7), 0.24)
			G.sfx.play("slash", -6.0)
			G.main.shake(0.25)
			_hit(G.circle(c, 6.3), 1.5, {w = 0.4, stag = 4.0, kb = -0.6, up = 2.0}))
	G.main.after(1.78, func() -> void:
		visible = true
		position = G.room.push_out(c + Vector3(2.0, 0, 2.0), radius)
		face(c)
		rig.play("slash3")
		rig.param("heat", 1.0))
	G.main.after(1.81, func() -> void: G.fx.fall(c, PI * 0.25, 2.9, 0.14, 0.95))
	G.main.after(1.95, func() -> void:
		G.main.ink(0.0)
		G.main.flash(Color(1, 0.9, 0.7), 0.9)
		G.main.shake(1.0)
		G.main.split(1.0)
		G.sfx.play("boom", 2.0)
		# one sword, one pillar of light, and an upside-down cross burned into the stone
		var u := Vector3(1, 0, 1).normalized()
		G.fx.beam(c, HOT, 1.9, 16.0, 0.55)
		G.fx.boom(c, 3.6)
		G.fx.ring(c, HOT, 8.0, 0.6)
		G.fx.furrow(c + u * 5.0, c - u * 7.0, HOT, 2.4, 3.0)
		G.fx.furrow(c + u * 2.0 - Vector3(u.z, 0, -u.x) * 3.8, c + u * 2.0 + Vector3(u.z, 0, -u.x) * 3.8, HOT, 2.4, 3.0)
		_hit(G.circle(c, 6.6), 16.0, {w = 1.0, stag = 40.0, kb = 6.0, up = 11.0})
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
	G.fx.blood(position + Vector3(0, 1, 0), G.flat(position - from).normalized(), 10)
	if lock <= 0 and spin_t <= 0:
		rig.play("hurt")
		lock = 0.18
		moving = false
		lunge(G.flat(position - from).normalized(), 5.0, 0.1)
	if hp <= 0:
		hp = 0
		dead = true
		spin_t = 0
		rig.play("flat", 0.4)
		G.main.fallen()
	return true

func _process(dt: float) -> void:
	_smoulder(dt)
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
	flash = maxf(0, flash - dt * 7)
	hp_lag = move_toward(hp_lag, hp, dt * max_hp * 0.35)
	dash_t = maxf(0, dash_t - dt)
	if dash_again and dash_t <= 0:
		dash_again = false
		dash(G.main.dash_to())
	if dash_cd > 0:
		dash_cd -= dt
		if dash_cd <= 0:
			dashes = mini(dash_max, dashes + 1)
			dash_cd = dash_wait if dashes < dash_max else 0.0
	if buf != "" and buf_t > 0 and can_act():
		var k := buf
		buf = ""
		if k == "LMB":
			attack(G.main.aim)
		elif k == "F":
			flask()
		else:
			cast(k, G.main.aim)
	var going := 0.0
	if vel_t > 0:
		vel_t -= dt
		position += vel * dt
	elif spin_t > 0:
		_spin(dt)
	elif can_act():
		var d := wish
		if wish == Vector3.ZERO and moving:
			d = G.flat(goal - position)
			if d.length() < 0.12:
				moving = false
				d = Vector3.ZERO
		if d != Vector3.ZERO:
			going = 1.0
			yaw = lerp_angle(yaw, G.yaw_of(d), minf(1, dt * 18))
			position += d.normalized() * 6.4 * run * dt
			if rig.busy() and rig.ct > 0.2:
				rig.stop()
			step_t += dt
			if step_t > 0.13:
				step_t = 0
				G.fx.sparks(position - fwd() * 1.1 + Vector3(0, 0.05, 0), Color(1.3, 0.75, 0.2), 2, 3.5, -fwd() + Vector3.UP * 0.5, 0.4, 0.05, 0.25)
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
	var tr: Transform3D = rig.j.torso.global_transform
	var t := Time.get_ticks_msec() * 0.001
	scarf_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in 2:
		var pts: Array = scarves[s][0]
		var old: Array = scarves[s][1]
		var anchor := tr * Vector3(-0.10 + s * 0.20, 0.60, 0.26)
		if pts[0].distance_to(anchor) > 3.0:
			for i in 9:
				pts[i] = anchor
				old[i] = anchor
		pts[0] = anchor
		var bk := tr.basis.z.normalized()
		var seg := 0.17 + s * 0.03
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
		var side := tr.basis.x.normalized() * 0.5 + Vector3(0, 0.6, 0)
		for i in 8:
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			var dir := (b - a).normalized()
			var n := dir.cross(side).normalized()
			var wv := n.cross(dir).normalized()
			var wa := 0.13 + 0.03 * sin(i * 1.3)
			var wb := 0.13 + 0.03 * sin((i + 1) * 1.3)
			if i == 7:
				wb = 0.02
			var fold := sin(t * 6.0 - i * 1.1 + s * 2.0)
			var c := Color("d63a2a") if fold > 0.45 else (Color("ab1c22") if fold > -0.35 else Color("7a0f1c"))
			scarf_mesh.surface_set_color(c)
			for q: Vector3 in [a - wv * wa, a + wv * wa, b - wv * wb, a + wv * wa, b + wv * wb, b - wv * wb]:
				scarf_mesh.surface_add_vertex(q)
	scarf_mesh.surface_end()
