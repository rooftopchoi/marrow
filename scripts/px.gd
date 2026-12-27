class_name Px
## Text styles for the UI. The lettering itself is Ink; these keep one call for body text and one for headings.
## Every character the lettering has. Item files are checked against it.
const KEYS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789,.!:+-%/'()?[]"
## Style rows: [highlight, main, shade, edge]. 0 bone, 1 gold, 2 blood, 3 counter blue
const STY := [
	[Color("ffffff"), Color("f3ead6"), Color("b8ab94"), Color("0b0910")],
	[Color("fff0a0"), Color("ffcf5c"), Color("f07a18"), Color("260806")],
	[Color("ffc9a0"), Color("f4694a"), Color("a8161e"), Color("190307")],
	[Color("ffffff"), Color("bfeaff"), Color("4a8cff"), Color("081030")],
]

static func width(s: String, sc := 1.0) -> float:
	return Ink.width(s, 6.4 * sc)

static func text(ci: CanvasItem, p: Vector2, s: String, col := Color.WHITE, sc := 1.0, al := 0) -> void:
	Ink.text(ci, p + Vector2(0, 1.2), s, 6.4 * sc, col, al)

static func head(ci: CanvasItem, p: Vector2, s: String, style := 0, sc := 1.0, al := 1, a := 1.0) -> void:
	var c: Array = STY[style]
	Ink.text(ci, p + Vector2(0, 4.0 * sc), s, 13.5 * sc, Color(c[1], a), al, Color(c[3], a), Color(c[2], a))
