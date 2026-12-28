class_name Look
## How the character panel and the loot feed look. Drawing only: no rules, no input, no state.
## Restyle these and nothing else has to change.
const INK := Pal.INK
const FILL := Color("1c1016")
const EDGE := Color("5c484a")
const RUST := Color("8a6456")
const BONE := Color("d9c7a4")     # body text
const STRONG := Color("fff8e6")   # the text that matters
const DIM := Color("a08c7c")
const HOT := Color("f2b417")
const GOOD := Color("a9cf74")
const BAD := Color("ff6a50")
const LIT := Color("4a2a22")      # what the pointer is on

## What each slot is called here. The ids in the data stay as they are.
const SLOT := {"blade": "HAMMER", "helm": "HAT", "armour": "COAT", "gauntlets": "LANTERN", "boots": "BOOTS"}

## A small plate. `edge` colours the frame, `fill` the plate.
static func box(ci: CanvasItem, r: Rect2, edge := EDGE, fill := FILL) -> void:
	Plate.card(ci, r, fill, edge, 1.0 if edge == EDGE else 1.5, 3.0)

## The whole panel's backdrop: a coffin lid, nailed at the corners.
static func sheet(ci: CanvasItem, r: Rect2) -> void:
	r = r.grow(2)
	Plate.card(ci, r, Color("140b10"), Pal.PLASTER, 2.0, 9.0, 4.0)
	Plate.card(ci, r.grow(-4.0), Color(0, 0, 0, 0), Pal.INK, 0.8, 8.0)
	for q: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		var o := q + (r.get_center() - q).sign() * 8.0
		ci.draw_circle(o + Vector2(0.8, 0.9), 3.4, INK)
		ci.draw_circle(o, 3.2, INK)
		ci.draw_circle(o, 2.3, Pal.STONEC)
		ci.draw_line(o - Vector2(1.3, 1.3), o + Vector2(1.3, 1.3), INK, 0.8, true)

static func rule(ci: CanvasItem, p: Vector2, w: float) -> void:
	# a scratch
	var pts := PackedVector2Array()
	for i in 13:
		pts.append(p + Vector2(w * i / 12.0, sin(i * 1.1 + p.y) * 0.7))
	ci.draw_polyline(pts, Color(RUST, 0.8), 0.9, true)

## align: 0 left, 1 centre, 2 right
static func text(ci: CanvasItem, p: Vector2, s: String, c := BONE, align := 0) -> void:
	Px.text(ci, p, s, c, 1, align)

static func fit(s: String, w: float) -> String:
	if Px.width(s) <= w:
		return s
	while s.length() > 1 and Px.width(s + "..") > w:
		s = s.left(-1)
	return s.strip_edges() + ".."

static func lines_of(s: String, w: float) -> PackedStringArray:
	var out: PackedStringArray = [""]
	for word in s.split(" "):
		if out[-1] != "" and Px.width(out[-1] + " " + word) > w:
			out.append(word)
		else:
			out[-1] += word if out[-1] == "" else " " + word
	return out

## Draws wrapped text and returns how many lines it took.
static func para(ci: CanvasItem, p: Vector2, s: String, w: float, c := DIM) -> int:
	var lines := lines_of(s, w)
	for i in lines.size():
		text(ci, p + Vector2(0, i * 10), lines[i], c)
	return lines.size()

## A candle's flame, drawn frame by frame. t: any clock, off: so that no two of them move together.
static func flame(ci: CanvasItem, p: Vector2, s: float, t: float, off := 0.0) -> void:
	var w := floorf(t * 10.0 + off)
	var b := 1.4 * sin(w * 2.1)
	for q: Array in [[1.55, Pal.INK], [1.0, Pal.YEL], [0.5, Pal.CREAM]]:
		var k: float = q[0] * s
		ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-3.4, 0) * k, p + Vector2(-2.6, -4.5) * k, p + Vector2(b * 0.7, -11.0 - 1.4 * cos(w * 1.7)) * k, p + Vector2(2.8, -4.5) * k, p + Vector2(3.4, 0) * k, p + Vector2(0, 2.0) * k]), q[1])

