# Embervale
A mobile-first fantasy RTS built in Godot 4.7.2. This first playable release is a peaceful settlement challenge in a seeded river valley. Skirmish combat is still in development.

## Settle the valley
One of four stewards is already selected. Tap **Farm**, tap clear ground near the hall, then confirm **Build**. Each farm costs 30 timber. A steward must finish it before it produces 10 food every five game seconds. You start with zero food. Only farms produce food.

Select another steward and build a **Cottage** with the remaining 40 timber for four additional beds. Send workers to trees, grey rocks and gold seams. They carry ten goods back to the hall and repeat until the deposit is exhausted. More builders shorten construction. Tap a scaffold to help.

Tap the flagged timber hall and train two stewards for 30 food each. Deliver at least 20 each of timber, stone and gold and produce at least 20 food. The objective counts gross income, so spending is safe. Keep playing after settlement. The goal ribbon shows totals on tap.

## Controls
* Tap or click a steward, then tap a destination or resource. Right-click also orders. Double-tap for nearby stewards. With the hall selected, tap open land for a rally point.
* Drag to pan, pinch or scroll to zoom. Tap or drag on the minimap. Use Select then drag a rectangle, or Shift-drag. Shift-click toggles selection. Ctrl + number stores a group. Number recalls it.
* Arrows pan. H jumps home. I cycles idle workers. F and B plan a farm and cottage. D sends cargo home. Space pauses while keeping orders open. Escape cancels placement or opens the menu. F3 shows paths, obstacles and counters.
* The menu has three manual slots. Cycle Slot before Save or Load. A separate autosave updates every minute of game time. Browser saves are local to the origin. New valley requires a second tap and chooses a fresh seed.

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
Tap the hall and choose Upgrade. W, S and G mean timber, stone and gold. The first level costs 20, 15 and 10 respectively. Upgrades take eight game seconds. The hall unlocks the corresponding levels of all farms and cottages. Each building has four illustrations. The blue-roofed hall is level four. Farm production rises by five per harvest per level. Cottage capacity rises by two beds per level. The hall sees farther and trains faster as it grows.

## Capture promotional footage
See [the shot-list guide](docs/CINEMA.md) for JSON camera keyframes, scripted real orders, preflight, Movie Maker and an original audio score. The sample shows an accelerated settlement with additional starting materials.

## Project map
Start with [game design](docs/GAME_DESIGN.md), [architecture](docs/ARCHITECTURE.md), [art direction](docs/ART_DIRECTION.md), [roadmap](docs/ROADMAP.md) and [progress](docs/PROGRESS.md). The game is playable but has no hostile civilization or military yet.
