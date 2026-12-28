class_name Shop
extends Board
## MOTHER GUMS and what she has. Whatever is a "tonic" in the item file is on the counter, with its price from there; the rules are in Bag.buy().
const SKIN := Color("dcae8c")
const SKIN2 := Color("b98468")
const GUM := Color("8f3c3a")
const HELLO := ["COME IN, COME IN. MIND THE BONES.", "BACK IN ONE PIECE! THEY NEVER ARE.", "LOOK ALL YOU LIKE. I DO NOT BITE."]
const THANKS := {"wishbone": "MAKE IT A SMALL WISH, DEAR.", "grease": "BEHIND THE KNEES. BOTH OF THEM."}
const POOR := "GOLD, DEAR. I CANNOT CHEW A PROMISE."
const TWICE := "ONE IS PLENTY. ASK MY LAST CUSTOMER."
var glee := 9.0              # seconds since she sold something
var visits := 0

func show_up() -> void:
	super()
	say(HELLO[visits % HELLO.size()])
	visits += 1

func press(k: String) -> void:
	if k == "leave":
		close()
	elif k in G.bag.pack:
		say(TWICE)
		G.sfx.play("deny", -8.0)
	elif Items.defs.has(k):
		if G.bag.buy(k):
			glee = 0.0
			say(THANKS.get(k, "MIND HOW YOU GO, DEAR."))
			G.sfx.play("clang", -8.0)
			G.sfx.play("level", -8.0)
		else:
			say(POOR)
			G.sfx.play("deny", -8.0)

func _step(d: float) -> void:
	glee += d

## What it does, in numbers the game itself uses.
static func effect(e: Dictionary) -> Array:
	var v: float = e.effects.values()[0]
	if e.effects.has("luck"):
		var l: float = Items.tables.mythic.luck
		return ["+%d%% LUCK: %d%% BECOMES %d%%" % [roundi(v * 100), roundi(l * 100), roundi((l + v) * 100)], "LUCK IS THE CHANCE OF EACH THING IN A CHEST TO COME TWICE."]
	var w: float = G.hero.dash_wait
	return ["DASH BACK %d%% SOONER: %.2f S BECOMES %.2f S" % [roundi(v * 100), w, w - Hero.DASH.wait * v], "EACH TOOTH BESIDE YOUR SKILLS GROWS BACK THAT MUCH FASTER."]

func _draw() -> void:
	if not open:
		return
	zones = {}
	var o := corner()
	Look.sheet(self, Rect2(o + SHEET.position, SHEET.size))
	_booth(o)
	var x := o.x + 272
	Px.head(self, Vector2(x, o.y + 30), "MOTHER GUMS", 1, 1.35, 0)
	_purse(Vector2(o.x + 600, o.y + 37))
	Look.para(self, Vector2(x, o.y + 60), "WHAT YOU BUY WORKS ON YOUR NEXT WAY DOWN AND IS USED UP WITH IT, WHETHER YOU COME BACK WITH THE CHEST OR WITHOUT.", 328, Look.DIM)
	var y := o.y + 92
	for e: Dictionary in Items.of_kind("tonic"):
		_card(e, Rect2(x, y, 328, 92))
		y += 100
	zones["leave"] = Rect2(o.x + 500, o.y + 300, 100, 22)
	Look.button(self, zones.leave, "BACK TO TOWN", true, hot == "leave")

func _purse(p: Vector2) -> void:
	var s: String = "%s GOLD" % G.commas(G.bag.count("gold"))
	Look.text(self, p, s, Look.HOT, 2)
	Look.icon(self, Rect2(p.x - Px.width(s) - 20, p.y - 4, 16, 16), "coin", Items.GOLD.tint)

