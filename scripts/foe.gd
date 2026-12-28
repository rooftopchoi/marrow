class_name Foe
extends Node3D
const DEF := {
	"thug": {hp = 7000.0, speed = 3.3, radius = 0.40, tall = 1.7, idle = "thug_idle", dmg = 95.0, reach = 1.7, xp = 1, scale = 1.05, rate = 12.0},
	"gunner": {hp = 6000.0, speed = 2.6, radius = 0.42, tall = 1.9, idle = "gunner_idle", dmg = 85.0, reach = 7.5, xp = 1, scale = 1.05, rate = 10.0},
	"brute": {hp = 42000.0, speed = 2.1, radius = 0.75, tall = 2.5, idle = "brute_idle", dmg = 230.0, reach = 2.5, xp = 5, scale = 1.15, rate = 7.0},
	"boss": {hp = 1000000.0, speed = 2.3, radius = 1.15, tall = 4.4, idle = "boss_idle", dmg = 280.0, reach = 4.2, xp = 50, scale = 1.75, rate = 5.5},
	"dummy": {hp = 1e7, speed = 0.0, radius = 0.5, tall = 2.2, idle = "idle", dmg = 60.0, reach = 3.2, xp = 0, scale = 1.0, rate = 5.5}, # see dummy.gd
	"clot": {hp = 5200.0, speed = 2.7, radius = 0.45, tall = 1.0, idle = "idle", dmg = 150.0, reach = 1.5, xp = 1, scale = 1.0, rate = 9.0},
	# the fight in the fourth chamber, see heart.gd
	"heart": {hp = 760000.0, speed = 0.0, radius = 1.6, tall = 4.2, idle = "idle", dmg = 260.0, reach = 99.0, xp = 50, scale = 1.0, rate = 5.5},
	"artery": {hp = 40000.0, speed = 0.0, radius = 0.75, tall = 1.5, idle = "idle", dmg = 0.0, reach = 0.0, xp = 0, scale = 1.0, rate = 5.5},
}
var kind := "thug"
var boss := false
var big := false             # super-armour: no launch, no flinch
var rooted := false          # never moves, whatever hits it
var errand: Foe = null       # a clot on its way to the heart has no time for the digger
var rig: Rig
var hp := 1.0
var max_hp := 1.0
var hp_lag := 1.0
var hurt_t := 0.0
var radius := 0.4
var tall := 1.8
var dmg := 100.0
var speed := 3.0
var reach := 1.6
var rate := 10.0
var yaw := 0.0
var dead := false
var die_t := 0.0
var vy := 0.0
var kb := Vector3.ZERO
var stun := 0.0
var flash := 0.0
var spawn_t := 0.6
var cd := 1.0
var orbit := 0.0
# current attack
var act := ""
var act_t := 0.0
var act_id := 0
var tele: Array = []
var aim := Vector3.ZERO
var blue := false            # counter window open
var charging := false
var hitonce := false
# stagger
var stag := 0.0
var stag_max := 60.0
var broken := 0.0
var facing: MeshInstance3D
var phase2 := false
var check := -1.0            # stagger-check timer
var last := ""
var sanct := [0.75, 0.25]    # hp fractions that trigger the safe-zone wipe
var safe: Array = []
const FRONT := 0.96          # half-angle of the counter arc; same value draws the blue horn
const KNEEL := [2.2, 2.6]    # seconds on its knees after a counter: anyone, a boss
const SOFT := 1.6            # what it takes while it is down
const RIPOSTE := 2.5         # how much harder a counter hits

