class_name Kit
extends RefCounted
## Procedural kitbash mesh builder. Everything appended lands in ONE surface, so a
## whole tower or monster is a single draw call.
## Vertex channels: COLOR.rgb flat colour (sRGB), COLOR.a 1 = ignores light. Forms are flat colour with clean
## edges: the light puts one hard shadow on them and the pen (shaders/pen.gdshader) draws every contour.

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var uv := PackedVector2Array()
var uv2 := PackedVector2Array()
var idx := PackedInt32Array()

var xf := Transform3D.IDENTITY
var col := Color(0.5, 0.5, 0.5)
var emit := 0.0
var metal := 0.8
var rough := 0.45
var phase := 0.0

func mat(color: Color, m := 0.8, r := 0.45, e := 0.0) -> Kit:
	col = color
	metal = m
	rough = r
	emit = e
	return self

func at(p: Vector3, euler_deg := Vector3.ZERO, s := Vector3.ONE) -> Kit:
	var b := Basis.from_euler(euler_deg * PI / 180.0)
	xf = Transform3D(b * Basis.from_scale(s), p)
	return self

func home() -> Kit:
	xf = Transform3D.IDENTITY
	return self

func _push(p: Vector3, nn: Vector3, color: Color, w := 0.0) -> int:
	v.append(p)
	n.append(nn)
	c.append(Color(color.r, color.g, color.b, emit))
	uv.append(Vector2(metal, rough))
	uv2.append(Vector2(phase, w))
	return v.size() - 1

func _tri(a: int, b: int, d: int, outward: Vector3) -> void:
	var g := (v[b] - v[a]).cross(v[d] - v[a])
	if g.length_squared() < 1e-14:
		return
	# Godot front faces wind clockwise.
	if g.dot(outward) > 0.0:
		idx.append_array([a, d, b])
	else:
		idx.append_array([a, b, d])

func poly(pts: Array, hint: Vector3, color: Color) -> void:
	var p: Array[Vector3] = []
	for q: Vector3 in pts:
		p.append(xf * q)
	var h := xf.basis * hint
	var nn := (p[1] - p[0]).cross(p[2] - p[0]).normalized()
	if nn.dot(h) < 0.0:
		nn = -nn
	var b := v.size()
	for q in p:
		_push(q, nn, color)
	for i in range(1, p.size() - 1):
		_tri(b, b + i, b + i + 1, nn)

## Chamfered box.
func box(ctr: Vector3, size: Vector3, bev := 0.04, taper := Vector2.ONE) -> Kit:
	var h := size * 0.5
	bev = minf(bev, minf(h.x, minf(h.y, h.z)) * 0.9)
	var worn := col
	var P := func(s: Vector3, axis: int) -> Vector3:
		var q := Vector3(s.x * (h.x - bev), s.y * (h.y - bev), s.z * (h.z - bev))
		q[axis] = s[axis] * h[axis]
		if s.y > 0.0:
			q.x *= taper.x
			q.z *= taper.y
		return q + ctr
	for k in 3:
		var i := (k + 1) % 3
		var j := (k + 2) % 3
		for sk: float in [-1.0, 1.0]:
			var f := []
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var s := Vector3.ZERO
				s[k] = sk
				s[i] = q.x
				s[j] = q.y
				f.append(P.call(s, k))
			var hn := Vector3.ZERO
			hn[k] = sk
			poly(f, hn, col)
		for si: float in [-1.0, 1.0]:
			for sj: float in [-1.0, 1.0]:
				var a := Vector3.ZERO
				a[i] = si
				a[j] = sj
				var lo := a
				lo[k] = -1.0
				var hi := a
				hi[k] = 1.0
				poly([P.call(lo, i), P.call(hi, i), P.call(hi, j), P.call(lo, j)], a, worn)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var s := Vector3(sx, sy, sz)
				poly([P.call(s, 0), P.call(s, 1), P.call(s, 2)], s, worn)
	return self

