class_name Tip
extends Control
## What a skill, the dash or a bottle does, for as long as the pointer rests on it.
## No number is written here: they all come from Hero.SK and Foe, the ones the fight itself uses, times what is worn.
const W := 262.0
const PAD := 10.0
const WAIT := 0.15           # the pointer has to mean it
const CREAMY := Color("ffe28a")
const COLD := Color("8fe0ff")
const WORDS := {
	"Q": "DASH IN A STRAIGHT LINE, THROUGH ANYTHING, CUTTING WHATEVER IS IN THE WAY. NOTHING HURTS YOU ON THE WAY.",
	"W": "A ROW OF RIBS COMES UP OUT OF THE GROUND TOWARD THE POINTER. THE FURTHER OUT, THE WIDER.",
	"E": "STEP IN AND PUNCH WITH THE LANTERN. ALSO THE ONLY THING THAT COUNTERS.",
	"R": "TURN ROUND AND ROUND, DRIFTING TOWARD THE POINTER. SPACE BREAKS IT OFF. THE LAST CUT IS THE BIG ONE.",
	"V": "A FUNERAL FOR EVERYONE NEAR THE POINTER. NOTHING CAN TOUCH YOU WHILE IT LASTS.",
}
var pin := ""                # shown whatever the pointer does (the bot has none)
var on := ""
var t := 0.0
var y := 0.0                 # where the next line goes
var x := 0.0
var ink := false             # false: only measuring

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

## What is under this point: a skill's key, "DASH", "1", "2", "3" or "".
func at(p: Vector2) -> String:
	if G.main.state != G.main.St.PLAY or G.panel.open or G.hero == null:
		return ""
	var o := Vector2(size.x * 0.5, size.y - Altar.SIZE.y - 1)
	for k: String in Altar.AT:
		if Rect2(o + Altar.AT[k] - Vector2(14, 14), Vector2(28, 28)).has_point(p):
			return k
	if Rect2(o + Vector2(-92 - 20, 28), Vector2(40, 34)).has_point(p):
		return "DASH"
	for i in 3:
		if Rect2(o + Vector2(95 + (i - 1.5) * 11.6, 28), Vector2(11.6, 34)).has_point(p):
			return str(i + 1)
	return ""

func _process(dt: float) -> void:
	var u := minf(dt / maxf(Engine.time_scale, 0.02), 0.05)
	var k := pin if pin != "" else ("" if G.main.bot else at(get_local_mouse_position()))
	if G.main.hold in ["walk", "hunt"]: # walking past it
		k = ""
	t = t + u if k == on and k != "" else 0.0
	on = k
	visible = on != "" and (t > WAIT or pin != "")
	if visible:
		queue_redraw()

func _draw() -> void:
	if on == "" or G.hero == null:
		return
	ink = false
	y = 0.0
	_all()
	var h := y + PAD * 2 - 3
	var o := Vector2(size.x * 0.5, size.y - Altar.SIZE.y - 1)
	var cx: float = o.x + (Altar.AT[on].x if Altar.AT.has(on) else (-92.0 if on == "DASH" else 95.0 + (on.to_int() - 2) * 11.6))
	var foot := o.y + 8.0 # his health stays in sight
	x = clampf(cx - W * 0.5, 6, size.x - W - 6)
	var r := Rect2(x, maxf(4.0, foot - h - 2), W, h)
	Plate.card(self, r, Color("140b10"), Pal.PLASTER, 2.0, 7.0, 3.0)
	ink = true
	x += PAD
	y = r.position.y + PAD
	_all()

# ------------------------------------------------------------------ the pieces a card is made of
func _head(name_: String, key: String) -> void:
	if ink:
		Px.head(self, Vector2(x, y - 6), name_, 1, 0.86, 0)
		var w := maxf(16.0, Px.width(key) + 9)
		var r := Rect2(x + W - PAD * 2 - w, y - 3, w, 15)
		Plate.card(self, r, Pal.BLOOD, Pal.CREAM, 1.2, 3.0)
		Px.text(self, Vector2(r.get_center().x, y + 0.5), key, Color.WHITE, 1, 1)
	y += 17

func _say(s: String, c := Look.BONE, inset := 0.0, w := W - PAD * 2) -> void:
	var l := Look.lines_of(s, w - inset)
	if ink:
		for i in l.size():
			Px.text(self, Vector2(x + inset, y + i * 9.5), l[i], c)
	y += l.size() * 9.5

func _gap(h := 4.0) -> void:
	y += h

## Pairs of [what, how much], two to a line.
func _rows(l: Array) -> void:
	var w := (W - PAD * 2 - 10) * 0.5
	for i in l.size():
		var p := Vector2(x + (i % 2) * (w + 10), y + (i / 2) * 11)
		if ink:
			if i % 4 < 2:
				draw_rect(Rect2(p.x - 3, p.y - 1.5, w + 6, 11), Color("23161a"))
			Px.text(self, p, l[i][0], Look.DIM)
			Px.text(self, p + Vector2(w, 0), l[i][1], CREAMY if l[i][0].begins_with("DAMAGE") or l[i][0].begins_with("HEALS") else Look.STRONG, 1, 2)
	y += ceili(l.size() / 2.0) * 11

