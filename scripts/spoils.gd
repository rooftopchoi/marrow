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
			l[2] = maxi(l[2], d.count) if d.id == Items.KEY.id else l[2] + d.count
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
	return G.main.state == 1 and G.main.fade <= 0 and not G.busy()

func _process(dt: float) -> void:
	t += minf(get_process_delta_time() / maxf(Engine.time_scale, 0.02), 0.05)
	for l in log_:
		l[3] += dt
	log_ = log_.filter(func(l): return l[3] < SHOWN)
	_place()
	var h: Drop = null
	if _live():
		h = at(get_local_mouse_position())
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
	Look.text(self, q, a, Look.STRONG if int(t * 3) % 3 else Look.HOT, 1)
	if b != "":
		Look.text(self, q + Vector2(0, 11), b, Look.BONE, 1)

func _draw() -> void:
	if not _live():
		return
	var home: Town = G.main.town
	if home:
		for s: Array in home.signs():
			var q: Vector2 = G.cam.unproject_position(s[0])
			var on: bool = home.want != "" and home.spots[home.want].name == s[1] or home.at(G.main.pointer()) != "" and home.spots[home.at(G.main.pointer())].name == s[1]
			var w := maxf(Px.width(s[1]), Px.width(s[2])) * 0.5 + 9.0
			q = Vector2(clampf(q.x, w + 4, size.x - w - 4), clampf(q.y, 8, size.y - 110)).round()
			Plate.card(self, Rect2(q.x - w, q.y - 5, w * 2.0, 27), Color("1c1016"), Pal.YEL if on else Pal.PLASTER, 1.3, 4.0)
			Look.text(self, q, s[1], Look.HOT if on else Look.STRONG, 1)
			Look.text(self, q + Vector2(0, 10), s[2], Look.BONE, 1)
		var say := home.heard()
		if say.size():
			var q: Vector2 = G.cam.unproject_position(say[0])
			q.x = clampf(q.x, 120, size.x - 120)
			var l := Look.lines_of(say[1], 150)
			var w := 0.0
			for a in l: w = maxf(w, Px.width(a))
			Plate.card(self, Rect2(q.x - w * 0.5 - 8, q.y - l.size() * 10 - 9, w + 16, l.size() * 10 + 9), Color("140b10"), Pal.PLASTER, 1.4, 4.0)
			for i in l.size(): Look.text(self, Vector2(q.x, q.y - l.size() * 10 - 4 + i * 10), l[i], Look.STRONG, 1)
	var c: Chest = G.main.chest
	if c:
		if c.ready_to_open():
			_tag(c.position + Vector3(0, 1.9, 0), "CLICK TO OPEN")
		elif c.way != Vector3.INF:
			var to: Array = G.main.below()
			_tag(c.way + Vector3(0, 1.6, 0), to[0], to[1])
	if G.hud.ann_t < 2.8: # something is being announced where they lie: they can be clicked, but not read
		tags = []
	for g in tags:
		if g[1] != hover:
			Look.tag(self, g[0], g[1].title(), g[1].col)
	if is_instance_valid(hover):
		for g in tags:
			if g[1] == hover: Look.tag(self, g[0], hover.title(), hover.col, true)
	var y := size.y - (74 if G.gear else 104) - log_.size() * 18 # bottom left, out of the loot's way
	for l in log_:
		var a := clampf((SHOWN - l[3]) * 3.0, 0, 1)
		var r := Rect2(12 - (1 - a) * 200, y, 14, 14)
		Look.cell(self, r, l[0])
		Look.text(self, r.position + Vector2(20, 3), l[1] + ("" if l[0].id != Items.KEY.id else " %d" % l[2]) + ("  X%d" % l[2] if l[2] > 1 and l[0].id != Items.KEY.id else ""), l_col(l))
		y += 18
	if log_.size():
		if G.gear:
			Look.text(self, Vector2(12, y + 3), "[%s] EQUIP AND CRAFT" % Keys.called("bag"), Look.STRONG)
	elif tags.size():
		Look.text(self, Vector2(12, y + 3), "CLICK LOOT OR PRESS [%s]" % Keys.called("loot"), Look.DIM)

func l_col(l: Array) -> Color:
	return Items.tint(l[0])
