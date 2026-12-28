class_name Lesson
extends Control
## Outside the teeth, before the first street. The player does everything once, on a training dummy: walk, swing, dash, dodge, drink, all six skills
## and the counter. Each card waits until it has been done. Then the skull opens its mouth, and walking in is how the game begins.
const PLACE := ["OUTSIDE THE TEETH", "SHOW THEM YOU KNOW YOUR TRADE"]
const RINGS := [[-3.4, -2.4], [0.6, -5.0], [3.4, -1.4]] # where he is sent to walk: right on the screen, away from the viewer
const WIDE := 214.0
const SLOW := 2.0            # how long the blue lasts the first time. After that as long as it always does
## need: how often. say: {go} and so on become the player's own keys.
const STEPS := [
	{id = "go", name = "WALK", need = 3, say = "{go} ON THE GROUND WALKS THERE. HOLD IT DOWN TO KEEP GOING. STAND IN EACH OF THE RINGS."},
	{id = "swing", name = "SWING", need = 4, say = "{swing} SWINGS THE HAMMER TOWARD THE POINTER. HOLD IT DOWN TO GO ON. {go} ON THE DUMMY WALKS UP TO IT AND SWINGS AS WELL."},
	{id = "dash", name = "DASH", need = 2, say = "{dash} THROWS YOU TOWARD THE POINTER. THE TEETH BESIDE YOUR SKILLS ARE THE DASHES YOU HAVE LEFT. THEY GROW BACK."},
	{id = "dodge", name = "DODGE", need = 1, say = "A DASH KEEPS YOU SAFE FOR HALF A SECOND. RED ON THE GROUND IS WHERE A BLOW WILL LAND. STAY CLOSE TO THE DUMMY, AND DASH JUST BEFORE THE RED IS FULL."},
	{id = "1", name = "DRINK", need = 1, say = "SUPPOSE IT HAD HIT YOU. {1}, {2} AND {3} ARE YOUR BOTTLES, AND EACH GIVES BACK HALF OF YOUR HEALTH. DRINK ONE."},
	{id = "Q", need = 1, say = "YOU SWING, AND THE CUT FLIES ON WITHOUT YOU, THROUGH EVERYONE IN ITS WAY. POINT AT THE DUMMY AND PRESS {Q}. IT WORKS FROM AFAR."},
	{id = "W", need = 1, say = "RIBS BREAK OUT OF THE GROUND IN A ROW AND THROW EVERYONE INTO THE AIR. POINT AT THE DUMMY AND PRESS {W}."},
	{id = "R", need = 1, say = "ROUND AND ROUND, TOWARD THE POINTER. PRESS {R} CLOSE TO THE DUMMY AND KEEP THE POINTER ON IT."},
	{id = "F", need = 1, say = "HOLD {F}. YOU LEAP TO THE POINTER, DIG IN, AND A BAR FILLS ABOVE YOUR SKILLS. LET GO ON THE YELLOW MARK, AND THE GROUND BREAKS ALL ROUND YOU."},
	{id = "V", need = 1, say = "EVERYTHING YOU HIT FILLS YOUR WRATH. NOW IT IS FULL. POINT AT THE DUMMY AND PRESS {V} TO BURY EVERYONE THERE."},
	{id = "E", need = 1, say = "A SHORT, HARD PUNCH WITH THE LANTERN. GO CLOSE, POINT AT THE DUMMY AND PRESS {E}. IT CAN DO SOMETHING NO OTHER SKILL CAN. THAT COMES NEXT."},
	{id = "counter", name = "COUNTER", need = 2, say = "WHEN A FOE TURNS BLUE, STAND IN FRONT OF IT AND PRESS {E} BEFORE THE BLUE IS GONE. ITS BLOW NEVER LANDS, IT GOES DOWN, AND WHILE IT IS DOWN YOU HIT IT HARDER."},
	{id = "mouth", name = "GO IN", need = 1, say = "THE TEETH ARE OPEN. WALK INTO THE MOUTH. THE TOWN IS IN THERE. BURY WHATEVER STILL WALKS, STREET BY STREET, DOWN TO THE HAND AND THE HEART."},
]
const PRAISE := ["GOOD.", "THAT IS HOW.", "YES.", "YOU HAVE DONE THIS BEFORE.", "CLEAN."]
var n := 0
var got := 0
var done_t := -1.0           # since this card was finished. -1: it is not
var said := ""
var said_t := 0.0
var good := true
var wait_t := 0.0            # until the dummy moves again
var ring_t := 0.0
var gone := false            # he is in the mouth
var dummy: Dummy
var card := Rect2()
var btn := Rect2()
var face := ColorRect.new()  # the icon on the card
var was_safe := 0.0
var dashed := 9.0            # since the last dash
var in_red := false          # and it began where the dummy was about to hit
var tried := 9.0             # since the last punch
var was := {}

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	G.hud.move_child(self, G.hud.tip.get_index()) # tooltips lie on top
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/held.gdshader")
	face.material = m
	face.size = Vector2(34, 34)
	face.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(face)
	G.main.spawn("dummy", Vector3.ZERO)
	dummy = G.foes[-1]
	_begin(0)

