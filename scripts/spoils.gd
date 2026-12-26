class_name Spoils
extends Control
## What just came out of the chest, and the prompts that float over the chest and the exit.
var loot: Array = []         # [definition, text, colour]: gear, stones and chase items, one line each
var bits: Array = []         # [definition, count]: materials, as a block of icons
var loot_t := 99.0
var t := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE

func show_loot(s: Dictionary) -> void:
	loot = []
	bits = []
	loot_t = 0.0
	var gear: Array = s.gear.duplicate()
	gear.sort_custom(func(a, b): return a.r > b.r)
	for it: Dictionary in gear:
		loot.append([Items.def(it), "%s  LV %d" % [Items.title(it), it.lv], Items.RAR[it.r][1].lightened(0.2)])
	var ids: Array = s.mats.keys()
	ids.sort_custom(func(a, b): return Items.defs[a].r > Items.defs[b].r)
	for id in ids:
		var e: Dictionary = Items.defs[id]
		if e.kind == "material":
			bits.append([e, s.mats[id]])
			continue
		loot.append([e, "%s  X%d" % [e.name, s.mats[id]], Items.RAR[e.r][1].lightened(0.2)])

func _process(dt: float) -> void:
	t += minf(get_process_delta_time() / maxf(Engine.time_scale, 0.02), 0.05)
	loot_t += dt
	queue_redraw()

func _tag(p: Vector3, a: String, b := "") -> void:
	var q: Vector2 = G.cam.unproject_position(p)
	q.x = clampf(q.x, 60, size.x - 60)
	q.y = clampf(q.y, 20, size.y - 80)
	Look.text(self, q, a, Color.WHITE if int(t * 3) % 3 else Look.HOT, 1)
	if b != "":
		Look.text(self, q + Vector2(0, 11), b, Look.DIM, 1)

func _draw() -> void:
	var m = G.main
	if m.state != 1 or m.fade > 0 or G.panel and G.panel.open:
		return
	if m.chest:
		if m.chest.ready_to_open():
			_tag(m.chest.position + Vector3(0, 1.9, 0), "CLICK TO OPEN")
		elif m.chest.way != Vector3.INF:
			_tag(m.chest.way + Vector3(0, 1.6, 0), "DESCEND", "DEPTH %d" % (m.depth + 1))
	if loot_t < 14.0:
		var y := 92.0
		Look.text(self, Vector2(12, y - 14), "SPOILS", Look.DIM)
		for i in loot.size():
			var a := clampf((loot_t - 0.3 - i * 0.18) * 6.0, 0, 1)
			if a <= 0:
				break
			var r := Rect2(12 - (1 - a) * 120, y + i * 20, 16, 16)
			Look.cell(self, r, loot[i][0])
			Look.text(self, r.position + Vector2(22, 4), loot[i][1], loot[i][2])
		if loot_t > 0.3 + loot.size() * 0.18:
			y += loot.size() * 20 + 4
			for i in bits.size():
				var r := Rect2(12 + (i % 7) * 25, y + i / 7 * 25, 22, 22)
				Look.cell(self, r, bits[i][0])
				Look.corner(self, r, str(bits[i][1]))
			Look.text(self, Vector2(12, y + ceili(bits.size() / 7.0) * 25 + 4), "[I] EQUIP AND CRAFT", Color.WHITE)
