class_name G
static var main
static var fx
static var nums
static var sfx
static var cam: Camera3D
static var hero
static var hud
static var room
static var bag: Bag
static var spoils
static var panel
static var binds
static var tree
static var form
static var shop
static var delve
static var gear := false     # pieces of gear, and the character panel. Out of the game for now: only --items and the tests of the bag turn them on

## Is a screen open that stops the game?
static func busy() -> bool:
	return panel.open or tree.open or form.open or shop.open or delve.open
static var foes: Array = []

static func flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)

static func yaw_of(d: Vector3) -> float:
	return atan2(-d.x, -d.z)

static func dir_of(yaw: float) -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))

static func commas(n: int) -> String:
	var s := str(n)
	var o := ""
	while s.length() > 3:
		o = "," + s.right(3) + o
		s = s.left(s.length() - 3)
	return s + o

static func circle(p: Vector3, r: float) -> Array:
	return foes.filter(func(e): return not e.dead and flat(e.position - p).length() <= r + e.radius)

static func cone(p: Vector3, yaw: float, r: float, deg: float) -> Array:
	var d := dir_of(yaw)
	return circle(p, r).filter(func(e):
		var v := flat(e.position - p)
		return v.length() < e.radius + 0.7 or v.normalized().dot(d) > cos(deg_to_rad(deg * 0.5)))
