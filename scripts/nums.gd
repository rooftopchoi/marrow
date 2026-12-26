class_name DamageNumbers
extends Control
## Arcade damage numbers from the hand-built bitmap digits. Digits slam in one by one,
## crits burst, and nearby numbers are stacked upward so they never pile into mush.
class Num:
	var pos: Vector3
	var off := Vector2.ZERO
	var vel := Vector2.ZERO
	var s := ""
	var t := 0.0
	var life := 0.7
	var size := 1.0
	var style := 0
	var tag := ""

var list: Array[Num] = []
var side := 0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST

func hit(pos: Vector3, amount: float, crit: bool, style: int, weight: float, tag := "") -> void:
	if list.size() > 80:
		list.pop_front()
	var n := Num.new()
	n.pos = pos
	n.s = G.commas(int(amount))
	n.style = style if style else (1 if crit else 0)
	n.size = lerpf(0.62, 1.15, weight) * (1.28 if crit else 1.0)
	n.life = lerpf(0.5, 0.95, weight) + (0.2 if crit else 0.0)
	n.tag = tag
	side = (side + 1) % 4
	n.off = Vector2([-13, 9, -4, 17][side] + randf_range(-4, 4), randf_range(-6, 4))
	n.vel = Vector2([-34, 28, -8, 40][side], randf_range(-105, -80))
	# separation: lift the new number above any fresh neighbour
	var me: Vector2 = G.cam.unproject_position(pos) + n.off
	for o in list:
		if o.t < 0.22:
			var q: Vector2 = G.cam.unproject_position(o.pos) + o.off
			if absf(q.x - me.x) < 34 and absf(q.y - me.y) < 13:
				n.off.y -= 13
				me.y -= 13
	list.append(n)

func word(pos: Vector3, s: String, style := 0, size := 1.0, life := 1.1) -> void:
	var n := Num.new()
	n.pos = pos
	n.s = s
	n.style = style
	n.size = size
	n.life = life
	n.vel = Vector2(0, -46)
	list.append(n)

func _process(dt: float) -> void:
	var d := maxf(dt, minf(get_process_delta_time() / maxf(Engine.time_scale, 0.02), 0.03) * 0.5) if Engine.time_scale > 0 else 0.0
	for i in range(list.size() - 1, -1, -1):
		var n := list[i]
		n.t += d
		n.off += n.vel * d
		n.vel *= exp(-5.0 * d)
		if n.t > n.life:
			list.remove_at(i)
	queue_redraw()

static func slam(t: float, big: float) -> float:
	if t < 0: return 0.0
	if t < 0.06: return lerpf(big, 0.85, t / 0.06)
	if t < 0.13: return lerpf(0.85, 1.12, (t - 0.06) / 0.07)
	if t < 0.19: return lerpf(1.12, 1.0, (t - 0.13) / 0.06)
	return 1.0

func _draw() -> void:
	for pass_ in 2:
		for n in list:
			if (n.style > 0) == (pass_ == 1):
				_num(n)

func _num(n: Num) -> void:
	var p: Vector2 = G.cam.unproject_position(n.pos) + n.off
	var adv := 11.5 * n.size
	var w := n.s.length() * adv
	p.x = clampf(p.x, w * 0.5 + 4, size.x - w * 0.5 - 4)
	p.y = clampf(p.y, 40, size.y - 60)
	var hot := n.style > 0
	if hot and n.t < 0.12:
		p += Vector2(randf_range(-2, 2), randf_range(-1.5, 1.5))
		var f := n.t / 0.12
		var c: Color = Px.STY[n.style][1]
		for k in 8:
			var a := k * TAU / 8 + n.off.x
			var d := Vector2(cos(a) * 1.5, sin(a) * 0.8)
			draw_line(p + d * w * lerpf(0.25, 0.5, f), p + d * w * lerpf(0.5, 0.62, f), c, 2)
	var left := n.life - n.t
	if left < 0.10 and int(n.t * 60) % 2: # blink out like an arcade cabinet
		return
	var sq := clampf(left / 0.08, 0.2, 1.0)
	var x := -w * 0.5 + adv * 0.5
	for i in n.s.length():
		var k := Px.KEYS.find(n.s[i])
		var s := slam(n.t - i * 0.014, 2.0 if hot else 1.7) * n.size
		if k >= 0 and s > 0:
			var sz := Vector2(Px.BC) * s * Vector2(1, sq)
			draw_texture_rect_region(Px.big, Rect2((p + Vector2(x, 0) - sz * 0.5).round(), sz), Rect2(Vector2(k * Px.BC.x, n.style * Px.BC.y), Px.BC))
		x += adv
	if n.tag != "" and left > 0.12:
		Px.text(self, p + Vector2(0, -11 * n.size - 9), n.tag, Px.STY[n.style][1], 1, 1)
