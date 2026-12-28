class_name Quill
extends RefCounted
## Draws flat colour, one hard shadow step and thick ink into a single list of triangles, once.
## After that, draw() puts the whole picture anywhere, at any size, for next to nothing.
## Points are written as flat lists, [x, y, x, y, ...]. put() moves the pen, pop() puts it back.
const NONE := Color(0, 0, 0, 0)
var pts := PackedVector2Array()
var cols := PackedColorArray()
var idx := PackedInt32Array()
var kept := false                # it will be drawn again and again: leave it on the graphics chip as a mesh
var _mesh: Array[ArrayMesh] = [null, null]
var xf := Transform2D.IDENTITY
var _stack: Array[Transform2D] = []

func put(x: float, y: float, r := 0.0, s := 1.0, sy := NAN) -> Quill:
	_stack.append(xf)
	xf = xf * Transform2D(r, Vector2(s, s if is_nan(sy) else sy), 0.0, Vector2(x, y))
	return self

func pop() -> void:
	xf = _stack.pop_back()

# ------------------------------------------------------------------ outlines
static func poly(a: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in range(0, a.size(), 2):
		p.append(Vector2(a[i], a[i + 1]))
	return p

## A soft line through every point, closed unless `open`.
static func curve(a: Array, open := false, steps := 5) -> PackedVector2Array:
	return bend(poly(a), open, steps)

static func bend(q: PackedVector2Array, open := false, steps := 5) -> PackedVector2Array:
	var p := PackedVector2Array()
	var n := q.size()
	for i in n - 1 if open else n:
		var a := q[maxi(i - 1, 0) if open else (i - 1 + n) % n]
		var b := q[i]
		var c := q[(i + 1) % n]
		var d := q[mini(i + 2, n - 1) if open else (i + 2) % n]
		for k in steps:
			p.append(b.cubic_interpolate(c, a, d, float(k) / steps))
	if open:
		p.append(q[-1])
	return p

static func oval(x: float, y: float, rx: float, ry := NAN, r := 0.0, n := 22) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		p.append(Vector2(x, y) + Vector2(cos(a) * rx, sin(a) * (rx if is_nan(ry) else ry)).rotated(r))
	return p

## A plate with its corners cut off.
static func card(x: float, y: float, w: float, h: float, k: float) -> PackedVector2Array:
	return poly([x + k, y, x + w - k, y, x + w, y + k, x + w, y + h - k, x + w - k, y + h, x + k, y + h, x, y + h - k, x, y + k])

## A tapering limb through points, with a width at each. The far end is round.
static func limb(a: Array, w: Array) -> PackedVector2Array:
	var q := poly(a)
	var n := q.size()
	var l := PackedVector2Array()
	var r := PackedVector2Array()
	for i in n:
		var side := (q[mini(n - 1, i + 1)] - q[maxi(0, i - 1)]).normalized().orthogonal() * float(w[i])
		l.append(q[i] - side)
		r.append(q[i] + side)
	l.append(q[n - 1] + (q[n - 1] - q[n - 2]).normalized() * float(w[n - 1]))
	r.reverse()
	l.append_array(r)
	return bend(l)

static func moved(p: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	return Transform2D(0.0, by) * p

static func flip(a: Array) -> Array:
	var b := a.duplicate()
	for i in range(0, b.size(), 2):
		b[i] = -b[i]
	return b

# ------------------------------------------------------------------ paint
func fill(p: PackedVector2Array, c: Color) -> void:
	var t := Geometry2D.triangulate_polygon(p)
	if t.is_empty(): # it crosses itself somewhere: let the geometry server tidy it first
		for q in Geometry2D.offset_polygon(p, 0.05):
			if not Geometry2D.is_polygon_clockwise(q):
				_add(q, Geometry2D.triangulate_polygon(q), c)
		return
	_add(p, t, c)

func _add(p: PackedVector2Array, t: PackedInt32Array, c: Color) -> void:
	var b := pts.size()
	pts.append_array(xf * p)
	for i in p.size():
		cols.append(c)
	for i in t:
		idx.append(b + i)

## A pen line w wide, with round ends and corners.
func ink(p: PackedVector2Array, w := 4.0, c := Pal.INK, open := false) -> void:
	var n := p.size()
	var h := w * 0.5
	var last := Vector2.ZERO
	for i in n - 1 if open else n + 1:
		var a := p[i % n]
		var b := p[(i + 1) % n]
		var d := (b - a).normalized()
		if d == Vector2.ZERO:
			continue
		if i < n: # the last round of a closed line only fills its corner
			var o := d.orthogonal() * h
			_add(PackedVector2Array([a + o, b + o, b - o, a - o]), PackedInt32Array([0, 1, 2, 0, 2, 3]), c)
		if last == Vector2.ZERO:
			if open: _dot(a, h, c)
		elif last.dot(d) < 0.985 or w > 16.0:
			_dot(a, h, c)
		last = d
	if open:
		_dot(p[n - 1], h, c)

func _dot(at: Vector2, r: float, c: Color) -> void:
	var n := clampi(int(r * 2.0) + 5, 7, 18)
	var b := pts.size()
	for i in n:
		pts.append(xf * (at + Vector2.from_angle(TAU * i / n) * r))
		cols.append(c)
	for i in range(1, n - 1):
		idx.append_array([b, b + i, b + i + 1])

## A filled shape with an ink edge, and its shadow on the side `off` points away from.
func solid(p: PackedVector2Array, c: Color, shade := NONE, w := 4.0, off := Vector2(-12, -10)) -> void:
	fill(p, c)
	if shade.a > 0:
		for q in Geometry2D.clip_polygons(p, moved(p, off)):
			if not Geometry2D.is_polygon_clockwise(q) and q.size() > 2: fill(q, shade)
	if w > 0:
		ink(p, w)

func tube(p: PackedVector2Array, c: Color, w: float, shade := NONE, lw := 4.0) -> void:
	ink(p, w + lw * 2.0, Pal.INK, true)
	ink(p, w, c, true)
	if shade.a > 0:
		ink(moved(p, Vector2(w * 0.2, w * 0.16)), w * 0.42, shade, true)

func hatch(p: PackedVector2Array, c := Pal.INK, gap := 10.0, w := 3.0) -> void:
	var r := Rect2(p[0], Vector2.ZERO)
	for q in p: r = r.expand(q)
	var x := r.position.x
	while x < r.end.x + r.size.y:
		for s in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(x, r.position.y - 1.0), Vector2(x - r.size.y - 2.0, r.end.y + 1.0)]), p):
			ink(s, w, c, true)
		x += gap

