class_name PostRig
extends LumpRig
## The skeleton of the training dummy: one post in the ground. It has one joint, at the foot, and leans to say what it means.
## p: how far it leans, in degrees; plus is backwards. `to` is which way "forwards" is, so that a blow can push it any way.
const POSTS := {
	"idle": {}, "knock": {h = 0.95, w = 1.04, p = 17.0}, "sway": {p = -7.0}, "rear": {h = 1.04, p = 24.0}, "slam": {h = 0.96, w = 1.05, p = -52.0},
	"bow": {h = 0.94, p = -36.0}, "low": {h = 0.90, w = 1.08, p = -41.0},
}
const PLAYS := {
	"hurt": [[0.04, "knock"], [0.15, "sway"], [0.28, "idle"]],
	"whack": [[0.34, "rear"], [0.94, "rear"], [1.02, "slam"], [1.40, "slam"], [1.75, "idle"]], # it lands at 1.0
	"kneel": [[0.10, "low"], [0.24, "bow"], [30.0, "bow"]],
}
var to := 0.0

func _of(n: String) -> PackedFloat32Array:
	var d: Dictionary = POSTS.get(n, {})
	return PackedFloat32Array([d.get("h", 1.0), d.get("w", 1.0), d.get("p", 0.0), 0.0])

func play(c: String, sp := 1.0) -> void:
	super.play(c, sp)
	clip = PLAYS.get(c, PLAYS.hurt)

func _place() -> void:
	var lean := Basis(Vector3.UP, to) * Basis(Vector3.RIGHT, deg_to_rad(at[2])) * Basis(Vector3.UP, -to)
	root.basis = lean * Basis(Vector3.FORWARD, 0.02 * sin(seedt * 1.3)) * Basis.from_scale(Vector3(at[1], at[0], at[1]))