func id() -> String:
	return STEPS[n].id

## The last card: everything has been learned, and the skill tree may ask for attention.
func last() -> bool:
	return id() == "mouth"

## Where he is being sent, if that is what the card is about.
func ring() -> Vector3:
	return Room.at(RINGS[got % RINGS.size()][0], RINGS[got % RINGS.size()][1]) if id() == "go" else Room.at(0, Room.MOUTH)

func _begin(i: int) -> void:
	n = i
	got = 0
	done_t = -1.0
	said_t = 0.0
	wait_t = 1.0
	ring_t = 0.0
	var h: Hero = G.hero
	was = {"hits": G.main.hits, "flasks": G.main.flasks}
	var k := id()
	if k == "1":
		h.hp = h.max_hp * 0.4
		h.bottles = [true, true, true] as Array[bool]
		G.main.hurt = 0.8
	elif k in Keys.SKILLS:
		h.cds[k] = 0.0
		h.pop[k] = 1.0
	elif k == "mouth":
		h.hp = h.max_hp
		G.room.open_maw()
		G.main.hold_t = 2.4
		G.main.hold_at = Room.at(-2.3, Room.MOUTH - 1.4)

## This has been done, once.
func did(what: String) -> void:
	if done_t >= 0 or what != id():
		return
	got += 1
	G.sfx.play("glint", -10.0)
	if got >= STEPS[n].need:
		done_t = 0.0
		_tell(PRAISE[n % PRAISE.size()], true)
		G.sfx.play("level", -10.0)

func _tell(s: String, ok := false) -> void:
	said = s
	said_t = 3.2
	good = ok

## The dummy was hit. by: with what. early: it was a punch at something that was not blue.
func struck(by: String, countered: bool, early: bool) -> void:
	if countered:
		did("counter")
		if done_t < 0:
			_tell("AND NOW AS FAST AS THEY DO IT. THE BLUE LASTS ONE SECOND.", true)
	elif by != "F": # the leap itself is not what this is about, see _process
		did(by)
	if id() == "counter" and by == "E" and not countered and done_t < 0:
		tried = 0.0
		_tell("NOT YET. WAIT FOR THE BLUE." if early else "ONLY FROM THE FRONT. STAND WHERE IT IS LOOKING.")

## Its blow has landed, on him or on nothing.
func swung() -> void:
	if done_t >= 0:
		return
	if id() == "counter" and tried > 1.0:
		_tell("TOO LATE. PRESS %s WHILE IT IS BLUE." % Keys.called("E"))
	elif id() == "dodge":
		if G.main.hits > was.hits:
			_tell("TOO LATE. DASH JUST BEFORE THE RED IS FULL.")
		elif dashed < Hero.DASH.safe and in_red: # a dash carries him out of it as well, so being missed is not enough
			did("dodge")
		elif dashed < Dummy.LEAD:
			_tell("SAFE, BUT TOO EARLY. WAIT UNTIL THE RED IS NEARLY FULL.")
		else:
			_tell("OUT OF THE RED IS SAFE TOO. BUT STAY IN IT THIS TIME, AND DASH.")
	was.hits = G.main.hits

