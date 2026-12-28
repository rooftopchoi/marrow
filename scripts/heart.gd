class_name Heart
extends Foe
## THE HEART, the boss of the second level. It cannot walk, so everything here is about where you stand and when.
##  - Four arteries feed it. While they hold, most of a blow is lost on it; cut all four and it stops, open to anything.
##    It starts again, and they grow back.
##  - Every other thing it does is a beat: a ring that runs out over the floor with one gap in it. Before it leaves, the
##    floor it is going to cross is marked, and stays marked. One warning, one ring, and nothing else until that ring is
##    gone. Stand in the gap, or dash through the ring.
##  - In between: a cough (blue: counter it, and an artery tears), jets, clots that crawl home to heal it, and, once it
##    is worried, two jets that go round like the hands of a clock.
##  - At 60% and 25% it races: three beats in a row, the gap moving on each time.
const SEAT := Vector3(-1.0, 0, -1.0)    # where it hangs. The room is built round this
const ROOTS := 5.7                      # metres from the heart to where an artery goes into the ground
const FED := 0.20                       # of a blow, lost to each artery that still holds
const STOP := 6.0                       # seconds it stays stopped
const GAP := 0.40                       # half the gap in a ring, in radians; the same in ground.gdshader
const WIDE := 0.95                      # how thick a ring is
const REACH := 14.0                     # how far it goes
const RUN := 7.0                        # metres a second
const WARN := 1.8                       # seconds to find the gap, before the ring leaves
const WARN2 := 1.5                      # the same once it is worried, and when it races
const RACE := 3                         # beats in a race
const ARM := 0.55                       # half the width of a jet
const HEAL := 0.025                     # of its health, per clot
var veins: Array = []                   # the arteries that hold: [Foe]
var waves: Array = []                   # [node, radius, speed, gap yaw, has hit, the mark on the floor or null]
var arms: Array = []                    # the clock hands: two nodes
var arm_t := 0.0                        # how long they still turn
var arm_yaw := 0.0
var arm_way := 1.0
var turn := 0                           # beats and other things take turns
var races := [0.60, 0.25]               # health at which it panics
var racing := 0
var beat_t := 0.0
var grow_t := 0.0                       # until the arteries are back
var told := false

func setup(k: String, mult: float, dm: float) -> void:
	super(k, mult, dm)
	stag_max = 210.0
	cd = 1.2
	rig.play("swell")

func settle() -> void:
	G.room.solids.append([G.flat(position), radius - 0.15])
	_grow()

func soak() -> float:
	return maxf(0.12, 1.0 - FED * veins.size() - (0.08 if veins.size() == 4 else 0.0))

func tempo() -> float:
	return 0.62 if racing > 0 else (1.35 if not phase2 else 1.05)

# ------------------------------------------------------------------ the arteries
func _grow() -> void:
	for i in 4:
		var p := G.flat(position) + Vector3.FORWARD.rotated(Vector3.UP, i * PI * 0.5) * ROOTS
		G.main.spawn("artery", p)
		var v: Foe = G.foes[-1]
		v.yaw = G.yaw_of(position - p)
		v.rotation.y = v.yaw
		v.max_hp *= 1.0 if not phase2 else 0.8
		v.hp = v.max_hp
		v.hp_lag = v.hp
		v.stag_max = INF
		veins.append(v)
		G.fx.crack(p, Pal.PULP, 1.8)
		G.fx.dust(p, 4, 0.8)

## Whatever is not alive any more has been cut.
func _count() -> void:
	var had := veins.size()
	veins = veins.filter(func(v): return is_instance_valid(v) and not v.dead)
	if veins.size() < had:
		G.sfx.play("squish", 0.0)
		G.sfx.play("break", -6.0)
		G.main.shake(0.5)
		rig.play("hurt")
		if veins.is_empty():
			_arrest()
		else:
			G.nums.word(position + Vector3(0, tall + 0.2, 0), "%d LEFT" % veins.size(), 1, 0.9, 0.9)

## The tube goes with it, all the way up.
static func burst(v: Foe) -> void:
	for i in 5:
		G.fx.spill(v.position + v.fwd() * i * 0.9 + Vector3(0, 0.6 + 0.55 * i, 0), Vector3.UP, 7, 1.0)
		G.fx.chunks(v.position + v.fwd() * i * 0.9 + Vector3(0, 0.6 + 0.55 * i, 0), Pal.PULP, 3, 6.0, 0.22)

