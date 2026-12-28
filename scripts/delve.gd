class_name Delve
extends Board
## The way down from town: how hard should the heart beat this time? One rung for every mythic level, the hardest at the bottom.
## Whoever is here for the first time is told what a mythic level is. Every number is asked of Items and Bag, never written here.
const SHAFT := Rect2(40, 38, 218, 284)
const RUNG := 47.0           # from one level to the next
const SEEN := 6
const HELP := [
	["heart", "THE HEART CAN BE ASKED TO BEAT HARDER. HOW MUCH HARDER IS THE MYTHIC LEVEL. YOU BEGIN AT MYTHIC 0."],
	["more", "WITH EVERY LEVEL THEY TAKE MORE AND HIT HARDER, AND THERE IS MORE IN THE CHEST."],
	["key", "BEAT A LEVEL, AND ITS CHEST HOLDS A MYTHIC STONE. IT OPENS THE NEXT LEVEL. IT NEVER WEARS OUT AND IT IS YOURS FOR GOOD."],
	["fall", "IF YOU FALL, THE CHEST STAYS DOWN THERE. WHAT YOU ALREADY OWN IS SAFE."],
]
var pick := 0
var top := 0.0               # which level lies at the top of the picture, on its way there
var jolt := 9.0

func show_up() -> void:
	super()
	pick = G.bag.stone if G.bag.level == G.bag.stone - 1 else G.bag.level # a stone that was never used is what he came for
	top = _top()
	jolt = 9.0

func _top() -> float:
	return float(maxi(0, pick - 2))

func _step(d: float) -> void:
	top = lerpf(top, _top(), 1.0 - exp(-d * 14.0))
	jolt += d

func press(k: String) -> void:
	if k == "leave":
		close()
	elif k == "ok" or k == "go" and not G.bag.told:
		G.bag.told = true
		G.bag.save()
		t = 0.0
		G.sfx.play("clang", -10.0)
	elif k == "go":
		if pick > G.bag.stone:
			_no()
			return
		close()
		G.sfx.play("bell", -4.0)
		G.main.dive(pick)
	elif k.begins_with("lv"):
		_choose(k.substr(2).to_int())

func turn(by: int) -> void:
	if G.bag.told:
		_choose(pick + by)

func _choose(lv: int) -> void:
	lv = clampi(lv, 0, G.bag.stone + 1)
	if lv == pick:
		return
	pick = lv
	jolt = 0.0
	G.sfx.play("ui" if lv <= G.bag.stone else "deny", -8.0)

func _no() -> void:
	jolt = 0.0
	G.sfx.play("deny", -6.0)

## "1 TO 2", or only "2".
static func between(a: float, b: float) -> String:
	return str(int(a)) if int(a) == int(b) else "%d TO %d" % [int(a), int(b)]

func _draw() -> void:
	if not open:
		return
	zones = {}
	var o := corner()
	Look.sheet(self, Rect2(o + SHEET.position, SHEET.size))
	if not G.bag.told:
		_intro(o)
		return
	_shaft(o)
	_page(o + Vector2(276, 0))

# ------------------------------------------------------------------ the first time
func _intro(o: Vector2) -> void:
	Px.head(self, o + Vector2(320, 34), "HOW DEEP?", 1, 1.9)
	Look.text(self, o + Vector2(320, 74), "BEFORE YOU GO DOWN TO THE HEART", Look.DIM, 1)
	for i in HELP.size():
		if t < 0.15 + i * 0.22: # one after the other
			break
		var r := Rect2(o + Vector2(64, 92 + i * 47), Vector2(512, 42))
		Plate.card(self, r, Color("1c1016"), Look.EDGE, 1.2, 4.0)
		var q := Rect2(r.position + Vector2(5, 4), Vector2(34, 34))
		match HELP[i][0]:
			"heart": _beating(q.get_center() + Vector2(0, 1), 0.40, 0)
			"more":
				Look.icon(self, Rect2(q.position + Vector2(-2, 8), Vector2(26, 26)), "coin", Items.GOLD.tint)
				Look.icon(self, Rect2(q.position + Vector2(12, 0), Vector2(24, 24)), "stone", Pal.STONEC)
			"key": Look.icon(self, q, "key", Pal.PULP)
			"fall": Look.icon(self, q, "skull", Pal.BONE)
		Look.para(self, Vector2(q.end.x + 12, r.get_center().y - Look.lines_of(HELP[i][1], 440).size() * 5.0), HELP[i][1], 440, Look.STRONG if i == 0 else Look.BONE)
	zones["ok"] = Rect2(o + Vector2(250, 292), Vector2(140, 26))
	Look.button(self, zones.ok, "SHOW ME", true, hot == "ok")

