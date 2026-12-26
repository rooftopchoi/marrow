class_name Px
## Hand-authored 5x7 bitmap font plus everything derived from it (big damage digits,
## the title logo, neon signs). Rows are 5-bit integers, top to bottom.
const F := {
	"A": [14,17,17,31,17,17,17], "B": [30,17,17,30,17,17,30], "C": [14,17,16,16,16,17,14], "D": [30,17,17,17,17,17,30],
	"E": [31,16,16,30,16,16,31], "F": [31,16,16,30,16,16,16], "G": [14,17,16,23,17,17,14], "H": [17,17,17,31,17,17,17],
	"I": [14,4,4,4,4,4,14], "J": [7,2,2,2,2,18,12], "K": [17,18,20,24,20,18,17], "L": [16,16,16,16,16,16,31],
	"M": [17,27,21,21,17,17,17], "N": [17,25,21,19,17,17,17], "O": [14,17,17,17,17,17,14], "P": [30,17,17,30,16,16,16],
	"Q": [14,17,17,17,21,18,13], "R": [30,17,17,30,20,18,17], "S": [15,16,16,14,1,1,30], "T": [31,4,4,4,4,4,4],
	"U": [17,17,17,17,17,17,14], "V": [17,17,17,17,17,10,4], "W": [17,17,17,21,21,27,17], "X": [17,17,10,4,10,17,17],
	"Y": [17,17,10,4,4,4,4], "Z": [31,1,2,4,8,16,31], "0": [14,17,19,21,25,17,14], "1": [4,12,4,4,4,4,14],
	"2": [14,17,1,6,8,16,31], "3": [30,1,1,14,1,1,30], "4": [2,6,10,18,31,2,2], "5": [31,16,30,1,1,17,14],
	"6": [6,8,16,30,17,17,14], "7": [31,1,2,4,8,8,8], "8": [14,17,17,14,17,17,14], "9": [14,17,17,15,1,2,12],
	",": [0,0,0,0,4,4,8], ".": [0,0,0,0,0,12,12], "!": [12,12,12,12,0,12,12], ":": [0,12,12,0,12,12,0], "+": [0,4,4,31,4,4,0],
	"-": [0,0,0,14,0,0,0], "%": [25,25,2,4,8,19,19], "/": [1,1,2,4,8,16,16], "'": [4,4,8,0,0,0,0], "(": [2,4,8,8,8,4,2],
	")": [8,4,2,2,2,4,8], "?": [14,17,1,2,4,0,4], "[": [14,8,8,8,8,8,14], "]": [14,2,2,2,2,2,14],
}
const KEYS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789,.!:+-%/'()?[]"
const BC := Vector2i(20, 22)
static var small: ImageTexture
static var big: ImageTexture     # rows: 0 bone, 1 gold crit, 2 blood back-attack, 3 blue counter
static var logo: ImageTexture
const STY := [
	[Color("ffffff"), Color("e8ebee"), Color("b9bfd0"), Color("0f0d17")],
	[Color("fff0a0"), Color("ffc94a"), Color("fb7a14"), Color("3a0808")],
	[Color("ffc9a0"), Color("f2563a"), Color("ab1c22"), Color("1c0409")],
	[Color("ffffff"), Color("9fe6ff"), Color("4a8cff"), Color("0b1236")],
]

static func grid(ch: String) -> Array:
	var g := []
	for r: int in F.get(ch, F["?"]):
		var row := []
		for b in 5:
			row.append((r >> (4 - b)) & 1)
		g.append(row)
	return g

## Scale2x (EPX): doubles a bitmap while rounding its diagonals.
static func epx(g: Array) -> Array:
	var h := g.size()
	var w: int = g[0].size()
	var o := []
	for y in h:
		var r0 := []
		var r1 := []
		for x in w:
			var p: int = g[y][x]
			var a: int = g[y - 1][x] if y > 0 else 0
			var d: int = g[y + 1][x] if y < h - 1 else 0
			var c: int = g[y][x - 1] if x > 0 else 0
			var b: int = g[y][x + 1] if x < w - 1 else 0
			r0.append(a if c == a and c != d and a != b else p)
			r0.append(b if a == b and a != c and b != d else p)
			r1.append(c if d == c and d != b and c != a else p)
			r1.append(d if b == d and b != a and d != c else p)
		o.append(r0)
		o.append(r1)
	return o

