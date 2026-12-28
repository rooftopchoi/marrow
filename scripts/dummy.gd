class_name Dummy
extends Foe
## THE TRAINING DUMMY. It cannot be hurt and does not move. It hits, and turns blue, only when the lesson tells it to.
const REACH := 3.2
const DEG := 130.0
const LEAD := 1.25           # seconds of red before a plain blow lands
var due := -1.0              # until the blow lands. -1: none is coming

func settle() -> void:
	stag_max = 1e9
	yaw = PI * 1.25          # looking at the player
	rotation.y = yaw
	G.room.solids.append([G.flat(position), 0.36])

func hurt(a: float, o := {}) -> void:
	var was: int = G.main.counters
	var early := not blue and broken <= 0
	super.hurt(a, o)
	hp = max_hp
	hurt_t = 0.0             # and shows no health
	if act == "" and broken <= 0:
		rig.to = G.yaw_of(G.flat(G.hero.position - position)) - rotation.y
		rig.play("hurt")
	if G.main.lesson:
		G.main.lesson.struck(o.get("by", "swing"), G.main.counters > was, early)

## One blow at whoever stands in front. blue_for: it is open to a counter for so long first.
func swipe(blue_for := 0.0) -> void:
	yaw = G.yaw_of(G.flat(G.hero.position - position))
	var lead := LEAD if blue_for <= 0 else blue_for + 0.35
	_begin("whack", "whack", lead * 1.75, 1.0 / lead)
	rig.to = 0.0
	due = lead
	_tele(4, position, REACH, lead, yaw, deg_to_rad(DEG * 0.5))
	G.sfx.play("rev", -12.0)
	if blue_for > 0:
		_open_counter(blue_for)
	_at(lead, func() -> void:
		due = -1.0
		G.sfx.play("heavy", -4.0)
		G.main.shake(0.25)
		G.fx.dust(position + fwd() * 1.6, 5, 0.8)
		_strike(position, REACH, 1.0, DEG)
		if G.main.lesson:
			G.main.lesson.swung())

func _cancel() -> void:
	super._cancel()
	due = -1.0

func _process(dt: float) -> void:
	super._process(dt)
	due = maxf(0.0, due - dt) if due >= 0 else due
