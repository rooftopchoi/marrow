# Game direction

Draft 5, 28 December 2026. **Built so far:** enchanting (part 3) up to +10 with its screen, the daily 3 wages, The Bite, the town with a shop of two things, and mythic levels for the Heart (part 1). The rest is a plan.
**Decided** is what the owner asked for. **Suggestion** is Claude's view on how to do it, and can be thrown out. Every new number is a first guess.

## The loop

Town → pick a dungeon and a depth → fight through it and this season's affinities → chest of gold and enchanting materials → back to town → make the weapon stronger, buy consumables → go deeper.

A **dungeon** is one boss, the rooms before it and one chest. There are two today:

| Dungeon | Rooms | Boss |
|---|---|---|
| The Jaw | Rib Street, Molar Square, the Jaw | The Left Hand |
| The Heart | The Gullet, the Fourth Chamber | The Heart |

## Decided

1. Harder versions of a dungeon pay more. Runs are unlimited.
2. The first **3** dungeons a day also pay a special item. The limit is per character.
3. A **season** lasts 4 weeks. Each season changes the affinities, so the dungeons play differently.
4. For now, dungeons drop only **gold** and **enchanting materials**. No gear.
5. Weapons are enchanted as in Silkroad Online: materials are combined, a try can fail, and the weapon looks better the higher its plus.
6. Consumables cost gold and work like an extra skill that any class can use.
7. Falling costs the time spent trying and the chest at the end of it. Never anything you already own.
8. Several characters and classes, later.
9. The enchanting screen is **The Form** (part 3).
10. The digger's weapon style is **The Bite** (part 3).
11. The way through the game: story, lesson, the Left Hand, then the **town**. From there you choose to go down to the Heart.
12. The difficulty is called the **mythic level** and starts at 0. The chest of your highest level holds the Mythic Stone of the next. A stone is never used up.
13. Higher levels pay more gold and materials, the first ones only a little.
14. The shop starts with two things: +5% luck, and a dash that comes back 5% sooner.

## 1. Depth, now called the mythic level

**Built** for the Heart: a step is 1.15x health and 1.08x damage, and pays +35% gold and +0.4 of each material on top of level 0. All of it is `mythic` in `data/items.json`. Affinities are not built, and the Left Hand has no levels yet.
A bot with a bare hammer beat levels 0, 2 and 4 and fell at 7, one run each.

**Suggestions**
- One number for the difficulty. Do not add a second one next to it. (Done: with `--items` it is still the old depth, without it only the mythic level.)
- Make each depth a smaller step. Today enemy health grows 1.8x per depth, so depth 10 has about 200 times the health of depth 1. A step of 1.16x turns one depth into four (1.16⁴ ≈ 1.8).
- A quick, clean finish opens up to three depths at once, so a strong character does not crawl through easy ones.

| Level | Affinities | Chest |
|---|---|---|
| 1 to 4 | none | gold, 1 Grave Salt, 1 Tooth Dust |
| 5 to 9 | the first | more gold, 2 of each |
| 10 to 14 | the first two | more gold, 3 of each |
| 15 and deeper | all three | more gold, 4 of each |

Enemies drop a little gold too, so every room pays something. Today only bosses do.

## 2. Falling

**Decided and built:** it costs the time and the chest. You wake up in town. A consumable you took along is used up.

**Suggestions:** keep the gold you picked up on the way. A fall does not count as one of the 3 daily dungeons.

## 3. Enchanting