## Revolve a (radius, height) profile around local Y.
func lathe(prof: Array, sides := 12, smooth := true) -> Kit:
	for i in prof.size() - 1:
		var a: Vector2 = prof[i]
		var b: Vector2 = prof[i + 1]
		var d := (b - a).normalized()
		var worn := col
		for s in sides:
			var t0 := TAU * s / sides
			var t1 := TAU * (s + 1) / sides
			var tm := (t0 + t1) * 0.5
			var n0 := Vector3(cos(t0) * d.y, -d.x, sin(t0) * d.y)
			var n1 := Vector3(cos(t1) * d.y, -d.x, sin(t1) * d.y)
			if not smooth:
				n0 = Vector3(cos(tm) * d.y, -d.x, sin(tm) * d.y)
				n1 = n0
			n0 = (xf.basis * n0).normalized()
			n1 = (xf.basis * n1).normalized()
			var i0 := _push(xf * Vector3(cos(t0) * a.x, a.y, sin(t0) * a.x), n0, worn)
			var i1 := _push(xf * Vector3(cos(t1) * a.x, a.y, sin(t1) * a.x), n1, worn)
			var i2 := _push(xf * Vector3(cos(t1) * b.x, b.y, sin(t1) * b.x), n1, worn)
			var i3 := _push(xf * Vector3(cos(t0) * b.x, b.y, sin(t0) * b.x), n0, worn)
			_tri(i0, i1, i2, n0 + n1)
			_tri(i0, i2, i3, n0 + n1)
	return self

func cyl(r: float, y0: float, y1: float, sides := 12, bev := 0.03, smooth := true) -> Kit:
	return lathe([Vector2(0, y0), Vector2(r - bev, y0), Vector2(r, y0 + bev), Vector2(r, y1 - bev), Vector2(r - bev, y1), Vector2(0, y1)], sides, smooth)

## Tapered tube along points; weights drive leg animation (0 = hip, 1 = foot).
func tube(pts: Array, radii: Array, sides := 6, w0 := 0.0, w1 := 0.0) -> Kit:
	var rings := []
	for i in pts.size():
		var p: Vector3 = pts[i]
		var dir: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var up := Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT
		var bx := dir.cross(up).normalized()
		var by := dir.cross(bx).normalized()
		var w := lerpf(w0, w1, float(i) / (pts.size() - 1))
		var ring := []
		for s in sides + 1:
			var t := TAU * s / sides
			var o := bx * cos(t) + by * sin(t)
			var r: float = radii[i]
			ring.append(_push(xf * (p + o * r), (xf.basis * o).normalized(), col, w))
		rings.append(ring)
	for i in rings.size() - 1:
		for s in sides:
			var a: int = rings[i][s]
			var b: int = rings[i][s + 1]
			var d: int = rings[i + 1][s + 1]
			var e: int = rings[i + 1][s]
			_tri(a, b, d, n[a] + n[d])
			_tri(a, d, e, n[a] + n[d])
	return self

## Quadratic-bezier spike / horn / claw.
func horn(a: Vector3, mid: Vector3, b: Vector3, r: float, sides := 6, steps := 5) -> Kit:
	var pts := []
	var rad := []
	for i in steps + 1:
		var t := float(i) / steps
		pts.append(a.lerp(mid, t).lerp(mid.lerp(b, t), t))
		rad.append(r * (1.0 - t * 0.97))
	return tube(pts, rad, sides)

## Ellipsoid; `low` > -1 cuts the underside (shell plates), `ridge` adds segmented bands.
func blob(ctr: Vector3, rad: Vector3, segs := 12, rings := 8, low := -1.0, ridge := 0.0, bump := 0.0) -> Kit:
	var grid := []
	var p0 := acos(clampf(low, -1.0, 1.0))
	for i in rings + 1:
		var ph := p0 * i / rings
		var row := []
		for s in segs + 1:
			var th := TAU * s / segs
			var o := Vector3(sin(ph) * cos(th), cos(ph), sin(ph) * sin(th))
			var k := 1.0 + ridge * absf(sin(o.z * 7.0)) + bump * sin(o.x * 9.0 + ctr.x) * sin(o.y * 8.0) * sin(o.z * 9.0 + 1.0)
			var nn := Vector3(o.x / rad.x, o.y / rad.y, o.z / rad.z).normalized()
			if ridge > 0.0:
				nn = (nn + Vector3(0, 0, -cos(o.z * 7.0) * signf(sin(o.z * 7.0)) * ridge * 3.0)).normalized()
			row.append(_push(xf * (ctr + o * rad * k), (xf.basis * nn).normalized(), col))
		grid.append(row)
	for i in rings:
		for s in segs:
			var a: int = grid[i][s]
			var b: int = grid[i][s + 1]
			var d: int = grid[i + 1][s + 1]
			var e: int = grid[i + 1][s]
			_tri(a, b, d, n[a] + n[d])
			_tri(a, d, e, n[a] + n[d])
	return self

