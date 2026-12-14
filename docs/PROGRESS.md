# Playable settlement release
This records the implementation boundary. ROADMAP.md remains the backlog.

| Milestone | State | Evidence and gaps |
| --- | --- | --- |
| 0 | Local pipeline ready | Git repository, pinned Godot, web templates, headless validation, private server and Pages workflow. No remote or public deployment. |
| 1 | Playable | Isometric valley, illustrated atlas, touch and desktop input, pan, zoom, selection and HUD. Browser screenshots informed proportion, texture and glyph corrections. |
| 2 | Playable subset | Timber, stone and gold journeys, farm-only food, cottages, construction, beds, training and rally. Missing depots, repair and garrison. |
| 3 | Playable subset | Seeded river, clearings and fords, returning fog and minimap. One player, one size, no enemy memory. |
| 4–5 | Pending | Military, walls, combat, autonomous opponents and conquest. The current objective is economic. |
| 6 | Early | Four visual and functional levels on hall, cottages and farms. Factions and research pending. |
| 7 | Partial | Three save slots, autosave, local sound and slot preference, menu, orders while paused and synthesized feedback. Full setup, match stats, animations, ambience and mixer pending. |
| 8 | Early | Repeatable headless and browser checks. Benchmark harness added. No physical device sign-off. |
| 9 | Pending | Web is the only configured export. |

## Known constraints
* Units may overlap in transit or stack at destinations. A* requests are synchronous. Cottages and farms currently block one grid cell even though their artwork extends farther. Path costs and dynamic group steering are pending.
* Forest and deposit art can overlap near edges. Picking uses rectangles and favors stewards. The fixed-size world and full explored-cell draw loop need profiling before map expansion. Water boundaries are smoothed visually but movement checks cell centers.
* No battle, bot match or adversarial fog tests exist yet. Never interpret the gathering challenge as conquest. Start with obstacle and attack-order tests before building a hostile AI.
* Web saves are best effort. Slot writes replace previous contents and schema 4 does not import old test builds. No background lifecycle recovery beyond autosaves. The preview origin can change.
* The Chromium checks cover emulated touch, layouts and gameplay. Physical iPad Safari, safe areas, native packaging, store compliance, audio on devices and sustained performance remain open. Keep overscan margins in mind.
* Commercial footage tooling and its separate, staged economy are documented in CINEMA.md. Review future captures after each change to paths or economy.

## Next playable increment
Add multi-cell building occupancy, a timber depot with real drop-offs and frontier worker reassignment. Then introduce a scout, defendable settlement and one visible enemy using the same rules. Keep each change gated on current economy, capture and Web tests.

## Visual pass
The latest visual pass uses two coherent forest families, a more overhead projection, corrected worker proportions and action cycles. Remaining work includes four-way direction sets, stronger variation in idle poses, precise per-building machinery such as rotating mill sails, and sync between sound and per-tool contact. The procedural water overlay still ripples during pause.
