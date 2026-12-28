# Marrow: notes for agents

Godot 4.7.2, GDScript only. `main.tscn` is a stub; everything is built from `scripts/main.gd`.
The rules, numbers and ids came from Guttersaint. Marrow's own: mouse-only movement, three separate bottles, the second presses (`SK.*.again`), the second level with its boss, and enchanting to +10 on Form 9 with the spade that grows a mouth (The Bite).

## Setup in a new worktree or clone
`.godot/` is not committed, so class names do not resolve until you import once:

    export GODOT="/path/to/Godot_v4.7.2-stable_win64_console.exe"   # default: ~/Downloads/Godot_v4.7.2-stable_win64.exe/
    "$GODOT" --headless --path . --import

## Check your work
    bash tools/check.sh                                                       # ~3 s, compile errors. Run after every edit
    bash tools/run.sh 25 --headless --fixed-fps 60 -- --bot --room=2 --mech   # counter and dash rules, must all PASS
    bash tools/run.sh 50 --headless --fixed-fps 60 -- --bot --room=0 --rules  # item rules
    bash tools/run.sh 40 --headless --fixed-fps 60 -- --bot --room=1 --ui     # character panel
    bash tools/run.sh 50 --headless --fixed-fps 60 -- --bot --room=1 --form   # enchanting screen: real clicks, every outcome
    bash tools/run.sh 55 --headless --fixed-fps 60 -- --bot --room=1 --mouse --secs=150   # real clicks and keys, tooltips against measured damage, second presses
    bash tools/run.sh 55 --headless --fixed-fps 60 -- --bot --room=4 --heart --secs=200   # rules of the Heart, exits, falling
    bash tools/run.sh 40 --headless --script res://tools/test_gear.gd         # bag, chest, forge
    node data/check.mjs                                                       # items.json
    bash tools/run.sh 45 --headless --fixed-fps 30 -- --bot --room=2 --secs=170   # balance run of one room
    bash tools/run.sh 25 --fixed-fps 60 -- --bot --room=1 --stage=crowd,boss --tag=a  # the same frames every run, into shots/
    bash tools/run.sh 15 -- --bot --title --tag=a                             # or --dead, --pause

The headless ones can run side by side. First argument of `run.sh` is a hard timeout in seconds. `--mouse --only=skills,twice` runs parts of that test.
Rooms: 0 Rib Street, 1 Molar Square, 2 the Jaw (boss), 3 the Gullet, 4 the Fourth Chamber (boss). `-- --room=N` without `--bot` starts a real game there. `--stage=Q2,W2,E2,R2,tips` shows the second presses and the tooltips, `form` and `form2` the enchanting screen, `arms` the six looks of the spade; `--plus=7` carries a +7 in any stage. Other bot flags are listed at the top of `tools/bot.gd`.
`--panel=BAG|FORGE|DUNGEON` needs `--room=1` or more. Always look at screenshots for visual changes. Headless runs do not draw.

