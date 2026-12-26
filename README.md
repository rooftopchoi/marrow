# Guttersaint

Grimdark pixel-art action RPG. Early proof of concept, Godot 4.7.2.
Lost Ark combat, Hades camera, Metal Slug and Streets of Rage grit.

Open the folder in Godot and press F5, or run `godot --path .`

| Input | Action |
|---|---|
| Right mouse | Move |
| Left mouse | Three-hit combo |
| Q / W / R | Gutter Reaper / Grave Riser / Engine Requiem |
| E | Saint's Rebuke: counters a blue glow, only from the front |
| V | Last Rites, when the Wrath gauge is full |
| Space | Dash, two charges |
| F | Drink a flask |
| I or C | Character panel: gear, forge, enchanting, starting depth, deeds |
| Tab | WASD movement, skills move to 1 2 3 4 |
| Esc / M / F11 | Pause / mute / fullscreen |
| G on the title | Character gallery |

Kill the boss, click the chest, wear or salvage what it holds, then walk into the light to go one depth deeper.
Gear, materials and the deepest depth are saved after every change and survive death.
The save is `save.json` in the game's user folder (`%APPDATA%/Godot/app_userdata/Guttersaint` on Windows).
A save that cannot be read is kept as `save.json.broken-<time>`, and a new one is started.

Items, drop rates, recipes and enchant odds are all in `data/items.json`. See `docs/loot.md` for the design.

Every asset is generated in code at startup: models, textures, font, effects, sound and music.
There are no imported art or audio files.
