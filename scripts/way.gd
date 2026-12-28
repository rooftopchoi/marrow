class_name Way
extends Node3D
## The way out of a room whose boss is dead: a light on the ground. Walk into it. (With items on, the chest does this itself.)
var armed := false           # it works once the hero has stood clear of it
var pulse := 0.0

func _process(dt: float) -> void:
	pulse -= dt
	if pulse <= 0:
		pulse = 0.9
		G.fx.ground(2, position, 1.5, Hero.COLD, 1.0)
		G.fx.ring(position, Hero.COLD, 1.6, 0.9)
		G.fx.beam(position, Hero.COLD, 0.35, 5.0, 0.9)
	var off := position.distance_to(G.flat(G.hero.position))
	armed = armed or off > 1.6
	if armed and off < 1.1:
		G.main.advance()