func _sub(s: String, c := Look.HOT) -> void:
	_gap(5)
	if ink:
		Look.rule(self, Vector2(x, y), W - PAD * 2)
	_gap(5)
	if ink:
		Px.text(self, Vector2(x, y), s, c)
	y += 11

static func m(v: float) -> String:
	return "%.1f M" % v

static func s(v: float) -> String:
	return "%.1f S" % v

func _dmg(mult: float) -> String:
	return G.commas(int(G.hero.atk * mult))

func _stag(v: float) -> String:
	return "%.0f" % (v * G.hero.stag_mul)

# ------------------------------------------------------------------ the cards
func _all() -> void:
	var h: Hero = G.hero
	if on == "DASH":
		var d: Dictionary = Hero.DASH
		_head("DASH", "SPACE")
		_say("TOWARD THE POINTER, THROUGH ANYTHING. NOTHING HURTS YOU FOR %s. CUTS SHORT WHATEVER ELSE YOU ARE DOING." % s(d.safe).replace(" S", " SECONDS"))
		_gap()
		_rows([["DISTANCE", m(d.speed * d.time)], ["CHARGES", "%d OF %d" % [h.dashes, h.dash_max]], ["ONE BACK EVERY", s(h.dash_wait)]])
		return
	if on in ["1", "2", "3"]:
		var full: bool = h.bottles[on.to_int() - 1]
		_head("BOTTLE %s" % on, on)
		_say("DO NOT ASK WHAT IS IN IT. EACH BOTTLE IS ONE DRINK, AND ONE IS FILLED AGAIN IN EVERY NEW PLACE.")
		_gap()
		_rows([["HEALS", G.commas(int(h.sip()))], ["OF YOUR HEALTH", "%d%%" % roundi(h.sip() / h.max_hp * 100)]])
		if not full:
			_gap()
			_say("THIS ONE IS EMPTY.", Look.BAD)
		return
	var k := on
	var d: Dictionary = Hero.SK[k]
	_head(d.name, k)
	_say(WORDS[k])
	_gap()
	call("_card_" + k, d, d.get("again", {}))
	_gap(5)
	_say("CRITICAL %d%%: X%.1f.  FROM BEHIND: X%.2f." % [roundi(h.crit * 100), h.crit_dmg, h.back], Look.DIM)

func _cool(d: Dictionary) -> Array:
	return ["COOLDOWN", s(d.cd * G.hero.cdr)]

func _card_Q(d: Dictionary, a: Dictionary) -> void:
	var far: float = d.speed * d.time
	_rows([["DAMAGE", _dmg(d.dmg)], ["RANGE", m(far + d.past + d.wide)], ["DISTANCE", m(far)], ["WIDTH", m(d.wide * 2)], ["STAGGER", _stag(d.stag)], _cool(d)])
	_sub("Q AGAIN, WITHIN %s" % s(a.wait))
	_say("DASH BACK TO WHERE YOU BEGAN, AND WHAT IS BURIED IN THE FURROW COMES UP.")
	_gap(3)
	_rows([["DAMAGE", _dmg(a.dmg)], ["WIDTH", m(a.wide * 2)]])

func _card_W(d: Dictionary, a: Dictionary) -> void:
	var last: float = d.wide + d.grow * (d.rows - 1)
	_rows([["DAMAGE A ROW", _dmg(d.dmg)], ["RANGE", m(d.first + d.gap * (d.rows - 1) + last)], ["ROWS", str(d.rows)], ["DISTANCE", "YOU STAY PUT"], ["STAGGER A ROW", _stag(d.stag)], _cool(d)])
	_sub("W AGAIN, WHILE THE RIBS STAND (%s)" % s(a.wait))
	_say("THEY BURST. WAIT UNTIL THEY TURN YELLOW, AS THE TWO RINGS MEET, AND IT IS %d TIMES AS HARD." % int(a.good))
	_gap(3)
	_rows([["DAMAGE", _dmg(a.dmg)], ["DAMAGE, YELLOW", _dmg(a.dmg * a.good)], ["REACH", m(a.wide)], ["REACH, YELLOW", m(a.good_wide)]])

