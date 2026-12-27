class_name Spoils
extends Control
## The labels over loot on the floor, the prompts over the chest and the exit,
## and a short list of what was just picked up.
const SHOWN := 5.0           # seconds a picked-up line stays
var tags: Array = []         # [Rect2, Drop], rebuilt every frame
var hover: Drop = null
var log_: Array = []         # [definition, name, count, age]
var t := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = MOUSE_FILTER_IGNORE

func picked(d: Drop) -> void:
	for l in log_:
		if d.count > 0 and l[0].id == d.id:
			l[2] += d.count
			l[3] = 0.0
			return
	log_.append([d.e, Items.title(d.gear) if d.gear.size() else d.e.name, d.count, 0.0])
	if log_.size() > 9:
		log_.pop_front()

## The loot whose label is under this point, or null.
func at(p: Vector2) -> Drop:
	for g in tags:
		if g[0].has_point(p):
			return g[1]
	return null

func _live() -> bool:
	return G.main.state == 1 and G.main.fade <= 0 and not G.panel.open

func _process(dt: float) -> void:
	t += minf(get_process_delta_time() / maxf(Engine.time_scale, 0.02), 0.05)
	for l in log_:
		l[3] += dt
	log_ = log_.filter(func(l): return l[3] < SHOWN)
	_place()
	var h: Drop = null
	if _live():
		h = at(get_local_mouse_position()) if not G.main.keys else (G.main.chest.closest() if G.main.chest else null)
	if h != hover:
		if is_instance_valid(hover): hover.glow(false)
		if h: h.glow(true)
		hover = h
	queue_redraw()

## One label per item, pushed up until none covers another.
func _place() -> void:
	tags = []
	var c: Chest = G.main.chest
	if c == null:
		return
	var taken: Array[Rect2] = []
	if c.way != Vector3.INF: # never over the exit or its name
		var q: Vector2 = G.cam.unproject_position(c.way)
		taken.append(Rect2(q.x - 45, q.y - 62, 90, 82))
	var list: Array = c.drops.filter(func(d): return d.landed)
	list.sort_custom(func(a, b): return a.b.x + a.b.z > b.b.x + b.b.z) # nearest the viewer first; fixed, so labels do not jump
	for d: Drop in list:
		var p: Vector2 = G.cam.unproject_position(d.b + Vector3(0, 0.55, 0))
		if not Rect2(Vector2.ZERO, size).grow(16).has_point(p):
			continue
		var s := Look.tag_size(d.title())
		var r := Rect2((p - Vector2(s.x * 0.5, s.y)).round(), s)
		r.position.x = clampf(r.position.x, 2, size.x - s.x - 2)
		r.position.y = minf(r.position.y, size.y - 68) # clear of the health bar
		var moved := true
		while moved:
			moved = false
			for g in taken:
				if g.intersects(r.grow(0.5)):
					r.position.y = g.position.y - s.y - 1
					moved = true
		if r.position.y > 0:
			taken.append(r)
			tags.append([r, d])

func _tag(p: Vector3, a: String, b := "") -> void:
	var q: Vector2 = G.cam.unproject_position(p)
	q.x = clampf(q.x, 60, size.x - 60)
	q.y = clampf(q.y, 20, size.y - 80)
	Look.text(self, q, a, Color.WHITE if int(t * 3) % 3 else Look.HOT, 1)
	if b != "":
		Look.text(self, q + Vector2(0, 11), b, Look.DIM, 1)

func _draw() -> void:
	if not _live():
		return
	var c: Chest = G.main.chest
	if c:
		if c.ready_to_open():
			_tag(c.position + Vector3(0, 1.9, 0), "[G] OPEN" if G.main.keys else "CLICK TO OPEN")
		elif c.way != Vector3.INF:
			_tag(c.way + Vector3(0, 1.6, 0), "DESCEND", "DEPTH %d" % (G.main.depth + 1))
	for g in tags:
		if g[1] != hover:
			Look.tag(self, g[0], g[1].title(), g[1].col)
	if is_instance_valid(hover):
		for g in tags:
			if g[1] == hover: Look.tag(self, g[0], hover.title(), hover.col, true)
	var y := size.y - 74 - log_.size() * 18 # bottom left, out of the loot's way
	for l in log_:
		var a := clampf((SHOWN - l[3]) * 3.0, 0, 1)
		var r := Rect2(12 - (1 - a) * 200, y, 14, 14)
		Look.cell(self, r, l[0])
		Look.text(self, r.position + Vector2(20, 3), l[1] + ("  X%d" % l[2] if l[2] > 1 else ""), l_col(l))
		y += 18
	if log_.size():
		Look.text(self, Vector2(12, y + 3), "[I] EQUIP AND CRAFT", Color.WHITE)
	elif tags.size():
		Look.text(self, Vector2(12, y + 3), "[G] TAKE THE NEAREST" if G.main.keys else "CLICK LOOT OR PRESS [G]", Look.DIM)

func l_col(l: Array) -> Color:
	return Items.RAR[l[0].r][1].lightened(0.2)