func skip() -> void:
	if not gone:
		gone = true
		G.sfx.play("clang", -8.0)
		G.main.start_run(0)

## True if the click was meant for the card.
func click(p: Vector2) -> bool:
	if btn.has_point(p):
		skip()
		return true
	return card.has_point(p)

func _process(dt: float) -> void:
	visible = not G.main.paused and not gone
	queue_redraw()
	if G.main.paused or G.busy() or gone:
		return
	var h: Hero = G.hero
	said_t -= dt
	tried += dt
	dashed += dt
	h.hp = maxf(h.hp, h.max_hp * 0.3) # nobody dies out here
	var k := id()
	if h.dash_safe > was_safe:
		dashed = 0.0
		in_red = dummy.due >= 0 and G.flat(h.position - dummy.position).length() < Dummy.REACH + 0.5
		did("dash")
	was_safe = h.dash_safe
	if G.main.flasks > was.flasks:
		did("1")
	if done_t >= 0:
		done_t += dt
		if done_t > 1.1 and h.can_act() and h.rites_t <= 0 and dummy.broken < 0.9:
			_begin(n + 1)
		return
	match k:
		"go", "mouth":
			ring_t -= dt
			if ring_t <= 0:
				ring_t = 0.8
				G.fx.ground(2, ring(), 1.0, Pal.HOT, 0.9)
				G.fx.ring(ring(), Pal.HOT, 1.1, 0.6)
			if h.position.distance_to(ring()) < (0.8 if k == "go" else 1.3):
				ring_t = 0.0
				did(k)
				if k == "mouth":
					_swallow()
		"V":
			if h.can_act():
				h.wrath = 100.0
		"Q", "W", "E", "R", "F":
			if h.can_act():
				h.cds[k] = minf(h.cds[k], 0.8) # a miss costs a moment, not a whole wait
			if k == "F" and h.dug[2] < 0.1:
				if h.dug[1] == "good":
					did("F")
				elif said_t < 3.0:
					_tell("TOO SOON. HOLD ON UNTIL THE BAR REACHES THE MARK." if h.dug[1] == "soon" else "TOO LATE. LET GO WHEN THE BAR IS ON THE MARK.")
		"dodge", "counter":
			_spar(dt)

## The dummy hits back, over and over, until he has got it.
func _spar(dt: float) -> void:
	var h: Hero = G.hero
	if dummy.act != "" or dummy.broken > 0 or not h.can_act():
		return
	wait_t -= dt
	if wait_t > 0:
		return
	if G.flat(h.position - dummy.position).length() > Dummy.REACH - 0.3:
		if said_t <= 0:
			_tell("GO CLOSER TO THE DUMMY.")
		return
	wait_t = 1.3
	h.cds.E = 0.0
	if h.dashes < h.dash_max: # he is here to learn, not to wait
		h.dashes = h.dash_max
		h.dash_cd = 0.0
	dummy.swipe(0.0 if id() == "dodge" else (SLOW if got == 0 else 1.0))

## In he goes, and it shuts behind him.
func _swallow() -> void:
	gone = true
	G.hero.move_to(Room.at(0, Room.MOUTH + 2.0))
	G.main.after(0.25, func() -> void: G.room.shut_maw())
	G.main.after(0.55, func() -> void: G.main.start_run(0))