## Map
| File | Owns |
|---|---|
| `scripts/pal.gd` | Every colour in the world, by what it means |
| `scripts/main.gd` | State machine, `ROOMS`, `LEVELS`, `BOSS`, `CAST`, waves, input (`order`, `_held`, `swing`), hit-stop, slow-mo, camera |
| `scripts/hero.gd` | Hero stats, `SK` (every number of every skill), second presses (`_offer`, `_again`, `ripe`), bottles, dash charges, the ends of the scarf |
| `scripts/foe.gd` | Enemy and boss AI, telegraphs, stagger, counter, damage formula, clots. Hooks for a boss of its own: `settle`, `soak`, `_milestones`, `_brain` |
| `scripts/heart.gd` | THE HEART: arteries, beats, jets, cough, clots |
| `scripts/rig.gd` | Shared skeleton, `POSES` and `CLIPS`, size of each model |
| `scripts/hand_rig.gd` | Skeleton of the Left Hand: the same pose names, played by five fingers. `Art.rig(kind)` picks the right one |
| `scripts/lump_rig.gd` | Skeleton of things without bones: heart, arteries, clots. Parts that swell one after the other |
| `scripts/art.gd` | Character and object models, shared materials |
| `scripts/room.gd` | The places, the title scene, the lamps (`_light`, `flash`, `vigils`, `hush`), `SOLIDS` |
| `scripts/fx.gd` | Particles, slashes, ground marks |
| `scripts/nums.gd` | Damage numbers |
| `scripts/hud.gd`, `altar.gd` | HUD and title / health, skills, dashes and flasks |
| `scripts/tip.gd` | Tooltips over the skills, the dash and the bottles. Holds words, never numbers |
| `scripts/look.gd`, `plate.gd` | Character panel and loot labels: colours, plates, icons, bars |
| `scripts/ink.gd`, `px.gd` | Lettering, drawn in code / text styles |
| `scripts/items.gd`, `bag.gd`, `chest.gd`, `drop.gd`, `panel.gd`, `spoils.gd` | Loot, crafting and their screens |
| `scripts/form.gd` | FORM 9, the enchanting screen: phases, clicks, the show. The rules are in `Bag.enchant()` |
| `scripts/form_art.gd` | Its pictures: paper, spade, the Hand. The spade is the same weapon as `Art.blade()`: change both |
| `scripts/quill.gd` | Flat inked 2D drawing, recorded once and replayed as a mesh |
| `scripts/kit.gd` | Mesh builder |
| `scripts/sfx.gd` | Synthesised sound and music |
| `shaders/lamp.gdshaderinc` | Ink colour, shadow colour, lamps, hatching, cracks: include it in every world shader |

## Rules that keep the look
- Flat colour, one hard shadow step, thick ink on every edge. No glow, no gradients, no fading: things are bitten, splintered or scratched out.
- Scenery is ink black where no lamp reaches, and the edge of the light is hatched. Figures (`Art.toon`) are always lit, so a threat is never hidden by the dark.
- `Room._process` hands up to 16 lamps (x, y, z, reach) to `Art.scene`, `Art.ground` and `Art.pen` every frame. The hero's lantern comes first; street lamps wake within `Room.NEAR` metres and stay lit. Blows are short lamps too: `G.fx.light()`.
- Red with white teeth is always danger. Strong blue is always "counter now". Neither is used for anything else in the world.
- The digger's blows are cream with lamp yellow inside and ink round them.
- Blood is flat dark red ink on the ground. No gore on bodies.
- Colours are written as they look on screen (`Pal`, `COLOR.rgb`); shaders turn them linear with `lin()`.
- Mesh vertex channels: COLOR.rgb flat colour, COLOR.a = 1 ignores light. The one real light only casts shadows. Use `Art.toon` for figures and `Art.scene` for scenery.
- Hatching is measured in metres along the screen, so it stays still while the camera moves.
- `Room.SOLIDS` is where nobody can walk. It is a rule, not decoration: build scenery to fit it.

## Rules that keep the feel
- Forward is -Z. Yaw comes from `G.yaw_of(dir)`.
- Delay gameplay with `G.main.after()`, not timers, so hit-stop and slow-mo apply.
- Boss attacks: `_begin()`, then `_tele()` to draw the danger zone, then `_at()` for the hit. `_at` is cancelled by a counter or stagger.
- A new way through danger (the gap in a beat) is lamp yellow on the ground.
- A skill's numbers go in `Hero.SK`, not in its code: the tooltip reads them from there.
- A second press is `_offer(key, free, act)`. Timed ones have `at` and `tol` in `SK`, and the HUD draws the two rings by itself.
- Every boss hit must be telegraphed. Counterable attacks call `_open_counter(1.0)`: one second of blue, frontal only (`Foe.is_frontal`).
- GDScript works out the arguments of a call before the object it is called on: in `k.mat(c).poly(.., k.col)`, `k.col` is still the old colour.
- Do not switch `msaa_2d` on the main window while the game runs: it breaks rendering. `Form` has a `SubViewport` for that.
- `:=` fails on values read from `G.*` or untyped variables. Write the type.
- Target hardware is integrated graphics at 60 FPS.