func setup(k: String, mult: float, dm: float) -> void:
	kind = k
	var d: Dictionary = DEF[k]
	boss = k in ["boss", "heart"]
	rooted = k in ["heart", "artery", "dummy"]
	big = boss or k in ["brute", "artery", "dummy"]
	max_hp = d.hp * mult
	hp = max_hp
	hp_lag = hp
	radius = d.radius
	tall = d.tall
	dmg = d.dmg * dm
	speed = d.speed * randf_range(0.92, 1.1)
	reach = d.reach
	rate = d.rate
	orbit = randf() * TAU
	stag_max = 170.0 if boss else 45.0
	rig = Art.rig(k)
	add_child(rig)
	rig.setup(Art.foe(k), d.idle)
	rig.scale = Vector3.ONE * d.scale * Rig.size(k) * (randf_range(0.94, 1.08) if not big else 1.0)
	if k == "thug":
		var c := randf_range(0.88, 1.06)
		rig.param("dye", Vector4(c * randf_range(0.94, 1.06), c, c * randf_range(0.92, 1.06), 1))
	yaw = randf() * TAU
	cd = randf_range(0.6, 1.8)
	if big and k != "artery":
		facing = MeshInstance3D.new()
		facing.mesh = G.fx.plane
		facing.material_override = G.fx._mat("ground")
		facing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		facing.set_instance_shader_parameter("kind", 7)
		facing.position.y = 0.10
		facing.scale = Vector3.ONE * (radius * 1.75)
		add_child(facing)
	if boss:
		spawn_t = 2.4
		cd = 1.0
		rig.play("channel")

## Called once it stands where it is going to stand.
func settle() -> void:
	pass

## How much of a blow gets through.
func soak() -> float:
	return 1.0

func chest() -> Vector3:
	return position + Vector3(0, tall * 0.55, 0)

func fwd() -> Vector3:
	return G.dir_of(yaw)

func _tele(kindi: int, p: Vector3, r: float, t: float, y := 0.0, arg := 0.0, l := 0.0) -> void:
	tele.append(G.fx.ground(kindi, p, r, Pal.DANGER, t, y, arg, l))

func _cancel() -> void:
	if act == "sanctuary" and G.room:
		G.room.wake()
	act = ""
	act_id += 1
	charging = false
	if blue:
		blue = false
		facing.set_instance_shader_parameter("arg", 0.0)
		rig.param("glow", Vector4(0, 0, 0, 0))
	for t in tele:
		if is_instance_valid(t):
			t.queue_free()
	tele.clear()

## Runs f after t seconds unless this attack gets interrupted first.
func _at(t: float, f: Callable) -> void:
	var id := act_id
	G.main.after(t, func() -> void:
		if is_instance_valid(self) and not dead and act_id == id:
			f.call())

func _begin(n: String, clip: String, dur: float, sp := 1.0) -> void:
	_cancel()
	act = n
	last = n
	act_t = dur
	hitonce = false
	rig.play(clip, sp)

func _strike(p: Vector3, r: float, m := 1.0, deg := 360.0) -> void:
	var h: Hero = G.hero
	var v := G.flat(h.position - p)
	if v.length() < r + h.radius and (deg >= 360 or v.length() < 0.5 or v.normalized().dot(fwd()) > cos(deg_to_rad(deg * 0.5))):
		h.wound(dmg * m * randf_range(0.9, 1.1), position)

