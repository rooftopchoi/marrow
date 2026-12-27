class_name Px
## Text styles for the UI. The lettering itself is Ink; these keep one call for body text and one for headings.
## Every character the lettering has. Item files are checked against it.
const KEYS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789,.!:+-%/'()?[]"
## Style rows: [highlight, main, shade, edge]. 0 bone, 1 lamp, 2 red, 3 counter blue
const STY := [
	[Color("ffffff"), Color("fff8e6"), Color("e0cfa8"), Pal.INK],
	[Color("fff3b8"), Color("ffcf3a"), Color("ea9d10"), Pal.INK],
	[Color("ffd0c0"), Color("ff5a40"), Color("d0241a"), Pal.INK],
	[Color("ffffff"), Color("b8ecff"), Color("3fc0ff"), Pal.INK],
]

static func width(s: String, sc := 1.0) -> float:
	return Ink.width(s, 6.4 * sc)

static func text(ci: CanvasItem, p: Vector2, s: String, col := Color.WHITE, sc := 1.0, al := 0) -> void:
	Ink.text(ci, p + Vector2(0, 1.2), s, 6.4 * sc, col, al, Color(Pal.INK, 0.95))

static func head(ci: CanvasItem, p: Vector2, s: String, style := 0, sc := 1.0, al := 1, a := 1.0) -> void:
	var c: Array = STY[style]
	Ink.text(ci, p + Vector2(0, 4.0 * sc), s, 13.5 * sc, Color(c[1], a), al, Color(c[3], a), Color(c[2], a))