func _card_E(d: Dictionary, a: Dictionary) -> void:
	_rows([["DAMAGE", _dmg(d.dmg)], ["RANGE", m(d.reach)], ["DISTANCE", m(d.speed * d.time)], ["ARC", "%d DEGREES" % d.deg], ["STAGGER", _stag(d.stag)], _cool(d)])
	_sub("HOW TO COUNTER", COLD)
	var top := y
	var w := W - PAD * 2 - 58
	_say("1. BEFORE A BIG BLOW A FOE TURNS BLUE, FOR ONE SECOND.", Look.STRONG, 0, w)
	_say("2. STAND BEFORE THE BLUE TEETH AT ITS FEET, AND FACE IT.", Look.STRONG, 0, w)
	_say("3. PRESS E. THE BLOW NEVER LANDS.", Look.STRONG, 0, w)
	if ink:
		_drawing(Vector2(x + W - PAD * 2 - 25, top + 18))
	y = maxf(y, top + 52)
	_gap(4)
	_say("IT GOES DOWN ON ITS KNEES FOR %s, A BOSS FOR %s, AND TAKES %d%% MORE DAMAGE. A COUNTER ALWAYS CRITS AND HITS %.1f TIMES AS HARD. FROM THE SIDE OR BEHIND IT IS ONLY A PUNCH." % [s(Foe.KNEEL[0] * (1.0 + G.hero.rules.counter_time)), s(Foe.KNEEL[1] * (1.0 + G.hero.rules.counter_time)), roundi((Foe.SOFT * (1.0 + G.hero.rules.kneel_dmg) - 1.0) * 100), Foe.RIPOSTE])
	_gap(3)
	_rows([["DAMAGE, COUNTER", _dmg(d.dmg * Foe.RIPOSTE * G.hero.crit_dmg)]])
	_sub("E AGAIN, ONCE IT HAS HIT (%s)" % s(a.wait))
	_say("HOLD THE LAMP UP. AFTER A COUNTER IT BURNS %d TIMES AS HARD, AND THEY STAY DOWN %s LONGER." % [int(a.good), s(a.down)])
	_gap(3)
	_rows([["DAMAGE", _dmg(a.dmg)], ["DAMAGE, COUNTER", _dmg(a.dmg * a.good)], ["RANGE", m(a.wide)]])

func _card_R(d: Dictionary, a: Dictionary) -> void:
	_rows([["DAMAGE A TURN", _dmg(d.dmg)], ["RANGE", m(d.wide)], ["TURNS", "ABOUT %d" % int((d.time - 0.12) / d.tick)], ["DISTANCE", "UP TO " + m(d.drift * d.time)], ["DAMAGE, LAST", _dmg(d.end)], ["RANGE, LAST", m(d.end_wide)], ["STAGGER", "%s, THEN %s" % [_stag(d.stag), _stag(d.end_stag)]], _cool(d)])
	_sub("R AGAIN, THE MOMENT THE TWO RINGS MEET")
	_say("DIG DEEPER: %s MORE, WIDER, PULLING THEM IN, AND AT THE END THE HEADSTONES COME DOWN. YOU GET ONE TRY. MISS, AND IT ENDS AS USUAL." % s(a.time))
	_gap(3)
	_rows([["RANGE", m(a.wide)], ["RANGE, LAST", m(a.end_wide)], ["DAMAGE, LAST", _dmg(a.end)], ["STAGGER, LAST", _stag(a.end_stag)]])

func _card_V(d: Dictionary, _a: Dictionary) -> void:
	_rows([["DAMAGE A CUT", _dmg(d.dmg)], ["RANGE", m(d.wide)], ["CUTS", str(d.cuts)], ["DISTANCE", "UP TO " + m(d.far)], ["DAMAGE, LAST", _dmg(d.end)], ["STAGGER, LAST", _stag(d.end_stag)]])
	_gap()
	_say("NEEDS FULL WRATH. EVERY BLOW YOU LAND FILLS IT: %d%% SO FAR." % int(G.hero.wrath), CREAMY)

## From above: a foe with its blue front and brown back, and where to stand.
func _drawing(c: Vector2) -> void:
	var r := 15.0
	draw_circle(c, r + 1.5, Pal.INK, true, -1, true)
	draw_circle(c, r, Color("4a2a22"), true, -1, true)
	draw_arc(c, r, -PI * 0.5 - 0.89, -PI * 0.5 + 0.89, 14, Color("a8752c"), 2.6, true)
	draw_arc(c, r, PI * 0.5 - Foe.FRONT, PI * 0.5 + Foe.FRONT, 16, Hero.COLD, 3.4, true)
	for i in 5:
		var a := PI * 0.5 + (i - 2) * 0.36
		var o := Vector2(cos(a), sin(a))
		var q := o.orthogonal() * 2.2
		draw_colored_polygon(PackedVector2Array([c + o * (r - 1) + q, c + o * (r - 1) - q, c + o * (r - 7)]), Hero.COLD)
	var h := c + Vector2(0, r + 13)
	draw_circle(h, 5.6, Pal.INK, true, -1, true)
	draw_circle(h, 4.3, Look.HOT, true, -1, true)
	draw_line(h + Vector2(0, -6), h + Vector2(0, -10.5), Pal.CREAM, 1.6, true)
	Px.text(self, h + Vector2(9, -4), "YOU", Look.HOT)
	Px.text(self, c + Vector2(0, -r - 10), "BACK", Color("a8752c"), 1, 1)