## All four are cut: it stops.
func _arrest() -> void:
	_clear()
	_break()
	broken = STOP
	grow_t = 0.8
	turn = 0
	rig.play("still")
	G.sfx.play("bell", 0.0)
	G.main.flash(Pal.CREAM, 0.5)
	G.hud.announce("IT STOPS", "MAKE IT LAST", true)

func _countered() -> void:
	super()
	_clear()
	veins = veins.filter(func(v): return is_instance_valid(v) and not v.dead)
	if veins.is_empty():
		return
	var near: Foe = veins[0]
	for v: Foe in veins:
		if v.position.distance_to(G.hero.position) < near.position.distance_to(G.hero.position):
			near = v
	G.nums.word(near.position + Vector3(0, 2.2, 0), "TORN OUT", 1, 0.9, 1.0)
	near._die(Vector3.ZERO, 1.0)

## A clot got home.
func feed(c: Foe) -> void:
	var gain := max_hp * HEAL
	hp = minf(max_hp, hp + gain)
	G.nums.word(position + Vector3(0, tall, 0), "+%s" % G.commas(int(gain)), 2, 0.8, 0.9)
	G.sfx.play("squish", -4.0)
	G.fx.inward(chest(), Pal.PULP, 14, 2.4, 0.3)
	rig.play("hurt")
	G.foes.erase(c)
	c.dead = true
	c.queue_free()

# ------------------------------------------------------------------ what it does
func _milestones() -> void:
	if hp < max_hp * 0.5:
		phase2 = true
	if races.size() and hp < max_hp * races[0] and broken <= 0 and act != "race":
		races.pop_front()
		_race()

func _brain(dt: float, to: Vector3, _dist: float) -> float:
	cd -= dt
	yaw = lerp_angle(yaw, G.yaw_of(to), minf(1, dt * 2.2))
	if grow_t > 0:
		grow_t -= dt
		if grow_t <= 0:
			_grow()
			G.sfx.play("roar", -3.0)
			G.main.shake(0.6)
			cd = 1.0
	elif cd <= 0:
		_choose()
	return 0.0

func _choose(force := "") -> void:
	turn += 1
	if force == "" and turn % 2:
		return _beat()
	var opt := ["cough", "jets", "clots"]
	if phase2:
		opt.append("clock")
	if G.foes.any(func(e): return e.errand == self):
		opt.erase("clots")
	opt.erase(last)
	match force if force != "" else opt.pick_random():
		"beat": _beat()
		"race": _race()
		"cough": _cough()
		"jets": _jets()
		"clots": _clots()
		"clock": _clock()

## Which way the next gap opens: never far from where the digger stands, never exactly there.
func _gap() -> float:
	return G.yaw_of(G.hero.position - position) + randf_range(0.45, 1.25) * (1.0 if randf() < 0.5 else -1.0)

## How long one beat takes, from the first sign of it until its ring has run out, and a breath after that.
func _long(warn: float) -> float:
	return warn + (REACH - radius - WIDE) / RUN + 0.25

## One beat, `t` seconds from now. While the heart draws breath, the ring waits round it, filling up, and the floor it is going to
## cross is marked: all of it but the gap. The mark does not move or blink. The ring wipes it away as it goes over it.
func _pulse(t: float, y: float, warn: float) -> void:
	_at(t, func() -> void:
		var m: MeshInstance3D = G.fx.wave(position, y, warn, false)
		G.fx.wave_at(m, radius + WIDE, WIDE)
		var mark: MeshInstance3D = G.fx.flood(position, y, _long(warn) + 1.0, REACH)
		mark.set_instance_shader_parameter("arg", (radius + WIDE) / REACH) # it starts where the ring ends
		tele.append_array([m, mark])
		rig.play("swell", 0.80 / warn) # its breath is at its deepest when the ring leaves
		G.sfx.play("beat", 5.0)
		_at(warn, func() -> void:
			for q: Variant in tele:
				if is_instance_valid(q) and q != mark: q.queue_free()
			tele.clear()
			_send(y, RUN, mark)))

