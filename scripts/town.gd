class_name Town
extends Node3D
## Who and what there is to go to in town: the shop, and the way down. Nothing here fights, and nothing here is in a hurry.
## The scenery is in Room._town(), the people are in Art, the two screens are Shop and Delve.
const NEAR := 0.45           # how close he has to come to the place he was sent to
const EARS := 2.5            # how close to somebody he hears what they say
const FOLK := [              # right on the screen, away from the viewer, which way they look, which one, what they say
	[6.5, 2.7, 0.9, 0, ["THE HAND LET GO? ABOUT TIME.", "I DUG ONCE. NOBODY CLAPPED."]],
	[5.0, 3.4, 0.0, 1, ["YOU CAN HEAR IT FROM HERE, IF YOU HOLD YOUR BREATH.", "THE DEEPER YOU ASK, THE HARDER IT BEATS."]],
	[-4.4, 5.6, 0.5, 2, ["I FOUND A TOOTH! IT IS THE TOWN.", "MOTHER GUMS LETS ME LICK THE GREASE."]],
]
## Where he stands to use it, what is clicked, how tall and how wide that is, and the sign over it.
var spots := {
	"shop": {stand = Room.at(-5.4, 0.45), p = Room.at(-5.8, 2.7), tall = 2.4, wide = 1.7, over = 5.0, name = "SHOP", say = "MOTHER GUMS"},
	"down": {stand = Room.at(0, 3.0), p = Room.at(0, 4.9), tall = 3.0, wide = 1.7, over = 4.9, name = "THE WAY DOWN", say = "TO THE HEART"},
}
var want := ""               # what he is walking to
var armed := false           # the way down opens by itself, once he has stood clear of it
var folk: Array = []         # [node, where, what they say]
var keeper := MeshInstance3D.new()
var t := 0.0
var beat := 1.0

func _ready() -> void:
	keeper.mesh = Art.keeper()
	keeper.position = Room.at(-5.8, 2.95)
	keeper.rotation.y = PI * 1.25
	add_child(keeper)
	for f: Array in FOLK:
		var m := MeshInstance3D.new()
		m.mesh = Art.townsman(f[3])
		m.position = Room.at(f[0], f[1])
		var to := Room.at(5.4, 2.2) - m.position if f[3] < 2 else Room.at(-1.0, 1.0) - m.position # two at the fire, one who watches everybody
		m.rotation.y = G.yaw_of(to)
		add_child(m)
		folk.append([m, m.position, f[4][randi() % f[4].size()]])

## Is one of them under this point of the screen?
func at(p: Vector2) -> String:
	var u: float = get_viewport().get_visible_rect().size.y / G.cam.size # pixels to a metre
	for k: String in spots:
		var s: Dictionary = spots[k]
		var a := G.cam.unproject_position(s.p + Vector3(0, 0.4, 0))
		var b := G.cam.unproject_position(s.p + Vector3(0, s.tall, 0))
		if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < s.wide * u:
			return k
	return ""

## The player pressed a button here. True if that meant somebody.
func click(p: Vector2) -> bool:
	var k := at(p)
	if k == "":
		return false
	go_for(k)
	return true

## The loot key: whatever is closest.
func nearest() -> void:
	var l := spots.keys()
	l.sort_custom(func(a, b): return _far(a) < _far(b))
	go_for(l[0])

func go_for(k: String) -> void:
	want = k
	G.hero.move_to(spots[k].stand)

func _far(k: String) -> float:
	return G.flat(G.hero.position - spots[k].stand).length()

func _open(k: String) -> void:
	want = ""
	armed = false
	G.hero.moving = false
	G.hero.face(spots[k].p)
	(G.shop if k == "shop" else G.delve).show_up()

func _process(dt: float) -> void:
	t += dt
	var q := floorf(t * Rig.STEP) / Rig.STEP # drawn frames, like everybody else
	keeper.scale = Vector3(1.0 - 0.012 * sin(q * 2.1), 1.0 + 0.018 * sin(q * 2.1), 1.0)
	keeper.rotation.y = lerp_angle(keeper.rotation.y, clampf(angle_difference(PI * 1.25, G.yaw_of(G.hero.position - keeper.position)), -0.7, 0.7) + PI * 1.25, minf(1.0, dt * 3.0))
	for i in folk.size():
		folk[i][0].scale = Vector3(1.0, 1.0 + 0.016 * sin(q * (1.7 + 0.3 * i) + i * 2.0), 1.0)
	beat -= dt
	if beat <= 0: # it can be heard from up here
		beat = 1.5
		G.fx.light(Room.at(0, 4.2, 1.4), 4.6, 0.34)
		if _far("down") < 6.0:
			G.sfx.play("beat", -13.0)
	if want != "":
		if _far(want) < NEAR:
			_open(want)
		elif not G.hero.moving: # any other order calls it off
			want = ""
	elif G.main.fade <= 0 and not G.busy():
		var d := _far("down")
		armed = armed or d > 1.7
		if armed and d < 0.8:
			_open("down")

## What to write in the air: [where, what, and under it].
func signs() -> Array:
	var out := []
	for k: String in spots:
		out.append([spots[k].p + Vector3(0, spots[k].over, 0), spots[k].name, spots[k].say])
	return out

## Whoever he is close enough to hear: [where, what], or nothing.
func heard() -> Array:
	for f: Array in folk:
		if f[1].distance_to(G.flat(G.hero.position)) < EARS:
			return [f[1] + Vector3(0, 2.7, 0), f[2]]
	return []
