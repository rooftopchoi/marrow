class_name Tale
extends Node3D
## The opening: half a minute at most, told on the same stages and with the same figures as the game. Any key or click ends it.
## A shot sets its stage in one function and moves the camera itself: `eye` is what it looks at, `wide` the metres of height on screen.
const SHOTS := [
	[4.2, "_skull", "THE GOD DIED ON A TUESDAY."],
	[4.0, "_vigil", "THE TOWN LIT CANDLES AND SAT UP WITH IT."],
	[3.6, "_risen", "THAT WAS A LONG TIME AGO. NOBODY WENT HOME."],
	[3.9, "_hand", "AND THE GOD DOES NOT LIE STILL."],
	[2.7, "_heart", "SOMETHING IN IT IS STILL GOING."],
	[5.4, "_digger", "SO THEY SENT FOR SOMEBODY WHO DIGS."],
]
var n := -1
var t := 0.0                 # since this shot began
var eye := Vector3.ZERO
var wide := 6.0
var pitch := 40.0
var from: Array = []         # [eye, wide, pitch] at the start of the shot, and at its end
var to: Array = []
var cast: Array[Rig] = []
var cues: Array = []         # [when, what]
var done := false
var logo := -1.0             # since the name came down

func _ready() -> void:
	_next()

func skip() -> void:
	if done or G.main.fade_to > 0:
		return
	done = true
	G.main.start_run(0, false, true)

func words() -> String:
	return SHOTS[n][2] if n >= 0 else ""

func _next() -> void:
	n += 1
	t = 0.0
	for r in cast: r.queue_free()
	cast.clear()
	cues.clear()
	G.fx.clear()
	call(SHOTS[n][1])
	_pan()

func _process(dt: float) -> void:
	t += dt
	if logo >= 0:
		logo += dt
	if t >= SHOTS[n][0]:
		if n + 1 < SHOTS.size():
			_next()
		else:
			skip()
	while cues.size() and t >= cues[0][0]:
		cues.pop_front()[1].call()
	for r in cast:
		r.update(dt, 0.0)
	_pan()

## Slow at both ends, like a hand turning a crank.
func _pan() -> void:
	var p := smoothstep(0.0, 1.0, clampf(t / SHOTS[n][0], 0, 1))
	eye = from[0].lerp(to[0], p)
	wide = lerpf(from[1], to[1], p)
	pitch = lerpf(from[2], to[2], p)

# ------------------------------------------------------------------ stagecraft
func _stage(theme: String, sd: int) -> void:
	if G.room:
		G.room.queue_free()
	G.room = Room.new()
	G.main.add_child(G.room)
	G.room.build(theme, sd)
	G.room.see = 1.0
	G.room.still(false)
	G.hero.visible = false
	G.hero.position = Vector3(0, -50, 0)

func _actor(kind: String, p: Vector3, yaw: float, s: float, idle: String) -> Rig:
	var r := Art.rig(kind)
	add_child(r)
	r.setup(Art.foe(kind), idle)
	r.scale = Vector3.ONE * s * Rig.size(kind)
	r.position = p
	r.rotation.y = yaw
	cast.append(r)
	return r

func _cue(when: float, f: Callable) -> void:
	cues.append([when, f])

# ------------------------------------------------------------------ the shots
## Out of the black of an eye.
func _skull() -> void:
	_stage("title", 0)
	for c in G.room.get_children():
		if c is Rig: c.visible = false # not yet
	from = [Room.at(2.04, 0, 4.72), 0.8, 9.0]
	to = [Room.at(3.50, 0, 4.60), 9.4, 9.0]
	G.sfx.play("bell", -3.0)

const RING := 7
func _watch(kneel: bool) -> void:
	_stage("street", 0)
	var m := MeshInstance3D.new()
	m.mesh = Art.vigil()
	G.room.add_child(m)
	G.room._light(Vector3(0, 1.6, 0), 7.6, true)
	for i in RING:
		var o := Vector3.FORWARD.rotated(Vector3.UP, TAU * (i + 0.5) / RING)
		var r := _actor("thug", o * 3.1, G.yaw_of(-o), 1.0, "thug_idle")
		if kneel:
			r.play("kneel")
			r.update(1.0, 0.0)

func _vigil() -> void:
	_watch(true)
	from = [Room.at(-0.6, 0.4), 11.5, 40.0]
	to = [Room.at(0.0, 0.0), 8.2, 33.0]
	G.sfx.play("glint", -14.0)

## One after the other they get up, and turn round.
func _risen() -> void:
	_watch(true)
	from = [Room.at(0.0, 0.7, 0.5), 5.8, 24.0]
	to = [Room.at(0.0, 0.3, 0.6), 4.9, 20.0]
	for i in cast.size():
		var r := cast[i]
		_cue(0.9 + i * 0.16, func() -> void:
			r.stop()
			G.sfx.play("clang", -20.0))
	_cue(2.35, func() -> void:
		for r in cast: r.rotation.y = PI * 1.25
		G.sfx.play("deny", -6.0)
		G.main.shake(0.3))

func _hand() -> void:
	_stage("jaw", 2)
	var r := _actor("boss", Vector3(-1.6, 0, -1.6), PI * 1.25, 1.75, "boss_idle")
	from = [Room.at(0.0, 2.4, 1.3), 12.0, 22.0]
	to = [Room.at(0.0, 2.0, 1.5), 9.8, 17.0]
	_cue(0.9, func() -> void:
		r.play("slam", 0.9)
		G.sfx.play("roar", -2.0))
	_cue(2.05, func() -> void:
		var p := r.position + Vector3(1, 0, 1) * 1.5
		G.fx.boom(p, 2.6)
		G.fx.crack(p, Pal.HOT, 3.4)
		G.main.ink(0.10)
		G.sfx.play("boom", 2.0)
		G.main.shake(1.0))

func _heart() -> void:
	_stage("heart", 4)
	var r: LumpRig = _actor("heart", Heart.SEAT, PI * 1.25, 1.0, "idle")
	r.own = 0.0
	from = [Heart.SEAT + Vector3(0, 2.3, 0), 8.6, 30.0]
	to = [Heart.SEAT + Vector3(0, 2.4, 0), 7.2, 26.0]
	for w: float in [0.35, 0.65, 1.55, 1.85]:
		_cue(w, func() -> void:
			r.thump()
			G.sfx.play("beat", 4.0)
			G.main.shake(0.35))

func _digger() -> void:
	_stage("street", 0)
	var h: Hero = G.hero
	h.visible = true
	h.position = Room.at(0.0, 7.4)
	h.yaw = PI * 1.25
	h.rotation.y = h.yaw
	h.run = 0.62
	from = [Room.at(-0.4, 4.6, 0.8), 8.0, 24.0]
	to = [Room.at(0.0, 0.6, 2.0), 6.4, 15.0]
	_cue(0.15, func() -> void: h.move_to(Room.at(0.0, 0.2)))
	_cue(2.65, func() -> void:
		h.moving = false
		h.yaw = PI * 1.25
		h.lock = 9.0
		h.rig.play("plant")
		var p := h.position + h.fwd() * 0.8
		G.fx.boom(p, 1.3)
		G.fx.crack(p, Pal.HOT, 2.4)
		G.sfx.play("heavy", -2.0)
		G.sfx.play("boom", -2.0)
		G.main.shake(0.7))
	_cue(3.25, func() -> void:
		logo = 0.0
		G.main.ink(0.08)
		G.sfx.play("boom", 0.0)
		G.sfx.play("bell", 2.0)
		G.main.shake(0.6))