func _card(e: Dictionary, r: Rect2) -> void:
	zones[e.id] = r
	var got: bool = e.id in G.bag.pack
	var can: bool = G.bag.can_buy(e.id)
	var over: bool = hot == e.id
	Plate.card(self, r, Look.LIT if over and can else Color("1c1016"), Pal.YEL if got else (Pal.CREAM if over and can else Look.EDGE), 1.8 if got or over else 1.3, 5.0, 2.0)
	var q := Rect2(r.position + Vector2(9, 9), Vector2(74, 74))
	Plate.card(self, q, Color("33201f"), Look.EDGE, 1.1, 4.0)
	Look.icon(self, q.grow(-5), e.id, Pal.BONE if e.id == "wishbone" else Pal.YEL)
	var x := q.end.x + 11
	Px.head(self, Vector2(x, r.position.y + 5), e.name, 0, 1.0, 0)
	var say_ := effect(e)
	Look.text(self, Vector2(x, r.position.y + 28), say_[0], Look.HOT)
	Look.para(self, Vector2(x, r.position.y + 41), say_[1], r.end.x - x - 8, Look.DIM)
	var b := Rect2(r.end.x - 108, r.end.y - 26, 100, 19)
	if got:
		Look.text(self, Vector2(b.get_center().x, b.position.y + 5), "PACKED", Look.GOOD, 1)
		return
	Look.button(self, b, "%d GOLD" % int(e.price), can, over)
	if not can:
		Look.text(self, Vector2(x, b.position.y + 5), "%d MORE GOLD" % (int(e.price) - G.bag.count("gold")), Look.BAD)