static func button(ci: CanvasItem, r: Rect2, label: String, on: bool, hover: bool, note := "") -> void:
	Plate.card(ci, r, (Color("e8402c") if hover else Pal.BLOOD) if on else Color("23161a"), Pal.CREAM if on else EDGE, 1.4, 4.0)
	if not on:
		Plate.hatch(ci, r.grow(-1.5), Color(EDGE, 0.5))
	var y := r.position.y + (r.size.y - (19 if note != "" else 9)) * 0.5
	text(ci, Vector2(r.get_center().x, y), label, STRONG if on else DIM, 1)
	if note != "":
		text(ci, Vector2(r.get_center().x, y + 10), note, Color("ffe28a") if on else DIM, 1)

static func tab(ci: CanvasItem, r: Rect2, label: String, on: bool, hover: bool) -> void:
	Plate.card(ci, r, Pal.BLOOD if on else (LIT if hover else Color("23161a")), Pal.CREAM if on else EDGE, 1.4, 4.0)
	text(ci, r.get_center() - Vector2(0, 4), "DEPTHS" if label == "DUNGEON" else label, Color.WHITE if on else BONE, 1)

## A square that can hold something. e is an item definition or {}.
static func cell(ci: CanvasItem, r: Rect2, e: Dictionary, hover := false, picked := false, faint := false, empty := "") -> void:
	var c: Color = Items.tint(e) if e.size() else EDGE
	var back := Color("1c1016").lerp(c, 0.24 if not faint else 0.06) if e.size() else Color("170d12")
	Plate.card(ci, r, LIT if hover else back, STRONG if picked else (c if e.size() and not faint else EDGE), 2.0 if picked else 1.1, 3.0)
	if e.size():
		ci.draw_rect(Rect2(r.position.x + 4.0, r.end.y - 2.8, r.size.x - 8.0, 1.6), c if not faint else c.lerp(INK, 0.5))
		icon(ci, r, e.get("slot", e.kind), c if not faint else c.lerp(INK, 0.55))
	elif empty != "":
		icon(ci, r, empty, Color("3a262a"))

## The label over something on the floor. Only the text carries the rarity colour. tag_size() decides how big the box is.
static func tag_size(s: String) -> Vector2:
	return Vector2(Px.width(s) + 5, 11)

static func tag(ci: CanvasItem, r: Rect2, s: String, c: Color, hover := false) -> void:
	Plate.card(ci, r, LIT if hover else Color("170d12"), STRONG if hover else c.lerp(INK, 0.35), 0.9, 2.4)
	text(ci, r.position + Vector2(2, 1), s, STRONG if hover else c)

static func corner(ci: CanvasItem, r: Rect2, s: String, c := STRONG) -> void:
	text(ci, r.end - Vector2(0, 8), s, c, 2)

