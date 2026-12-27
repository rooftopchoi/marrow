class_name Plate
## Black plates in bone frames for the interface, and the trough that is a bar.

static func _ring(r: Rect2, k: float) -> PackedVector2Array:
	k = minf(k, minf(r.size.x, r.size.y) * 0.4)
	var a := r.position
	var b := r.end
	return PackedVector2Array([Vector2(a.x + k, a.y), Vector2(b.x - k, a.y), Vector2(b.x, a.y + k), Vector2(b.x, b.y - k), Vector2(b.x - k, b.y), Vector2(a.x + k, b.y), Vector2(a.x, b.y - k), Vector2(a.x, a.y + k)])

## w: frame width. cut: how much of each corner is missing. shadow: how far the flat shadow falls.
static func card(ci: CanvasItem, r: Rect2, fill := Color("1c1016"), edge := Pal.PLASTER, w := 1.2, cut := 3.0, shadow := 0.0) -> void:
	var p := _ring(r, cut)
	if shadow > 0:
		ci.draw_colored_polygon(_ring(Rect2(r.position + Vector2(shadow, shadow), r.size), cut), Pal.INK)
	if fill.a > 0: ci.draw_colored_polygon(p, fill)
	p.append(p[0])
	if edge != Pal.INK: ci.draw_polyline(_shut(_ring(r.grow(w * 0.7), cut)), Pal.INK, w + 1.4, true)
	ci.draw_polyline(p, edge, w, true)

static func _shut(p: PackedVector2Array) -> PackedVector2Array:
	p.append(p[0])
	return p

## Short diagonal scratches filling a rectangle, for things that are off or empty.
static func hatch(ci: CanvasItem, r: Rect2, c: Color, gap := 4.0) -> void:
	var lines := PackedVector2Array()
	var x := gap
	while x < r.size.x + r.size.y:
		lines.append(r.position + Vector2(minf(x, r.size.x), maxf(0, x - r.size.x)))
		lines.append(r.position + Vector2(maxf(0, x - r.size.y), minf(x, r.size.y)))
		x += gap
	if lines.size(): ci.draw_multiline(lines, c, 0.5, true)

## A black band across the screen, bitten off at both ends, with a red rule under the words.
static func strip(ci: CanvasItem, x0: float, x1: float, y0: float, y1: float, red := true) -> void:
	if x1 - x0 < 24:
		return
	var p := PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0)])
	var n := 4
	for i in n:
		var a := lerpf(y0, y1, float(i) / n)
		var b := lerpf(y0, y1, float(i + 1) / n)
		if i > 0: p.append(Vector2(x1, a))
		p.append(Vector2(x1 + 13.0 - 4.0 * (i % 2), (a + b) * 0.5))
	p.append(Vector2(x1, y1))
	p.append(Vector2(x0, y1))
	for i in range(n - 1, -1, -1):
		var a := lerpf(y0, y1, float(i) / n)
		var b := lerpf(y0, y1, float(i + 1) / n)
		p.append(Vector2(x0 - 13.0 + 4.0 * (i % 2), (a + b) * 0.5))
		if i > 0: p.append(Vector2(x0, a))
	ci.draw_colored_polygon(p, Color(Pal.INK, 0.94))
	if red:
		var m := (x0 + x1) * 0.5
		var h := (x1 - x0) * 0.36
		ci.draw_colored_polygon(PackedVector2Array([Vector2(m - h, y1 - 19.0), Vector2(m, y1 - 20.1), Vector2(m + h, y1 - 19.0), Vector2(m, y1 - 17.6)]), Pal.BLOOD)

## The trough as a control of its own: var b := Plate.Bar.new(); add_child(b); b.fit(rect); b.pour(...)
class Bar extends Control:
	var mat := ShaderMaterial.new()
	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		show_behind_parent = true
		mat.shader = load("res://shaders/plate.gdshader")
		material = mat
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE)
	func fit(r: Rect2) -> void:
		r = Rect2(r.position - Vector2(12, 3.8), Vector2(r.size.x + 24, 24))
		if r.size != size:
			mat.set_shader_parameter("size", r.size)
			size = r.size
			queue_redraw()
		position = r.position
	func pour(value: float, lag: float, col: Color, under: Color) -> void:
		mat.set_shader_parameter("value", value)
		mat.set_shader_parameter("lag", lag)
		mat.set_shader_parameter("col", Vector3(col.r, col.g, col.b))
		mat.set_shader_parameter("under", Vector3(under.r, under.g, under.b))
