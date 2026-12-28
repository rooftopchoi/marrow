# Loot

**Gear is switched off for now.** `G.gear` is false, so none of this shows in the game until it is started with `-- --items`. The rules below are what comes back then.
The chest is there without gear as well, but it pays gold, Grave Salt, Tooth Dust and The Day's Wage (`Items.payout`, `Bag.pay`), more of it the higher the mythic level (`tables.mythic`), and the Heart adds a Mythic Stone at the highest level you may enter. The hammer gets better through The Form. The two things the shop sells are in the item file too, as kind `tonic`. "Enchanting" below holds with and without gear.

Names in this text are Guttersaint's. Here every item has a name of its own, but the ids, numbers, recipes and odds are the same.

Marrow has a second level, and its boss leaves a chest too. "Dungeon" below means one level: one boss, one chest, one set of deeds. A depth is two of them, and only the second boss opens the next depth.

The list is in `data/items.json`. `node data/check.mjs` checks it and prints the drop and enchant numbers below.

**The loop:** kill the Sexton, open one chest, wear or salvage what it holds, forge or enchant, go one depth deeper. There is never a choice of rewards. You steer the loot by how you fight.

## The chest
- 2 or 3 pieces of gear, each for a different slot: common 40%, rare 38%, epic 18%, legendary 4%.
- Always iron and tallow, usually a few other materials.
- Always grave salt and tooth dust for enchanting. The first 3 full chests of a day also hold THE DAY'S WAGE.
- One chase item if you did a deed (below).

**Shallow chests:** you may start at any depth you have reached. A chest pays in full at your deepest unlocked depth and the one before it. Anywhere easier it holds one piece of gear and nothing else, and does not use up one of the three wages. Without this, racing through depth 1 would be the best way to play: in depth 5 gear it takes the bot about 46 seconds instead of 88 and meets three deeds without trying. With it, easy dungeons give less of every material per minute, even at the bot's fastest time.

## Crafting
Five slots: blade, helm, armour, gauntlets, boots. Three actions: salvage, forge, raise level. The 15 materials answer three questions, so every recipe reads as "epic + boots + back attack":

| Question | Materials |
|---|---|
| How good? | iron, tallow, ash, halo shard (common to legendary) |
| Which slot? | one per slot |
| Which style? | back attack, crit, stagger, speed, survival, wrath |

Salvage returns the first two kinds. Style materials come only from chests. Commons cannot be forged. A legendary also needs its own chase item. Saving for one piece while buying 2 epic blade levels per dungeon takes about 3 dungeons for a rare, 4 for an epic and 6 for a legendary.

## Enchanting (hammers only)
Press H, or the button above the skill tree. With gear on, pick a hammer in the character panel and press ENCHANT. Both open Form 9 (`scripts/form.gd`), the only place where a plus is made. The numbers are in `tables.enchant` in `data/items.json`, the rules in `Bag.enchant()`. The result is decided and saved the moment the form is signed, so closing the game during the show changes nothing.

| Goes in | What it does | Comes from |
|---|---|---|
| GRAVE SALT | One try. Always needed | Every full chest, more when deeper |
| TOOTH DUST | Better odds. Optional | Every full chest, more when deeper |
| THE DAY'S WAGE | If the try fails, the hammer keeps its plus. Used up either way. Optional | The first 3 full chests of a day |

| Try for | +1 | +2 | +3 | +4 | +5 | +6 | +7 | +8 | +9 | +10 |
|---|---|---|---|---|---|---|---|---|---|---|
| Salt alone | 100% | 80% | 65% | 50% | 40% | 33% | 27% | 17% | 10% | 7% |
| With dust | 100% | 100% | 98% | 75% | 60% | 50% | 40% | 25% | 15% | 10% |
| Extra attack on the hammer, in total | +6% | +12% | +20% | +30% | +45% | +60% | +80% | +100% | +125% | +150% |

Up to +3 a failed try costs only the materials. Above that, a failed try without a wage drops the hammer to +3. It never breaks. The attack from +6 up is a first guess.

| Average tries, dust every time | +5 | +7 | +9 | +10 |
|---|---|---|---|---|
| With a wage whenever it helps | 6 | 10.5 (6 wages) | 21 (17 wages) | 31 (27 wages, about 9 days) |
| Without any wage | 7 | 29 | hopeless | hopeless |

The Shroud Knot (20% per chest) moves the enchant to another hammer. The old one stays in the bag at +0.

Three older stones (WEEPING STONE, GOLD TOOTH, PROMISE) are marked `"away": true` in the file and are not loaded.

## Deeds
Each chase item has one deed and forges one legendary. The chest gives one chase item for the deeds done in that dungeon, chosen at random, with items you lack first. If you did only one deed, you get its item. With no deed, each chase item still has a 3% chance. Deeds are listed in the character panel, never during a fight.

| Deed, counted per dungeon | Forges | Met by the bot |
|---|---|---|
| Counter 3 times | The Hand That Said No | 3 of 31 wins |
| Stagger the boss 3 times | Kneel | 16 of 31 |
| Deal 35% of your damage from behind | The Shadow's Debt | 2 of 31 |
| Be hit 7 times or less | The Sexton's Own Head | 4 of 31 |
| Drink 1 flask or less | Hot Marrow | 9 of 31 |
| Finish within 120 seconds | Twin Sins | 3 of 31 |
| Kill 10 foes with Last Rites | The Long Amen | 1 of 12 |
| Dash through 4 attacks | Nine Steps Ahead | 2 of 31 |

The bot played depth 1 in starting gear and mostly was not trying for deeds, so these show a deed is possible, not how hard it feels. Stalling does not pay: no deed improves past its target, and a chest holds one deed item at most.

If you complete the deed in half your tries, its item takes about 2 dungeons, or 4 if you also complete another new deed each time.

## Depth
Enemy health should grow by 1.8 per depth, the value mech chose, because gear attack grows by the same. In simulation, players who start at their deepest depth open a new one about every 2 dungeons, and the shallow chest rule does not slow them down. The old 3.2 stalls at depth 3.

## Special rules
Nine pieces change a rule of combat, such as a third dash charge or skills that reset on a stagger. Their `rule` text is what the player reads, and one special effect in `effects` does the work. No item needs its own art: all blades share MERCY.
