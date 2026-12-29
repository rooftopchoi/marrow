class_name Drop
extends Node3D
## One thing lying on the floor: a piece of gear, or a number of one material, stone or chase item.
const FLIGHT := 0.55
const SHINE := [Pal.BONE, Color("5cb4ff"), Color("b57cf0"), Color("ff9a2e")]
var what: Dictionary = {}    # the entry in Bag.owed
var gear: Dictionary = {}    # a piece from Items.make(), or
var id := ""                 # what it is a count of
var count := 0
var e: Dictionary = {}       # its definition
var col := Color.WHITE
var a := Vector3.ZERO
var b := Vector3.ZERO
var t := 0.0
var landed := false
var pulse := 0.0
var spin := randf_range(-1.0, 1.0)
var mi := MeshInstance3D.new()

func setup(w: Dictionary, from: Vector3, to: Vector3) -> void:
	what = w
	gear = what.get("gear", {})
	id = what.get("id", "")
	count = what.get("count", 0)
	e = Items.def(gear) if gear.size() else Items.defs[id]
	col = Items.tint(e)
	a = from
	b = to
	position = a
	var shape: String = "wage" if e.id == Items.WAGE else e.get("slot", e.kind)
	mi.mesh = Art._once("drop_%s_%d" % [shape, e.r], func() -> Mesh: return _model(shape, col))
	if e.kind != "material":
		mi.scale = Vector3.ONE * 1.3
	add_child(mi)

func title() -> String:
	if id == Items.KEY.id:
		return "%s %d" % [e.name, count]
	return Items.title(gear) if gear.size() else (e.name if count == 1 else "%d %s" % [count, e.name])

## Small change is picked up by walking over it. Without gear everything is small change.
func auto() -> bool:
	return e.kind in ["material", "coin"] or not G.gear and gear.is_empty()

func glow(on: bool) -> void:
	if mi.material_override == null:
		mi.material_override = Art.toon.duplicate()
	mi.material_override.set_shader_parameter("glow", Vector4(col.r, col.g, col.b, 0.55) if on else Vector4.ZERO)

func _process(dt: float) -> void:
	if not landed:
		t = minf(1.0, t + dt / FLIGHT)
		position = a.lerp(b, t) + Vector3(0, sin(t * PI) * 2.3, 0)
		mi.rotation = Vector3((1.0 - t) * 9.0 * spin, (1.0 - t) * 7.0 + spin * PI, 0)
		if t >= 1.0:
			landed = true
			position = b
			G.fx.dust(b, 2, 0.35)
			if e.r > 0:
				G.fx.ring(b, SHINE[e.r], 0.7 + e.r * 0.5, 0.35)
			if e.kind != "material":
				G.sfx.play("counter" if e.r > 2 else "clang", -12.0 + e.r * 2.5)
				G.main.shake(0.05 + e.r * 0.12)
		return
	pulse -= dt
	if pulse <= 0 and e.kind != "material" and e.r > 1: # epics and legendaries can be seen from across the room
		pulse = 0.8
		G.fx.beam(b, SHINE[e.r], 0.12 if e.r == 2 else 0.17, 2.6 if e.r == 2 else 8.0, 0.85)

