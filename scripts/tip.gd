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
	"Q": "SWING, AND THE CUT FLIES ON WITHOUT YOU, TOWARD THE POINTER AND THROUGH EVERYONE IN THE WAY. ONLY A WALL STOPS IT.",
	"W": "A ROW OF RIBS COMES UP OUT OF THE GROUND TOWARD THE POINTER. THE FURTHER OUT, THE WIDER.",
	"E": "STEP IN AND PUNCH WITH THE LANTERN. ALSO THE ONLY THING THAT COUNTERS.",
	"R": "TURN ROUND AND ROUND, DRIFTING TOWARD THE POINTER. A DASH BREAKS IT OFF. THE LAST CUT IS THE BIG ONE.",
	"F": "LEAP TO THE POINTER, BRING THE HAMMER DOWN AND DRIVE IT INTO THE GROUND. NOTHING HURTS YOU IN THE AIR.",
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
	if G.main.state != G.main.St.PLAY or G.busy() or G.hero == null:
		return ""
	var o := Vector2(size.x * 0.5, size.y - Altar.SIZE.y - 1)
	for k: String in Keys.row:
		if Rect2(o + place(k) - Vector2(14, 14), Vector2(28, 28)).has_point(p):
			return k
	if Rect2(o + place("DASH") - Vector2(20, 14), Vector2(40, 34)).has_point(p):
		return "DASH"
	for i in 3:
		if Rect2(o + place(str(i + 1)) - Vector2(5.8, 14), Vector2(11.6, 34)).has_point(p):
			return str(i + 1)
	return ""

## Where something lies on the bar, counted from the middle of its upper edge.
static func place(k: String) -> Vector2:
	if k in Keys.row:
		return Altar.spot(k) - Vector2(Altar.SIZE.x * 0.5, 0)
	return Vector2(-Altar.SIDE if k == "DASH" else Altar.SIDE + (k.to_int() - 2) * 11.6, 42)

func _process(dt: float) -> void:
	var u := minf(dt / maxf(Engine.time_scale, 0.02), 0.05)
	var k := pin if pin != "" else ("" if G.main.bot else at(get_local_mouse_position()))
	if G.main.hold in ["walk", "hunt"] or G.hud.lift.off: # walking past it, or carrying another one over it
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
	_card()
	var h := y + PAD * 2 - 3
	var o := Vector2(size.x * 0.5, size.y - Altar.SIZE.y - 1)
	var cx := o.x + place(on).x
	var foot := o.y + 8.0 # his health stays in sight
	x = clampf(cx - W * 0.5, 6, size.x - W - 6)
	var r := Rect2(x, maxf(4.0, foot - h - 2), W, h)
	Plate.card(self, r, Color("140b10"), Pal.PLASTER, 2.0, 7.0, 3.0)
	ink = true
	x += PAD
	y = r.position.y + PAD
	_card()

func _card() -> void:
	_all()
	_gap()
	_say("DRAG IT ONTO ANOTHER ONE AND THE TWO TRADE KEYS.", Look.DIM)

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
		_head("DASH", Keys.called("dash"))
		_say("TOWARD THE POINTER, THROUGH ANYTHING. NOTHING AT ALL HURTS YOU FOR %s: YOU ARE PALE FOR AS LONG AS IT LASTS. CUTS SHORT WHATEVER ELSE YOU ARE DOING." % s(d.safe).replace(" S", " SECONDS"))
		_gap()
		_rows([["DISTANCE", m(d.speed * d.time)], ["CHARGES", "%d OF %d" % [h.dashes, h.dash_max]], ["ONE BACK EVERY", s(h.dash_wait)]])
		return
	if on in ["1", "2", "3"]:
		var full: bool = h.bottles[on.to_int() - 1]
		_head(Keys.label(on), Keys.called(on))
		_say("DO NOT ASK WHAT IS IN IT. EACH BOTTLE IS ONE DRINK, AND ONE IS FILLED AGAIN IN EVERY NEW PLACE.")
		_gap()
		_rows([["HEALS", G.commas(int(h.sip()))], ["OF YOUR HEALTH", "%d%%" % roundi(h.sip() / h.max_hp * 100)]])
		if not full:
			_gap()
			_say("THIS ONE IS EMPTY.", Look.BAD)
		return
	var k := on
	var d: Dictionary = G.hero.sk[k]
	_head(d.name, Keys.called(k))
	_say(WORDS[k])
	_gap()
	call("_card_" + k, d)
	for id: String in Bones.lit: # what the skill tree did to it
		if Bones.skill(id) == k:
			_gap(3)
			_say("%s: %s" % [Bones.LIST[id].name, Bones.words(id)], Look.HOT)
	_gap(5)
	_say("CRITICAL %d%%: X%.1f.  FROM BEHIND: X%.2f." % [roundi(h.crit * 100), h.crit_dmg, h.back], Look.DIM)

