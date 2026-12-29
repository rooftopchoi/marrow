# Marrow

Action RPG drawn like a storybook for bad children: flat colour, thick ink, and a dark that only lamps push back.
A god died on top of the town. The town moved in. You dig graves, and this one is for a god.

![The title](docs/title.jpg)

**The trailer** (35 seconds, with sound). Click the picture to download it (9 MB), then open the file:

[![Download the trailer](docs/trailer.jpg)](https://github.com/rooftopchoi/marrow/raw/main/docs/trailer.mp4)

## Play it now, in your browser
### [rooftopchoi.github.io/marrow](https://rooftopchoi.github.io/marrow/)
Nothing to download. You need a computer with a mouse and a keyboard, and a new Chrome or Edge.
The first start loads 40 MB and can stand still for up to half a minute after that. Your progress is kept in that browser.
The version below, on your own computer, looks a little sharper and starts faster.

## Download and play
It is free, and nothing gets installed. You need a Windows PC, a mouse and a keyboard.

1. **Get Godot 4.7.2**, the free program that runs the game: [download for Windows](https://downloads.godotengine.org/?version=4.7.2&flavor=stable&slug=win64.exe.zip&platform=windows.64).
   Right click the file in Downloads, choose *Extract All*, and leave it in Downloads.
2. **Get Marrow**: [download the game](https://github.com/rooftopchoi/marrow/archive/refs/heads/main.zip), or press the green *Code* button on this page and then *Download ZIP*.
   Right click it and choose *Extract All* as well.
3. **Open the folder** `marrow-main` and double-click **`Play Marrow.cmd`**. The first start takes a few seconds longer.

Then click ENTER GAME. The game teaches you everything it needs in the first few minutes.

| If this happens | Do this |
|---|---|
| "Windows protected your PC" | Click *More info*, then *Run anyway*. Windows says this about files it has not seen often |
| "Marrow needs Godot 4.7.2" | Step 1 is missing, or Godot was put somewhere else. Move its folder into `marrow-main` or Downloads |
| It runs slowly | Close other games and browser tabs. F11 switches between a window and the full screen |
| You want a newer version | Download the game again and replace the folder. Your progress is kept somewhere else and stays |
| You want to get rid of it | Delete both folders. Your progress is in `%APPDATA%\Godot\app_userdata\Marrow` |

**Mac or Linux:** nobody has tried it there yet, but it should work. Get Godot 4.7.2 from [its download page](https://godotengine.org/download/archive/4.7.2-stable/), open it, click *Import*, choose `project.godot` in the game's folder, and press F5.

## What it looks like
![The gravedigger](docs/digger.jpg)
![A fight in Molar Square](docs/fight.jpg)
![The Left Hand](docs/boss.jpg)
![The Heart](docs/heart.jpg)
![The lesson](docs/lesson.jpg)

## Controls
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
| G | Open the chest, or go for the nearest thing on the floor |
| I | Skill tree |
| H | The Form: a better hammer. Once he has been paid |
| Esc / M / F11 | Pause / mute / fullscreen |

That is how it starts out. All of it except Esc can be changed under KEYS, on the title or the pause screen: click a line, then press a key or a mouse button.
A key that is taken is traded, so putting the Q skill on W puts the W skill on Q, and the two change places on the bar.
In the middle of a game, hold the left button on an icon of the bar and drag it onto another one: the two trade keys, and the fight goes on. That works for the skills, the dash and the bottles.
The choice is kept in `keys.json`, next to the save.

Rest the pointer on a skill, the dash or a bottle to read what it does: damage with the hammer as it is now, range, distance, cooldown, and on E how a counter works.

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

![Open Wide](docs/tree.jpg)

It is a mouth. Each corner of it is one row of teeth: damage, use, defence and survival, and the back ones have to wait for the ones in front.
Left click fills a tooth with gold, right click pulls the filling again. Points can be moved at any time. What you have filled is listed in the tooltip of the skill and kept in `tree.json`, next to the save.

## The chest and The Form
A boss leaves a chest. Click it or press G. It pays gold, Grave Salt and Tooth Dust, more of it at higher mythic levels. The first three chests of a day also hold The Day's Wage. All of that is picked up by walking over it. What you leave behind comes along anyway.

![The Form](docs/form.jpg)

Press H, or the button above the skill tree: Form 9, request for a better hammer. Enclose a Grave Salt, tick Tooth Dust if you want better odds, add a Wage if you have something to lose, and sign. The Left Hand taps a nail three times and stamps it.

| To | +1 | +2 | +3 | +4 | +5 | +6 | +7 | +8 | +9 | +10 |
|---|---|---|---|---|---|---|---|---|---|---|
| Grave Salt alone | 100% | 80% | 65% | 50% | 40% | 33% | 27% | 17% | 10% | 7% |
| with Tooth Dust | 100% | 100% | 98% | 75% | 60% | 50% | 40% | 25% | 15% | 10% |
| Extra attack | +6% | +12% | +20% | +30% | +45% | +60% | +80% | +100% | +125% | +150% |

Up to +3 a refusal costs only what you enclosed. From +4 on it also puts the hammer back to +3, unless a Wage was in. It never breaks.

![What the hammer turns into](docs/hammers.jpg)

Every plus is a notch in the handle. At +3 the hammer grows teeth, at +5 it runs hot, at +7 both axe heads split into jaws that snap shut on the third blow, at +9 it has ribs and candles, and at +10 it can see.

## Hollow Tooth, the town
![The town](docs/town.jpg)

Behind the Left Hand lies a town with its lights on. Nothing gets in. You arrive whole, with three full bottles, and from then on ENTER GAME starts here. FROM THE BEGINNING on the title plays the story and the lesson again.

Click MOTHER GUMS to shop. She has two things, 40 gold each. They work on your next way down, one of each, and are used up with it whether you win or fall:

![The shop](docs/shop.jpg)

| | |
|---|---|
| Wishbone | +5% luck. Luck is the chance of each thing in a chest to come twice: 10% becomes 15% |
| Knee Grease | The dash comes back 5% sooner |

## Mythic levels
![How deep?](docs/delve.jpg)

The big tooth in the middle is the way down to the Heart. Before you go you choose how hard it should be. Everybody begins at Mythic 0.

| Mythic | Their health | Their damage | Gold | Grave Salt and Tooth Dust, each |
|---|---|---|---|---|
| 0 | as ever | as ever | 40 to 64 | 1 |
| 1 | +15% | +8% | 56 to 88 | 1 to 2 |
| 3 | +52% | +26% | 84 to 132 | 2 to 3 |
| 5 | +101% | +47% | 112 to 176 | 3 |
| 10 | +305% | +116% | 180 to 288 | 5 |

Beat your highest level, and its chest holds a **Mythic Stone** with the number of the next one. It opens that level, never wears out and is yours for good.
Fall, and the chest stays down there. You wake up in town with everything you already had.

## Two levels
| Level | Rooms | Boss |
|---|---|---|
| 1 | Rib Street, Molar Square, the Jaw | The Left Hand |
| 2 | The Gullet, the Fourth Chamber | The Heart |

The Heart cannot move, so its fight is about where you stand:
- Four arteries soak up most of what you do to it. Cut all four and it stops for six seconds.
- Its beats run out over the floor as rings with one gap. Before one leaves, the floor turns red wherever it will hit, and stays red for nearly two seconds. Walk to where it is not red, or dash through the ring. There is never more than one at a time.
- Its clots crawl home to heal it. Do not let them.
- It coughs blue. Counter that and an artery tears out.
- At 60% and 25% it races: three beats in a row, and the gap moves.

When a boss falls and its chest is open, a light shows the way on. Walk into it: both lead to town.
`godot --path . -- --room=3 --mythic=2` starts the second level directly, at Mythic 2 (rooms count from 0, and 5 is the town).

## For the curious

You carry the only light. Street lamps catch as you come near and stay lit, so the town uncovers itself where you have been.

**There are no items except for enchanting.** Gold, Grave Salt, Tooth Dust and The Day's Wage are all a dungeon drops, as decided in `docs/gameDirection.md`. No gear, no bag, no forge.
The old gear is put away, not deleted: `godot --path . -- --items` still starts the game with it, for development, and keeps its own save (`save.json`).
Gold, materials and the plus of the hammer are kept in `purse.json`, in the game's user folder (`%APPDATA%/Godot/app_userdata/Marrow` on Windows), separate from Guttersaint's.
A save that cannot be read is kept as `<name>.broken-<time>`, and a new one is started.

What a chest pays is `payout` in `scripts/items.gd`, with its numbers and those of the mythic levels under `mythic` in `data/items.json`. The odds of The Form are under `enchant` in `data/items.json`, next to the gear that is put away. `docs/loot.md` explains both.

Every asset is generated in code at startup: models, textures, lettering, effects, sound and music.
There are no imported art or audio files.
Built with Godot 4.7.2 on the bones of an earlier game, Guttersaint. To work on it, open the folder in Godot, or run `godot --path .` after importing it once; `CLAUDE.md` has the map of the code and the tests.
