class_name Look
## How the character panel and the loot feed look. Drawing only: no rules, no input, no state.
## Restyle these and nothing else has to change.
const INK := Color("07060b")
const FILL := Color("0f0d17")
const EDGE := Color("454563")
const RUST := Color("78452c")
const BONE := Color("dfb985")
const DIM := Color("9c958a")
const HOT := Color("fb9a24")
const GOOD := Color("c5cf74")
const BAD := Color("f2563a")

## A small iron frame. `edge` colours the metal, `fill` the inside.
static func box(ci: CanvasItem, r: Rect2, edge := EDGE, fill := FILL) -> void:
	if Forge.skins.is_empty(): # headless
		ci.draw_rect(r.grow(1), edge)
		ci.draw_rect(r, fill)
		return
	Forge.box(ci, r, "plain", 0.42)
	if fill != FILL:
		ci.draw_rect(r.grow(-1.0), Color(fill, 0.75))
	if edge != EDGE:
		Forge.box(ci, r, "rim", 0.42, edge.lightened(0.15))

## The whole panel's backdrop.
static func sheet(ci: CanvasItem, r: Rect2) -> void:
	Forge.box(ci, r, "thorns", 1.0)
	Forge.box(ci, r, "thornrim", 1.0, Color(RUST.lightened(0.15), 0.30))

static func rule(ci: CanvasItem, p: Vector2, w: float) -> void:
	# a blade lying flat: thick in the middle, gone at both ends
	var m := Vector2(w * 0.5, 0)
	ci.draw_colored_polygon(PackedVector2Array([p, p + m + Vector2(0, -0.9), p + m * 2.0, p + m + Vector2(0, 0.9)]), RUST)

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

static func button(ci: CanvasItem, r: Rect2, label: String, on: bool, hover: bool, note := "") -> void:
	box(ci, r, (HOT if hover else RUST) if on else Color("2b2a2c"), Color("241414") if on else FILL)
	var y := r.position.y + (r.size.y - (19 if note != "" else 9)) * 0.5
	text(ci, Vector2(r.get_center().x, y), label, (Color.WHITE if hover else BONE) if on else Color("716b64"), 1)
	if note != "":
		text(ci, Vector2(r.get_center().x, y + 10), note, DIM if on else Color("716b64"), 1)

static func tab(ci: CanvasItem, r: Rect2, label: String, on: bool, hover: bool) -> void:
	box(ci, r, HOT if on else (BONE if hover else EDGE), Color("241414") if on else FILL)
	text(ci, r.get_center() - Vector2(0, 4), label, Color.WHITE if on else DIM, 1)

## A square that can hold something. e is an item definition or {}.
static func cell(ci: CanvasItem, r: Rect2, e: Dictionary, hover := false, picked := false, faint := false, empty := "") -> void:
	var c: Color = Items.RAR[e.r][1] if e.size() else EDGE
	box(ci, r, Color.WHITE if picked else (c.lightened(0.3) if hover else c.darkened(0.6 if faint else 0.2)), c.darkened(0.80) if e.size() else FILL)
	if e.size():
		icon(ci, r, e.get("slot", e.kind), c if not faint else c.darkened(0.6))
	elif empty != "":
		icon(ci, r, empty, Color("232135"))

## The tiny black label over something on the floor. Only the text carries the rarity colour. tag_size() decides how big the box is.
static func tag_size(s: String) -> Vector2:
	return Vector2(Px.width(s) + 5, 11)

static func tag(ci: CanvasItem, r: Rect2, s: String, c: Color, hover := false) -> void:
	ci.draw_rect(r, Color(0.20, 0.18, 0.24, 0.95) if hover else Color(0, 0, 0, 0.80))
	text(ci, r.position + Vector2(2, 1), s, c.lightened(0.45) if hover else c.lightened(0.12))

static func corner(ci: CanvasItem, r: Rect2, s: String, c := Color.WHITE) -> void:
	text(ci, r.end - Vector2(0, 8), s, c, 2)

