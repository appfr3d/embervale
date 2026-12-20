# Implementation sequence and acceptance gates

For the player experience and design brief behind each GitHub task, see the [release plan](RELEASE_PLAN.md). The engineering milestones below use their own numbering.

0. Bootstrap pinned headless imports, tests, CI, single-thread Web export, private preview and Pages publishing. Gate on real wasm startup.
1. Paint one cohesive valley. Implement inverse projection, sorting, picking, pan and zoom. Gate on four visible workers and successful touch move.
2. Build the carry loop and repeat on depletion. Add foundations, cooperative work, beds, independent production queues and rally points, repair, material stores, farms as the sole food supply and garrison. Test no instant credit and no eviction on house loss.
3. Seed valley biomes and fair spawn clearings. Validate reachability over hundreds of seeds. Add per-side memory and minimap. Test returning fog hides all enemy changes.
4. Data tables for scout, militia, spear, blade, bow, horse and siege. Add projectiles, armour, counters, auto targeting, patrol, stop, hold, attack-move, formations, groups and drag walls. Verify closed gate detour and tower fire.
5. Add utility managers described in ARCHITECTURE, recruitment, defense, recovery, raids and conquest. Require complete unscripted bot matches without hidden information.
6. Implement four tiers and three realm packages from GAME_DESIGN, technologies and free-for-all matches. Compare Relaxed through Expert without subsidies.
7. Build full setup, slots, autosave, resume, results with score history, music and four mixer controls. Add gestures, portrait layouts, notifications, action help and animation sets. Expand valley to continental, forest, highlands, plains, islands and archipelago with connectivity rules. Verify reload in browser.
8. Profile tactical battles at 200, 500 and 1000 agents. Inspect path, visibility, FPS, AI, resources and tick overlays. Tune balance, quality levels and safe areas on actual mobile devices. Target 60 fps and 20 ticks/s.
9. Add Windows and macOS presets, Android SDK packaging and iOS Xcode export, signing outside Git. Test suspension and orientation, smoke-test each package before release.

## Next acceptance gates after the first conquest build
Use [progress](PROGRESS.md) for implemented portions. Prioritize these within the milestones above.
1. Keep tower, wall and gate regressions passing as multi-cell footprints are introduced. Review each new structure separately before shipping.
2. Replace fixed scouting destinations with frontier scoring and route around unseen obstacles using last-known terrain. Expand the small AI duel sample into mirrored, multi-seed runs and inspect time to contact.
3. Repeat the 36-unit archer raid on physical Safari and check sustained temperature and page survival, then improve avoidance, selection and notification handling. Check real browser storage under backgrounding and rotation. Keep the existing skirmish, peaceful challenge and film scripts playable throughout.
4. Check the new realm silhouettes and crowd fights on hardware. Compare protected archers to exposed groups at equal resource cost. Extend recovery from destroyed sites to repairs of damaged, standing buildings. Add distinct military upgrade tiers within each realm.

## Skirmish variety and fortifications (2026-12-15)

The first pass on these six requests is playable. See [testing](TESTING.md) for checks and [progress](PROGRESS.md) for remaining limits.

- [x] Add more map layouts. Consider an automatic pseudorandom option using reproducible seeds.
- [x] Offer larger map sizes in the start menu and retain the existing 60×60 size.
- [x] Let the player choose one or two enemy civilizations at setup.
- [x] Make the AI less predictable. Vary early scouting routes and timing, adapt attacks to the situation, group rams with escorts instead of sending them one at a time, and build meaningful walls and defenses against late sieges.
- [x] Reduce tree hitboxes. Reproduce by starting a wall behind a foreground tree, reassigning the steward, then tapping the unfinished segment to resume work. The unfinished wall must receive the tap.
- [x] Improve the wall artwork to match the detail and quality of the other realm assets. Follow the existing asset review brief for in-game checks.

## Multiplayer expansion
- [x] Add named open and password-locked rooms, invite links, host settings and a player roster to the browser build.
- [x] Synchronize two or three human realms and up to one NPC with the existing 20 Hz game, enforce seat ownership and preserve single-player saves.
- [ ] Test real iOS Safari against desktop across home Wi-Fi, mobile networks and restricted NAT. Measure relay coverage and jitter before choosing a production TURN provider.
- [ ] Add resume and host migration. Revisit server authority for competitive play after reviewing the editor.

## Nightfall and the Crown
- [x] Add a shared five-minute cycle, watchtower night vision, torchlight, returning fog and local moonwolf encounters.
- [x] Add an optional neutral siege objective to solo and multiplayer, including a visible bearer, drops, Hall raids, an uninterrupted hold and victory by ordinary conquest.
- [x] Test map reachability across all layout, size and rival count combinations, two simulated clients through dawn, interrupted theft, save and resume, and Expert games with two and three realms.
- [x] Keep a traversable road outside Bastion range, exempt Explorers from Bastion fire and assemble counterattacks against the Crown holder. Verify early contact and coordinated arrivals against walled settlements.
- [ ] Measure the breach and steal rates over larger batches on all difficulties. Check sustained night battles on mobile Safari and tune tower sight and Bastion damage with playtest feedback.

## Settlement management
- [x] Demolish owned buildings and unfinished sites after confirmation. Protect the Hall, release occupants, remove the local queue and free the tile across solo and networked play.

## Cartographer’s Guild and larger games
- [x] Make generated and blank terrain editable, with draggable brushes, protected openings, undo and redo, local map slots and isolated solo playtests.
- [x] Support up to five seats in solo, Crown and peer-hosted rooms. Allow human players to choose the same realm. Tint fabric and use the same colours on the minimap and room roster.
- [ ] Playtest creation on iPad before finalizing custom start placement, opening supplies, symmetry and Crown support. Test sharing through portable local files before deciding on a hosted library.
- [ ] Profile sustained five-player matches on phones. Test duplicate realm identification at night and across screen sizes. Explore player-selectable palettes and non-colour markers.
- [ ] After workflow review, decide whether to pursue persistent publishing or dedicated simulation hosting. Require explicit approval before provisioning services or incurring costs.
