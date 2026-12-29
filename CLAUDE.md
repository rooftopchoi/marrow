# Marrow: notes for agents

Godot 4.7.2, GDScript only. `main.tscn` is a stub; everything is built from `scripts/main.gd`.
The rules, numbers and ids came from Guttersaint. Marrow's own: mouse-only movement, keys the player can change, three separate bottles, the leap that is held and let go (`SK.F`), the opening and the lesson, the hammer, the skill tree, the second level with its boss, and enchanting to +10 on THE FORM with the hammer that grows a mouth (The Bite).
There are no items in the game except for enchanting: a dungeon drops gold, Grave Salt and Tooth Dust, and nothing else (`docs/gameDirection.md`, Decided 4). The Heart adds a Mythic Stone, which is a number in the save (`Bag.stone`), not a thing to own.
The way through it: story, lesson, level 1 (Left Hand), then the town. From there down to level 2 (Heart) at a mythic level, and back to town with the chest or without. With `--items` there is no town and no mythic level: rooms 0 to 4 in a circle, a depth deeper each time. Gear is put away, not deleted: `G.gear` is false unless the game starts with `--items` (or a test that needs it). Keep it working, but show nothing of it: no pieces, bag, forge or depth.
What the chest pays is `Items.payout`, plus THE DAY'S WAGE in the first three chests of a day (`Bag._day_wage`), and it is spent on THE FORM. That state is in `user://purse.json`; with `--items` it is `save.json`.

## Setup in a new worktree or clone
`.godot/` is not committed, so class names do not resolve until you import once:

    export GODOT="/path/to/Godot_v4.7.2-stable_win64_console.exe"   # default: ~/Downloads/Godot_v4.7.2-stable_win64.exe/
    "$GODOT" --headless --path . --import

## Check your work
    bash tools/check.sh                                                       # ~3 s, compile errors. Run after every edit
    bash tools/run.sh 25 --headless --fixed-fps 60 -- --bot --room=2 --mech   # counter and dash rules, must all PASS
    bash tools/run.sh 50 --headless --fixed-fps 60 -- --bot --room=0 --rules  # item rules
    bash tools/run.sh 40 --headless --fixed-fps 60 -- --bot --room=1 --ui     # character panel
    bash tools/run.sh 55 --headless --fixed-fps 60 -- --bot --room=1 --form --secs=150   # THE FORM: real clicks, every outcome
    bash tools/run.sh 55 --headless --fixed-fps 60 -- --bot --room=1 --mouse --secs=150   # real clicks and keys, tooltips against measured damage, the leap, the key screen, title to first wave. Too long for one go: see --only
    bash tools/run.sh 55 --headless --fixed-fps 60 -- --bot --room=4 --heart --secs=200   # rules of the Heart, exits, falling
    bash tools/run.sh 55 --headless --fixed-fps 60 -- --bot --room=5 --town --secs=300   # town, shop, mythic levels, stone, falling. Parts for --only: shopping, asking, winning, falling, beginning
    bash tools/run.sh 40 --headless --script res://tools/test_gear.gd         # bag, chest, forge, what a mythic level pays
    node data/check.mjs                                                       # items.json
    bash tools/run.sh 45 --headless --fixed-fps 30 -- --bot --room=2 --secs=170   # balance run of one room
    bash tools/run.sh 25 --fixed-fps 60 -- --bot --room=1 --stage=crowd,boss --tag=a  # the same frames every run, into shots/
    bash tools/run.sh 15 -- --bot --title --tag=a                             # or --dead, --pause, --keys; with --fixed-fps 60 also --tale, --lesson

    node tools/web.mjs --serve                                                # the browser version, into build/web, then http://localhost:8060
    bash tools/pages.sh                                                       # builds it and puts it online (branch gh-pages). Only when asked to

The headless ones can run side by side. First argument of `run.sh` is a hard timeout in seconds. `--mouse --only=skills,leaping` runs parts of that test; the parts are walking, bottles, tips, skills, leaping, keys, dragging, tree, chest, entering, learning, and they can run at the same time. `walking` takes nearly a minute by itself.
Rooms: 0 Rib Street, 1 Molar Square, 2 the Jaw (boss), 3 the Gullet, 4 the Fourth Chamber (boss), 5 Hollow Tooth (the town). `--mythic=3` sets the level for rooms 3 and 4. `-- --room=N` without `--bot` starts a real game there, without the opening. `--stage=F,tips` shows the leap and the tooltips, `run` the run, `cut` Q, `dash` the dash, `drag` an icon moved along the bar, `tree` the skill tree, `loot` the chest, `form` and `form2` THE FORM with every outcome, `arms` the six looks of the hammer, `digger` the hero from all sides. With `--room=5`: `town`, `shop`, `delve` (the way down) and `stone` (the chest of the Heart, the title for whoever has been to town). `--lesson` plays the first half of the lesson, `--lesson --second` the rest and the way in. `--plus=7` carries a +7 in any stage. `--tree=S1,Q1` starts with these upgrades. The Heart: `--room=4 --shots=1 --secs=20 --force=beat,race`. Other bot flags are listed at the top of `tools/bot.gd`.
`--panel=BAG|FORGE|DUNGEON` needs `--room=1` or more. Always look at screenshots for visual changes. Headless runs do not draw.