# ------------------------------------------------------------------ things that turn up everywhere
## A tooth or horn, l long, pointing along angle a.
func fang(x: float, y: float, a: float, l: float, w: float, c := Pal.BONE, shade := Pal.BON2, hook := 0.25, lw := 3.5) -> void:
	put(x, y, a)
	var p := PackedVector2Array()
	for i in 6:
		p.append(_quad(Vector2(-4, -w / 2), Vector2(l * 0.55, -w * 0.55 + l * hook * 0.2), Vector2(l, l * hook), i / 6.0))
	for i in 6:
		p.append(_quad(Vector2(l, l * hook), Vector2(l * 0.45, w * 0.55 + l * hook * 0.35), Vector2(-4, w / 2), i / 6.0))
	p.append(Vector2(-4, w / 2))
	solid(p, c, shade, lw, Vector2(-3, -4))
	pop()

static func _quad(a: Vector2, m: Vector2, b: Vector2, t: float) -> Vector2:
	return a.lerp(m, t).lerp(m.lerp(b, t), t)

func flame(x: float, y: float, h: float, t: float, sd := 0.0, lean := 0.0, lw := 3.0) -> void:
	var w := h * 0.44
	var s := sin(t * 8.0 + sd * 9.0) * h * 0.07 + lean * h
	var k := 1.0 + 0.09 * sin(t * 13.0 + sd * 5.0)
	put(x, y)
	for q: Array in [[1.0, Pal.FLAME], [0.56, Pal.CREAM]]:
		var u: float = q[0]
		var p := curve([0, u * h * 0.03, -w * 0.46 * u, -h * 0.12 * u, -w * 0.5 * u, -h * 0.4 * u, -w * 0.16 * u + s * 0.5, -h * 0.68 * u, s, -h * k * u, w * 0.24 * u + s * 0.5, -h * 0.62 * u, w * 0.5 * u, -h * 0.36 * u, w * 0.44 * u, -h * 0.1 * u], false, 4)
		fill(p, q[1])
		if u == 1.0 and lw > 0: ink(p, lw)
	pop()