How Silkroad does it, according to player guides (there are no official numbers): an elixir and an optional lucky powder go into each try. A failed try sends the weapon back to +0, and at higher levels it can break. Special stones protect against both. The weapon's look changes at +3, +5, +7 and +9.
Guides: [Silkroad Forums](http://www.silkroadforums.com/viewtopic.php?f=2&t=93472), [StrategyWiki](https://strategywiki.org/wiki/Silkroad_Online/Gameplay).

**Built:** the same idea with three things to combine.

| Goes in | Like Silkroad's | What it does | Comes from |
|---|---|---|---|
| GRAVE SALT | Elixir | One try. Always needed | Every chest |
| TOOTH DUST | Lucky powder | Raises the odds by about half. Optional | Every chest |
| THE DAY'S WAGE | Protection stones | If the try fails, the weapon keeps its plus. Optional | The first 3 dungeons a day |

The digger is "paid by the hole", so the town pays for three graves a day. That is the wage.

| Try for | +1 | +2 | +3 | +4 | +5 | +6 | +7 | +8 | +9 | +10 |
|---|---|---|---|---|---|---|---|---|---|---|
| Salt alone | 100% | 80% | 65% | 50% | 40% | 33% | 27% | 17% | 10% | 7% |
| With dust | 100% | 100% | 98% | 75% | 60% | 50% | 40% | 25% | 15% | 10% |

- Up to +3 a failed try costs only the materials.
- Above +3 a failed try without a wage drops the weapon to **+3**, not +0. The weapon never breaks. That keeps the fear without wiping out weeks of play.

Average number of tries to get there in simulation, using dust every time:

| | +5 | +7 | +8 | +9 | +10 |
|---|---|---|---|---|---|
| Never using a wage | 7 | 31 | 111 | about 750 | not realistic |
| The same, but falling to +0 as in Silkroad | 9 | 51 | 216 | about 1,200 | not realistic |
| A wage on every try from +4 up | 6 tries, 2 wages | 10 tries, 6 wages | 14 tries, 10 wages | 21 tries, 17 wages | 31 tries, 27 wages |

So unlimited runs can take a weapon to about +7 by gambling, and the daily item is the road to +10: about 9 days on average, and within about 14 days for 9 players in 10. A season has 84 wages, so there is room for armour or a second weapon later.

### The screen: The Form

**Decided:** of the six [playable mockups](https://claude.ai/artifact/UoogQEhpzMCceQL57k43vR), The Form was chosen, and it is in the game: press H, or the button above the skill tree. With no gear in the chest, this is where the excitement lives, so every try is a small show.

The town has paperwork for this. The screen is one sheet of paper, "Form 9: Request for a better hammer", with an ink drawing of the weapon on the left. The three materials are boxes to tick, the odds are written beside them, and the button is SIGN HERE.

| Moment | What happens | Length |
|---|---|---|
| Hand it in | The materials drop onto the drawing | 0.9 s |
| The wait | You sign. The Left Hand hovers, taps a fingernail three times and lifts its stamp | about 4.5 s, a little longer at a high plus |
| The hush | Nothing moves | 0.6 to 1 s |
| It works | GRANTED. The drawing fills with colour and climbs off the page | 2.7 s, or 4.4 s when the shape changes |
| It fails, up to +3 | REFUSED. Only the materials are gone | 2.5 s |
| It fails above +3 | REFUSED. The page tears, and the pluses are crossed out one by one down to +3 | 3 to 4 s |
| It fails, but a wage was in | REFUSED, BUT PAID. The weapon keeps its plus | 3.1 s |

A click hurries it along. Nobody should have to sit through the wait thirty times.

### What the weapon looks like

The mockups show three styles: The Bite (teeth), The Vigil (candles) and The Grasp (a giant hand). **Decided:** The Bite for the digger, described below. The other two are kept for later classes.

Marrow has a rule against glow, so it cannot copy Silkroad's glowing blades. It has to get there with shape, flat fire and sparks. In play the hammer is small on screen, so each step must change its outline, not only its colours.

| Plus | Look |
|---|---|
| +1, +2 | A notch cut in the handle for every plus, up to +10 |
| +3 | Teeth along a gilt edge, red binding |
| +5 | Black iron, flames between the teeth, a few sparks |
| +7 | Both axe heads split into jaws that snap shut on the third hit of the combo |
| +9 | Ribs grow round the handle, candles burn along the top, sparks trail behind every swing |
| +10 | An eye opens in the head and watches the nearest foe |

Later, each class needs its own set of these.

## 4. Gold

**Suggestion.** If dungeons drop no gear, gold has to buy it. Two clear ways to get stronger:
- **Gold** raises the level of your gear at the workbench. It is steady and never fails. This replaces the stronger gear that used to drop, and it has to keep up with enemy health.
- **Materials** raise the plus. That is the gamble, and the good looks.

Gold also buys consumables, so there is always something to choose between.

**Put away for now, not deleted:** gear drops, salvage, forging, the other 14 materials, the deeds and their 8 items, and the four rarer stones. The town can sell a handful of the 40 pieces for gold, so a player still has some choice of style.

## 5. Seasons and affinities

**Decided:** every 4 weeks the affinities change.

**Suggestions**
- Each season is something the dead god's body does. It has three affinities, which join at depths 5, 10 and 15.
- Each week another of the three comes first, so a season does not feel the same for four weeks.
- The computer's calendar decides the season, so it needs no server. Four seasons take 16 weeks and then come round again.
- Nothing is taken away when a season ends. It keeps your best depth of that season, and the binding on your weapon can take the season's colour.
- An affinity changes what you do, and always has an answer. More health is not an affinity.

| Season | Depth 5 | Depth 10 | Depth 15 |
|---|---|---|---|
| **THE FEVER** It is warmer than a dead thing should be | STILL BEATING | BAD BLOOD | SHORT CANDLE |
| **THE WAKE** Everyone has come to pay respects | FULL VIGIL | RELIT | CHOIR PRACTICE |
| **THE TOOTHACHE** It has had this one for a century | WISDOM TOOTH | GRINDING | DRY MOUTH |
| **THE ITCH** The hand would like to scratch | FIDGET | SCRATCH | GOOSEFLESH |

| Affinity | In the rooms | With the boss | The answer |
|---|---|---|---|
| STILL BEATING | The Heart's ring, with its yellow gap, crosses the room now and then | The same. The Heart itself beats twice from the start | Stand in the gap, or dash through |
| BAD BLOOD | A dead Molar leaves clots | Each stagger spills clots | Choose where it falls |
| SHORT CANDLE | A time limit. Every counter gives time back. Too late: less gold, but the run goes on | The same | Be quick and brave |
| FULL VIGIL | Many more Candle-Heads | A few join at half health | W and R, and Last Rites more often |
| RELIT | Candle-Heads get up once, unless a second press killed them | The boss gets up once, with a tenth of its health | Use your second presses |
| CHOIR PRACTICE | Half the Candle-Heads are Bellows Nuns | Two Nuns watch from the edge | Keep moving, get in among them |
| WISDOM TOOTH | A Molar in every wave | One joins at half health | Counter it |
| GRINDING | Rows of teeth come up through the floor, marked first | The same | Read the floor |
| DRY MOUTH | No bottle is refilled between rooms | The same | Get hit less, or shop first |
| FIDGET | A finger prods the spot where you stand, three times in a row | The same | Do not stand still |
| SCRATCH | Four claw lines rake across the room | The same | Step between the lines |
| GOOSEFLESH | Bumps rise and block the way. Hit one and it bursts, hurting foes | The same | Fight next to them |

Season one could ship alone. Its three mostly reuse what the game has. GRINDING, SCRATCH and GOOSEFLESH are new work.

## 6. The town and consumables

**Decided:** players return to town and pay gold for consumables that act like an extra skill, whatever the class.

**Built:** Hollow Tooth, with MOTHER GUMS and her Wishbone (luck) and Knee Grease (dash), 40 gold each, one of each per way down. Luck is the chance of each thing in a chest to come twice. It starts at 10%, so that 5% more means something.

**Suggestions**
- One small, safe, well-lit place: a board (dungeon, depth, this season's affinities), an apothecary, a workbench and a place to change character.
- Two consumables per run at most, on the keys 4 and 5. Without a limit, the right answer is to buy everything every time.
- They do something. "+10% attack" becomes a tax you pay before every serious run.
- The three bottles stay free, so a player with no gold can always play.

| Consumable | What it does |
|---|---|
| SALT CIRCLE | Foes cannot cross it for five seconds |
| HAND BELL | Every foe nearby comes to you, ready for a big hit |
| SPARE LANTERN | Throw it: foes turn to it instead of you for four seconds |
| BLACK TEA | Your skills are ready again at once |
| SMELLING SALTS | The next time you would fall, you stand up with a little health |

## 7. The daily 3

**Decided:** 3 a day for each character.

**Suggestions**
- Each pays one wage. It must be near your best depth, or the best plan would be three easy ones.
- Unused ones are kept for up to three days, so missing a day is not a punishment.
- A wage belongs to the character who earned it. If it could be passed on, other characters would become daily errands for the main one.
- A player can cheat by changing the computer's clock. In a single-player game that does not matter.

## 8. Classes, later

**Suggestions**
- This is the most expensive part: a model, moves, five skills, second presses, tooltips, sounds, and a weapon with every look above.
- Let the save hold several characters early. Add the second class once the loop is fun with one.
- Gear, depth and wages belong to a character. Gold and materials are shared, so a new one never starts from nothing.
- A second class should fight differently, not only look different.

## Risks

1. **Runs may feel alike.** Gear was the only thing that made two characters play differently, and it is put away for now. Affinities change every week, not every run. **Grave gifts** would fix this: after each room, pick one of three changes to a skill, and lose them when the run ends. Not decided.
2. **Two dungeons is few.** World of Warcraft has about eight a season. A third becomes important once the loop works.
3. **Chores.** Daily runs, shopping and several characters can each become homework. A run should be fun even when it pays no wage.

## Rules of today that this would change

- `docs/loot.md`: chests hold gear.
- Full chests come from your deepest depth and the one before it. With small steps that should be about the last five.
- The save holds one character, and depths in big steps. Old saves need converting.

## Order to build it

| Step | What | What it tells us |
|---|---|---|
| 1 | Pick a dungeon and depth from a plain menu, small depth steps, gold and materials in the chest, season one | Do I want one more run? |
| 2 (built) | Enchanting to +10, the new looks, the daily 3 | Do I care about my weapon? |
| 3 (begun: town, shop, mythic levels) | The town, gear levels for gold, five consumables | Is there a reason to come home? |
| 4 | Grave gifts, if we want them, and a third dungeon | Do two runs feel different? |
| 5 | Several characters, a second class, the other seasons | Is it worth starting over? |

## Open questions

1. Do we want grave gifts?
2. Weapon only at first, and armour enchanting later?

The owner left two more to Claude, so the plan goes with these until someone says otherwise: a failed try above +3 without a wage drops the weapon to +3, and gold buys and levels gear in town.
