extends SceneTree
## How fast gear grows against the enemies, over many simulated players.
##   godot --headless --path . --script res://tools/economy.gd [-- clears_per_depth]
func _init() -> void:
	Items.ready()
	var args := OS.get_cmdline_user_args()
	var per := args[0].to_int() if args.size() else 1
	var grow: float = load("res://scripts/main.gd").GROW
	var n := 150
	var rows := {}
	for p in n:
		var b := Bag.new()
		b.rng.seed = p
		var day := [0]
		b.date = func() -> int: return day[0] / 3 # three dungeons a day
		var i := 0
		for d in range(1, 9):
			for c in per:
				b.deepest = d
				var s := b.stats()
				var r: Array = rows.get_or_add(i, [d, 0.0, 0.0, 0.0, 0.0, []])
				r[1] += s.atk / n
				r[2] += s.hp / n
				r[3] += b.weapon_plus() / float(n)
				r[4] += s.ilv / float(n)
				r[5].append(s.atk * (1.0 + s.crit * (s.crit_dmg - 1.0)) / 1200.0 / pow(grow, d - 1))
				b.gain(b.open_chest(d))
				day[0] += 1
				Shopper.spend(b)
				i += 1
	print("enemy health x%.2f per depth, %d clear(s) of each depth" % [grow, per])
	print("dungeon depth  attack  health   +   ilvl   damage against enemy health (1 = a new player at depth 1): worst tenth / middle / best tenth")
	for i in rows:
		var r: Array = rows[i]
		r[5].sort()
		print("%4d %6d %9d %7d  %.1f  %4d      %.2f / %.2f / %.2f" % [i + 1, r[0], r[1], r[2], r[3], r[4], r[5][n / 10], r[5][n / 2], r[5][n * 9 / 10]])
	quit()