## Surface of revolution with one flat colour per facet: paint(u 0..1 around, i segment) -> Color.
## Normals stay smooth, so stripes, halves and spirals sit on a clean round form.
func rev(prof: Array, sides: int, paint: Callable) -> Kit:
	for i in prof.size() - 1:
		var a: Vector2 = prof[i]
		var b: Vector2 = prof[i + 1]
		var d := (b - a).normalized()
		for s in sides:
			var t0 := TAU * s / sides
			var t1 := TAU * (s + 1) / sides
			var n0 := (xf.basis * Vector3(cos(t0) * d.y, -d.x, sin(t0) * d.y)).normalized()
			var n1 := (xf.basis * Vector3(cos(t1) * d.y, -d.x, sin(t1) * d.y)).normalized()
			var cc: Color = paint.call((s + 0.5) / sides, i)
			var i0 := _push(xf * Vector3(cos(t0) * a.x, a.y, sin(t0) * a.x), n0, cc)
			var i1 := _push(xf * Vector3(cos(t1) * a.x, a.y, sin(t1) * a.x), n1, cc)
			var i2 := _push(xf * Vector3(cos(t1) * b.x, b.y, sin(t1) * b.x), n1, cc)
			var i3 := _push(xf * Vector3(cos(t0) * b.x, b.y, sin(t0) * b.x), n0, cc)
			_tri(i0, i1, i2, n0 + n1)
			_tri(i0, i2, i3, n0 + n1)
	return self

## Ellipsoid painted per facet: paint(u around, v 0 top .. 1 bottom) -> Color.
func orb(ctr: Vector3, rad: Vector3, paint: Callable, segs := 24, rings := 16) -> Kit:
	for i in rings:
		for s in segs:
			var q := []
			for o: Vector2i in [Vector2i(s, i), Vector2i(s + 1, i), Vector2i(s + 1, i + 1), Vector2i(s, i + 1)]:
				var ph := PI * o.y / rings
				var th := TAU * o.x / segs
				q.append(Vector3(sin(ph) * cos(th), cos(ph), sin(ph) * sin(th)))
			var cc: Color = paint.call((s + 0.5) / segs, (i + 0.5) / rings)
			var id := []
			for o: Vector3 in q:
				id.append(_push(xf * (ctr + o * rad), (xf.basis * Vector3(o.x / rad.x, o.y / rad.y, o.z / rad.z)).normalized(), cc))
			var out: Vector3 = n[id[0]] + n[id[2]]
			_tri(id[0], id[1], id[2], out)
			_tri(id[0], id[2], id[3], out)
	return self

## Plain ball in the current colour.
func ball(ctr: Vector3, r: float, segs := 18) -> Kit:
	return blob(ctr, Vector3(r, r, r), segs, int(segs * 0.6))

## Hoop around local Y.
func hoop(R: float, r: float, segs := 36, sides := 8, paint := Callable()) -> Kit:
	for s in segs:
		var cc: Color = paint.call((s + 0.5) / segs) if paint.is_valid() else col
		for q in sides:
			var id := []
			for o: Vector2i in [Vector2i(s, q), Vector2i(s + 1, q), Vector2i(s + 1, q + 1), Vector2i(s, q + 1)]:
				var a := TAU * o.x / segs
				var b := TAU * o.y / sides
				var d := Vector3(cos(a), 0, sin(a))
				var nn := d * cos(b) + Vector3.UP * sin(b)
				id.append(_push(xf * (d * R + nn * r), (xf.basis * nn).normalized(), cc))
			var out: Vector3 = n[id[0]] + n[id[2]]
			_tri(id[0], id[1], id[2], out)
			_tri(id[0], id[2], id[3], out)
	return self

