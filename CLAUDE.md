# Guttersaint: notes for agents

Godot 4.7.2, GDScript only. `main.tscn` is a stub; everything is built from `scripts/main.gd`.

## Setup in a new worktree or clone
`.godot/` is not committed, so class names do not resolve until you import once:

    export GODOT="/path/to/Godot_v4.7.2-stable_win64_console.exe"   # default: ~/Downloads/Godot_v4.7.2-stable_win64.exe/
    "$GODOT" --headless --path . --import

## Check your work
    bash tools/check.sh                                                    # ~3 s, compile errors. Run after every edit
    bash tools/run.sh 25 --headless --fixed-fps 60 -- --bot --room=2 --mech   # counter and dash rules, must all PASS
    bash tools/run.sh 45 --headless --fixed-fps 30 -- --bot --room=2 --secs=170   # balance run of one room
    bash tools/run.sh 26 -- --bot --room=1 --shots=1 --secs=17 --tag=m     # screenshots into shots/
    powershell -File tools/sheet.ps1 -out sheet -cols 2 -files m05,m07     # contact sheet

First argument of `run.sh` is a hard timeout in seconds. Rooms: 0 street, 1 market, 2 boss.
Other bot flags: `--gallery --gear=N --wrath --check --pick --force=bluesweep,litany,sanctuary`.
Always look at screenshots for visual changes. Headless runs do not draw.

## Map
| File | Owns |
|---|---|
| `scripts/main.gd` | State machine, `ROOMS`, `GEAR`, waves, input, hit-stop, slow-mo, camera |
| `scripts/hero.gd` | Hero stats, skills, dash charges, scarf |
| `scripts/foe.gd` | Enemy and boss AI, telegraphs, stagger, counter, damage formula |
| `scripts/rig.gd` | Shared skeleton, `POSES` and `CLIPS` |
| `scripts/art.gd` | Textures and character models |
| `scripts/room.gd` | Level kitbashing, lights |
| `scripts/fx.gd` | Particles, slashes, ground decals |
| `scripts/nums.gd` | Damage numbers |
| `scripts/hud.gd` | All UI |
| `scripts/px.gd` | Bitmap font and logo |
| `scripts/sfx.gd` | Synthesised sound and music |
| `scripts/kit.gd` | Mesh builder |
| `scripts/g.gd` | Global references and hit-shape queries |

## Rules that keep the look and feel
- Renders at 640x360. `palette.gdshader` snaps every pixel to a fixed palette. No soft gradients or smooth alpha in effects.
- Forward is -Z. Yaw comes from `G.yaw_of(dir)`.
- Mesh vertex channels: COLOR.rgb albedo, COLOR.a emission, UV.x metal.
- Delay gameplay with `G.main.after()`, not timers, so hit-stop and slow-mo apply.
- Boss attacks: `_begin()`, then `_tele()` to draw the danger zone, then `_at()` for the hit. `_at` is cancelled by a counter or stagger.
- Every boss hit must be telegraphed. Counterable attacks call `_open_counter(1.0)`: one second of blue, frontal only (`Foe.is_frontal`).
- `:=` fails on values read from `G.*` or untyped variables. Write the type.
- Target hardware is integrated graphics at 60 FPS.