static func _stamp(im: Image, g: Array, ox: int, oy: int, st: Array, ol: int) -> void:
	var h := g.size()
	var w: int = g[0].size()
	for y in h:
		for x in w:
			if g[y][x]:
				for dy in range(-ol, ol + 1):
					for dx in range(-ol, ol + 1):
						im.set_pixel(ox + x + dx, oy + y + dy, st[3])
	for y in h:
		for x in w:
			if g[y][x]:
				var f := float(y) / h
				im.set_pixel(ox + x, oy + y, st[0] if f < 0.3 else (st[1] if f < 0.62 else st[2]))

static func build() -> void:
	if small:
		return
	var im := Image.create_empty(KEYS.length() * 8, 10, false, Image.FORMAT_RGBA8)
	for i in KEYS.length():
		_stamp(im, grid(KEYS[i]), i * 8 + 1, 1, [Color.WHITE, Color.WHITE, Color.WHITE, Color(0.03, 0.02, 0.05)], 1)
	small = ImageTexture.create_from_image(im)
	im = Image.create_empty(KEYS.length() * BC.x, BC.y * 4, false, Image.FORMAT_RGBA8)
	for i in KEYS.length():
		var g := epx(grid(KEYS[i]))
		for row: Array in g: # embolden
			row.append(0)
			row.append(0)
			for x in range(row.size() - 1, 0, -1):
				if row[x - 1]:
					row[x] = 1
		for s in 4:
			_stamp(im, g, i * BC.x + 3, s * BC.y + 4, STY[s], 2 if s else 1)
	big = ImageTexture.create_from_image(im)
	_logo("GUTTERSAINT")

static func _logo(s: String) -> void:
	var nz := FastNoiseLite.new()
	nz.frequency = 0.06
	var im := Image.create_empty(s.length() * 44 + 20, 96, false, Image.FORMAT_RGBA8)
	var ramp := [Color("f2e0b8"), Color("dfb985"), Color("c18a55"), Color("ab1c22"), Color("7a0f1c"), Color("4c0a16")]
	for i in s.length():
		var g := epx(epx(epx(grid(s[i]))))
		var ox := 8 + i * 44
		var oy := 10 + (i % 2) * 2
		for x in 40: # drips
			if g[55][x] and nz.get_noise_2d((ox + x) * 9.0, 0) > 0.18:
				for k in int(4 + absf(nz.get_noise_2d((ox + x) * 9.0, 0)) * 34):
					while g.size() <= 56 + k:
						var e := []
						e.resize(40)
						e.fill(0)
						g.append(e)
					g[56 + k][x] = 1
		for y in g.size():
			for x in 40:
				if g[y][x] and (y > 55 or absf(nz.get_noise_2d((ox + x) * 3.0, y * 4.0)) > 0.035): # cracks
					for d: Vector2i in [Vector2i(-2, 0), Vector2i(2, 0), Vector2i(0, -2), Vector2i(0, 2), Vector2i(3, 3), Vector2i(2, 2)]:
						var q := Vector2i(ox + x, oy + y) + d
						if im.get_pixelv(q).a < 0.5:
							im.set_pixelv(q, Color("0f0d17"))
		for y in g.size():
			for x in 40:
				if g[y][x] and (y > 55 or absf(nz.get_noise_2d((ox + x) * 3.0, y * 4.0)) > 0.035):
					var v := y / 10.0 + nz.get_noise_2d((ox + x) * 6.0, y * 6.0) * 2.2 + (0.5 if (x + y) % 2 else 0.0)
					im.set_pixel(ox + x, oy + y, ramp[clampi(int(v), 0, 5)])
	logo = ImageTexture.create_from_image(im)

static func width(s: String, sc := 1.0) -> float:
	return s.length() * 6.0 * sc

static func text(ci: CanvasItem, p: Vector2, s: String, col := Color.WHITE, sc := 1.0, al := 0) -> void:
	s = s.to_upper()
	p.x -= width(s, sc) * 0.5 * al
	p = p.round()
	for i in s.length():
		var k := KEYS.find(s[i])
		if k >= 0:
			ci.draw_texture_rect_region(small, Rect2(p + Vector2(i * 6.0 * sc, 0), Vector2(7, 9) * sc), Rect2(k * 8, 0, 7, 9), col)

static func head(ci: CanvasItem, p: Vector2, s: String, style := 0, sc := 1.0, al := 1, a := 1.0) -> void:
	s = s.to_upper()
	p.x -= s.length() * 13.0 * sc * 0.5 * al
	for i in s.length():
		var k := KEYS.find(s[i])
		if k >= 0:
			ci.draw_texture_rect_region(big, Rect2(p + Vector2(i * 13.0 * sc, 0), Vector2(BC) * sc), Rect2(Vector2(k * BC.x, style * BC.y), BC), Color(1, 1, 1, a))
