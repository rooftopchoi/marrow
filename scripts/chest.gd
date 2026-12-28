class_name Chest
extends Node3D
## The toothed coffer the Hand leaves behind. It throws its loot on the floor, then the way down appears.
const REACH := 2.3
const GRAB := 1.1            # how close the hero must be to pick something up
var opened := false
var want: Node3D = null      # what the hero is walking to: this chest, or a Drop
var drops: Array = []        # the Drops on the floor
var armed := false           # the exit works once the hero has stood clear of it
var t := 0.0
var fall := 9.0
var lid := Node3D.new()
var swing := 0.0
var way := Vector3.INF       # the exit, once there is one
var pulse := 0.0

## Holds whatever the bag is owed.
func setup(p: Vector3) -> void:
	position = Vector3(p.x, fall, p.z)
	rotation.y = PI * 1.25
	var body := MeshInstance3D.new()
	body.mesh = Art.chest_body()
	add_child(body)
	var top := MeshInstance3D.new()
	top.mesh = Art.chest_lid()
	lid.position = Vector3(0, 0.62, 0.42)
	lid.add_child(top)
	add_child(lid)
	G.room.solids.append([Vector3(p.x, 0, p.z), 0.75])

func ready_to_open() -> bool:
	return fall <= 0 and not opened

func pointed_at(aim: Vector3) -> bool:
	return ready_to_open() and aim.distance_to(G.flat(position) - Vector3(0.35, 0, 0.35)) < 1.25

func in_reach() -> bool:
	return G.flat(G.hero.position - position).length() < REACH

func open() -> void:
	if not ready_to_open():
		return
	opened = true
	G.hero.moving = false
	G.hero.face(position)
	G.sfx.play("break", -4.0)
	G.sfx.play("bell", -6.0)
	G.main.shake(0.5)
	G.main.flash(Pal.CREAM, 0.35)
	G.fx.boom(position, 1.6)
	G.fx.ring(position, Hero.HOT, 4.0, 0.5)
	var left: Array = G.bag.owed.duplicate()
	left.sort_custom(func(p, q): return _rank(p) < _rank(q)) # small change first, the best piece last
	var exit := exit_for(G.flat(G.hero.position), G.flat(position))
	var spots := spots_for(left.size(), G.flat(position), exit)
	var when := 0.25
	for i in left.size():
		var what: Dictionary = left[i]
		var to: Vector3 = spots[i]
		G.main.after(when, func() -> void: _throw(what, to))
		when += 0.07 if _rank(what) < 10 else 0.32
	G.main.after(when + Drop.FLIGHT, func() -> void:
		way = exit
		G.sfx.play("level", -8.0))

static func _rank(what: Dictionary) -> int:
	if what.has("gear"):
		return 20 + what.gear.r
	return Items.defs[what.id].r + (0 if Items.defs[what.id].kind == "material" else 10) + int(what.get("lucky", false))

func _throw(what: Dictionary, to: Vector3) -> void:
	var d := Drop.new()
	G.main.add_child(d)
	d.setup(what, position + Vector3(0, 0.8, 0), to)
	drops.append(d)
	G.sfx.play("dash", -16.0)
	if what.get("lucky", false):
		G.nums.word(position + Vector3(0, 2.4, 0), "TWICE!", 1, 0.9, 0.9)
		G.sfx.play("level", -10.0)

## Places around the chest: on open floor, apart from each other, clear of the exit.
static func spots_for(n: int, box: Vector3, exit: Vector3) -> Array:
	var out := []
	var gap := 0.85
	for i in 400:
		if out.size() == n:
			break
		if i % 100 == 99: # cramped corner: stand closer together
			gap *= 0.7
		var k := i % 100
		var p := box + Vector3(cos(k * 2.4), 0, sin(k * 2.4)) * (1.75 + k * 0.045)
		if absf(p.x) > 7.6 or absf(p.z) > 7.6 or G.room.push_out(p, 0.4).distance_to(p) > 0.05 or p.distance_to(exit) < 1.9:
			continue
		if out.all(func(q): return q.distance_to(p) > gap):
			out.append(p)
	while out.size() < n:
		out.append(box + Vector3(1.75, 0, 0).rotated(Vector3.UP, out.size()))
	return out