# ------------------------------------------------------------------ taking damage
func hurt(a: float, o := {}) -> void:
	if dead or spawn_t > 0 and boss:
		return
	var from: Vector3 = o.get("from", G.hero.position)
	var away := G.flat(position - from).normalized()
	var is_back := away.dot(fwd()) > 0.45
	var rules: Dictionary = G.hero.rules
	if G.hero.owed > 0 and not o.get("burn", false) and not o.get("proc", false):
		G.hero.owed = 0.0
		is_back = true
	var w: float = o.get("w", 0.3)
	var head_on := is_frontal()
	var countered: bool = o.get("counter", false) and blue and head_on
	if o.get("counter", false) and blue and not head_on:
		G.nums.word(position + Vector3(0, tall + 0.4, 0), "ONLY FROM THE FRONT", 0, 0.7, 0.9)
		G.sfx.play("deny", -6.0)
	var crit: bool = randf() < G.hero.crit + (0.10 if is_back else 0.0) or countered
	a *= soak() * randf_range(0.9, 1.1) * (G.hero.crit_dmg if crit else 1.0) * (G.hero.back if is_back else 1.0) * (SOFT * (1.0 + rules.kneel_dmg) if broken > 0 else 1.0)
	if hp < max_hp * 0.25:
		a *= 1.0 + rules.execute
	if countered:
		a *= RIPOSTE
	hp -= a
	hurt_t = 2.5
	flash = 0.45 if big else 0.75
	var style := 3 if countered else (2 if is_back and big else 0)
	G.nums.hit(position + Vector3(0, tall * 0.92, 0), a, crit, style if style != 2 or not crit else 2, w, "BACK ATTACK" if is_back and big and w > 0.3 else "")
	G.main.tally(a, is_back)
	G.fx.star(chest() + (G.cam.global_basis.z * 0.6), Hero.HOT if not countered else Hero.COLD, 0.5 + w * 0.9)
	if kind == "dummy": # straw
		G.fx.chunks(chest(), Pal.BON2, int(3 + w * 8), 6.0, 0.10)
	else:
		G.fx.spill(chest(), away, int(3 + w * 9), 0.7 + w * 0.6)
	G.sfx.play("hit", -9.0 + w * 4.0)
	if crit:
		G.sfx.play("crit", -12.0)
		if G.hero.marrow and not o.get("proc", false) and w > 0.3 and randf() < 0.5:
			var p := position
			G.main.after(0.07, func() -> void:
				G.fx.boom(p, 1.5)
				for e in G.circle(p, 1.7):
					e.hurt(G.hero.atk * 1.2, {w = 0.35, proc = true, kb = 1.0}))
	if countered:
		_countered()
	var sg: float = o.get("stag", 1.0) * G.hero.stag_mul
	if big and broken <= 0:
		stag += sg
		if stag >= stag_max:
			_break()
	elif not big:
		_cancel()
		kb = away * o.get("kb", 2.0)
		var up: float = o.get("up", 0.0)
		if up > 0 or position.y > 0.05:
			vy = maxf(up, 2.6)
			stun = 0.35
			rig.play("air")
		else:
			stun = 0.32
			rig.play("hurt")
	if boss:
		_milestones()
	if hp <= 0:
		_die(away, w)

## What a boss does once its health has fallen far enough.
func _milestones() -> void:
	if not phase2 and hp < max_hp * 0.5 and broken <= 0:
		phase2 = true
		_stagger_check()
	elif check < 0 and broken <= 0 and sanct.size() and hp < max_hp * sanct[0] and act != "sanctuary":
		sanct.pop_front()
		_sanctuary()

## Counter rule: you stand inside my front arc AND you are looking at me.
func is_frontal() -> bool:
	var v := G.flat(G.hero.position - position).normalized()
	return v.dot(fwd()) > cos(FRONT) and G.hero.fwd().dot(-v) > 0.5

func _countered() -> void:
	G.main.counters += 1
	_cancel()
	G.nums.word(position + Vector3(0, tall + 0.6, 0), "COUNTER!", 3, 1.5, 1.3)
	G.fx.ring(position, Hero.COLD, 6.0, 0.5)
	G.fx.star(chest(), Hero.COLD, 3.0)
	G.fx.sparks(chest(), Hero.COLD, 40, 17.0, Vector3.UP, 1.2, 0.10, 0.6)
	G.sfx.play("counter", 0.0)
	G.main.flash(Pal.CREAM, 0.6)
	G.main.ink(0.10)
	G.main.hitstop(0.16)
	G.main.slow(0.35)
	G.main.shake(0.8)
	broken = KNEEL[1 if boss else 0] * (1.0 + G.hero.rules.counter_time)
	G.hero.wrath = minf(100.0, G.hero.wrath + G.hero.rules.counter_wrath)
	rig.play("kneel")

func _break() -> void:
	_cancel()
	stag = 0
	broken = 4.5 if boss else 3.0
	if check >= 0:
		check = -1.0
		broken = 6.0
	if G.hero.rules.stagger_reset > 0:
		for k in ["Q", "W", "E", "R"]:
			G.hero.cds[k] = 0.0
			G.hero.pop[k] = 1.0
	rig.play("kneel")
	G.nums.word(position + Vector3(0, tall + 0.5, 0), "STAGGERED!", 1, 1.4 if boss else 1.0, 1.4)
	G.fx.ring(position, Pal.PRIZE, radius * 5.0, 0.5)
	G.fx.sparks(chest(), Pal.PRIZE, 34, 14.0, Vector3.UP, 1.2, 0.09, 0.6)
	G.sfx.play("break", -1.0)
	G.main.shake(0.7)
	G.main.hitstop(0.12)
	G.main.split(0.7)
	if boss:
		G.main.staggers += 1
		G.main.slow(0.4)