# ------------------------------------------------------------------ the shaft
func _shaft(o: Vector2) -> void:
	var r := Rect2(o + SHAFT.position, SHAFT.size)
	Plate.card(self, r, Pal.INK, Look.EDGE, 1.4, 5.0)
	var c := r.get_center().x
	for s: float in [-1.0, 1.0]: # the walls of the throat, going by
		for i in 9:
			var y := r.position.y + fposmod(i * 34.0 - top * RUNG, 306.0) - 12.0
			var w := 20.0 + 5.0 * sin(i * 2.4)
			var x := c + s * r.size.x * 0.5
			var a := maxf(y, r.position.y + 6.0)
			var b := minf(y + 31.0, r.end.y - 6.0)
			if b - a < 6.0:
				continue
			var p := PackedVector2Array([Vector2(x - s * 2, a), Vector2(x - s * w * 0.8, a + 2), Vector2(x - s * w, (a + b) * 0.5), Vector2(x - s * w * 0.8, b - 2), Vector2(x - s * 2, b)])
			TeethScreen._shape(self, p, Pal.ROOF if i % 2 else Color("64211f"), 1.4)
	_beating(Vector2(c, r.end.y - 27.0), 0.64, pick)
	for s: float in [-1.0, 1.0]:
		draw_line(Vector2(c + s * 62, r.position.y + 6), Vector2(c + s * 56, r.end.y - 30), Pal.INK, 9.0, true)
		draw_line(Vector2(c + s * 62, r.position.y + 6), Vector2(c + s * 56, r.end.y - 30), Pal.BON2, 5.0, true)
	var best: int = G.bag.stone
	for lv in range(maxi(0, int(top)), int(top) + SEEN + 1):
		var y := r.position.y + 30.0 + (lv - top) * RUNG
		if y < r.position.y + 14.0 or y > r.end.y - 44.0:
			continue
		var on := lv == pick
		var ok := lv <= best
		var q := Rect2(c - 78, y - 16, 156, 32)
		if on and jolt < 0.25: q.position.x += sin(jolt * 60.0) * 4.0 * (1.0 - jolt * 4.0)
		if lv <= best + 1: zones["lv%d" % lv] = q
		var over := hot == "lv%d" % lv
		if ok:
			Plate.card(self, q, Pal.BLOOD if on else (Look.LIT if over else Color("33201f")), Pal.YEL if on else Pal.PLASTER, 2.2 if on else 1.3, 5.0, 2.0)
			Px.head(self, Vector2(q.position.x + 12, y - 10), "MYTHIC %d" % lv, 0, 0.9, 0)
			if lv < best: Look.text(self, Vector2(q.end.x - 9, y - 4), "BEATEN", Look.HOT if on else Look.DIM, 2)
			elif lv > 0: Look.text(self, Vector2(q.end.x - 9, y - 4), "NEW", Look.HOT, 2)
		else:
			Plate.card(self, q, Color("170d12"), Pal.PLASTER if on else Look.EDGE, 1.3, 5.0)
			Plate.hatch(self, q.grow(-2), Color(Look.EDGE, 0.35 if lv == best + 1 else 0.18))
			Look.text(self, Vector2(q.position.x + 12, y - 4), "MYTHIC %d" % lv, Look.BONE if on else Look.DIM)
			if lv == best + 1:
				Look.icon(self, Rect2(q.end.x - 50, y - 9, 18, 18), "key", Color("5a4a4c"))
				Look.text(self, Vector2(q.end.x - 9, y - 4), "%d" % lv, Look.DIM, 2)
		if on:
			var a := Vector2(q.position.x - 5.0 + 1.5 * sin(t * 6.0), y)
			TeethScreen._shape(self, PackedVector2Array([a, a + Vector2(-10, -7), a + Vector2(-10, 7)]), Pal.YEL, 1.6)

## The heart, small. It goes faster the higher the level.
func _beating(p: Vector2, s: float, lv: int) -> void:
	var u := fposmod(t * (1.0 + 0.10 * lv), 1.15)
	var k := s * (1.0 + 0.13 * exp(-9.0 * u) + 0.08 * exp(-9.0 * maxf(0.0, u - 0.22)) * float(u > 0.22))
	var a := []
	for q: Vector2 in [Vector2(0, 34), Vector2(-26, 14), Vector2(-34, -8), Vector2(-24, -28), Vector2(-6, -24), Vector2(2, -14), Vector2(12, -26), Vector2(30, -22), Vector2(34, -2), Vector2(22, 18)]:
		a.append(p + q * k)
	for q: Array in [[Vector2(-10, -20), Vector2(-14, -46), 11.0], [Vector2(8, -18), Vector2(12, -50), 13.0], [Vector2(20, -16), Vector2(32, -40), 8.0]]:
		draw_line(p + q[0] * k, p + q[1] * k, Pal.INK, (q[2] + 5.0) * k, true)
		draw_line(p + q[0] * k, p + q[1] * k, Color("7c2320"), q[2] * k, true)
	TeethScreen._shape(self, TeethScreen._round(PackedVector2Array(a)), Pal.PULP, 2.4 * maxf(s, 0.6), Pal.STAIN, Vector2(-7, -6) * k)