static func _model(shape: String, c: Color) -> Mesh:
	var k := Kit.new()
	match shape:
		"blade": # sledgehammer
			k.mat(Pal.WOOD, 0, 1).tube([Vector3(0, 0.14, 0.66), Vector3(0, 0.18, -0.50)], [0.045, 0.045], 8)
			k.at(Vector3(0, 0.18, -0.50), Vector3(0, 0, 90)).mat(c, 0, 1).lathe([Vector2(0, -0.17), Vector2(0.14, -0.17), Vector2(0.14, 0.17), Vector2(0, 0.17)], 8, false)
			k.mat(Pal.CREAM, 0, 1).cyl(0.165, -0.05, 0.05, 8, 0.0, false)
			k.at(Vector3(0, 0.18, -0.50), Vector3.ZERO, Vector3.ONE * 0.60)
			for s: float in [-1.0, 1.0]: Art._axe(k, k.xf, s, 0, c, Pal.STEEL, 0, false)
			k.home()
		"helm": # hat
			k.mat(c, 0, 1).rev([Vector2(0, 0.0), Vector2(0.42, 0.0), Vector2(0.41, 0.05), Vector2(0.23, 0.08), Vector2(0.21, 0.28), Vector2(0.13, 0.35), Vector2(0, 0.35)], 22, func(_u: float, i: float) -> Color: return Pal.INK if int(i) == 3 else c)
			k.rev([Vector2(0.226, 0.15), Vector2(0.21, 0.28), Vector2(0.13, 0.35), Vector2(0, 0.355)], 22, Kit.one(c))
		"armour": # coat
			k.skirt(0.44, 0.15, 0.02, 0.38, c, c.darkened(0.25), 7, 0.0, 30, 0.05)
			k.mat(Pal.INK, 0, 1).at(Vector3(0, 0.27, 0)).hoop(0.27, 0.035, 20, 6)
			k.home().mat(c.lightened(0.25), 0, 1).rev([Vector2(0.12, 0.52), Vector2(0.24, 0.42), Vector2(0.27, 0.34)], 16, Kit.one(c.lightened(0.25)))
		"gauntlets": # lantern
			k.mat(Pal.IRON, 0, 1).cyl(0.19, 0.0, 0.08, 10, 0.01).lathe([Vector2(0.21, 0.40), Vector2(0.13, 0.50), Vector2(0.0, 0.54)], 10)
			k.cyl(0.21, 0.38, 0.41, 10, 0.0)
			k.mat(c, 0, 1, 1.0).cyl(0.14, 0.08, 0.39, 10, 0.0)
			k.mat(Pal.IRON, 0, 1)
			for i in 4: k.box(Vector3(cos(TAU * i / 4) * 0.15, 0.23, sin(TAU * i / 4) * 0.15), Vector3(0.03, 0.32, 0.03), 0.0)
			k.at(Vector3(0, 0.62, 0), Vector3(90, 0, 0)).hoop(0.10, 0.02, 14, 5)
			k.home()
		"boots":
			for x: float in [-0.16, 0.16]:
				k.at(Vector3(x, 0, 0.08)).mat(c, 0, 1).cyl(0.095, 0.02, 0.34, 10, 0.02)
				k.mat(c.lightened(0.3), 0, 1).cyl(0.12, 0.29, 0.38, 10, 0.02)
				k.mat(c, 0, 1).box(Vector3(0, 0.07, -0.13), Vector3(0.19, 0.13, 0.34), 0.03)
				k.mat(Pal.INK, 0, 1).box(Vector3(0, 0.015, -0.10), Vector3(0.21, 0.035, 0.42), 0.0)
				k.home()
		"stone": # a very small headstone
			k.mat(c, 0, 1).slab([Vector2(-0.18, 0), Vector2(0.18, 0), Vector2(0.18, 0.34), Vector2(0.10, 0.47), Vector2(0, 0.50), Vector2(-0.10, 0.47), Vector2(-0.18, 0.34)], 0.12)
			k.mat(Pal.INK, 0, 1).box(Vector3(0, 0.28, 0), Vector3(0.05, 0.28, 0.135), 0.0).box(Vector3(0, 0.32, 0), Vector3(0.17, 0.05, 0.135), 0.0)
		"key": # a piece of the heart, gone hard. Somebody put a frame round it
			k.at(Vector3(0, 0.03, 0)).mat(Pal.IRON, 0, 1).cyl(0.26, 0.0, 0.10, 8, 0.02)
			k.mat(Pal.PULP, 0, 1).slab([Vector2(0, 0.10), Vector2(0.27, 0.42), Vector2(0.28, 0.60), Vector2(0.16, 0.72), Vector2(0, 0.62), Vector2(-0.16, 0.72), Vector2(-0.28, 0.60), Vector2(-0.27, 0.42)], 0.20, Color("5e1518"))
			k.mat(Pal.YEL, 0, 1)
			for s: float in [-1.0, 1.0]:
				k.tube([Vector3(0, 0.10, 0), Vector3(s * 0.29, 0.42, 0), Vector3(s * 0.30, 0.61, 0), Vector3(s * 0.17, 0.75, 0), Vector3(0, 0.64, 0)], [0.045, 0.045, 0.045, 0.045, 0.045], 6)
			k.home()
		"chase": # a candle that will not go out
			k.mat(Pal.IRON, 0, 1).cyl(0.23, 0.0, 0.06, 16, 0.01)
			k.mat(c, 0, 1).cyl(0.11, 0.05, 0.36, 12, 0.02)
			k.at(Vector3(0, 0.36, 0))
			Art.flame(k, 1.3)
			k.home()
		"wage": # one big coin with a tooth on it, standing up
			k.at(Vector3(0, 0.30, 0), Vector3(76, 0, 0)).mat(Color("f2b417"), 0, 1).cyl(0.26, -0.04, 0.04, 18, 0.015)
			k.mat(Pal.YEL2, 0, 1).cyl(0.20, -0.05, 0.05, 18, 0.0)
			for s: float in [-1.0, 1.0]:
				k.mat(Pal.CREAM, 0, 1).box(Vector3(0, s * 0.055, -0.04), Vector3(0.17, 0.02, 0.13), 0.0).box(Vector3(-0.05, s * 0.055, 0.07), Vector3(0.05, 0.02, 0.12), 0.0).box(Vector3(0.05, s * 0.055, 0.07), Vector3(0.05, 0.02, 0.12), 0.0)
			k.home()
		"coin": # a few of them, one on its edge
			for q: Array in [[Vector3(-0.10, 0, 0.04), 3], [Vector3(0.13, 0, 0.10), 2], [Vector3(0.03, 0, -0.14), 1]]:
				for i: int in q[1]:
					k.at(q[0] + Vector3(0.012 * (i % 2), i * 0.052, 0)).mat(c if i % 2 == 0 else Pal.YEL2, 0, 1).cyl(0.115, 0.0, 0.050, 12, 0.012)
			k.at(Vector3(0.24, 0.11, -0.12), Vector3(78, 30, 0)).mat(c, 0, 1).cyl(0.115, -0.02, 0.025, 12, 0.01)
			k.home()
		_: # a knuckle bone
			k.mat(c.lerp(Pal.BONE, 0.45), 0, 1).tube([Vector3(-0.14, 0.07, -0.05), Vector3(0.14, 0.07, 0.05)], [0.05, 0.05], 8)
			for q: Vector3 in [Vector3(-0.17, 0.07, 0.0), Vector3(-0.14, 0.07, -0.11), Vector3(0.17, 0.07, 0.0), Vector3(0.14, 0.07, 0.11)]:
				k.ball(q, 0.068, 9)
	return Kit.smooth(k.mesh(Art.toon), 42.0)