func _die(away: Vector3, w: float) -> void:
	_cancel()
	dead = true
	if G.hero.rites_t > 0:
		G.main.rite_kills += 1
	G.main.killed(self)
	if kind == "artery":
		Heart.burst(self)
	if facing:
		facing.visible = false
	if boss:
		rig.play("kneel", 0.5)
		G.main.boss_down(self)
		return
	G.sfx.play("squish", -7.0)
	if w > 0.65 or rooted or randf() < 0.25:
		G.fx.shatter(chest(), 1.6 if big else 1.0)
		G.main.shake(0.2)
		queue_free()
		return
	kb = away * (5.0 + w * 9.0)
	vy = 4.0 + w * 5.0
	rig.play("air")
	G.fx.spill(chest(), away, 14, 1.3)

# ------------------------------------------------------------------ brain
func _process(dt: float) -> void:
	flash = maxf(0, flash - dt * 11)
	rig.param("flash", flash)
	hurt_t = maxf(0, hurt_t - dt)
	hp_lag = move_toward(hp_lag, hp, dt * max_hp * 0.4) if hurt_t < 2.2 else hp_lag
	if not rooted:
		position += kb * dt
	kb *= exp(-6.0 * dt)
	if position.y > 0 or vy > 0:
		vy -= 24.0 * dt
		position.y += vy * dt
		if position.y <= 0:
			position.y = 0
			vy = 0
			G.fx.dust(position, 3, 0.45)
			if not big:
				rig.play("flat")
				stun = 0.55
	if dead:
		die_t += dt
		rig.update(dt, 0)
		if boss:
			return
		if die_t > 0.9:
			rig.param("dissolve", clampf((die_t - 0.9) / 0.6, 0.01, 1.0))
		if die_t > 1.5:
			queue_free()
		position = G.room.push_out(position, radius)
		return
	if spawn_t > 0:
		spawn_t -= dt
		if not boss:
			rig.param("dissolve", clampf(spawn_t / 0.6, 0.0, 1.0))
		elif spawn_t <= 0:
			rig.stop()
		rig.update(dt, 0)
		return
	var h: Hero = G.hero
	var to := G.flat(h.position - position)
	var dist := to.length()
	var going := 0.0
	if broken > 0:
		broken -= dt
		if randf() < dt * 10:
			G.fx.sparks(chest(), Pal.PRIZE, 2, 4.0)
		if broken <= 0:
			rig.stop()
			cd = 0.5
	elif stun > 0:
		stun -= dt
		if stun <= 0:
			rig.stop()
			cd = maxf(cd, 0.35)
	elif check >= 0:
		_check_tick(dt)
	elif act != "":
		act_t -= dt
		if charging:
			position += fwd() * dt * (15.0 if boss else 12.0)
			if randf() < dt * 40:
				G.fx.dust(position, 2, 0.8)
			if not hitonce and dist < radius + 0.9:
				hitonce = true
				h.wound(dmg * 1.25, position)
		if act_t <= 0:
			_cancel()
			cd = randf_range(0.7, 1.3) if boss else (randf_range(1.3, 2.4) if big else randf_range(1.4, 3.2))
			rig.stop()
	elif not h.dead:
		going = _brain(dt, to, dist)
	for e in G.foes: # crowd separation
		if e != self and not rooted and e != errand:
			var o := G.flat(position - e.position)
			var m: float = radius + e.radius
			if o.length() < m and o.length() > 0.001:
				position += o.normalized() * (m - o.length()) * (0.1 if big and not e.big else 0.5)
	if rooted:
		pass
	elif not boss:
		position = G.room.push_out(position, radius)
	else:
		position = Vector3(clampf(position.x, -5.4, 7.5), position.y, clampf(position.z, -5.4, 7.5))
	rotation.y = lerp_angle(rotation.y, yaw, minf(1, dt * 14))
	rig.update(dt, going, rate)

