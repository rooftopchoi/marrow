# Loot

**Gear is switched off for now.** `G.gear` is false, so none of this shows in the game until it is started with `-- --items`. The rules below are what comes back then.
The chest is there without gear as well, but it pays gold, Grave Salt and Tooth Dust, and the hammer gets better through The Form. The README has those rules and odds; the numbers are in `scripts/items.gd` (`FORM`, `DUST`, `FALL`, `wages`).

Names in this text are Guttersaint's. Here every item has a name of its own, but the ids, numbers, recipes and odds are the same.

Marrow has a second level, and its boss leaves a chest too. "Dungeon" below means one level: one boss, one chest, one set of deeds. A depth is two of them, and only the second boss opens the next depth.

The list is in `data/items.json`. `node data/check.mjs` checks it and prints the drop and enchant numbers below.

**The loop:** kill the Sexton, open one chest, wear or salvage what it holds, forge or enchant, go one depth deeper. There is never a choice of rewards. You steer the loot by how you fight.

## The chest
- 2 or 3 pieces of gear, each for a different slot: common 40%, rare 38%, epic 18%, legendary 4%.
- Always iron and tallow, usually a few other materials.
- An enchant stone in half of all chests. A chest without one guarantees one in the next.
- One chase item if you did a deed (below).

**Shallow chests:** you may start at any depth you have reached. A chest pays in full at your deepest unlocked depth and the one before it. Anywhere easier it holds one piece of gear and nothing else, and does not count towards the guaranteed stone. Without this, racing through depth 1 would be the best way to play: in depth 5 gear it takes the bot about 46 seconds instead of 88 and meets three deeds without trying. With it, easy dungeons give less of every material per minute, even at the bot's fastest time.

## Crafting
Five slots: blade, helm, armour, gauntlets, boots. Three actions: salvage, forge, raise level. The 15 materials answer three questions, so every recipe reads as "epic + boots + back attack":

| Question | Materials |
|---|---|
| How good? | iron, tallow, ash, halo shard (common to legendary) |
| Which slot? | one per slot |
| Which style? | back attack, crit, stagger, speed, survival, wrath |

Salvage returns the first two kinds. Style materials come only from chests. Commons cannot be forged. A legendary also needs its own chase item. Saving for one piece while buying 2 epic blade levels per dungeon takes about 3 dungeons for a rare, 4 for an epic and 6 for a legendary.

## Enchanting (blades only)
One stone is one try. A failure uses the stone and adds 15 points to the next try. It never lowers or breaks the blade, whichever stone is used.

| | +1 | +2 | +3 | +4 | +5 |
|---|---|---|---|---|---|
| Success | 100% | 100% | 75% | 55% | 40% |
| Extra attack on the blade, in total | +6% | +12% | +20% | +30% | +45% |

| Dungeons to reach, same blade throughout | +3 | +5 |
|---|---|---|
| Basic stone only | 4.9 | 10.3 |
| With the three better stones | 4.6 (9 in 10 players by 6) | 8.9 (9 in 10 by 12) |

The Hangman's Knot (20% per chest) moves the enchant to another blade. The old blade stays in the bag at +0. In simulation, players who swap blades freely average +2.1 after 16 dungeons without it and +3.9 with it.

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
