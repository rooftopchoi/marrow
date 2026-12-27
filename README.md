# Marrow

Action RPG drawn like a storybook for bad children: flat colour, thick ink, and a dark that only lamps push back.
A god died on top of the town. The town moved in. You dig graves, and this one is for a god.
Godot 4.7.2. Built on Guttersaint: the same bones, a different world, and one level further down.

![The title](docs/title.jpg)
![A fight in Molar Square](docs/fight.jpg)
![The Left Hand](docs/boss.jpg)
![The Heart](docs/heart.jpg)

Open the folder in Godot and press F5, run `godot --path .`, or double-click `Play Marrow.cmd`.

| Input | Action |
|---|---|
| Left click | Walk there. Hold to keep walking. On a foe: walk up and attack, hold to keep attacking |
| Right click | Swing where you stand: the three-hit combo |
| Q / W / R | Six Feet Through / Bone Orchard / Turning Soil, toward the pointer |
| E | Lantern Out: counters anything that turns blue, only from the front |
| V | Last Rites, when wrath is full |
| Space | Dash toward the pointer, two charges |
| 1 / 2 / 3 | Drink that bottle |
| G | Walk to the nearest loot and pick it up. Clicking its label does the same |
| I or C | Character panel: gear, forge, enchanting, starting depth, deeds |
| Esc / M / F11 | Pause / mute / fullscreen |
| G on the title | Who is who |

Rest the pointer on a skill, the dash or a bottle to read what it does: damage with what you are wearing, range, distance, cooldown, and on E how a counter works.

## Press it again
The four skills each have a second press. The key shows over the digger while it is on offer.

| | When | What |
|---|---|---|
| Q | Within 1.6 s | Dash back to where you began, and the furrow bursts open |
| W | While the ribs stand | They shatter. On the beat when they turn yellow: twice the damage |
| E | Once it has hit something | Hold the lamp up. After a counter: three times the damage, and they stay down longer |
| R | While turning, at the moment the two rings meet | Deeper: longer, wider, pulling them in, and headstones at the end. One try |

## Two levels
| Level | Rooms | Boss |
|---|---|---|
| 1 | Rib Street, Molar Square, the Jaw | The Left Hand |
| 2 | The Gullet, the Fourth Chamber | The Heart |

The Heart cannot move, so its fight is about where you stand:
- Four arteries soak up most of what you do to it. Cut all four and it stops for six seconds.
- Its beats run out over the floor as rings with one gap. The gap is marked in yellow before the ring leaves. Stand in it, or dash through.
- Its clots crawl home to heal it. Do not let them.
- It coughs blue. Counter that and an artery tears out.
- At 60% and 25% it races: six beats in a row, and the gap moves.

Each boss leaves a chest. Fall on the second level and you start again at the top of it, not in Rib Street.
`godot --path . -- --room=3` starts there directly (rooms count from 0).

## The rest

You carry the only light. Street lamps catch as you come near and stay lit, so the town uncovers itself where you have been.
Kill the boss and open the chest. The loot falls on the floor, each piece under a label in its rarity colour.
Click what you want; materials are picked up by walking over them. Then walk into the light: from the Jaw down to the Gullet, from the Fourth Chamber to the next depth.
Loot left behind, or on the floor when the game closes, goes into the bag.
Gear, materials and the deepest depth are saved after every change and survive death.
The save is `save.json` in the game's user folder (`%APPDATA%/Godot/app_userdata/Marrow` on Windows), separate from Guttersaint's.
A save that cannot be read is kept as `save.json.broken-<time>`, and a new one is started.

Items, drop rates, recipes and enchant odds are all in `data/items.json`. See `docs/loot.md` for the design.

Every asset is generated in code at startup: models, textures, lettering, effects, sound and music.
There are no imported art or audio files.