# ------------------------------------------------------------------ her
func _soft(o: Vector2, a: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in range(0, a.size(), 2): p.append(o + Vector2(a[i], a[i + 1]))
	return TeethScreen._round(p)

## A thick line with ink round it.
func _rope(pts: Array, w: float, c: Color) -> void:
	var p := PackedVector2Array(pts)
	for q: Array in [[Pal.INK, w + 3.6], [c, w]]:
		draw_polyline(p, q[0], q[1], true)
		for e: Vector2 in [p[0], p[-1]]:
			draw_circle(e, q[1] * 0.5, q[0], true, -1, true)

func _booth(o: Vector2) -> void:
	var r := Rect2(o + Vector2(40, 38), Vector2(218, 284))
	Plate.card(self, r, Pal.INK, Look.EDGE, 1.4, 5.0)
	Plate.hatch(self, Rect2(r.position + Vector2(6, 24), Vector2(206, 210)), Color("3a2529"), 5.0)
	var q := floorf(t * 10.0) / 10.0
	for i in 4: # what hangs behind her
		var a := o + Vector2([62, 84, 214, 238][i], 62)
		var long: float = [44, 26, 32, 52][i]
		var sway := Vector2(1.6 * sin(q * 1.3 + i * 2.0), long)
		draw_line(a, a + sway, Pal.INK, 1.6, true)
		Look.icon(self, Rect2(a + sway - Vector2(10, 4), Vector2(20, 20)), "wishbone", Pal.BON2.darkened(0.25))
	var h := o + Vector2(0, 1.5 * sin(q * 1.9))
	if glee < 1.2: h.y -= absf(sin(glee * 13.0)) * 5.0 * (1.0 - glee / 1.2)
	var low := h * 0.35 + o * 0.65
	var shape := TeethScreen._shape
	var plum: Color = Pal.CLOTH[2].darkened(0.22)
	shape.call(self, _soft(low, [48, 280, 50, 236, 72, 206, 112, 190, 149, 186, 186, 190, 226, 206, 248, 236, 250, 280]), plum, 2.6, plum.darkened(0.4), Vector2(-26, -4))
	for l: Array in [[74, 262, 84, 230, 104, 208], [98, 268, 106, 240, 120, 218], [222, 262, 214, 230, 196, 208]]: # folds
		draw_polyline(_curve(low + Vector2(l[0], l[1]), low + Vector2(l[2], l[3]), low + Vector2(l[4], l[5])), Pal.INK, 1.8, true)
	var hood: Color = Pal.CLOTH[0].darkened(0.18)
	shape.call(self, _soft(h, [146, 58, 180, 70, 210, 102, 222, 150, 214, 202, 182, 232, 149, 240, 116, 232, 84, 202, 76, 150, 88, 102, 114, 70]), hood, 2.6, hood.darkened(0.42), Vector2(-20, -5))
	draw_colored_polygon(_soft(h, [149, 82, 180, 92, 200, 118, 204, 158, 194, 202, 172, 224, 149, 230, 126, 224, 104, 202, 94, 158, 98, 118, 118, 92]), Pal.INK)
	for l: Array in [[106, 78, 96, 98, 92, 122], [190, 78, 204, 104, 209, 136], [130, 66, 120, 72, 112, 82]]:
		draw_polyline(_curve(h + Vector2(l[0], l[1]), h + Vector2(l[2], l[3]), h + Vector2(l[4], l[5])), Pal.INK, 1.6, true)
	for l: Array in [[122, 100, 108, 112, 105, 146], [128, 97, 112, 104, 111, 128], [176, 100, 191, 112, 192, 142], [170, 97, 186, 106, 186, 124]]: # what is left of her hair
		draw_polyline(_curve(h + Vector2(l[0], l[1]), h + Vector2(l[2], l[3]), h + Vector2(l[4], l[5])), Pal.BONE, 1.7, true)
	var happy := glee < 1.2
	var chin := 5.0 if happy else 0.0
	shape.call(self, _soft(h, [149, 96, 172, 100, 186, 118, 187, 146, 178, 164, 177, 186, 169, 208 + chin, 156, 222 + chin, 142, 222 + chin, 130, 208 + chin, 121, 186, 120, 164, 111, 146, 112, 118, 126, 100]), SKIN, 2.0, SKIN2, Vector2(-15, -4))
	for l: Array in [[128, 110, 149, 105, 170, 110], [133, 116, 149, 112, 165, 116], [124, 172, 128, 182, 127, 194], [174, 172, 170, 182, 171, 194], [129, 174, 133, 182, 132, 190]]:
		draw_polyline(_curve(h + Vector2(l[0], l[1]), h + Vector2(l[2], l[3]), h + Vector2(l[4], l[5])), Pal.INK, 1.2, true)
	if happy: # there is not a tooth in it
		shape.call(self, _soft(h, [131, 193, 149, 197, 167, 193, 164, 208, 149, 215, 134, 208]), Color("2a0d10"), 1.6)
		draw_polyline(_curve(h + Vector2(134, 196), h + Vector2(149, 202), h + Vector2(164, 196)), GUM, 4.0, true)
		draw_polyline(_curve(h + Vector2(138, 208), h + Vector2(149, 214), h + Vector2(160, 208)), GUM, 3.4, true)
	else:
		draw_polyline(_curve(h + Vector2(129, 196), h + Vector2(149, 207), h + Vector2(171, 193)), Pal.INK, 2.6, true)
		for i in 7: # lips with nothing behind them
			var a := h + Vector2(134 + i * 5.2, 198.6 + 2.6 * sin(PI * i / 6.0))
			draw_line(a - Vector2(0, 5), a + Vector2(0, 5), Pal.INK, 1.1, true)
	for s: float in [-1.0, 1.0]: # two flat round lenses, and nobody behind them
		var c := h + Vector2(149 + s * 19, 143 - s * 1.5)
		draw_circle(c, 18.0, Pal.INK, true, -1, true)
		draw_circle(c, 15.4, Pal.BON2.darkened(0.25), true, -1, true)
		draw_circle(c, 13.6, Pal.INK, true, -1, true)
		draw_circle(c, 12.6, Pal.YEL, true, -1, true)
		var g: Vector2 = c + ((G.main.pointer() - c) * 0.02).limit_length(4.0) # they catch whatever he is looking at
		draw_colored_polygon(PackedVector2Array([g + Vector2(-6, 2), g + Vector2(-1, -7), g + Vector2(3, -6), g + Vector2(-3, 5)]), Pal.CREAM)
		draw_polyline(PackedVector2Array([c + Vector2(-15, -21 + s * 2.0), c + Vector2(0, -23), c + Vector2(15, -21 - s * 2.0)]), Pal.BONE, 2.6, true)
		draw_line(c + Vector2(s * 17, -2), c + Vector2(s * 27, -6), Pal.INK, 2.4, true)
	var crack := h + Vector2(168, 141)
	draw_polyline(PackedVector2Array([crack + Vector2(11, -7), crack + Vector2(4, -2), crack + Vector2(6, 3), crack + Vector2(-1, 9)]), Pal.INK, 1.3, true)
	shape.call(self, _soft(h, [145, 139, 153, 139, 158, 156, 165, 172, 163, 184, 154, 192, 145, 189, 138, 178, 143, 168, 142, 152]), SKIN.lightened(0.05), 1.8, SKIN2, Vector2(-6, -3)) # it meets her chin, nearly
	draw_circle(h + Vector2(160, 170), 2.2, SKIN2.darkened(0.35), true, -1, true)
	for i in 5: # what she sews on her shawl. They are not hers
		var p := low + Vector2(101 + i * 24, 240.0 - 3.4 * absf(i - 2.0))
		draw_line(p - Vector2(0, 6), p, Pal.INK, 1.4, true)
		shape.call(self, PackedVector2Array([p + Vector2(-4.4, 0), p + Vector2(4.4, 0), p + Vector2(3.4, 8), p + Vector2(0.6, 14), p + Vector2(-2.8, 8)]), [Pal.BONE, Pal.BON2, Pal.BONE, Pal.YEL, Pal.BONE][i], 1.4)
	shape.call(self, PackedVector2Array([o + Vector2(42, 272), o + Vector2(256, 272), o + Vector2(256, 285), o + Vector2(42, 285)]), Pal.BON2, 1.8)
	for s: float in [-1.0, 1.0]: # all knuckles
		var w := o + Vector2(149 + s * 78, 262)
		_rope([w + Vector2(s * 14, -4), w], 13.0, plum.darkened(0.2))
		for i in 4:
			var a := w + Vector2(-s * (3.0 + i * 5.5), -1.0)
			_rope([a, a + Vector2(-s * 5.0, -4.0 + i * 0.6), a + Vector2(-s * 7.5, 9.0 + i * 0.6)], 4.6, SKIN if i % 2 else SKIN.darkened(0.08))
			draw_line(a + Vector2(-s * 7.5, 8.5 + i * 0.6), a + Vector2(-s * 7.7, 12.5 + i * 0.6), Pal.BON2, 2.4, true)
	shape.call(self, PackedVector2Array([o + Vector2(44, 285), o + Vector2(254, 285), o + Vector2(254, 319), o + Vector2(44, 319)]), Color("2c1c1a"), 1.6)
	for i in 6:
		draw_line(o + Vector2(79 + i * 35, 286), o + Vector2(79 + i * 35, 318), Pal.INK, 1.4, true)
	Look.para(self, o + Vector2(54, 292), note, 194, Look.STRONG)
	for i in 9: # the sheet over it
		var a := o + Vector2(44 + i * 23.4, 40)
		shape.call(self, PackedVector2Array([a, a + Vector2(23.4, 0), a + Vector2(23.4, 15), a + Vector2(18, 22), a + Vector2(11.7, 24), a + Vector2(5.4, 22), a + Vector2(0, 15)]), Pal.CLOTH[1] if i % 2 == 0 else Color("e3d3b2"), 1.3)

static func _curve(a: Vector2, m: Vector2, b: Vector2) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 13:
		var u := i / 12.0
		p.append(a.lerp(m, u).lerp(m.lerp(b, u), u))
	return p