## Nothing else is going on: walk, and strike when it is time. Returns how much the legs move.
func _brain(dt: float, to: Vector3, dist: float) -> float:
	var h: Hero = G.hero
	var going := 0.0
	cd -= dt
	if rooted:
		return 0.0
	if is_instance_valid(errand):
		return _go_home(dt)
	var want := reach * 0.75
	var slot := h.position + Vector3(cos(orbit), 0, sin(orbit)) * want
	if boss:
		slot = h.position
	if kind == "gunner":
		slot = h.position - to.normalized() * 6.5 + Vector3(-to.z, 0, to.x).normalized() * sin(orbit + G.main.clock * 0.5) * 2.0
	var mv := G.flat(slot - position)
	if boss and dist < reach * 0.6:
		mv = Vector3.ZERO
	if mv.length() > 0.35:
		position += mv.normalized() * speed * dt * (1.35 if boss and dist > 7 else 1.0)
		going = 1.0
	yaw = lerp_angle(yaw, G.yaw_of(to), minf(1, dt * (2.6 if boss else (3.5 if big else 8.0))))
	if cd <= 0 and dist < reach + 0.4 + (9.0 if boss else 0.0) + (4.0 if kind == "brute" else 0.0) and (big or G.main.token()):
		call("_ai_" + kind, dist)
	return going

## A clot in the fourth chamber: straight to the heart, and into it.
func _go_home(dt: float) -> float:
	var v := G.flat(errand.position - position)
	yaw = lerp_angle(yaw, G.yaw_of(v), minf(1, dt * 8.0))
	position += v.normalized() * speed * 0.62 * dt
	if v.length() < errand.radius + radius + 0.35:
		errand.call("feed", self)
	return 1.0

## A clot has one idea: get close, swell up, burst.
func _ai_clot(_d: float) -> void:
	_begin("burst", "burst", 1.0)
	_tele(3, position, 1.9, 0.85)
	_at(0.87, func() -> void:
		_slam(position, 1.9, 1.0)
		G.fx.spill(chest(), Vector3.UP, 12, 1.2)
		_die(Vector3.ZERO, 1.0))

func _ai_thug(_d: float) -> void:
	_begin("club", "club", 0.95)
	_tele(4, position, 1.9, 0.55, yaw, 0.85)
	_at(0.42, func() -> void: kb = fwd() * 9.0)
	_at(0.55, func() -> void:
		G.sfx.play("slash", -15.0)
		G.fx.chop(position + Vector3(0, 0.8, 0), yaw, Pal.FOEHIT, 1.5, 0.16)
		_strike(position, 1.8, 1.0, 110))

func _ai_gunner(_d: float) -> void:
	_begin("shoot", "shoot", 1.3)
	_tele(5, position + fwd() * 5.0, 0.12, 0.85, yaw, 0, 5.0)
	_at(0.86, func() -> void:
		G.sfx.play("shot", -8.0)
		var m := position + fwd() * 1.3 + Vector3(0, 1.15, 0)
		G.fx.star(m, Pal.FOEHIT, 0.8)
		G.main.shoot(m, fwd() * 8.0, dmg))

func _open_counter(t: float) -> void:
	blue = true
	facing.set_instance_shader_parameter("arg", 1.0)
	rig.param("glow", Pal.GLOW)
	G.fx.ring(position, Hero.COLD, radius * 3.5, 0.35)
	G.fx.inward(chest(), Hero.COLD, 18, tall * 0.8, 0.3)
	G.sfx.play("glint", -4.0)
	_at(t, func() -> void:
		blue = false
		facing.set_instance_shader_parameter("arg", 0.0)
		rig.param("glow", Vector4(0, 0, 0, 0)))

func _charge(l: float) -> void:
	_begin("charge", "charge", 2.05, 0.82)
	_tele(5, position + fwd() * l * 0.5, radius + 0.3, 1.26, yaw, 0, l * 0.5)
	_at(0.22, func() -> void: _open_counter(1.0))
	_at(1.28, func() -> void:
		charging = true
		G.sfx.play("roar", -5.0))
	_at(1.28 + l / (15.0 if boss else 12.0) * 0.8, func() -> void:
		charging = false
		G.fx.dust(position, 6, 0.9))

