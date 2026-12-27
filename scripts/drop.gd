class_name Drop
extends Node3D
## One thing lying on the floor: a piece of gear, or a number of one material, stone or chase item.
const FLIGHT := 0.55
const SHINE := [Color(0.8, 0.8, 0.9), Color(0.10, 0.35, 1.20), Color(0.60, 0.10, 1.10), Color(1.25, 0.50, 0.06)]   # stronger than the text colours, or the glow turns white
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
	col = Items.RAR[e.r][1]
	a = from
	b = to
	position = a
	var shape: String = e.get("slot", e.kind)
	mi.mesh = Art._once("drop_%s_%d" % [shape, e.r], func() -> Mesh: return _model(shape, col))
	if e.kind != "material":
		mi.scale = Vector3.ONE * 1.3
	add_child(mi)

func title() -> String:
	return Items.title(gear) if gear.size() else (e.name if count == 1 else "%d %s" % [count, e.name])

## Small change is picked up by walking over it.
func auto() -> bool:
	return e.kind == "material"

func glow(on: bool) -> void:
	mi.set_instance_shader_parameter("glow", Vector4(col.r, col.g, col.b, 0.55) if on else Vector4.ZERO)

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
	var metal := Art.IRON.lerp(c, 0.25)
	match shape:
		"blade":
			k.mat(metal, 0.9, 0.3).box(Vector3(0, 0.06, -0.30), Vector3(0.15, 0.05, 0.85), 0.02, Vector2(0.7, 1.0))
			k.mat(c, 0.6, 0.4).box(Vector3(0, 0.06, 0.15), Vector3(0.42, 0.08, 0.09), 0.02)
			k.mat(Art.LEATHER, 0.1, 0.8).box(Vector3(0, 0.06, 0.36), Vector3(0.08, 0.07, 0.36), 0.02)
		"helm":
			k.mat(metal, 0.9, 0.3).blob(Vector3(0, 0.12, 0), Vector3(0.27, 0.36, 0.29), 10, 6, -0.1)
			k.mat(Color(0.02, 0.02, 0.03), 0, 1).box(Vector3(0, 0.22, -0.27), Vector3(0.34, 0.07, 0.08), 0.0)
			k.mat(c, 0.6, 0.4).box(Vector3(0, 0.44, 0.02), Vector3(0.05, 0.12, 0.42), 0.02)
		"armour":
			k.mat(metal, 0.8, 0.4).box(Vector3(0, 0.13, 0), Vector3(0.62, 0.22, 0.60), 0.08, Vector2(0.85, 0.9))
			k.mat(c, 0.5, 0.5)
			for x: float in [-0.34, 0.34]:
				k.blob(Vector3(x, 0.17, -0.20), Vector3(0.17, 0.13, 0.17), 8, 5)
			k.box(Vector3(0, 0.23, 0.05), Vector3(0.10, 0.06, 0.50), 0.02)
		"gauntlets", "boots":
			for x: float in [-0.19, 0.19]:
				if shape == "boots":
					k.mat(Art.LEATHER.lerp(c, 0.15), 0.1, 0.8).box(Vector3(x, 0.24, 0.10), Vector3(0.21, 0.42, 0.23), 0.05)
					k.box(Vector3(x, 0.08, -0.06), Vector3(0.21, 0.16, 0.48), 0.05)
					k.mat(c, 0.6, 0.4).box(Vector3(x, 0.40, 0.10), Vector3(0.25, 0.08, 0.27), 0.02)
				else:
					k.mat(metal, 0.9, 0.3).box(Vector3(x, 0.10, -0.10), Vector3(0.25, 0.17, 0.27), 0.05)
					k.box(Vector3(x, 0.10, 0.17), Vector3(0.21, 0.19, 0.30), 0.04)
					k.mat(c, 0.6, 0.4).box(Vector3(x, 0.11, 0.30), Vector3(0.27, 0.22, 0.08), 0.02)
		"stone":
			k.mat(c, 0.2, 0.3, 0.6).horn(Vector3(0, 0, 0), Vector3(0, 0.3, 0), Vector3(0.04, 0.55, 0), 0.17, 5, 2)
			k.horn(Vector3(0.15, 0, 0.05), Vector3(0.2, 0.15, 0.05), Vector3(0.28, 0.30, 0.05), 0.10, 5, 2)
			k.horn(Vector3(-0.13, 0, 0.08), Vector3(-0.2, 0.12, 0.1), Vector3(-0.25, 0.26, 0.12), 0.09, 5, 2)
		"chase":
			k.mat(Art.GOLD, 0.9, 0.3).box(Vector3(0, 0.06, 0), Vector3(0.40, 0.12, 0.40), 0.04)
			k.mat(c, 0.2, 0.3, 0.8).blob(Vector3(0, 0.30, 0), Vector3(0.18, 0.20, 0.18), 9, 6)
		_:
			k.mat(Color(0.30, 0.24, 0.20).lerp(c, 0.35), 0.4, 0.7).blob(Vector3(0, 0.08, 0), Vector3(0.17, 0.12, 0.14), 7, 5)
			k.blob(Vector3(0.17, 0.06, 0.08), Vector3(0.10, 0.08, 0.10), 6, 4)
	return k.mesh(Art.toon)