## One glyph per slot and per kind of material, drawn on a 24-unit grid.
static func icon(ci: CanvasItem, r: Rect2, what: String, c: Color) -> void:
	var o := r.get_center().round()
	var u := r.size.x / 24.0
	var lit := c.lightened(0.55)
	var f := func(pts: Array, col: Color) -> void:
		ci.draw_colored_polygon(PackedVector2Array(pts.map(func(q): return o + q * u)), col)
	# every icon is a flat shape with ink round it
	var g := func(pts: Array, col: Color) -> void:
		var p := PackedVector2Array(pts.map(func(q): return o + q * u))
		ci.draw_colored_polygon(p, col)
		p.append(p[0])
		ci.draw_polyline(p, INK, 0.9, true)
	var dot := func(q: Vector2, r_: float, col: Color) -> void:
		ci.draw_circle(o + q * u, (r_ + 0.8) * u, INK)
		ci.draw_circle(o + q * u, r_ * u, col)
	match what:
		"blade": # sledgehammer
			g.call([Vector2(-10.6, -9.2), Vector2(-9.2, -10.6), Vector2(4.4, 3.0), Vector2(3.0, 4.4)], lit)
			for m: int in [0, 1]: # an axe head on each side of the block
				var ax := [Vector2(4.2, 5.6), Vector2(1.6, 4.4), Vector2(-3.4, 5.4), Vector2(-3.6, 8.6), Vector2(-1.4, 11.4), Vector2(2.2, 12.0), Vector2(4.4, 8.4)]
				g.call(ax.map(func(q: Vector2) -> Vector2: return Vector2(q.y, q.x) if m else q), c)
			g.call([Vector2(1.6, 5.2), Vector2(5.2, 1.6), Vector2(8.0, 4.4), Vector2(4.4, 8.0)], lit)
		"helm": # hat
			g.call([Vector2(-5, 2), Vector2(-4.4, -6), Vector2(-1, -8), Vector2(3, -7.6), Vector2(5, -5), Vector2(5.4, 2)], c)
			g.call([Vector2(-10.5, 5), Vector2(-6, 1.6), Vector2(6, 1.6), Vector2(10.5, 5), Vector2(5, 6.6), Vector2(-5, 6.6)], c)
			f.call([Vector2(-5.2, 1.6), Vector2(-5, -1), Vector2(5.2, -1), Vector2(5.4, 1.6)], INK)
		"armour": # coat
			g.call([Vector2(-3, -9), Vector2(3, -9), Vector2(6, -5), Vector2(10, 3), Vector2(6.6, 4.6), Vector2(8, 9), Vector2(-8, 9), Vector2(-6.6, 4.6), Vector2(-10, 3), Vector2(-6, -5)], c)
			g.call([Vector2(-4, -9), Vector2(4, -9), Vector2(6, -3), Vector2(0, 0), Vector2(-6, -3)], lit)
			f.call([Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(0.5, 9), Vector2(-0.5, 9)], INK)
			f.call([Vector2(-6.4, 2.6), Vector2(6.4, 2.6), Vector2(6.8, 4.2), Vector2(-6.8, 4.2)], INK)
		"gauntlets": # lantern
			g.call([Vector2(-1.6, -10), Vector2(1.6, -10), Vector2(1.6, -7), Vector2(-1.6, -7)], lit)
			g.call([Vector2(-6.5, -3.4), Vector2(0, -8.4), Vector2(6.5, -3.4)], c)
			g.call([Vector2(-5, -3.4), Vector2(5, -3.4), Vector2(4.2, 6), Vector2(-4.2, 6)], lit)
			g.call([Vector2(-6, 6), Vector2(6, 6), Vector2(6, 9), Vector2(-6, 9)], c)
			f.call([Vector2(0, -2.4), Vector2(2.4, 2.4), Vector2(0, 5.2), Vector2(-2.4, 2.4)], Pal.FLAME)
		"boots":
			g.call([Vector2(-6, -9), Vector2(2, -9), Vector2(2, 1), Vector2(9, 4), Vector2(9.6, 8), Vector2(-6, 8)], c)
			g.call([Vector2(-7, -9.4), Vector2(3, -9.4), Vector2(3, -6), Vector2(-7, -6)], lit)
			f.call([Vector2(-6, 6.4), Vector2(9.4, 6.4), Vector2(9.6, 8), Vector2(-6, 8)], INK)
		"stone": # headstone
			g.call([Vector2(-6.5, 9), Vector2(-6.5, -3), Vector2(-4, -7.6), Vector2(0, -9), Vector2(4, -7.6), Vector2(6.5, -3), Vector2(6.5, 9)], c)
			f.call([Vector2(-1.1, -6), Vector2(1.1, -6), Vector2(1.1, 5), Vector2(-1.1, 5)], INK)
			f.call([Vector2(-3.6, -3.4), Vector2(3.6, -3.4), Vector2(3.6, -1.2), Vector2(-3.6, -1.2)], INK)
			f.call([Vector2(-5.6, 8), Vector2(-5.6, -2.6), Vector2(-3.8, -6), Vector2(-3.8, 8)], lit)
		"key": # a mythic stone: a hard little heart in a frame
			g.call([Vector2(0, 10), Vector2(-8.6, 1), Vector2(-9.2, -4.6), Vector2(-5.4, -8.8), Vector2(0, -5.6), Vector2(5.4, -8.8), Vector2(9.2, -4.6), Vector2(8.6, 1)], Pal.YEL if c == Pal.PULP else c.lightened(0.3))
			g.call([Vector2(0, 7), Vector2(-6.2, 0.2), Vector2(-6.6, -3.8), Vector2(-4.6, -6), Vector2(0, -2.8), Vector2(4.6, -6), Vector2(6.6, -3.8), Vector2(6.2, 0.2)], c)
			f.call([Vector2(-5.4, -1), Vector2(-5.4, -3.6), Vector2(-3.6, -4.6), Vector2(-3.2, -2.2)], lit)
		"skull":
			g.call([Vector2(-7.6, -2), Vector2(-5.6, -7.4), Vector2(0, -9.4), Vector2(5.6, -7.4), Vector2(7.6, -2), Vector2(6.4, 3.4), Vector2(4.4, 4.6), Vector2(4, 8.6), Vector2(-4, 8.6), Vector2(-4.4, 4.6), Vector2(-6.4, 3.4)], c)
			for s: float in [-1.0, 1.0]:
				ci.draw_circle(o + Vector2(s * 3.2, -0.6) * u, 2.2 * u, INK, true, -1, true)
				ci.draw_line(o + Vector2(s * 1.3, 5.6) * u, o + Vector2(s * 1.3, 8.4) * u, INK, 0.9 * u, true)
			f.call([Vector2(0, 1.6), Vector2(1.2, 4), Vector2(-1.2, 4)], INK)
		"wishbone":
			for w: Array in [[INK, 5.4], [c, 3.2]]:
				for s: float in [-1.0, 1.0]:
					ci.draw_polyline(PackedVector2Array([Vector2(0, -7), Vector2(s * 3.4, -4), Vector2(s * 5.6, 1), Vector2(s * 6.2, 8.6)].map(func(q): return o + q * u)), w[0], w[1] * u, true)
					ci.draw_circle(o + Vector2(s * 6.2, 8.6) * u, w[1] * 0.62 * u, w[0], true, -1, true)
				ci.draw_circle(o + Vector2(0, -8) * u, w[1] * 0.86 * u, w[0], true, -1, true)
		"grease": # a pot, and too much in it
			g.call([Vector2(-7.4, -2), Vector2(7.4, -2), Vector2(6.4, 8.6), Vector2(-6.4, 8.6)], Pal.STONEC)
			g.call([Vector2(-8.4, -2.4), Vector2(-7, -6), Vector2(-3, -7.6), Vector2(-1, -10.4), Vector2(1.6, -7.6), Vector2(6.4, -6.4), Vector2(8.4, -2.4), Vector2(6, -0.4), Vector2(4.6, 3.4), Vector2(3, 0), Vector2(-6, -0.2)], c)
			f.call([Vector2(-5.4, -3.4), Vector2(-3.6, -5.8), Vector2(-1.4, -6), Vector2(-3, -3.6)], lit)
			f.call([Vector2(-6.6, 5), Vector2(6.6, 5), Vector2(6.4, 7), Vector2(-6.4, 7)], INK)
		"coin":
			for q: Array in [[Vector2(-3, 5), c], [Vector2(3.4, 2.4), lit], [Vector2(-1.6, -3.4), c]]:
				dot.call(q[0], 4.6, q[1])
				dot.call(q[0], 2.0, q[1])
		"chase": # candle
			g.call([Vector2(-7, 6), Vector2(7, 6), Vector2(5, 9.4), Vector2(-5, 9.4)], lit)
			g.call([Vector2(-3, -1), Vector2(3, -2), Vector2(3.4, 6), Vector2(-3.4, 6)], c)
			g.call([Vector2(0, -10), Vector2(2.8, -5), Vector2(0, -2), Vector2(-2.8, -5)], Pal.FLAME)
		_: # a bone
			g.call([Vector2(-6, 3.4), Vector2(3.4, -6), Vector2(6, -3.4), Vector2(-3.4, 6)], c)
			for q: Vector2 in [Vector2(-7, 4), Vector2(-4, 7), Vector2(4, -7), Vector2(7, -4)]:
				dot.call(q, 2.7, c)
			f.call([Vector2(-4.6, 3.2), Vector2(3.2, -4.6), Vector2(4.2, -3.6), Vector2(-3.6, 4.2)], lit)