func _ai_brute(d: float) -> void:
	if d > 3.4 or last == "slam" and randf() < 0.5:
		_charge(7.0)
	else:
		_begin("slam", "slam", 1.6)
		var p := position + fwd() * 1.9
		_tele(3, p, 2.0, 1.0)
		_at(1.02, func() -> void: _slam(p, 2.0, 1.0))

func _slam(p: Vector3, r: float, m: float) -> void:
	G.fx.boom(p, r * 0.8, Pal.FOEHIT)
	G.fx.ring(p, Pal.FOEHIT, r * 1.3, 0.4)
	G.sfx.play("boom", -4.0)
	G.main.shake(0.5)
	_strike(p, r, m)

func _ai_boss(d: float, force := "") -> void:
	var opt := ["sweep", "bluesweep", "slam", "charge", "toll", "litany"]
	if d > 5.5:
		opt = ["charge", "slam", "litany"]
	opt.erase(last)
	match force if force != "" else opt.pick_random():
		"sweep":
			_begin("sweep", "sweep", 1.55)
			_tele(4, position, 5.0, 0.95, yaw, 1.45)
			_at(0.97, func() -> void:
				G.fx.slash(position + Vector3(0, 1.3, 0), yaw, Pal.FOEHIT, 5.2, 200, 0.28, 0.0, 0.45)
				G.sfx.play("heavy", 0.0)
				G.main.shake(0.4)
				_strike(position, 5.0, 1.0, 166))
			if phase2:
				act_t += 0.7
				_at(1.15, func() -> void:
					rig.play("slash2", 0.5)
					_tele(4, position, 5.0, 0.42, yaw, 1.45))
				_at(1.58, func() -> void:
					G.fx.slash(position + Vector3(0, 1.3, 0), yaw, Pal.FOEHIT, 5.2, 200, 0.28, 0.0, 0.45, true)
					G.sfx.play("heavy", 0.0)
					G.main.shake(0.4)
					_strike(position, 5.0, 1.0, 166))
		"bluesweep": # same swing, slower and glowing: punish it head-on
			_begin("bluesweep", "sweep", 2.0, 0.76)
			_tele(4, position, 5.4, 1.27, yaw, 1.45)
			_at(0.22, func() -> void: _open_counter(1.0))
			_at(1.29, func() -> void:
				G.fx.slash(position + Vector3(0, 1.3, 0), yaw, Pal.COLD, 5.6, 200, 0.28, 0.0, 0.45)
				G.sfx.play("heavy", 0.0)
				G.main.shake(0.5)
				_strike(position, 5.4, 1.4, 166))
		"litany": # circles hunt the player; one dash is not enough
			var c := 6 if phase2 else 4
			_begin("litany", "toll", 0.9 + c * 0.42)
			for i in c:
				_at(0.35 + i * 0.42, func() -> void:
					var q: Vector3 = G.flat(G.hero.position)
					_tele(3, q, 1.7, 0.75)
					G.sfx.play("clang", -14.0)
					G.main.after(0.75, func() -> void:
						if is_instance_valid(self) and not dead and act_id >= 0:
							G.fx.boom(q, 1.4)
							G.fx.spike(q, randf() * TAU, 1.3)
							G.sfx.play("boom", -9.0)
							G.main.shake(0.25)
							_strike(q, 1.7, 0.7)))
		"slam":
			_begin("slam", "slam", 1.7)
			var p: Vector3 = position + G.flat(G.hero.position - position).limit_length(4.6)
			_tele(3, p, 2.7, 1.0)
			_at(1.02, func() -> void:
				_slam(p, 2.7, 1.2)
				G.sfx.play("bell", -4.0)
				for i in (6 if phase2 else 4):
					var a: float = i * TAU / (6 if phase2 else 4) + yaw
					var q := p + Vector3(cos(a), 0, sin(a)) * 3.6
					_tele(3, q, 1.5, 0.65)
					_at(0.65, func() -> void:
						G.fx.boom(q, 1.3)
						_strike(q, 1.5, 0.6)))
		"charge":
			_charge(11.0)
		"toll":
			_begin("toll", "toll", 1.9)
			_tele(9, position, 7.5, 1.28, 0.0, 0.40)
			G.sfx.play("bell", -6.0)
			_at(1.30, func() -> void:
				G.sfx.play("bell", 0.0)
				G.main.shake(0.7)
				G.fx.ring(position, Pal.FOEHIT, 7.8, 0.45)
				for i in 14:
					var a := i * TAU / 14
					G.fx.puffs(position + Vector3(cos(a), 0.05, sin(a)) * 5.2, Pal.DUST, 2, 1.0, 0.5, 1.5)
				if G.flat(G.hero.position - position).length() > 3.0:
					_strike(position, 7.5, 1.0))