# ------------------------------------------------------------------ what it means
func _page(o: Vector2) -> void:
	var b: Bag = G.bag
	var ok := pick <= b.stone
	var hard := Items.harder(pick)
	Px.head(self, o + Vector2(0, 30), "MYTHIC %d" % pick, 1, 1.6, 0)
	Look.text(self, o + Vector2(0, 66), "THE GULLET, AND UNDER IT THE HEART", Look.DIM)
	var r := Rect2(o + Vector2(0, 80), Vector2(324, 24))
	Plate.card(self, r, Color("1c1016"), Look.EDGE, 1.1, 4.0)
	if pick == 0:
		Look.text(self, r.position + Vector2(9, 8), "AS HARD AS IT HAS ALWAYS BEEN", Look.BONE)
	else:
		Look.text(self, r.position + Vector2(9, 8), "THEY HAVE %d%% MORE HEALTH" % roundi((hard[0] - 1.0) * 100), Look.BAD)
		Look.text(self, Vector2(r.end.x - 9, r.position.y + 8), "AND HIT %d%% HARDER" % roundi((hard[1] - 1.0) * 100), Look.BAD, 2)
	Look.text(self, o + Vector2(0, 114), "IN THE CHEST", Look.HOT)
	Look.text(self, o + Vector2(324, 114), "LUCK %d%%: EACH THING MAY COME TWICE" % roundi((b.luck() + _packed("luck")) * 100), Look.GOOD if _packed("luck") > 0 else Look.DIM, 2)
	var heap := Items.heap(pick)
	var n := Items.stuff(pick) + 0.001
	var few := between(int(n), int(n) if n - int(n) < 0.01 else int(n) + 1)
	var l := [["coin", Items.GOLD.tint, "GOLD", between(heap[0] * Items.HEAPS, heap[1] * Items.HEAPS)], ["stone", Items.tint(Items.defs[Items.SALT]), "GRAVE SALT", few], ["material", Items.tint(Items.defs[Items.DUST]), "TOOTH DUST", few]]
	for i in l.size():
		var q := Rect2(o + Vector2(i * 109, 127), Vector2(106, 34))
		Plate.card(self, q, Color("23161a"), Look.EDGE, 1.1, 4.0)
		Look.icon(self, Rect2(q.position + Vector2(4, 5), Vector2(24, 24)), l[i][0], l[i][1])
		Look.text(self, q.position + Vector2(32, 7), l[i][2], Look.DIM)
		Look.text(self, q.position + Vector2(32, 19), l[i][3], Look.STRONG)
	var y := o.y + 166
	var left := b.wages_left()
	_line(Rect2(o.x, y, 324, 20), "wage", Items.tint(Items.defs[Items.WAGE]) if left else Look.EDGE, "THE DAY'S WAGE" if left else "NO MORE WAGES TODAY", "%d LEFT TODAY" % left if left else "", left > 0)
	var fresh := pick >= b.stone
	_line(Rect2(o.x, y + 24, 324, 20), "key", Pal.PULP if fresh else Look.EDGE, "MYTHIC STONE %d" % (pick + 1) if fresh else "YOU OWN ITS STONE ALREADY", "OPENS MYTHIC %d FOR GOOD" % (pick + 1) if fresh else "", fresh)
	y += 55
	if b.pack.is_empty():
		Look.text(self, Vector2(o.x, y + 3), "YOU HAVE NOTHING FROM THE SHOP WITH YOU", Look.DIM)
	else:
		Look.text(self, Vector2(o.x, y + 3), "WITH YOU:", Look.HOT)
		var x := o.x + 52
		for id: String in b.pack:
			Look.icon(self, Rect2(x, y - 2, 18, 18), id, Pal.BONE if id == "wishbone" else Pal.YEL)
			Look.text(self, Vector2(x + 21, y + 3), Items.defs[id].name, Look.STRONG)
			x += 34 + Px.width(Items.defs[id].name)
	Look.icon(self, Rect2(o.x - 1, y + 16, 18, 18), "skull", Pal.BONE)
	Look.text(self, Vector2(o.x + 21, y + 21), "IF YOU FALL, THE CHEST STAYS DOWN THERE", Look.BAD)
	zones["go"] = Rect2(o + Vector2(0, 286), Vector2(204, 32))
	zones["leave"] = Rect2(o + Vector2(214, 286), Vector2(110, 32))
	Look.button(self, zones.go, "GO DOWN" if ok else "SHUT", ok, hot == "go", "" if ok else "ITS STONE LIES IN THE CHEST OF MYTHIC %d" % (pick - 1))
	Look.button(self, zones.leave, "STAY IN TOWN", true, hot == "leave")

## What the things he has bought will add, once he is on his way.
func _packed(k: String) -> float:
	return G.bag.pack.reduce(func(a, id): return a + float(Items.defs[id].effects.get(k, 0.0)), 0.0)

func _line(r: Rect2, icon: String, c: Color, a: String, b: String, on: bool) -> void:
	Plate.card(self, r, Color("23161a"), c.lerp(Pal.INK, 0.25) if on else Look.EDGE, 1.1, 4.0)
	Look.icon(self, Rect2(r.position + Vector2(5, 1), Vector2(18, 18)), "coin" if icon == "wage" else icon, c)
	Look.text(self, r.position + Vector2(32, 6), a, Look.STRONG if on else Look.DIM)
	Look.text(self, Vector2(r.end.x - 8, r.position.y + 6), b, Look.HOT, 2)
