class_name Samples
## Dev tool. A well-stocked bag for looking at and testing the panel.
static func fill(b: Bag) -> void:
	b.rng.seed = 5
	b.deepest = 3
	for i in 12:
		b.gain(b.open_chest(1 + i % 3))
	for id in ["mercy", "teeth", "eye", "sackhood", "heart", "sackcloth", "spine", "bell", "debt", "dead_boots", "nine_steps"]: # some of everything
		if Items.defs.has(id):
			b.gain({gear = [Items.make(id, 120)], mats = {}})
	Shopper.dress(b)
	for e in Items.of_kind("material") + Items.of_kind("stone"):
		b.mats[e.id] = b.rng.randi_range(6, 60)
	if b.weapon().size():
		b.weapon().plus = 3
	b.changed.emit()

## Leaves the dice so that the next roll against `odds` wins or loses.
static func luck(b: Bag, win: bool, odds: float) -> void:
	for i in 9999:
		b.rng.seed = i
		if (b.rng.randf() < odds) == win:
			b.rng.seed = i
			return