## Wipe mechanic: the whole floor burns except two shafts of light.
func _sanctuary() -> void:
	_begin("sanctuary", "channel", 3.9)
	G.hud.announce("LIGHTS OUT", "STAND BY THE CANDLES")
	G.sfx.play("bell", 0.0)
	var h: Vector3 = G.flat(G.hero.position)
	var a0 := randf() * TAU
	safe.clear()
	for i in 2:
		var p := Vector3.ZERO
		for tries in 12: # both must be inside the arena and need real movement to reach
			var a := a0 + i * PI + tries * 0.5
			p = h + Vector3(cos(a), 0, sin(a)) * 5.5
			if absf(p.x) < 7.0 and absf(p.z) < 7.0 and p.distance_to(position) > 2.6:
				break
		p = Vector3(clampf(p.x, -7, 7), 0, clampf(p.z, -7, 7))
		safe.append(p)
	G.fx.vigil(safe, 2.0)
	_tele(11, position, 16.0, 3.0)
	for p: Vector3 in safe:
		tele.append(G.fx.ground(8, p, 2.0, Pal.PRIZE, 3.0))
		tele.append(G.fx.candles(p, 3.0))
		for k in 8:
			_at(k * 0.36, func() -> void: G.fx.sparks(p + Fx.rdir() * Vector3(1.6, 0, 1.6), Pal.PRIZE, 3, 2.5, Vector3.UP, 0.4, 0.07, 0.8))
	for k in 3:
		_at(0.6 + k * 0.8, func() -> void: G.sfx.play("bell", -8.0 + k * 3.0))
	_at(3.0, func() -> void:
		G.sfx.play("boom", 2.0)
		G.main.shake(1.0)
		G.main.flash(Pal.RED, 0.6)
		for k in 16:
			var q := Vector3(randf_range(-8, 8), 0, randf_range(-8, 8))
			if safe.all(func(s): return s.distance_to(q) > 2.4):
				G.fx.boom(q, 1.6)
		if safe.any(func(s): return s.distance_to(G.flat(G.hero.position)) < 2.1):
			G.nums.word(G.hero.position + Vector3(0, 2.3, 0), "STILL LIT", 1, 0.8)
		else:
			if G.hero.dash_safe <= 0: # a dash at the right moment gets him through, a skill does not
				G.hero.invuln = 0
			G.hero.wound(G.hero.max_hp * 0.6, position))

func _stagger_check() -> void:
	_cancel()
	check = 9.0
	stag = stag_max * 0.30 # nine seconds of everything he has come to about 135, not 170
	rig.play("channel")
	G.hud.announce("THE GRIP", "BREAK IT BEFORE IT CLOSES")
	G.sfx.play("bell", 0.0)
	G.main.shake(0.6)
	_tele(3, position, 14.0, 9.0)

func _check_tick(dt: float) -> void:
	var b := int(check)
	check -= dt
	if int(check) != b:
		G.sfx.play("bell", -7.0)
		G.fx.ring(position, Pal.FOEHIT, 7.0, 0.8)
		G.fx.inward(chest(), Pal.FOEHIT, 16, 4.0, 0.5)
		G.main.shake(0.2)
	if check < 0:
		check = -1.0
		_cancel()
		act = "recover"
		act_t = 1.6
		rig.play("toll", 2.0)
		G.sfx.play("boom", 2.0)
		G.main.flash(Pal.RED, 0.6)
		G.main.shake(1.0)
		G.fx.ring(position, Pal.FOEHIT, 15.0, 0.7)
		if G.hero.dash_safe <= 0:
			G.hero.invuln = 0
		G.hero.wound(G.hero.max_hp * 0.7, position)