## Map
| File | Owns |
|---|---|
| `scripts/pal.gd` | Every colour in the world, by what it means |
| `scripts/main.gd` | State machine, `ROOMS`, `LEVELS`, `BOSS`, `CAST`, waves, input (`_act`, `order`, `_held`, `swing`), hit-stop, slow-mo, camera |
| `scripts/hero.gd` | Hero stats, `SK` (every number of every skill), the leap (`_leap`, `_dig`, `let_go`, `ripe`, `_quake`), bottles, dash charges, the ends of the scarf |
| `scripts/keys.gd`, `binds.gd` | Which key does what, kept in `user://keys.json` / the screen where the player changes it |
| `scripts/lift.gd` | Dragging an icon of the bar onto another one, in the middle of a game: the two trade keys |
| `scripts/tale.gd`, `lesson.gd` | The opening, shot by shot / the lesson: `STEPS`, one card each, on the dummy in the yard |
| `scripts/dummy.gd`, `post_rig.gd` | The training dummy, a foe that only strikes when the lesson asks / its skeleton |
| `scripts/bones.gd`, `teeth.gd` | Rules of the skill tree: sixteen upgrades, ten points, `tree.json` / its screen, OPEN WIDE: a mouth with one row of teeth for damage, use, defence and survival, and gold fillings |
| `scripts/foe.gd` | Enemy and boss AI, telegraphs, stagger, counter, damage formula, clots. Hooks for a boss of its own: `settle`, `soak`, `_milestones`, `_brain` |
| `scripts/heart.gd` | THE HEART: arteries, beats, jets, cough, clots |
| `scripts/rig.gd` | Shared skeleton, `POSES` and `CLIPS`, size of each model |
| `scripts/hand_rig.gd` | Skeleton of the Left Hand: the same pose names, played by five fingers. `Art.rig(kind)` picks the right one |
| `scripts/lump_rig.gd` | Skeleton of things without bones: heart, arteries, clots. Parts that swell one after the other |
| `scripts/art.gd` | Character and object models, shared materials |
| `scripts/room.gd` | The places, the title scene, the lamps (`_light`, `flash`, `vigils`, `hush`), `SOLIDS` |
| `scripts/fx.gd` | Particles, slashes, ground marks |
| `scripts/nums.gd` | Damage numbers |
| `scripts/hud.gd`, `altar.gd` | HUD, title, pause, the bar of the leap / health, skills, dashes and flasks |
| `scripts/tip.gd` | Tooltips over the skills, the dash and the bottles. Holds words, never numbers |
| `scripts/look.gd`, `plate.gd` | Character panel and loot labels: colours, plates, icons, bars |
| `scripts/ink.gd`, `px.gd` | Lettering, drawn in code / text styles |
| `scripts/items.gd`, `bag.gd`, `chest.gd`, `drop.gd`, `panel.gd`, `spoils.gd` | Loot, crafting and their screens. Gold is defined in `items.gd`, not in the item file |
| `scripts/town.gd` | The people and doors of the town: what is clicked, where he stands for it, who says what. The scenery is `Room._town()` |
| `scripts/board.gd`, `shop.gd`, `delve.gd` | A sheet that stands in front of a game that stands still / MOTHER GUMS, who sells every `tonic` of the item file / the choice of the mythic level. Rules in `Bag.buy`, `dive`, `surface`, `pay`, numbers in `tables.mythic` |
| `scripts/form.gd` | THE FORM, the enchanting screen: phases, clicks, the show. Odds in `tables.enchant` of the item file, rules in `Bag.enchant()`. Before the stamp comes down nothing may tell the result: ask `Form.told()` |
| `scripts/form_art.gd` | Its pictures: paper, hammer, the Hand. The hammer is the same weapon as `Art.hammer()`: change both |
| `scripts/quill.gd` | Flat inked 2D drawing, recorded once and replayed as a mesh |
| `scripts/kit.gd` | Mesh builder |
| `scripts/sfx.gd` | Synthesised sound and music |
| `web/shell.html`, `tools/web.mjs` | The page round the browser version: loading picture, size of the picture, shaders it skips / the build |
| `shaders/lamp.gdshaderinc` | Ink colour, shadow colour, lamps, hatching, cracks: include it in every world shader |
| `shaders/icons.gdshaderinc` | The icons of the skills, the dash and the bottles, for the bar and for the one being dragged |

