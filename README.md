# Embervale

[Play Embervale in your browser](https://appfr3d.github.io/embervale/) · [Build and deployment](https://github.com/appfr3d/embervale/actions/workflows/web.yml)

A mobile-first fantasy RTS built in Godot 4.7.2. Start a conquest against one rival, play the peaceful settlement challenge, or tap **Watch Siege** for a 12× automated match. Watch runs real commands on seed 73 with the usual starting resources and never writes autosaves. The normal game starts at 1×. Realm, opponent and difficulty choices persist.

## Win a conquest
Choose a realm and tap **Start conquest**. Destroy the rival hall before losing yours. Begin with four stewards, one explorer, 70 timber and no food.

1. Select a steward, tap **Build → Farm**, tap clear ground and confirm. Use another steward to build a cottage. A finished farm yields 10 food every 10 game seconds. A cottage adds four beds.
2. Send stewards to trees, stone and gold. **Scout** selects the explorer. Cross the southern river at an open ford to find the rival. The minimap is a square projection of the tilted map. The enemy settlement is toward its lower right.
3. Build a barracks for guards or a range for archers. Select the finished building to recruit. Guards counter riders, riders counter archers and archers counter guards. All production shares one queue.
4. Choose **Wall** and drag a line of up to 12 posts. Confirm the timber total. Choose **Build → Gate** and tap a wall segment or open ground. The gate costs 20 timber. A wall dragged across a gate skips it. Doors swing for friendly traffic and enemies stay blocked even during passage. Build a watchtower for 35 timber and 15 stone. Select an archer and tap the tower to staff it. An empty tower grants vision only. Select an occupied tower to release the archer.
5. Upgrade the hall to level two to build a stable for riders or forge for rams. Rams cost 35 timber, 20 gold and 30 food. Protect them with guards. Tap **Army** to select field troops and **Advance** to engage en route. Tap the visible enemy hall to focus the assault. Hold keeps units within their attack range.

Stewards automatically defend against visible enemies up to three cells away, then resume interrupted work. They will not automatically leave through gates or strike through walls. Locked buildings show their Hall requirement. Red cost numbers mean a resource is short.

Slate Concord has durable guards and halls. Rowan Kin gathers timber quickly and has stronger archers and longer sight. Saffron Host has faster riders and explorers and stronger riders. Five difficulty settings change AI production and attack schedules, with identical starting banks.

## Settle the valley in peaceful mode
Choose **Settlement** on the setup screen.
One of four stewards is already selected. Tap **Farm**, tap clear ground near the hall, then confirm **Build**. Each farm costs 30 timber. A steward must finish it before it produces 10 food every five game seconds. You start with zero food. Only farms produce food.

Select another steward and build a **Cottage** with the remaining 40 timber for four additional beds. Send workers to trees, grey rocks and gold seams. They carry ten goods back to the hall and repeat until the deposit is exhausted. More builders shorten construction. Tap a scaffold to help.

Tap the flagged timber hall and train two stewards for 30 food each. Deliver at least 20 each of timber, stone and gold and produce at least 20 food. The objective counts gross income, so spending is safe. Keep playing after settlement. The goal ribbon shows totals on tap.

## Controls
* Tap or click a steward, then tap a destination or resource. Right-click also orders. Double-tap for nearby units of the same type. With the hall selected, tap open land for a rally point.
* Drag to pan, pinch or scroll to zoom. Tap or drag on the minimap. Use Select then drag a rectangle, or Shift-drag. Shift-click toggles selection. Ctrl + number stores a group. Number recalls it.
* Arrows pan. H jumps home. I cycles idle workers. F plans a farm. B opens construction in conquest or plans a peaceful cottage. D sends cargo home. Space pauses while keeping orders open. Escape cancels placement or opens the menu. F3 shows paths, obstacles and counters.
* On touch devices leaving the game requests a pause and autosave. Use **Resume** on the opening screen to load the last autosave. The menu has three manual slots. Cycle Slot before Save or Load. A separate autosave updates every 15 game seconds on touch devices and every 60 game seconds elsewhere. Browser saves are local to the origin. New valley requires a second tap and chooses a fresh seed.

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
Tap the hall and choose Upgrade. The resource icons show the price. Level two costs 20 timber, 15 stone and 10 gold. Upgrades take eight game seconds. The hall unlocks the corresponding levels of all farms and cottages. The hall, farms and cottages each have four illustrations. Military buildings gain durability and reuse their base art. The blue-roofed hall is level four. Farm production rises by five per harvest per level. Cottage capacity rises by two beds per level. The hall sees farther and trains faster as it grows.

## Capture promotional footage
See [the shot-list guide](docs/CINEMA.md) for JSON camera keyframes, scripted real orders, preflight, Movie Maker and an original audio score. The settlement sample uses additional starting materials. The siege sample uses the starting bank of a normal conquest.

## Project map
Start with [game design](docs/GAME_DESIGN.md), [architecture](docs/ARCHITECTURE.md), [art direction](docs/ART_DIRECTION.md), [roadmap](docs/ROADMAP.md) and [progress](docs/PROGRESS.md).
