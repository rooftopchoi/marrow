class_name Shopper
## Dev tool. Spends loot the way a sensible player would, for the bot and the economy run.

## Rough fighting worth of a set of stats: damage dealt times staying power.
static func worth(s: Dictionary) -> float:
	var dps: float = s.atk * (1.0 + s.crit * (s.crit_dmg - 1.0)) * lerpf(1.0, s.back, 0.3) * (1.0 + s.cooldown * 0.6) * (1.0 + s.twin * 0.15 + s.marrow * 0.15)
	return dps * pow(s.hp / maxf(0.3, 1.0 - s.armour), 0.35) * (1.0 + s.leech * 2.0) * (1.0 + (s.stagger - 1.0) * 0.2)

static func dress(b: Bag) -> void:
	for it: Dictionary in b.items.duplicate(): # carry the enchant over to a better blade
		if Items.def(it).slot == "blade" and b.has(it) and b.weapon_plus() > it.plus:
			var as_if := it.duplicate()
			as_if.plus = b.weapon_plus()
			if worth(b.stats_with(as_if)) > worth(b.stats()) * 1.1:
				for s: Dictionary in Items.of_kind("stone"):
					if b.move_enchant(it, s.id):
						b.equip(it)
						break
	var again := true
	while again:
		again = false
		for it: Dictionary in b.items.duplicate():
			if worth(b.stats_with(it)) > worth(b.stats()) * 1.0001 and b.equip(it):
				again = true

static func spend(b: Bag) -> void:
	dress(b)
	for it: Dictionary in b.items.duplicate():
		b.salvage(it)
	for e: Dictionary in Items.of_kind("gear"):
		if b.can_pay(e.get("recipe", {})):
			var w: Dictionary = b.worn.get(e.slot, {})
			if w.is_empty() or w.r < e.r and w.plus == 0:
				b.forge(e.id)
				dress(b)
	while b.weapon().size(): # careful from +5 on: only with a wage
		var wage := Bag.at_risk(b.weapon()) and b.count(Items.WAGE) > 0
		if b.weapon_plus() >= 5 and not wage or b.enchant(b.weapon(), b.count(Items.DUST) > 0, wage) == "":
			break
	var again := true
	while again:
		again = false
		for sl in Items.SLOTS:
			if b.worn.has(sl) and b.level_up(b.worn[sl]):
				again = true
	for it: Dictionary in b.items.duplicate():
		b.salvage(it)
