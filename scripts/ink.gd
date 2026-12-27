class_name Ink
## Lettering cut like old poster type, drawn in code. Each glyph is a few strokes of a broad nib on a 10-unit cap
## height, thick one way and thin the other, with wedge serifs where upright strokes end. Baked once to an atlas.
const G_ := {
	"0": [[3.2,.6, 1,2.6, 1,7.4, 3.2,9.4, 5.4,7.4, 5.4,2.6, 3.2,.6]], "1": [[1.2,2.2, 3,.6, 3,9.2], [1.4,9.4, 4.8,9.4]],
	"2": [[1,2.6, 2.6,.7, 4.6,1.2, 5.2,3, 4,5.2, 1,9.2, 5.6,9.2]], "3": [[1,1.6, 3,.6, 5,1.8, 4.6,3.8, 2.6,4.7, 5.2,5.8, 5.2,8, 3,9.5, .8,8.4]],
	"4": [[4,.6, .8,6.4, 6,6.4], [4.4,3, 4.4,9.6]], "5": [[5.2,.8, 1.6,.8, 1.3,4.4, 3.8,4, 5.3,5.8, 5,8.2, 3,9.5, .8,8.6]],
	"6": [[5,.8, 2.4,2, 1,5, 1.1,7.6, 3.1,9.5, 5.3,7.8, 5.1,5.6, 3.2,4.5, 1.2,6]], "7": [[.9,.9, 5.5,.9, 3.6,4.6, 2.6,9.6]],
	"8": [[3.2,4.6, 1.2,3.1, 1.6,1.4, 3.2,.6, 4.9,1.5, 5,3.2, 3.2,4.6, 1,6.4, 1.2,8.4, 3.2,9.5, 5.3,8.3, 5.3,6.3, 3.2,4.6]],
	"9": [[1.4,9.3, 4,8, 5.4,5, 5.3,2.4, 3.3,.6, 1.1,2.2, 1.3,4.4, 3.2,5.5, 5.2,4.1]],
	"A": [[3.4,.5, .8,9.5], [3.2,.5, 6.2,9.5], [1.7,6.3, 5.1,6.3]], "B": [[1.4,.6, 1.4,9.4], [1.2,.8, 4,.7, 5.2,2.4, 4.2,4.2, 1.6,4.7], [3.4,4.6, 5.7,6.4, 5.2,8.6, 3,9.5, 1.2,9.2]],
	"C": [[5.8,1.8, 3.8,.6, 1.7,2, 1,5, 1.7,8, 3.8,9.5, 5.9,8]], "D": [[1.4,.6, 1.4,9.4], [1,.8, 3.8,.8, 5.8,2.8, 6,6.4, 4.2,9, 1.2,9.3]],
	"E": [[5.4,1, 1.6,.8, 1.3,5, 1.6,9.3, 5.6,9], [1.4,4.8, 4.6,4.6]], "F": [[1.5,.6, 1.5,9.6], [1.2,.9, 5.4,.8], [1.5,4.8, 4.5,4.6]],
	"G": [[5.8,1.8, 3.8,.6, 1.7,2, 1,5, 1.7,8, 3.8,9.5, 5.9,8.6, 5.9,5.6, 3.8,5.6]], "H": [[1.4,.5, 1.4,9.5], [5.4,.5, 5.4,9.5], [1.4,5, 5.4,4.8]],
	"I": [[1.6,.5, 1.6,9.5]], "J": [[4,.5, 4,7.6, 2.4,9.5, .7,8.3]], "K": [[1.4,.5, 1.4,9.5], [5.4,.7, 1.6,5.2], [2.6,4.4, 5.8,9.5]],
	"L": [[1.5,.5, 1.4,9.2, 5.4,9.1]], "M": [[1.2,9.5, 1.5,.6, 4,6.2, 6.6,.6, 7,9.5]], "N": [[1.3,9.5, 1.3,.6, 5.6,9.4, 5.6,.5]],
	"O": [[3.6,.5, 1.2,2.6, 1,6.6, 3.4,9.5, 5.9,7.4, 6,3.2, 3.6,.5]], "P": [[1.5,.6, 1.5,9.6], [1.2,.8, 4.2,.7, 5.6,2.6, 4.6,4.8, 1.6,5.4]],
	"Q": [[3.6,.5, 1.2,2.6, 1,6.6, 3.4,9.5, 5.9,7.4, 6,3.2, 3.6,.5], [3.4,6.8, 6.6,10.6]], "R": [[1.5,.6, 1.5,9.6], [1.2,.8, 4.2,.7, 5.6,2.6, 4.6,4.6, 1.6,5.2], [3.2,5, 5.9,9.6]],
	"S": [[5.2,1.8, 3.4,.6, 1.4,1.8, 1.7,3.8, 4.8,6, 5.2,8, 3.2,9.5, .8,8.3]], "T": [[.6,1, 6,.8], [3.3,.8, 3.3,9.6]],
	"U": [[1.3,.5, 1.3,7.4, 3.4,9.5, 5.5,7.6, 5.5,.5]], "V": [[.9,.5, 3.4,9.4, 5.9,.5]], "W": [[.8,.5, 2.5,9.4, 4.4,3, 6.3,9.4, 8,.5]],
	"X": [[.9,.5, 5.7,9.5], [5.6,.5, .9,9.5]], "Y": [[.8,.5, 3.2,5, 3.2,9.6], [5.7,.5, 3.2,5]], "Z": [[.9,.9, 5.4,.9, .9,9.1, 5.7,9.1]],
	",": [[1.5,8.8, 1.7,9.4, .9,11.2]], ".": [[1.3,9.1, 1.5,9.3]], "!": [[1.5,.5, 1.4,6.4], [1.3,9.1, 1.5,9.3]], ":": [[1.3,3.6, 1.5,3.8], [1.3,8.6, 1.5,8.8]],
	"+": [[3.2,2.6, 3.2,7.8], [.8,5.2, 5.6,5.2]], "-": [[.8,5.2, 4,5.2]], "%": [[5.8,.8, 1,9.4], [1.6,1.2, 1.2,2.8], [5.6,7.2, 5.2,8.8]], "/": [[4.4,.4, .8,9.8]],
	"'": [[1.3,.5, 1.1,2.6]], "(": [[3,.2, 1.2,3, 1.2,7, 3,9.8]], ")": [[1,.2, 2.8,3, 2.8,7, 1,9.8]], "?": [[1,2, 3,.6, 5,2, 4.4,4, 2.8,5.4, 2.8,6.6], [2.6,9.1, 2.8,9.3]],
	"[": [[3,.4, 1.2,.4, 1.2,9.6, 3,9.6]], "]": [[1,.4, 2.8,.4, 2.8,9.6, 1,9.6]],
}
const CELL := Vector2(12, 15)    # glyph units, including a 2-unit margin
const PX := 6.0                  # atlas pixels per unit
const COLS := 10
const LAYERS := 3
static var atlas: ImageTexture
static var keys: Array = G_.keys()
static var advs := {}