func _send(y: float, sp: float, mark: MeshInstance3D = null) -> void:
	var m: MeshInstance3D = G.fx.wave(position, y, REACH / sp)
	waves.append([m, radius + WIDE, sp, y, false, mark])
	G.fx.wave_at(m, radius + WIDE, WIDE)
	G.sfx.play("boom", -3.0)
	G.main.shake(0.3)
	G.fx.dust(position, 8, 1.2)

func _beat() -> void:
	var warn := WARN2 if phase2 else WARN
	_begin("beat", "swell", _long(warn), 0.80 / warn)
	_pulse(0.0, _gap(), warn)

## Three beats, one after the other. The gap walks round; walk with it.
func _race() -> void:
	_clear()
	_begin("race", "swell", 0.3 + RACE * _long(WARN2))
	racing = RACE
	G.hud.announce("IT RACES", "THREE BEATS, NO REST", true)
	G.sfx.play("bell", 0.0)
	var y := G.yaw_of(G.hero.position - position)
	var way := 1.0 if randf() < 0.5 else -1.0
	for i in RACE:
		_pulse(0.3 + i * _long(WARN2), y + way * (0.5 + i * 0.9), WARN2)
		_at(0.3 + (i + 1) * _long(WARN2) - 0.05, func() -> void: racing -= 1)

## Blue. It takes a breath, looking at you, and everything in front of it gets coughed on.
func _cough() -> void:
	_begin("cough", "cough", 2.1)
	yaw = G.yaw_of(G.hero.position - position)
	_tele(4, position, 7.5, 1.27, yaw, 1.0)
	_at(0.22, func() -> void: _open_counter(1.0))
	_at(1.29, func() -> void:
		G.sfx.play("roar", 0.0)
		G.sfx.play("squish", 0.0)
		G.main.shake(0.6)
		for i in 9:
			var d := fwd().rotated(Vector3.UP, lerpf(-0.9, 0.9, i / 8.0))
			G.fx.puffs(position + d * 3.0 + Vector3(0, 0.8, 0), Pal.PULP, 2, 1.1, 0.5, 6.0)
			G.fx.sparks(position + d * 2.0 + Vector3(0, 1.4, 0), Pal.FOEHIT, 5, 15.0, d, 0.4, 0.1, 0.5)
		G.fx.slash(position + Vector3(0, 0.9, 0), yaw, Pal.FOEHIT, 7.4, 120, 0.30, 0.0, 0.35)
		_strike(position, 7.5, 1.4, 114))

## A star of jets, and then the same star turned to where it was safe.
func _jets() -> void:
	var n := 3 if phase2 else 2
	_begin("jets", "swell", 0.9 + n * 0.95)
	var y := G.yaw_of(G.hero.position - position)
	for i in n:
		_at(i * 0.95, func() -> void:
			for q in 6:
				var a := y + (q + 0.5 * (i % 2)) * TAU / 6.0
				_tele(5, position + G.dir_of(a) * 6.5, ARM, 0.92, a, 0.0, 5.5))
		_at(0.94 + i * 0.95, func() -> void:
			G.sfx.play("shot", -1.0)
			G.sfx.play("squish", -3.0)
			G.main.shake(0.35)
			var hit := false
			for q in 6:
				var a := y + (q + 0.5 * (i % 2)) * TAU / 6.0
				var d := G.dir_of(a)
				G.fx.rip(position + d * 1.4 + Vector3(0, 0.6, 0), position + d * 12.0 + Vector3(0, 0.5, 0), Pal.FOEHIT, 0.8, 0.26)
				hit = hit or _on_ray(a, 12.0)
			if hit:
				G.hero.wound(dmg * 0.9, position))

func _on_ray(a: float, l: float) -> bool:
	var v := G.flat(G.hero.position - position)
	var d := G.dir_of(a)
	return v.dot(d) > 0 and v.length() < l and (v - d * v.dot(d)).length() < ARM + G.hero.radius * 0.6

## It calls its own back. They are slow and soft, and each one that gets there makes it stronger.
func _clots() -> void:
	_begin("clots", "swell", 1.2)
	G.sfx.play("roar", -7.0)
	if not told:
		told = true
		G.hud.announce("CLOTS", "DO NOT LET THEM GET HOME", true)
	var y := randf() * TAU
	for i in 4 if phase2 else 3:
		_at(0.3 + i * 0.15, func() -> void:
			var p := position + G.dir_of(y + i * TAU / (4 if phase2 else 3)) * 7.4
			G.main.spawn("clot", G.room.push_out(p, 0.5))
			G.foes[-1].errand = self)