## Rules that keep the look
- Flat colour, one hard shadow step, thick ink on every edge. No glow, no gradients, no fading: things are bitten, splintered or scratched out.
- Scenery is ink black where no lamp reaches, and the edge of the light is hatched. Figures (`Art.toon`) are always lit, so a threat is never hidden by the dark.
- `Room._process` hands up to 16 lamps (x, y, z, reach) to `Art.scene`, `Art.ground` and `Art.pen` every frame. The hero's lantern comes first; street lamps wake within `Room.NEAR` metres and stay lit. Everything shines `Room.SEE` times as far as it was built with, because the player found the dark too tight; the title and the opening do not (`see`), and LIGHTS OUT is as dark as it was. Blows are short lamps too: `G.fx.light()`.
- Quiet ground: in a fight the ground and scenery are greyer and darker than the figures, who get a cream rim, and he stands in a small circle of light (`quiet` in the floor and toon shaders, `Room.still`). Not on the title, in the opening or in town. Whatever is new on the ground has to stay quieter than a figure.
- At most `Nums.MOST` damage numbers at a time, the big ones first. Health bars only over big foes. Bodies are gone in under a second, blood dries nearly black (`Pal.DRY`).
- Red with white teeth is always danger. Strong blue is always "counter now". Neither is used for anything else in the world.
- The digger's blows are cream with lamp yellow inside and ink round them.
- Blood is flat dark red ink on the ground. No gore on bodies.
- Colours are written as they look on screen (`Pal`, `COLOR.rgb`); shaders turn them linear with `lin()`.
- Mesh vertex channels: COLOR.rgb flat colour, COLOR.a = 1 ignores light. The one real light only casts shadows. Use `Art.toon` for figures and `Art.scene` for scenery.
- The pen belongs to figures and houses. The lines between paving stones are `JOINT` in `floor.gdshader`: thinner and paler than ink, because the player found full ink too busy and very faint lines too quiet.
- Hatching is measured in metres along the screen, so it stays still while the camera moves.
- `Room.SOLIDS` is where nobody can walk. It is a rule, not decoration: build scenery to fit it.

## Rules that keep the feel
- Forward is -Z. Yaw comes from `G.yaw_of(dir)`.
- The hammer has an axe head on each side, across the handle along its local X, at every plus. From +7 each of them is a jaw, and the third blow of the combo shuts them (`Hero._snap`). A pose that brings it down needs `w` rolled by 90 degrees, or it lands on its flat.
- Aim with `G.main.pointer()`, never the mouse itself: bots and tests put their own pointer there.
- Delay gameplay with `G.main.after()`, not timers, so hit-stop and slow-mo apply.
- Boss attacks: `_begin()`, then `_tele()` to draw the danger zone, then `_at()` for the hit. `_at` is cancelled by a counter or stagger.
- The gap in a beat of the Heart is only a gap. No arrows and no lines that say where to go: the player asked for them to be taken out. What is dangerous is shown instead: the whole floor except the gap turns one flat dark red (`Fx.flood`), holds still for `WARN` seconds, and the ring wipes it away. No flashing, no stripes over the whole room, never a second warning or ring before the first is gone: the player found all of that unclear.
- A right click always gets him out of swinging, also with the left button still down (`Main.order`, `waits`, `Hero.tail`). It never picks the next foe by accident.
- A dash protects for `DASH.safe` seconds against everything, also LIGHTS OUT and THE GRIP; the protection of a skill does not hold against those two. While it lasts he is pale (`_untouched`).
- A skill's numbers go in `Hero.SK`, not in its code: the tooltip reads them from there.
- No skill is pressed twice. The one timed skill is F: `at`, `tol` and `full` in `SK.F` drive the rules, the bar and the tooltip.
- A skill goes by the letter it started on (`"Q"`, `"F"`), which is not the key it is on. Never compare keycodes or write a key's name into a text: `Keys.act(ev)`, `Keys.down(a)`, `Keys.called(a)`, `Keys.short(a)`. Plates are in the order of `Keys.row`.
- THE GRIP starts with its bar at 0.30. Taking stagger away from the hero, or giving him more, moves how often it can be broken: measure it with a dozen runs of room 2.
- Every boss hit must be telegraphed. Counterable attacks call `_open_counter(1.0)`: one second of blue, frontal only (`Foe.is_frontal`).
- GDScript works out the arguments of a call before the object it is called on: in `k.mat(c).poly(.., k.col)`, `k.col` is still the old colour.
- Do not switch `msaa_2d` on the main window while the game runs: it breaks rendering. `Form` has a `SubViewport` for that.
- `:=` fails on values read from `G.*` or untyped variables. Write the type.
- Target hardware is integrated graphics at 60 FPS.

## The browser version
It runs on the Compatibility renderer, which works differently from the desktop one. Look at both after a change to a shader or material.
- Every world shader hands its colours over with `scr()`, its lamps with `lamp()`, and depth with `ndc()` (`lamp.gdshaderinc`).
- No `instance uniform`: a browser has room for 256 in the whole scene, and figures turn black. A figure has its own paint (`Rig.param`), an effect its own material (`Fx.paint`, `Fx.put`).
- A shader is translated when it is first drawn, and the game stands still for up to a second. New fight shaders go into `Fx.warm()`, which draws them all behind the loading picture.
- No OmniLight3D, SpotLight3D or lightmap: `web/shell.html` blanks the shader versions made for them, which saves eleven seconds at the start.
- The page keeps the canvas at 720 lines and stretches it (`marrow_lines`). The engine's own 3D scaling halves the frames there.
- No threads and no `JavaScriptBridge.eval`: the page may forbid it.