# ------------------------------------------------------------------ the card
func _draw() -> void:
	var s: Dictionary = STEPS[n]
	var k := id()
	var keys := {}
	for a: String in Keys.LIST:
		keys[a] = Keys.called(a)
	var lines := Look.lines_of(s.say.format(keys), WIDE - 28)
	card = Rect2(12, 12, WIDE, 98 + lines.size() * 10 + (4 if k == "mouth" else 0))
	Plate.card(self, card, Color("140b10"), Pal.YEL if done_t >= 0 else Pal.PLASTER, 2.0, 9.0, 4.0)
	var x := card.position.x + 14
	var y := card.position.y + 23
	var w := card.size.x - 28
	for i in STEPS.size(): # a candle for every card
		var p := Vector2(x + 5 + i * (w - 10) / (STEPS.size() - 1.0), y)
		var lit := i < n or i == n and done_t >= 0
		draw_rect(Rect2(p + Vector2(-3, -6), Vector2(6, 7.5)), Pal.INK)
		draw_rect(Rect2(p + Vector2(-1.8, -5), Vector2(3.6, 5.5)), Pal.WAX if i <= n else Color("6b5a50"))
		if lit:
			Look.flame(self, p + Vector2(0, -5.6), 0.55, said_t, i * 1.7)
	y += 7
	var icon: String = {"dodge": "dash", "counter": "E"}.get(k, k)
	face.visible = icon in Keys.SKILLS or icon in ["dash", "1"]
	if face.visible:
		face.position = Vector2(x - 2, y)
		face.material.set_shader_parameter("what", Keys.SKILLS.find(icon) if icon in Keys.SKILLS else (6 if icon == "dash" else 7))
		face.material.set_shader_parameter("on", 1.0 if done_t >= 0 else 0.0)
	var tx := x + (38.0 if face.visible else 0.0)
	Px.head(self, Vector2(tx, y - 1), s.get("name", Hero.SK[k].name if k in Keys.SKILLS else ""), 1, 0.95, 0)
	if k != "mouth":
		KeyScreen.cap(self, Vector2(tx, y + 27), Keys.called(icon), 0, done_t >= 0)
	else:
		Look.text(self, Vector2(tx, y + 22), PLACE[0], Look.DIM)
	for i: int in s.need if s.need > 1 else 0: # how often
		var p := Vector2(card.end.x - 18 - (s.need - 1 - i) * 13, y + 27)
		draw_circle(p, 5.2, Pal.INK, true, -1, true)
		draw_circle(p, 4.0, Pal.YEL if i < got else Look.EDGE, true, -1, true)
		if i >= got:
			draw_circle(p, 2.8, Color("140b10"), true, -1, true)
	y += 39
	for l in lines:
		Look.text(self, Vector2(x, y), l, Look.BONE)
		y += 10
	y += 4
	if k == "mouth":
		Look.para(self, Vector2(x, y), "%d POINTS WAIT IN THE SKILL TREE. PRESS %s TO SPEND THEM FIRST, IF YOU LIKE." % [Bones.left(), Keys.called("bag")] if Bones.left() else "THE DUMMY STAYS, IF YOU WANT TO PRACTISE.", w, Look.HOT)
	elif said_t > 0:
		Look.para(self, Vector2(x, y), said, w, Look.GOOD if good else Look.BAD)
	if k != "mouth":
		btn = Rect2(12, card.end.y + 8, 92, 17)
		var over := btn.has_point(G.main.pointer())
		Plate.card(self, btn, Look.LIT if over else Color("1c1016"), Pal.YEL if over else Look.EDGE, 1.2, 3.5)
		Look.text(self, btn.position + Vector2(46, 4.5), "SKIP THE LESSON", Look.STRONG if over else Look.DIM, 1)
	else:
		btn = Rect2()
	if done_t < 0 and face.visible: # which one it is, down on the bar
		var a: Altar = G.hud.altar
		var p: Vector2 = a.position + (a.spot(icon) if icon in Keys.SKILLS else Vector2(Altar.SIZE.x * 0.5 + (-Altar.SIDE if icon == "dash" else Altar.SIDE), 43))
		var on := int(Time.get_ticks_msec() * 0.005) % 2 == 0
		var r := Rect2(p, Vector2.ZERO).grow_individual(17 if icon != "1" else 19, 16, 17 if icon != "1" else 19, 16).grow(1.0 if on else 0.0)
		Plate.card(self, r, Color(0, 0, 0, 0), Pal.INK, 4.6, 6.0)
		Plate.card(self, r, Color(0, 0, 0, 0), Pal.YEL if on else Pal.CREAM, 1.8, 6.0)