## Convex outline in the local XY plane, extruded along Z. Edge colour can differ from the faces.
func slab(pts: Array, th: float, edge := Color(0, 0, 0, 0)) -> Kit:
	var h := th * 0.5
	var mid := Vector2.ZERO
	for p: Vector2 in pts:
		mid += p / pts.size()
	for s: float in [-1.0, 1.0]:
		poly(pts.map(func(p: Vector2) -> Vector3: return Vector3(p.x, p.y, s * h)), Vector3(0, 0, s), col)
	for i in pts.size():
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % pts.size()]
		var m := (a + b) * 0.5 - mid
		poly([Vector3(a.x, a.y, -h), Vector3(b.x, b.y, -h), Vector3(b.x, b.y, h), Vector3(a.x, a.y, h)], Vector3(m.x, m.y, 0), edge if edge.a > 0 else col)
	return self

static func one(c: Color) -> Callable:
	return func(_u: float, _v: float) -> Color: return c

## Arm or leg segment hanging down local -Y.
func limb(l: float, r0: float, r1: float, r2: float, c: Color, sides := 10) -> Kit:
	return rev([Vector2(0, 0.04), Vector2(r0 * 0.8, 0.03), Vector2(r0, -l * 0.08), Vector2(r1, -l * 0.5), Vector2(r2, -l * 0.95), Vector2(0, -l)], sides, one(c))

## Pleated skirt or coat. `open` leaves a gap at the front.
func skirt(y0: float, r0: float, y1: float, r1: float, c: Color, trim: Color, folds := 10, open := 0.0, n := 40, amp := 0.10) -> Kit:
	for i in n:
		var u0 := float(i) / n
		var u1 := float(i + 1) / n
		if open > 0 and (u0 < open or u1 > 1.0 - open): continue
		var a0 := TAU * u0 - PI / 2
		var a1 := TAU * u1 - PI / 2
		var last := []
		for j in 5:
			var f := j / 4.0
			var r := lerpf(r0, r1, pow(f, 0.8))
			var w := amp * f * r1
			var y := lerpf(y0, y1, f)
			var q0 := r + sin(u0 * TAU * folds) * w
			var q1 := r + sin(u1 * TAU * folds) * w
			var row := [Vector3(cos(a0) * q0, y, sin(a0) * q0), Vector3(cos(a1) * q1, y, sin(a1) * q1)]
			if last.size():
				mat(trim if j == 4 else c, metal, rough).poly([last[0], last[1], row[1], row[0]], Vector3(row[0].x, 0.15, row[0].z), col)
			last = row
	return self

func mesh(material: Material) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_material(0, material)
	return m

## The same mesh with normals shared across soft edges, so round things shade in one clean curve.
static func smooth(mesh: ArrayMesh, deg := 50.0) -> ArrayMesh:
	var a := mesh.surface_get_arrays(0)
	var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var q: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var same := {}
	for i in p.size():
		var key := Vector3i((p[i] * 2000.0).round())
		if same.has(key): same[key].append(i)
		else: same[key] = [i]
	var out := q.duplicate()
	var lim := cos(deg_to_rad(deg))
	for key in same:
		var g: Array = same[key]
		if g.size() == 1: continue
		for i: int in g:
			var sum := Vector3.ZERO
			for j: int in g:
				if q[i].dot(q[j]) > lim: sum += q[j]
			out[i] = sum.normalized()
	a[Mesh.ARRAY_NORMAL] = out
	var r := ArrayMesh.new()
	r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	r.surface_set_material(0, mesh.surface_get_material(0))
	return r

static func smooth_all(d: Dictionary, deg := 50.0) -> Dictionary:
	for part in d:
		if d[part] is ArrayMesh: d[part] = smooth(d[part], deg)
	return d