## One glyph per slot and per kind of material, drawn on a 24-unit grid.
static func icon(ci: CanvasItem, r: Rect2, what: String, c: Color) -> void:
	var o := r.get_center().round()
	var u := r.size.x / 24.0
	var lit := c.lightened(0.45)
	var f := func(pts: Array, col: Color) -> void:
		ci.draw_colored_polygon(PackedVector2Array(pts.map(func(q): return o + q * u)), col)
	match what:
		"blade":
			f.call([Vector2(-7, 5), Vector2(5, -8), Vector2(9, -9), Vector2(8, -5), Vector2(-5, 7)], c)
			f.call([Vector2(-6, 5), Vector2(6, -8), Vector2(9, -9)], lit)
			f.call([Vector2(-9, 2), Vector2(-7, 0), Vector2(0, 7), Vector2(-2, 9)], c.darkened(0.35))
			f.call([Vector2(-9, 7), Vector2(-7, 5), Vector2(-5, 7), Vector2(-7, 9)], lit)
		"helm":
			f.call([Vector2(-7, 8), Vector2(-7, -2), Vector2(-4, -8), Vector2(4, -8), Vector2(7, -2), Vector2(7, 8), Vector2(2, 8), Vector2(2, 2), Vector2(-2, 2), Vector2(-2, 8)], c)
			f.call([Vector2(-5, -2), Vector2(5, -2), Vector2(5, 0), Vector2(-5, 0)], INK)
			f.call([Vector2(-4, -8), Vector2(4, -8), Vector2(5, -6), Vector2(-5, -6)], lit)
		"armour":
			f.call([Vector2(-9, -7), Vector2(-4, -8), Vector2(0, -5), Vector2(4, -8), Vector2(9, -7), Vector2(7, 0), Vector2(6, 8), Vector2(-6, 8), Vector2(-7, 0)], c)
			f.call([Vector2(-1, -4), Vector2(1, -4), Vector2(1, 8), Vector2(-1, 8)], c.darkened(0.45))
			f.call([Vector2(-9, -7), Vector2(-4, -8), Vector2(-5, -5), Vector2(-8, -4)], lit)
			f.call([Vector2(9, -7), Vector2(4, -8), Vector2(5, -5), Vector2(8, -4)], lit)
		"gauntlets":
			f.call([Vector2(-6, 9), Vector2(-7, 1), Vector2(-5, -7), Vector2(5, -8), Vector2(7, -1), Vector2(5, 9)], c)
			for i in 3:
				f.call([Vector2(-2.5 + i * 3, -8), Vector2(-1.5 + i * 3, -8), Vector2(-1.5 + i * 3, -2), Vector2(-2.5 + i * 3, -2)], INK)
			f.call([Vector2(-6, 4), Vector2(6, 4), Vector2(6, 6), Vector2(-6, 6)], lit)
		"boots":
			f.call([Vector2(-5, -9), Vector2(2, -9), Vector2(2, 2), Vector2(9, 5), Vector2(9, 8), Vector2(-5, 8)], c)
			f.call([Vector2(-5, -9), Vector2(2, -9), Vector2(2, -6), Vector2(-5, -6)], lit)
			f.call([Vector2(-6, 7), Vector2(9, 7), Vector2(9, 9), Vector2(-6, 9)], INK)
		"stone":
			f.call([Vector2(0, -9), Vector2(6, -1), Vector2(4, 8), Vector2(-4, 8), Vector2(-6, -1)], c)
			f.call([Vector2(0, -9), Vector2(1, 0), Vector2(-4, 8), Vector2(-6, -1)], lit)
		"chase":
			ci.draw_circle(o, 7 * u, c)
			ci.draw_circle(o, 4 * u, INK)
			f.call([Vector2(-1, -9), Vector2(1, -9), Vector2(1, 9), Vector2(-1, 9)], lit)
			f.call([Vector2(-9, -1), Vector2(9, -1), Vector2(9, 1), Vector2(-9, 1)], lit)
		_:
			f.call([Vector2(-8, 6), Vector2(-6, -1), Vector2(0, -4), Vector2(7, -1), Vector2(8, 6)], c)
			f.call([Vector2(-6, -1), Vector2(0, -4), Vector2(2, 1), Vector2(-3, 2)], lit)
