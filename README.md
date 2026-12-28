# Marrow

Action RPG drawn like a storybook for bad children: flat colour, thick ink, and a dark that only lamps push back.
A god died on top of the town. The town moved in. You dig graves, and this one is for a god.
Godot 4.7.2. Built on Guttersaint: the same bones, a different world, and one level further down.

![The title](docs/title.jpg)
![A fight in Molar Square](docs/fight.jpg)
![The Left Hand](docs/boss.jpg)
![The Heart](docs/heart.jpg)
![The lesson](docs/lesson.jpg)

Open the folder in Godot and press F5, run `godot --path .`, or double-click `Play Marrow.cmd`.

| Input | Action |
|---|---|
| Right click | Walk there. Hold to keep walking. On a foe: walk up and attack, hold to keep attacking |
| Left click | Swing where you stand: the three-hit combo |
| Q | Six Feet Away: a cut that flies 11 metres toward the pointer, through everyone. Walls stop it |
| W / R | Bone Orchard / Turning Soil, toward the pointer |
| E | Lantern Out: counters anything that turns blue, only from the front |
| F, held | Breaking Ground: leap, dig in, let go on the mark |
| V | Last Rites, when wrath is full |
| Space | Dash toward the pointer, two charges. For half a second nothing hurts you, not even LIGHTS OUT or THE GRIP |
| 1 / 2 / 3 | Drink that bottle |
| I | Skill tree |
| Esc / M / F11 | Pause / mute / fullscreen |

That is how it starts out. All of it except Esc can be changed under KEYS, on the title or the pause screen: click a line, then press a key or a mouse button.
A key that is taken is traded, so putting the Q skill on W puts the W skill on Q, and the two change places on the bar.
In the middle of a game, hold the left button on an icon of the bar and drag it onto another one: the two trade keys, and the fight goes on. That works for the skills, the dash and the bottles.
The choice is kept in `keys.json`, next to the save.

Rest the pointer on a skill, the dash or a bottle to read what it does: damage with what you are wearing, range, distance, cooldown, and on E how a counter works.

## Breaking Ground
Hold F. The digger leaps to the pointer, brings the hammer down and stays dug in while a bar fills above the skills.
Let go on the yellow mark, 1.5 seconds in, and the ground breaks in rings all round him: 10 times his attack, 6 metres out.
Too soon or too late, and the hammer just comes out. A tap is only the leap. Dug in he takes half damage, and a dash gets him away.

## The way in
ENTER GAME, a story of about 25 seconds (any key or click skips it), then a lesson you play yourself.
In a yard outside the god's teeth stands a training dummy with a bone. One card at a time asks for one thing: walk, swing, dash, dodge a blow, drink, each of the six skills, and the counter.
The dummy hits back when a card needs it to, but you cannot die there. When all is done the skull opens its mouth, and you walk in: that is Rib Street.
SKIP THE LESSON goes straight there.

## The skill tree
Ten points, sixteen upgrades: more damage, defence, health or use out of the skills he already has. Open it with I, the button at the bottom left, or the pause screen.
Left click takes an upgrade, right click gives it back. Points can be moved at any time. What you have lit is listed in the tooltip of the skill and kept in `tree.json`, next to the save.
How it looks is a first try and will change.

## Two levels
| Level | Rooms | Boss |
|---|---|---|
| 1 | Rib Street, Molar Square, the Jaw | The Left Hand |
| 2 | The Gullet, the Fourth Chamber | The Heart |

The Heart cannot move, so its fight is about where you stand:
- Four arteries soak up most of what you do to it. Cut all four and it stops for six seconds.
- Its beats run out over the floor as rings with one gap. You see the ring, gap and all, before it leaves. Stand in the gap, or dash through.
- Its clots crawl home to heal it. Do not let them.
- It coughs blue. Counter that and an artery tears out.
- At 60% and 25% it races: six beats in a row, and the gap moves.

When a boss falls a light opens. Walk into it: from the Jaw down to the Gullet, from the Fourth Chamber back to Rib Street.
Fall on the second level and you start again at the top of it, not in Rib Street.
`godot --path . -- --room=3` starts there directly (rooms count from 0).

## The rest

You carry the only light. Street lamps catch as you come near and stay lit, so the town uncovers itself where you have been.

**Items are switched off for now**: no chests, no bag, no forge, no depths. The code and an older save stay as they are; `godot --path . -- --items` brings all of it back.
With items on, a boss leaves a chest, G picks up the nearest loot, I opens the character panel, and gear, materials and the deepest depth are saved after every change.
The save is `save.json` in the game's user folder (`%APPDATA%/Godot/app_userdata/Marrow` on Windows), separate from Guttersaint's.
A save that cannot be read is kept as `save.json.broken-<time>`, and a new one is started.

Items, drop rates, recipes and enchant odds are all in `data/items.json`. See `docs/loot.md` for the design.

Every asset is generated in code at startup: models, textures, lettering, effects, sound and music.
There are no imported art or audio files.