func candle(x: float, y: float, h: float, t: float, w: float, sd := 0.0, lean := 0.0) -> void:
	put(x, y)
	solid(curve([-w / 2, 0, -w / 2, -h * 0.55, -w * 0.52, -h * 0.92, -w * 0.2, -h, w * 0.3, -h * 0.97, w * 0.52, -h * 0.86, w * 0.5, -h * 0.4, w / 2, 0]), Pal.WAX, Pal.BON2, 3.5, Vector2(-w * 0.3, 0))
	ink(poly([0, -h, 1, -h - w * 0.4]), 3.0, Pal.INK, true)
	flame(1, -h - w * 0.28, h * 0.7, t, sd, lean)
	pop()

func eyeball(x: float, y: float, r: float, look: Vector2, open := 1.0) -> void:
	put(x, y)
	var o := maxf(0.04, open)
	var lid := curve([-r * 1.25, 0, -r * 0.5, -r * 0.86 * o, r * 0.5, -r * 0.86 * o, r * 1.25, 0, r * 0.5, r * 0.8 * o, -r * 0.5, r * 0.8 * o])
	ink(lid, 9.0)
	fill(lid, Pal.CREAM)
	var e := Vector2(look.x * r * 0.42, look.y * r * 0.3)
	for q: Array in [[oval(e.x, e.y, r * 0.57), Pal.INK], [oval(e.x, e.y, r * 0.5), Pal.YEL], [oval(e.x, e.y, r * 0.14, r * 0.4), Pal.INK], [oval(e.x - r * 0.18, e.y - r * 0.2, r * 0.1), Pal.CREAM]]:
		for p in Geometry2D.intersect_polygons(q[0], lid):
			fill(p, q[1])
	ink(lid, 4.0)
	pop()

# ------------------------------------------------------------------ putting it on screen
## The same picture as pen and wash on paper.
static func engraved(c: Color) -> Color:
	var l := c.r * 0.3 + c.g * 0.59 + c.b * 0.11
	return Color("f6edd6") if l > 0.6 else (Color("dccaa2") if l > 0.36 else (Color("8f7c66") if l > 0.17 else Color("1d1216")))

func washed() -> Quill:
	var q := Quill.new()
	q.kept = true
	q.pts = pts
	q.idx = idx
	for c in cols: q.cols.append(engraved(c))
	return q

## Only from inside a _draw(). With `flat`, a silhouette in that one colour.
func draw(ci: CanvasItem, at := Transform2D.IDENTITY, flat := NONE) -> void:
	if idx.is_empty():
		return
	if kept:
		var i := 1 if flat.a > 0 else 0 # the silhouette has no colours of its own
		if _mesh[i] == null:
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = pts
			a[Mesh.ARRAY_INDEX] = idx
			if i == 0: a[Mesh.ARRAY_COLOR] = cols
			_mesh[i] = ArrayMesh.new()
			_mesh[i].add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		ci.draw_mesh(_mesh[i], null, at, flat if i else Color.WHITE)
		return
	ci.draw_set_transform_matrix(at)
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), idx, pts, PackedColorArray([flat]) if flat.a > 0 else cols)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
