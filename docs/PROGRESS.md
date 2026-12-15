# Playable conquest build
[Roadmap](ROADMAP.md) tracks the broader design. This file describes what works now.

| Milestone | State | Evidence and limits |
| --- | --- | --- |
| 0 | Live | [GitHub Pages](https://appfr3d.github.io/embervale/) serves the single-thread Godot export. The main branch runs tests and publishes automatically. |
| 1 | Playable | Illustrated 2D valley, pan, zoom, selection, minimap and touch HUD. |
| 2 | Playable subset | Physical timber, stone and gold runs. Farm-only food. Cottages, construction, beds, independent training queues and rally points. Paid rebuilding and free debris removal. Depots and repair of standing structures remain open. |
| 3 | Playable subset | Seeded 60×60 valley, two rivers, protected fords, independent returning fog, resource snapshots and last-seen structures. One layout family and fixed home regions. |
| 4 | Playable subset | Explorers, guards, archers, riders, rams, counters, group advance and hold, drag palisades, towers staffed by archers, destruction. Animated friendly gates and steward defense are playable. Stone walls, patrol and projectile travel damage remain open. |
| 5 | Playable | One NPC builds, scouts, trades resources for training and upgrades, defends and attacks. Hall destruction wins. Scripted victory and three AI duels completed. AI relies on known geography, building offsets and prioritized needs. |
| 6 | Partial | Three factions and five recruitment and attack timings. Four hall levels gate building upgrades. No full research, unique units, FFA or teams. |
| 7 | Partial | Realm and opponent setup, persistent preferences, three saves and autosave, results, a fully revealed post-match map and a replay. Extra settings, score history and full audio mixer pending. |
| 8 | Early | Automated seed, defense, conquest, replay, mobile pacing and browser checks. Replaced per-frame WebGL mesh churn in a 36-unit archer raid. No physical iPad sign-off. |
| 9 | Pending | Web is the only configured export. |

## Constraints and next work
* Units share paths and can overlap in transit. Hall assault positions are distributed, with no general local avoidance. A* uses the true collision grid even in fog. Improve frontier exploration and strategic target choice. Test path service budgets during large battles.
* Most buildings occupy one logical cell despite overhanging art. Taps prioritize units and rear buildings over the Hall roof. Add footprint masks, gate corner pieces and maintenance of damaged buildings before more fortification types. Follow [asset reviews](ASSET_REVIEWS.md) for visual debt.
* Each realm has distinct crests, people, animated actions and buildings. Walls, scaffolds and gates share geometry with realm trim. Military upgrades reuse the base art within a realm. Add more facings, death animations, work sounds and further tower occupancy cues. Water is tied to simulation time.
* Schema 7 reads schema 5 and 6 saves. Old debris lacks type information and can only be cleared. Earlier prototypes remain incompatible. Browser storage depends on origin and can be evicted. Touch devices request a pause and autosave on loss of focus. Touch autosaves run every 15 game seconds. Resume is available on the opening screen. Validate Safari storage, audio, gestures, safe areas and sustained performance on physical devices before release.
* The demonstration re-simulates a strategy on seed 73. It is not a general recorder. Keep [cinematic shots](CINEMA.md) and pacing tests synchronized when changing balance.