func _cool(d: Dictionary) -> Array:
	return ["COOLDOWN", s(d.cd * G.hero.cdr)]

func _card_Q(d: Dictionary) -> void:
	_rows([["DAMAGE", _dmg(d.dmg)], ["RANGE", m(d.reach)], ["WIDTH", m(d.wide * 2)], ["STAGGER", _stag(d.stag)], _cool(d)])

func _card_W(d: Dictionary) -> void:
	var last: float = d.wide + d.grow * (d.rows - 1)
	_rows([["DAMAGE A ROW", _dmg(d.dmg)], ["RANGE", m(d.first + d.gap * (d.rows - 1) + last)], ["ROWS", str(d.rows)], ["DISTANCE", "YOU STAY PUT"], ["STAGGER A ROW", _stag(d.stag)], _cool(d)])

func _card_E(d: Dictionary) -> void:
	_rows([["DAMAGE", _dmg(d.dmg)], ["RANGE", m(d.reach)], ["DISTANCE", m(d.speed * d.time)], ["ARC", "%d DEGREES" % d.deg], ["STAGGER", _stag(d.stag)], _cool(d)])
	_sub("HOW TO COUNTER", COLD)
	var top := y
	var w := W - PAD * 2 - 58
	_say("1. BEFORE A BIG BLOW A FOE TURNS BLUE, FOR ONE SECOND.", Look.STRONG, 0, w)
	_say("2. STAND BEFORE THE BLUE TEETH AT ITS FEET, AND FACE IT.", Look.STRONG, 0, w)
	_say("3. PRESS %s. THE BLOW NEVER LANDS." % Keys.called("E"), Look.STRONG, 0, w)
	if ink:
		_drawing(Vector2(x + W - PAD * 2 - 25, top + 18))
	y = maxf(y, top + 52)
	_gap(4)
	_say("IT GOES DOWN ON ITS KNEES FOR %s, A BOSS FOR %s, AND TAKES %d%% MORE DAMAGE. A COUNTER ALWAYS CRITS AND HITS %.1f TIMES AS HARD. FROM THE SIDE OR BEHIND IT IS ONLY A PUNCH." % [s(Foe.KNEEL[0] * (1.0 + G.hero.rules.counter_time)), s(Foe.KNEEL[1] * (1.0 + G.hero.rules.counter_time)), roundi((Foe.SOFT * (1.0 + G.hero.rules.kneel_dmg) - 1.0) * 100), Foe.RIPOSTE])
	_gap(3)
	_rows([["DAMAGE, COUNTER", _dmg(d.dmg * Foe.RIPOSTE * G.hero.crit_dmg)]])

func _card_R(d: Dictionary) -> void:
	_rows([["DAMAGE A TURN", _dmg(d.dmg)], ["RANGE", m(d.wide)], ["TURNS", "ABOUT %d" % int((d.time - 0.12) / d.tick)], ["DISTANCE", "UP TO " + m(d.drift * d.time)], ["DAMAGE, LAST", _dmg(d.end)], ["RANGE, LAST", m(d.end_wide)], ["STAGGER", "%s, THEN %s" % [_stag(d.stag), _stag(d.end_stag)]], _cool(d)])

func _card_F(d: Dictionary) -> void:
	_rows([["DAMAGE, LANDING", _dmg(d.dmg)], ["DISTANCE", "UP TO " + m(d.reach)], ["RANGE, LANDING", m(d.wide)], ["STAGGER", _stag(d.stag)], ["YOU TAKE, DUG IN", "%d%%" % roundi(d.brace * 100)], _cool(d)])
	_sub("HOLD IT DOWN, AND LET GO ON THE MARK")
	_say("A BAR FILLS OVER YOUR SKILLS. THE YELLOW MARK IS AT %s. LET GO ON IT AND THE GROUND BREAKS ALL ROUND YOU. TOO SOON OR TOO LATE, AND THE HAMMER JUST COMES OUT. A DASH GETS YOU AWAY AT ANY TIME." % s(d.at).replace(" S", " SECONDS"))
	_gap(3)
	_rows([["DAMAGE, QUAKE", _dmg(d.end)], ["RANGE, QUAKE", m(d.end_wide)], ["STAGGER, QUAKE", _stag(d.end_stag)], ["THE MARK IS", s(d.tol * 2.0) + " WIDE"]])

func _card_V(d: Dictionary) -> void:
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