class Page extends Node2D:
	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, 0, Vector2(PX, PX))
		var rows := ceili(float(Ink.keys.size()) / COLS)
		# row block 0: the letter, 1: the same strokes fattened as an outline, 2: the letter fading in towards its base
		for layer in LAYERS:
			var w := 0.98 if layer != 1 else 1.95
			var t := 0.52 if layer != 1 else 1.50         # serifs are thinner than stems
			for i in Ink.keys.size():
				var o := Vector2(i % COLS, i / COLS + layer * rows) * CELL + Vector2(2, 2)
				for s: Array in G_[Ink.keys[i]]:
					var pts: Array = []
					for k in range(0, s.size(), 2):
						pts.append(Vector2(s[k], s[k + 1]))
					for k in pts.size() - 1:
						_stem(o + pts[k], o + pts[k + 1], w, 0.44 if layer != 1 else 1.44)
					if Ink.keys[i] in "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ": # slab serifs wherever an upright stroke ends
						for e: Array in [[pts[0], pts[1]], [pts[-1], pts[-2]]]:
							var d: Vector2 = e[1] - e[0]
							if absf(d.x) < absf(d.y) * 0.45 and absf(d.y) > 2.4 and (e[0].y < 1.2 or e[0].y > 9.0):
								_stem(o + e[0] + Vector2(-1.35, 0.10 * signf(e[1].y - e[0].y)), o + e[0] + Vector2(1.35, 0), t, t)

	## A nib held at a slant, w wide and n thin, drawn from a to b.
	func _stem(a: Vector2, b: Vector2, w: float, thin: float) -> void:
		var pts := PackedVector2Array()
		for i in 14:
			var u := (Vector2.from_angle(TAU * i / 14.0) * Vector2(w, thin)).rotated(-0.42)
			pts.append(a + u)
			pts.append(b + u)
		var hull := Geometry2D.convex_hull(pts)
		hull.remove_at(hull.size() - 1)
		draw_colored_polygon(hull, Color.WHITE)

