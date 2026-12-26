class_name Chest
extends Node3D
## The reliquary left by a dead boss. Click it to open it; then the way down appears.
const REACH := 2.3
var spoils: Dictionary = {}  # what is inside, decided when it lands
var opened := false
var wanted := false          # clicked from afar: open on arrival
var t := 0.0
var fall := 9.0
var lid := Node3D.new()
var swing := 0.0
var way := Vector3.INF       # the exit, once there is one
var pulse := 0.0

func setup(p: Vector3, inside: Dictionary) -> void:
	spoils = inside
	position = Vector3(p.x, fall, p.z)
	rotation.y = PI * 1.25
	var body := MeshInstance3D.new()
	body.mesh = Art._once("chest", func() -> Mesh:
		var k := Kit.new()
		k.mat(Color(0.16, 0.09, 0.08), 0.0, 0.8).box(Vector3(0, 0.34, 0), Vector3(1.30, 0.56, 0.80), 0.05, Vector2(1.06, 1.06))
		k.mat(Art.IRON, 0.9, 0.35)
		for x: float in [-0.52, 0.0, 0.52]:
			k.box(Vector3(x, 0.34, 0), Vector3(0.12, 0.60, 0.88), 0.02, Vector2(1.06, 1.06))
		k.box(Vector3(0, 0.05, 0), Vector3(1.36, 0.10, 0.86), 0.02)
		k.mat(Art.BONE, 0, 0.6).blob(Vector3(0, 0.50, -0.48), Vector3(0.13, 0.14, 0.09), 8, 6)
		return k.mesh(Art.toon))
	add_child(body)
	var top := MeshInstance3D.new()
	top.mesh = Art._once("chest_lid", func() -> Mesh:
		var k := Kit.new()
		k.mat(Color(0.20, 0.10, 0.09), 0.0, 0.8).box(Vector3(0, 0.12, -0.42), Vector3(1.38, 0.24, 0.86), 0.10, Vector2(0.94, 0.70))
		k.mat(Art.IRON, 0.9, 0.35)
		for x: float in [-0.52, 0.0, 0.52]:
			k.box(Vector3(x, 0.13, -0.42), Vector3(0.12, 0.27, 0.92), 0.02, Vector2(0.94, 0.72))
		return k.mesh(Art.toon))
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
	G.bag.gain(spoils)
	G.hero.moving = false
	G.hero.face(position)
	G.sfx.play("break", -4.0)
	G.sfx.play("bell", -6.0)
	G.main.shake(0.5)
	G.main.flash(Color(1, 0.85, 0.5), 0.35)
	G.fx.boom(position, 1.6)
	G.fx.ring(position, Hero.HOT, 4.0, 0.5)
	G.spoils.show_loot(spoils)
	var list: Array = spoils.gear.duplicate()
	list.sort_custom(func(a, b): return a.r < b.r)
	for i in list.size(): # best piece last
		G.main.after(0.35 + i * 0.4, func() -> void:
			var c: Color = Items.RAR[list[i].r][1]
			var hot: Color = c * (0.8 + list[i].r * 0.3)
			G.fx.beam(position, hot, 0.4 + list[i].r * 0.25, 12.0, 0.5 + list[i].r * 0.2)
			G.fx.sparks(position + Vector3(0, 0.8, 0), hot, 12 + list[i].r * 12, 8.0, Vector3.UP, 0.6)
			G.sfx.play("counter" if list[i].r > 2 else "clang", -8.0 + list[i].r * 2.0)
			G.main.shake(0.1 + list[i].r * 0.15))
	G.main.after(0.35 + list.size() * 0.4, func() -> void:
		G.sfx.play("level", -6.0)
		way = exit_for(G.flat(G.hero.position), G.flat(position)))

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
	if wanted and in_reach():
		open()
	wanted = wanted and G.hero.moving # any other order calls it off
	pulse -= dt
	if pulse <= 0 and fall <= 0:
		pulse = 0.9
		if not opened:
			G.fx.ring(position, Hero.HOT, 1.9, 0.8)
		elif way != Vector3.INF:
			G.fx.ground(2, way, 1.5, Hero.COLD, 1.0)
			G.fx.ring(way, Hero.COLD, 1.6, 0.9)
			G.fx.beam(way, Hero.COLD, 0.35, 5.0, 0.9)
	if way != Vector3.INF and way.distance_to(G.flat(G.hero.position)) < 1.1:
		G.main.advance()