## Two jets that go round. Run with them, or dash through.
func _clock() -> void:
	_begin("clock", "swell", 6.0)
	arm_yaw = G.yaw_of(G.hero.position - position) + PI * 0.5
	arm_way = 1.0 if randf() < 0.5 else -1.0
	G.sfx.play("charge", -5.0)
	for i in 2:
		_tele(5, position + G.dir_of(arm_yaw + i * PI) * 6.5, ARM, 1.1, arm_yaw + i * PI, 0.0, 5.5)
	_at(1.1, func() -> void:
		arm_t = 4.4
		G.sfx.play("engine", -4.0)
		for i in 2:
			arms.append(G.fx.ground(5, position, ARM, Pal.DANGER, 1e6, 0.0, 0.0, 5.5)))

func _turn(dt: float) -> void:
	if arm_t <= 0:
		return
	arm_t -= dt
	arm_yaw += arm_way * dt * lerpf(0.5, 1.15, clampf((4.4 - arm_t) / 1.0, 0, 1))
	for i in arms.size():
		var a := arm_yaw + i * PI
		if is_instance_valid(arms[i]):
			var p := G.flat(position) + G.dir_of(a) * 6.5
			arms[i].position = Vector3(p.x, arms[i].position.y, p.z)
			arms[i].rotation.y = a
			arms[i].set_instance_shader_parameter("prog", 1.0)
		if randf() < dt * 40:
			G.fx.sparks(position + G.dir_of(a) * randf_range(2.0, 11.0) + Vector3(0, 0.3, 0), Pal.FOEHIT, 3, 6.0, Vector3.UP, 0.6)
		if _on_ray(a, 12.0):
			G.hero.wound(dmg * 0.8, position)
	if arm_t <= 0:
		_still_arms()

func _still_arms() -> void:
	arm_t = 0.0
	for m in arms:
		if is_instance_valid(m):
			m.queue_free()
	arms.clear()

func _roll(dt: float) -> void:
	for i in range(waves.size() - 1, -1, -1):
		var w: Array = waves[i]
		w[1] += w[2] * dt
		if w[1] > REACH or not is_instance_valid(w[0]):
			_wipe(w)
			waves.remove_at(i)
			continue
		G.fx.wave_at(w[0], w[1], WIDE)
		if is_instance_valid(w[5]): w[5].set_instance_shader_parameter("arg", (w[1] - WIDE * 0.5) / REACH)
		var v := G.flat(G.hero.position - position)
		if w[4] or absf(v.length() - w[1] + WIDE * 0.5) > WIDE * 0.5 + G.hero.radius * 0.4:
			continue
		if absf(angle_difference(G.yaw_of(v), w[3])) > GAP and G.hero.wound(dmg * 0.9, position):
			w[4] = true

func _wipe(w: Array) -> void:
	for m: Variant in [w[0], w[5]]:
		if is_instance_valid(m): m.queue_free()

## Everything it has in the air comes down with it.
func _clear() -> void:
	for w in waves:
		_wipe(w)
	waves.clear()
	_still_arms()
	racing = 0

func _cancel() -> void:
	super()
	_still_arms()
	racing = 0

func _break() -> void:
	super()
	_clear()

func _die(away: Vector3, w: float) -> void:
	_clear()
	for e: Foe in G.foes.duplicate(): # none of the rest of it has anything left to live for
		if e != self and not e.dead:
			e._die(Vector3.ZERO, 1.0)
	veins.clear()
	G.room.solids = G.room.solids.filter(func(s): return s[0].distance_to(G.flat(position)) > 0.1)
	super(away, w)

func _process(dt: float) -> void:
	super(dt)
	if dead:
		return
	if spawn_t <= 0:
		_count()
		_roll(dt)
		_turn(dt)
	if broken > 0: # it has stopped: no beat
		return
	beat_t -= dt
	if beat_t <= 0:
		beat_t = tempo()
		(rig as LumpRig).thump()
		G.sfx.play("beat", -7.0)
		G.fx.light(position + Vector3(0, 2.6, 0), 9.5, 0.42)
