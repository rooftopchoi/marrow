class_name Pal
## Every colour in the game, as it should look on screen. The shaders convert to linear themselves.
## Rules: red with white teeth is always danger, blue is always "counter now", the digger is the only yellow figure.
const INK := Color("0b070b")       # the dark, and the pen
const CREAM := Color("fff8e6")
const PLASTER := Color("efe3c6")   # frames of the interface
const BONE := Color("e9dcbd")
const BON2 := Color("cdb88f")
const SKIN := Color("8a5a50")      # the ground is a hide
const HIDE := Color("6b3f3d")
const FLESH := Color("d8bd9c")     # the Left Hand
const VEIN := Color("b98f78")
const ROOF := Color("7a2a26")
const PULP := Color("9c2a22")
const NAIL := Color("7a1f22")
const WOOD := Color("5a4030")
const IRON := Color("3a343c")
const STEEL := Color("d9d4cc")
const STONEC := Color("9a8f86")
const WAX := Color("f4ead2")
const FLAME := Color("ffc23a")
const YEL := Color("f2b417")
const YEL2 := Color("d6940f")
const RED := Color("ff2f1c")
const BLOOD := Color("c9241c")
const CLOTH := [Color("9a4c3a"), Color("71754a"), Color("86607e"), Color("a4803f")]
# what the effects use
const HOT := Color("f2b417")       # the digger's blows
const COLD := Color("3fc0ff")      # the counter
const SPARK := Color("fff8e6")
const PRIZE := Color("ffc23a")     # stagger, loot
const FOEHIT := Color("ff2f1c")    # an enemy's swing
const DANGER := Color("ff2f1c")
const DUST := Color("8a6a5c")
const STONE := Color("e9dcbd")     # what the ground breaks into
const STAIN := Color("5e1518")
const DRY := Color("2a161c")       # blood on the ground: nearly black, so that it is never taken for danger
const GLOW := Vector4(0.247, 0.753, 1.0, 1.0)    # counter window: solid blue
