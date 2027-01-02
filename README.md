# Embervale

[Play Embervale in your browser](https://appfr3d.github.io/embervale/) · [Build and deployment](https://github.com/appfr3d/embervale/actions/workflows/web.yml)

A mobile-first fantasy RTS built in Godot 4.7.2. Host a [multiplayer match](docs/MULTIPLAYER.md), start a solo conquest against up to four rivals, play the peaceful settlement challenge, or start **Campaign** to play The Exiles. The normal game starts at 1×. Realm, map, size, opponent and difficulty choices persist.

## Assign stewards
**Idle 2/5** means two of your five stewards are free. Tap it to cycle through them. Select a steward and choose **Gather → Timber, Stone or Gold** to work the nearest visible, reachable source and move on when it runs out. Select the steward again to see the assignment. Tap a field directly to choose where to start. When it runs out, the steward picks the matching visible, reachable field closest to your Hall, then delivers the load before heading there. If no match is visible at depletion or drop-off, the steward goes idle.

## Respond to a raid
Tap **Hall under attack** to jump home without losing your selection. The red banner and minimap ring stay visible for four game seconds after the latest hit. During a Crown theft, tap the red Crown countdown to jump to the contested door. Both warnings work with sound muted.

## Nightfall and the Crown
Every five game minutes the valley passes through daylight, dusk, night and dawn. Dusk starts at 3:00. Watchtowers retain nine cells of sight at night, compared with three for a cottage or farm. Station an archer to cover the approach. Moonwolves stalk the forest edges at night in military matches. Tap the clock for sight ranges.

Choose **Crown → Start Crown** in solo play or **Victory → Crown** when hosting a room. Your other victory route stays open. Destroy the rival Halls and you can ignore the Crown entirely.

The outer dirt road circles the Bastion beyond its firing range. Armies crossing the map prefer this route until the Bastion falls. An Explorer can scout right up to the gates safely from Bastion fire. Rival forces and moonwolves can still hurt scouts. NPCs can raid your settlement before the breach, then gather fresh troops and rams outside their own gates for a coordinated assault if you secure the Crown.

1. Tap the purple Crown banner to center the camera on the objective. Build a Forge after upgrading your Hall. Bring rams and an escort. The Bastion fires at two targets and heals if left alone.
2. Select troops and tap **Siege Crown** or the Bastion. A guard, rider or archer can pick up the exposed Crown. The bearer heads home at 70% speed. Every realm can track the marker, even in fog. Killing the bearer drops the Crown.
3. Defend your Hall for five uninterrupted game minutes. A rival fighter left unopposed within three cells can steal it in eight seconds. Keep a fighter on the ground at the door. A tower archer can fire on thieves but cannot contest the doorway from the tower.

## Play together
Tap **Multiplayer → Host**, name the room and optionally add a password. Choose two to five human players and fill any remaining seats with NPCs, up to five total. Every human chooses a realm. Players can share a realm and wear distinct colours. **Copy invite** shares a link without the password. Guests can also use **Join** and enter the room name. The host starts the game and needs to stay connected. Multiplayer is a browser beta for friends on WebRTC-capable networks. See [connections and limitations](docs/MULTIPLAYER.md).

## Create a map
Set the size and rival count, then tap **Map editor**. Paint a generated landscape or a blank map, save on the device and try **Play** for a solo Conquest test. [Cartographer’s Guild](docs/MAP_EDITOR.md) covers controls, local storage limits and the portable format.

## Set up a solo match
* Tap the map name to see four generated previews. River Valley has fords, Mirror Lakes has open banks, Wildwood has dense forests and Frontier has irregular wetlands. **Reroll** changes the seed for all four. **Random map** lets the game choose. The pause menu shows the active map and seed.
* Tap **Size** to cycle through 60×60, 80×80 and 100×100. The smaller maps keep scouting trips shorter.
* Tap the rival name to cycle between the two other realms and **Both realms**, then **Grand melee** with three or four rivals. Four or five total players require at least 80×80. NPCs use the selected difficulty and can fight each other.

## Win a conquest
Choose a realm and tap **Start conquest**. Destroy every rival Hall before losing yours. Begin with four stewards, one explorer, 70 timber and no food.

1. Select a steward, tap **Build → Settlement → Farm**, tap clear ground and confirm. Send a second steward to chop trees. Two full timber deliveries cover the difference between your starting stock and a farm plus a cottage. A finished farm yields 10 food every 10 game seconds. A cottage adds four beds.
2. Send stewards to trees, stone and gold. The small steward count under each stock total includes workers on delivery trips. Tap timber, stone or gold to cycle through assigned stewards. Hold or right-click to select all assigned to that resource without moving the camera. **Scout** selects the explorer. The minimap is a square projection of the tilted map. Search the far corner in a duel or scout east and south in a free-for-all.
3. Build a barracks for guards or a range for archers. Select the finished building to recruit. Guards counter riders, riders counter archers and archers counter guards. The Hall trains stewards and explorers in order. Every barracks, range, stable and forge trains in parallel, including two buildings of the same type. Select a building to see its current recruit and waiting count. The population display adds reserved beds to living units, so **5+2/9** means five units and two orders with two beds still available.
4. Choose **Build → Structures → Wall** and drag a line of up to 12 posts. To resume an interrupted build behind a tree, select a steward and tap the unfinished wall. Tap the trunk to chop wood. Confirm the timber total. Choose **Build → Structures → Gate** and tap a wall segment or open ground. The gate costs 28 timber. A wall dragged across a gate skips it. Doors swing for friendly traffic and enemies stay blocked even during passage. Build a watchtower for 50 timber and 25 stone. Select an archer and tap the tower to staff it. An empty tower grants vision only. Select an occupied tower to release the archer.
5. Upgrade the hall to level two to build a stable for riders or forge for rams. Rams cost 35 timber, 20 gold and 30 food. Protect them with guards. Tap **Army** to select field troops and **Advance** to engage en route. Tap the visible enemy hall to focus the assault. Hold keeps units within their attack range.
6. Choose a steward and **Build → Structures → Bridge**. Drag straight along a grid axis from open land on your side to open land across the water, or tap both banks. Keep the entire crossing in sight. Confirm the total at 12 timber per water tile. Tap the unfinished frame with a steward to resume work. Completed bridges are permanent and open to every army.

Stewards automatically defend against visible enemies up to three cells away, then resume interrupted work. They will not automatically leave through gates or strike through walls. Locked buildings show their Hall requirement. Red cost numbers mean a resource is short.

## Realms and counters
* **Slate Concord** has 30% more Hall and guard health and 20% more wall, gate and watchtower health.
* **Rowan Kin** chops faster and gains one cell of unit sight and 20% more field archer damage.
* **Saffron Host** has 25% faster explorers and riders. Its riders deal 15% more damage.

| Troop | HP | Field tactics |
| --- | ---: | --- |
| Steward | 48 | Protect the economy and fight only nearby threats automatically. |
| Explorer | 56 | Scout beyond the army. Cannot attack. |
| Guard | 115, or 150 for Slate | Deal double damage to riders and ignore collateral sword hits. |
| Archer | 58 | Put guards in front. Inside two cells, shots deal 25% less damage. |
| Rider | 145 | Spend 55 food and 20 gold to flank grouped archers. A swing can hit two additional nearby enemies in front at half base damage. |
| Ram | 210 | Absorb arrows and break structures. Immune to collateral swings. |

Five difficulties change enemy recruitment and assault timings. Both sides pay the same prices. A rival that finds your Hall can bring rams in later waves.

## After an attack
**Demolish a building** by selecting it, tapping **Demolish** and confirming. Cancel or press Escape to keep it. If a selected steward resumes work on an unfinished site, tap the site again to open its controls. Demolition clears the tile immediately, including single wall segments and gates. It cancels training and upgrades at that building without a refund. Removing a cottage costs beds but keeps everyone alive. Tower archers step outside. The Hearth Hall is protected.

Tap your ruins. **Rebuild** sends an available steward and charges half the construction and completed upgrade costs, rounded up per resource. Use **Clear** for free to leave empty ground. Destroyed production queues are lost. A ruined Hall ends the game. **View map** reveals the entire final valley after victory or defeat. Pan, zoom, navigate on the minimap, use **Fit map** to see it all again or tap **Stats** to return to the results.

## Settle the valley in peaceful mode
Choose **Skirmish**, then **Settlement** for free play.
One of four stewards is already selected. Tap **Farm**, tap clear ground near the hall, then confirm **Build**. Each farm costs 40 timber. A steward must finish it before it produces 10 food every five game seconds. You start with zero food. Only farms produce food.

Bring back 20 more timber, then spend 50 on a **Cottage** for four additional beds. Send workers to trees, grey rocks and gold seams. They carry ten goods back to the hall and repeat until the deposit is exhausted. More builders shorten construction. Tap a scaffold to help.

Tap the flagged timber hall and train two stewards for 30 food each. Deliver at least 20 each of timber, stone and gold and produce at least 20 food. The objective counts gross income, so spending is safe. Keep playing after settlement. The goal ribbon shows totals on tap.

## Controls
* Tap or click a steward, then tap a destination or resource. Right-click also orders. Double-tap for nearby units of the same type. With any recruiting building selected, tap open land to set its rally point. A blue flag marks the destination when you select that building. Tap the lower Hall entrance to select it. Tapping where its roof overlaps a rear building selects the rear building and fades the Hall.
* With soldiers selected, open **Groups → Formation** and tap a destination. Cycle **Shape** through Line, Square and Spread. **Turn** rotates the ranks. Gold cells are archers, blue cells are other troops and grey cells are provisional in fog. Tap **Move** to commit or **Cancel** to leave orders unchanged.
* Open the match menu and tap **Interface** to cycle through Compact, Standard and Large. The game remembers your preference and fits the controls around the screen edges. In shared-realm matches, seat order uses a circle, square, triangle, diamond and cross.
* On mobile, drag two fingers together diagonally across the battlefield to draw a box. The midpoint between your fingers marks its corners. Pinch or spread to zoom. For a circle, hold one finger still on open ground or troops for about half a second. Keep holding to grow the circle. Release when the gold rings and count show the squad you want.
* Both gestures prioritize soldiers over scouts and stewards. Tap **Formations** beneath **Army** to set the selected squad’s marching order, then choose **Advance** and tap a destination. Troops outside the selection keep their orders. Tap **Army** only when you want to select the whole force.
* Hold on a steward, building or resource to choose a precise target. On desktop, hold the left mouse button. Cancel or tap outside the list to dismiss it.
* Select units and tap **Queue off** to turn queuing on. Tap destinations in order, use **Advance**, target enemies, or give stewards construction, wall and gathering orders. For example, place a farm, place a cottage, then tap a tree. Each foundation takes its space and costs resources immediately. A wall line counts as one order. Gatherers finish a delivery before switching tasks.
* Each unit can have 16 waiting orders. The button shows the largest waiting count in the selection. Finished or unavailable targets are skipped. Selecting again or turning Queue off leaves the plan intact. Give a normal move order with Queue off to replace it. Hold, Stop, formations, tactics and special actions such as Siege Crown still take effect immediately. In solo play, you can plan while paused.
* Drag to pan, pinch or scroll to zoom. Tap or drag on the minimap. Use Select then drag a rectangle, or Shift-drag. Shift-click toggles selection. Open **Groups**, choose an action, then tap a slot from 1 to 9. **Assign** stores the current selection. **Recall** selects the group without moving the camera. **Center** also moves the camera to the group. **Clear** frees a slot. Keyboard equivalents are Ctrl + number, number, Shift + number and Ctrl + Shift + number, respectively.
* Arrows pan. H jumps home. I or the Idle count cycles free workers. Tap Back above Scout to return to your former army and camera. F plans a farm. B opens construction in conquest or plans a peaceful cottage. D sends cargo home. Space pauses while keeping orders open. Escape cancels placement or opens the menu. F3 shows paths, obstacles and counters.
* On touch devices leaving the game requests a pause and autosave. Use **Continue** on the opening screen to load the last autosave. The menu has three manual slots. Cycle Slot before Save or Load. A separate autosave updates every 15 game seconds on touch devices and every 60 game seconds elsewhere. Browser saves are local to the origin. New valley requires a second tap and chooses a fresh seed.

## Run on x86-64 Linux
From this directory with bash, curl, unzip, sha256sum, Python 3 and Git installed, run

```sh
scripts/setup.sh
scripts/test.sh
scripts/web.sh
scripts/serve.sh
```

Visit http://localhost:3000. Use docs/DEPLOYMENT.md for iPad access and GitHub Pages. See docs/PROGRESS.md for limits, docs/TESTING.md for evidence and docs/ROADMAP.md for the full plan.

## Progress the settlement
Tap the hall and choose Upgrade. The resource icons show the price. Level two costs 60 timber, 40 stone and 25 gold. Levels three and four cost twice and three times that amount respectively. Upgrades take eight game seconds. The hall unlocks the corresponding levels of all farms and cottages. The hall, farms and cottages each have four illustrations. Military buildings gain durability and reuse their base art. The blue-roofed hall is level four. Farm production rises by five per harvest per level. Cottage capacity rises by two beds per level. The hall sees farther and trains faster as it grows.

| Construction | Timber | Stone |
| --- | ---: | ---: |
| Farm | 40 | 0 |
| Cottage | 50 | 0 |
| Barracks or range | 60 | 0 |
| Wall per segment | 7 | 0 |
| Gate | 28 | 0 |
| Watchtower | 50 | 25 |
| Stable | 80 | 10 |
| Forge | 90 | 25 |
| Sawmill (Hall 3) | 75 | 25 |
| Stone Quarry (Hall 3) | 85 | 0 |
| Gold Mine (Hall 3) | 90 | 35 |

In free Settlement, **Build → Settlement** replaces the Farm and Cottage shortcuts at Hall 2. At Hall 3, place Sawmills, Stone Quarries and Gold Mines on clear ground. Finished buildings work automatically every five game seconds in Settlement or ten in Conquest and Crown. Sawmills produce 8 timber plus 4 per upgrade. Stone Quarries produce 6 stone plus 3 per upgrade. Gold Mines produce 4 gold plus 2 per upgrade. Each building can reach the current Hall level, up to four.

## Capture promotional footage
See [the shot-list guide](docs/CINEMA.md) for JSON camera keyframes, scripted real orders, preflight, Movie Maker and an original audio score. The settlement sample uses additional starting materials. The siege sample uses the starting bank of a normal conquest.

## Project map
Start with [game design](docs/GAME_DESIGN.md), [architecture](docs/ARCHITECTURE.md), [art direction](docs/ART_DIRECTION.md), [roadmap](docs/ROADMAP.md) and [progress](docs/PROGRESS.md).

With troops selected, open **Groups → Orders**. **Patrol** takes two map taps and loops between them. **Guard** takes one position and posts troops beside a friendly gate. **Escort** follows a visible friendly unit until it dies, garrisons or leaves sight. If you pick the Crown bearer, losing the Crown ends the escort too. Troops fight within reach without pursuing. **Retreat** ignores combat until arrival or a blocked route. **Stop** or a replacement order cancels the assignment.

Select a damaged, finished building and tap **Repair** to send an idle steward or an empty-handed gatherer. **+ Hand** adds another. The timber estimate covers current damage. Each steward spends one timber after a second on site to restore up to 20 HP. New damage can increase the total. Use **Stop** on a worker to interrupt without paying for the unfinished second. Ruins still require **Rebuild**.

Select a busy Hall or military building and open **Queue**. The panel shows how long that building needs to finish its orders, the beds reserved there and the refund for each recruit. **Cancel** immediately returns the full listed cost and frees one bed. Canceling an active recruit loses its training progress. Waiting cancellations leave the active recruit alone.

Open **Research** at the Hall. Tap any level to preview the choices. **Starting a study permanently rules out its two alternatives for that match.** You can return to an earlier level if you skipped it. Pay up front and study one at a time while training and upgrades continue.

| Hall | Choice 1 | Choice 2 | Choice 3 |
| --- | --- | --- | --- |
| 1 | Pack frames • carry 12 | Crop rotation • +3 food per harvest | Pathfinders • +2 steward sight |
| 2 | Iron hinges • gates take 2 less damage per hit | Steel picks • 0.1s faster per stone or gold | Apprentices • 25% shorter steward training, or Remounts for Saffron |
| 3 | Honed blades • Guards deal +2 to troops | Deep shafts • +2 gold per Mine | Twin saws • +4 timber per Sawmill |
| 4 | Siege heads • Rams deal +20 to buildings | Guild charter • +50% to all building yields, rounded down | Fletching • bows deal +3 to troops |

**Slate Concord** can train an Iron Warden at the Barracks after **Iron hinges**. Move beside a finished friendly palisade and choose **Hold**. A gold clasp marks the wall taking 30% less damage. Each Warden braces one neighboring segment, checking north, east, south then west. Extra Wardens cannot stack protection on that segment. Move, stop or defeat the Warden to end Keystone.

**Rowan Kin** can train a Thornbow at the Range with Hall 2 and **Pack frames**. Canopy gives 30% extra movement speed beside a living tree to the north, east, south or west. Logging the last adjacent tree ends it. Thornbows are frailer and deal less damage than Archers. They cannot staff towers. Riders can catch them in open ground.

**Saffron Host** can train Windriders at a Stable from Hall 2. Faster in the field but easier to kill than Riders, they cost 20 gold, 55 food and one bed each. Study **Remounts** at the Hall to shorten Windrider training by 25% across all Stables, including orders already in progress. Guards retain double damage against both mounted units.

With Hall 3, select a level-two wall and choose **Stone wall**. The upgrade costs 30 timber, 20 stone and 10 gold per segment. Existing gates still admit only their owner's troops. Paid rebuilding restores the stone tier after a breach.

**Learn to Play** starts **Reclaim the Ford**, one untimed mission. Establish your settlement, scout the crossing and bring gold back to the Hall. Train two Guards at the Barracks and two Archers at the Range. Defeat both defenders and destroy the enemy barracks to win. Choose Continue free play to keep your settlement or Main menu to leave. Tap **Mission** or press **M** to pause and see progress. Each `????` reveals a new objective once its prerequisite is complete. Tap **Locate** to center a target. Tap the current instruction to toggle hints. Restart or skip from the menu. Skipping keeps your settlement intact. For advanced Crown controls, choose **Skirmish → Crown → Practice**.

**Skirmish** holds the realm, map, size, rival and difficulty choices. **Continue** loads the latest autosave. Under **Settings** you can change the interface scale, mix audio and load a manual slot. Direct invitations still open the room lobby. Enter opens skirmish setup and Escape returns to the main menu.
