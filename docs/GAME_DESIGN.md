# Embervale • Design
A scattered people carry embers from a lost capital. Every hall protects a flame. Establish a home, find safe supply lines and cut those of your rivals. A short peaceful opening should teach the same controls used in battle. Favor visible trips, legible silhouettes and orders while paused over high click rates.

## First valley
Four stewards and a Hearth Hall begin beside a ford. Spend 40 timber on a farm, then gather 20 more timber to afford a 50-timber cottage. Train with food. Aim to house six stewards and earn 20 of each good. A tap on the world should always have a predictable outcome. Drag explores the camera, sending a steward explores the land. Reveal the cost before commitment. Let players keep building after the objective.

## Current skirmish
A realm falls when its Hall reaches zero health. Losing your own Hall ends a solo match. In multiplayer, eliminated players can watch until the last Hall stands. A defeated realm in a free-for-all leaves ruins and its army disbands. Repeated realms share their bonuses but each player owns a separate army, economy, vision and colour. Each NPC and the player spend the same costs. Begin with four stewards, an explorer and five beds. Raise food first, then commit to recruitment, defenses or a level-two siege economy. The opponent can lose workers and buildings. The archer tower requires a stationed unit. Palisades block both armies. See README.md for the counter cycle, costs and controls.

## Future expansion
The [release plan](RELEASE_PLAN.md#09-strategy) expands the three realm concepts below into proposed playtests. Check the current rules and issue discussion before choosing balance values.

Every human and NPC commands an independent seat, even with duplicate realms. Win by holding the Crown for five minutes or destroying all rival Halls. Later rules can listen to the same elimination and scoring events for monument defence, territory, timed score, economy and survival.
* Hearth starts with cottage, depot, farms, militia and stakes. Each worker carries one kind per journey. Cutting trips with specialized lumber and mining stores should repay construction on distant groves.
* Hamlet adds market, archery and watch. Food spent advancing competes with replenishing losses.
* Citadel unlocks stable, siege workshop, stone curtain walls, friendly gates and smith. Spears beat riders, riders close on bows, bows punish infantry and rams punish towers. A connected wall must divert routes. Price the whole drag before building.
* Crown unlocks fortress, elite and a realm doctrine. Put gathering, building speed and sight at the archive, armour, durability, damage and speed at the smith.
* Slate Concord uses blue slate and square towers. Costly slow Wardens anchor tough masonry. Keystone reinforces adjacent walls.
* Rowan Kin use green gables. Fast timber and far-sighted Thornbows trade away armour and wall strength. Canopy paths accelerate travel near trees.
* Saffron Host use ochre pavilions. Fast farm construction and Windriders favor raids. Remounts speed reinforcement. Poor quarrying makes sieges risky.

Provide fast defaults plus per-slot civilization, colour, name, AI difficulty and random options. Expose seed, scale, archetype, abundance, terrain, start goods, age, workers, cap, speed, fog and victory. Remember choices. Warn on costly matches.


## Food rule
Only completed farms provide food. This supersedes wild gathering, hunting and fishing as sources of food. Stewards construct farms but never harvest or carry food. A farm stays productive after its builders leave. Its first 10 food arrive after 100 complete ticks in peaceful mode or 200 in conquest. The 70 opening timber covers either a cottage or a farm. A single builder needs eight game seconds on site. Each subsequent simultaneous contributor adds the reciprocal square root of their rank. Base steward training takes seven seconds. This makes farm placement the first production decision and frees builders for material runs.

## Building progression
The initially humble timber hall progresses through a belfry hall and stone keep to a realm-specific high hall. Each eight-second upgrade is paid in advance and lets the building function throughout. Multiply the current level by 60 timber, 40 stone and 25 gold for the Hall, 15 timber, 10 stone and 5 gold for a wall segment, or 25 timber, 15 stone and 10 gold for other buildings. A building can never exceed the level of the hall. Each hall level gives one tile of sight and shortens training by one second. A farm adds five food per harvest per additional level. A cottage adds two beds per additional level.

Hall 3 opens automatic material production in Build → Settlement. Each Sawmill produces 8 timber, each Stone Quarry 6 stone and each Gold Mine 4 gold per Farm interval after construction. Each upgrade adds half the original yield. A Quarry costs only timber so players who spent their stone on the Hall can recover.

The Hall offers three studies per level. Paying for one excludes its two peers for the rest of the match. Higher levels never require a previous study. The [choice table](../README.md#progress-the-settlement) lists all four tiers and the Saffron substitution.

## Recruitment
Each producer trains one recruit at a time and has a personal rally point. The Hall handles both stewards and explorers. Additional military buildings trade a larger investment for simultaneous training. Pay each cost and reserve one bed on order. Destroying the building releases its reservations and loses its paid orders. A destroyed cottage blocks new orders above capacity while existing recruits finish. The active producer shows a gold progress bar. Upgrades keep their own timer.

## Battle and recovery
An archer has 58 HP, a 5.5-cell reach and a 23-tick recovery. Arrows deal 1.5× damage to guards, 0.75× under two cells against units, and 0.32× against structures. Rider primary damage gains 40% against archers. The 120° swing can also hit the closest two visible, unshielded foes within 1.8 cells and a clear line. Secondary hits use half the realm-adjusted base, rounded to integer damage. They cannot trigger further hits or hit buildings. Guards and rams are immune to this extra hit. Guards deal double damage to riders. A screen of guards buys archers time to fire. Riders reward flanking a crowded back line.

A destroyed wall opens a breach. The posts stay on the ground until cleared or built over. Rebuild costs half the original construction and completed tier investment, rounded up separately for each resource. An available steward must reach the site. Idle workers take priority. Capacity, harvests and gate use resume only on completion. Rebuilding a staffed tower leaves it empty. Neither clearance nor rebuilding refunds lost orders. Both outcomes of conquest unlock a fully visible map for inspection.

## Crown of Embervale
This optional victory rule sits alongside Hall destruction. Each realm must decide how much of its defense to commit to a neutral siege. The central Bastion has 2,600 HP, attacks the two nearest intruders within 7.25 cells for 32 damage each every 0.9 seconds and repairs 40 HP per second after 12 seconds of peace. The Bastion ignores all Explorers, even when they stand closer than attackers. The surrounding road provides a safe route past the Bastion for armies of any faction. Rams deal 120 per strike. Only guards, archers and riders can carry the prize. The first fighter to reach it automatically heads home, losing 30% movement speed. Other realms can follow the moving marker through fog. An intercepted Crown drops where the bearer fell.

Once secured, the Crown extends Hall vision two cells. Five uninterrupted minutes there win the match. A raiding realm can steal the prize by keeping a ground fighter within 2.9 cells of the Hall for eight seconds uncontested. A defending ground fighter or a second raiding realm interrupts the theft. Theft resets the hold. A ruined Hall drops its Crown if other realms survive. No Crown objective changes the peaceful challenge.

## After dark
Every 300 game seconds include 180 seconds of day, 20 of dusk, 80 of full night and 20 of dawn. At night a first-level Hall sees six cells, a watchtower nine, a normal building three and a scout six. Rowan retains its extra unit sight. Moonwolves spawn near trees away from the starting regions in contested matches. They hunt locally, can be driven off by nearby fighters or staffed towers and disappear at dawn. No animal produces food.