static func bake(host: Node) -> void:
	if atlas or DisplayServer.get_name() == "headless":
		return
	var vp := SubViewport.new()
	var rows := ceili(float(Ink.keys.size()) / COLS)
	vp.size = Vector2i(CELL * Vector2(COLS, rows * LAYERS) * PX)
	vp.disable_3d = true
	vp.transparent_bg = true
	vp.msaa_2d = Viewport.MSAA_8X
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	# Strokes overwrite each other instead of blending, so crossings do not shade the third layer twice.
	var page := Page.new()
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform vec3 cell; // height of a letter cell and of a layer in pixels, pixels per unit
void fragment() {
	float y = mod(FRAGCOORD.y, cell.x) / cell.z - 5.5;
	COLOR = vec4(1.0, 1.0, 1.0, FRAGCOORD.y > cell.y * 2.0 ? clamp(y / 6.0, 0.0, 1.0) : 1.0);
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("cell", Vector3(CELL.y * PX, CELL.y * PX * rows, PX))
	page.material = m
	vp.add_child(page)
	host.add_child(vp)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var im := vp.get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	im.fix_alpha_edges()
	im.generate_mipmaps()
	atlas = ImageTexture.create_from_image(im)
	vp.queue_free()

static func adv(ch: String) -> float:
	if advs.has(ch):
		return advs[ch]
	if not G_.has(ch):
		return 3.6
	var m := 0.0
	for s: Array in G_[ch]:
		for k in range(0, s.size(), 2):
			m = maxf(m, s[k])
	advs[ch] = m + 1.5
	return advs[ch]

static func width(s: String, h: float) -> float:
	var w := 0.0
	for c in s.to_upper():
		w += adv(c)
	return w * h * 0.1

## h is the cap height. al: 0 left, 1 centre, 2 right. `foot` shades the letters towards their base.
## The canvas item needs texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS.
static func text(ci: CanvasItem, p: Vector2, s: String, h: float, col := Color.WHITE, al := 0, edge := Color(Pal.INK, 0.95), foot := Color(0, 0, 0, 0)) -> void:
	if atlas == null or s == "":
		return
	s = s.to_upper()
	var k := h * 0.1
	p.x -= width(s, h) * 0.5 * al
	var rows := ceili(float(keys.size()) / COLS)
	for layer: int in [1, 0, 2]:
		var c := [col, edge, foot][layer] as Color
		if c.a <= 0:
			continue
		var x := p.x
		for ch in s:
			var i := keys.find(ch)
			if i >= 0:
				ci.draw_texture_rect_region(atlas, Rect2(x - 2 * k, p.y - 2 * k, CELL.x * k, CELL.y * k), Rect2(Vector2(i % COLS, i / COLS + layer * rows) * CELL * PX, CELL * PX), c)
			x += adv(ch) * k
