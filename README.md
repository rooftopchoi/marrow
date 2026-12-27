# Marrow

Action RPG drawn like a storybook for bad children: flat colour, thick ink, and a dark that only lamps push back.
A god died on top of the town. The town moved in. You dig graves, and this one is for a god.
Godot 4.7.2. Built on Guttersaint: same rules, same numbers, a different world.

![The title](docs/title.jpg)
![A fight in Molar Square](docs/fight.jpg)
![The Left Hand](docs/boss.jpg)

Open the folder in Godot and press F5, run `godot --path .`, or double-click `Play Marrow.cmd`.

| Input | Action |
|---|---|
| Arrow keys / right mouse / WASD | Move. Tab switches between the three |
| A / left mouse | Three-hit combo |
| Q / W / R | Six Feet Through / Bone Orchard / Turning Soil |
| E | Lantern Out: counters anything that turns blue, only from the front |
| V | Last Rites, when wrath is full |
| Space | Dash, two charges |
| F | Drink |
| G | Walk to the nearest loot and pick it up. Clicking its label does the same |
| I or C | Character panel: gear, forge, enchanting, starting depth, deeds |
| Esc / M / F11 | Pause / mute / fullscreen |
| G on the title | Who is who |

You carry the only light. Street lamps catch as you come near and stay lit, so the town uncovers itself where you have been.
Kill the boss and open the chest. The loot falls on the floor, each piece under a label in its rarity colour.
Click what you want; materials are picked up by walking over them. Then walk into the light to go one depth deeper.
Loot left behind, or on the floor when the game closes, goes into the bag.
Gear, materials and the deepest depth are saved after every change and survive death.
The save is `save.json` in the game's user folder (`%APPDATA%/Godot/app_userdata/Marrow` on Windows), separate from Guttersaint's.
A save that cannot be read is kept as `save.json.broken-<time>`, and a new one is started.

Items, drop rates, recipes and enchant odds are all in `data/items.json`. See `docs/loot.md` for the design.

Every asset is generated in code at startup: models, textures, lettering, effects, sound and music.
There are no imported art or audio files.