# ------------------------------------------------------------------ picking up
## The player pressed the button here. True if that meant the chest or something on the floor.
func click(aim: Vector3, mouse: Vector2) -> bool:
	var d: Drop = G.spoils.at(mouse)
	if d == null:
		for q: Drop in drops:
			if q.landed and q.position.distance_to(aim) < 0.6 and (d == null or q.position.distance_to(aim) < d.position.distance_to(aim)):
				d = q
	if d == null and not pointed_at(aim):
		return false
	go_for(d if d else self)
	return true

## The G key: open the chest, or take whatever is closest.
func nearest() -> void:
	if ready_to_open():
		return go_for(self)
	var best := closest()
	if best:
		go_for(best)

func closest() -> Drop:
	var best: Drop = null
	for q: Drop in drops:
		if q.landed and (best == null or _far(q) < _far(best)):
			best = q
	return best

func go_for(what: Node3D) -> void:
	want = what
	G.hero.move_to(_route())

func _far(n: Node3D) -> float:
	return G.flat(n.position - G.hero.position).length()

## Straight to it, or round the chest if that stands in between.
func _route() -> Vector3:
	var h := G.flat(G.hero.position)
	var box := G.flat(position)
	var to := G.flat(want.position)
	var near := Geometry3D.get_closest_point_to_segment(box, h, to)
	if want == self or near.distance_to(box) > 1.16:
		return to
	var side := (to - h).normalized().cross(Vector3.UP)
	return box + side * (2.4 if side.dot(near - box) >= 0 else -2.4)

func take(d: Drop) -> void:
	drops.erase(d)
	G.bag.collect(d.what)
	G.spoils.picked(d)
	G.fx.sparks(d.position + Vector3(0, 0.3, 0), d.col, 5 + d.e.r * 4, 5.0, Vector3.UP, 0.6)
	G.sfx.play("ui" if d.auto() else "clang", -10.0)
	if d.e.r > 2:
		G.sfx.play("level", -8.0)
	if d.id == Items.KEY.id:
		G.main.shake(0.4)
		G.sfx.play("bell", -2.0)
		G.hud.announce(d.title(), "MYTHIC %d IS OPEN, AND THE STONE IS YOURS FOR GOOD" % d.count)
	d.queue_free()

func clear() -> void:
	for d in drops:
		d.queue_free()
	drops.clear()

## Never under the hero's feet, and never with the chest standing in between.
static func exit_for(hero: Vector3, box: Vector3) -> Vector3:
	var spots := [Vector3(4, 0, -4), Vector3(-4, 0, 4), Vector3(-4, 0, -4), Vector3(4, 0, 4)]
	for p: Vector3 in spots:
		if p.distance_to(hero) > 3.5 and p.distance_to(box) > 2.5 and Geometry3D.get_closest_point_to_segment(box, hero, p).distance_to(box) > 1.25:
			return p
	return spots[0] if spots[0].distance_to(hero) > spots[1].distance_to(hero) else spots[1]

func _process(dt: float) -> void:
	t += dt
	if fall > 0:
		fall = maxf(0, fall - dt * (6.0 + t * 40.0))
		position.y = fall
		if fall <= 0:
			G.sfx.play("boom", 0.0)
			G.sfx.play("clang", -4.0)
			G.main.shake(0.7)
			G.fx.crack(position, Hero.HOT, 2.2)
			G.fx.dust(position, 10, 0.9)
	swing = move_toward(swing, 1.0 if opened else 0.0, dt * 4.0)
	lid.rotation.x = 1.9 * swing * swing
	for d: Drop in drops.duplicate():
		if d.landed and d.auto() and _far(d) < GRAB:
			if want == d: want = null
			take(d)
	if want:
		if _far(want) < (REACH if want == self else GRAB):
			G.hero.moving = false
			if want == self: open()
			else: take(want)
			want = null
		elif not G.hero.moving: # any other order calls it off
			want = null
		else:
			G.hero.move_to(_route())
	pulse -= dt
	if pulse <= 0 and fall <= 0:
		pulse = 0.9
		if not opened:
			G.fx.ring(position, Hero.HOT, 1.9, 0.8)
		elif way != Vector3.INF:
			G.fx.ground(2, way, 1.5, Hero.COLD, 1.0)
			G.fx.ring(way, Hero.COLD, 1.6, 0.9)
			G.fx.beam(way, Hero.COLD, 0.35, 5.0, 0.9)
	if way != Vector3.INF:
		var off := way.distance_to(G.flat(G.hero.position))
		armed = armed or off > 1.6
		if armed and off < 1.1:
			G.main.advance()
