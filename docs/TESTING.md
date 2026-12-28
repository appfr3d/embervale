# Verification
Run scripts/test.sh before export. Use fixed seeds, exact inventory and tick assertions. Browser checks should use actual exported HTML and watch console errors. On iPad test cold start, two-finger gestures, rotation, home indicator clearance, background resume, storage after restart and audio activation. Inspect screenshots at tablet landscape and narrow widths. Record build and device. Later run mirrored bot tournaments, flag no deliveries or damage for 120 seconds and retain seed and commands for failures.

## Automated coverage
scripts/test.sh imports and launches the primary scene, then runs tests/suite.gd without graphics. It checks 200 generated valleys for routes from the opening area to each required deposit and a point across a ford. It also checks deterministic resources, carried loads, repeated gathering, depletion and retargeting, fees and navigation obstacles, multi-builder completion, bed limits, absence of wild food, the exact first farm yield, training and the settlement objective, exploration after retreat and versioned save continuation.

For browser QA start scripts/serve.sh in another shell after exporting. With system Chromium, Playwright for Python and Pillow installed, run python scripts/browser.py and python scripts/density.py. The first uses touch input on seed 73 at a fixed viewport and records build/*.png. The second simulates a tablet with device scale 2 and sends multitouch pinch and drag. Use screenshots to inspect transitions and responsive layouts. These are Chromium smoke checks. They do not measure iPad GPU performance or verify WebKit.

Upgrade tests check prerequisites, payment timing, capacity and yield benefits, persistence in the middle of work and final-level cap. Run godot --headless -s tests/benchmark.gd for a separate 100-tick two-destination movement scenario. It bypasses population to measure simulation scaling. Numbers exclude rendering, AI and combat. Keep browser and movie capture idle when comparing results.

## Recorded baseline
Godot 4.7.2 on the two-vCPU Linux Cloud workspace, native headless movement only, 100 ticks, no simultaneous movie capture. Times in milliseconds.

| Movers | Order batch | Mean tick | p95 tick |
| ---: | ---: | ---: | ---: |
| 200 | 2.1 | 2.0 | 5.3 |
| 500 | 5.1 | 5.1 | 12.7 |
| 1000 | 12.7 | 10.5 | 27.4 |

The animated Web export completed the touch challenge in Chromium. The test checked for the settlement event and browser errors. Still test on Safari hardware before drawing conclusions about mobile frame rates. Native Movie Maker produced the 18-second H.264/AAC promo through scripts/film.sh and scripts/promo.sh.

## Conquest acceptance
scripts/test.sh also checks the southern crossing, tests/defenses.gd, tests/conquest.gd and both shot lists. The defense fixture isolates a target and checks an empty tower, garrison fire, evacuation, wall blocking, queue persistence, fog and defeat. The conquest case runs ordinary player commands with no bonus stock. On seed 73, Slate Concord vs Easy Rowan Kin, six rams departed at 264 game seconds. The opponent had a wall and a stationed archer. The opposing hall fell to zero at 301 seconds with nine units trained and six lost.

With the Web build served locally, run `python3 scripts/touch_smoke.py` for setup, construction and compact views. Run `python3 scripts/replay.py` to start the internal siege replay, check for the victory event and inspect build/victory.png and build/ruins.png. Watch runs at a target 12×, subject to browser performance. Headless tests run as quickly as possible. Neither changes in-game production time.

For a longer simulation run `godot --headless -s tests/rivals.gd`. Both sides use the same planner at Expert. Seeds 73, 42 and 109 ended after 464, 517 and 478 game seconds respectively, with both sides training troops and earning all four resources. The script also runs an 80×80 Wildwood free-for-all on seed 117. With night vision enabled, two surviving realms spent their gold and stalled at 25 minutes. Reserving late gold for rams allowed the first realm to win at 749 seconds. The three armies peaked at 37, 44 and 44 wall segments and launched 5, 5 and 6 attacks respectively. Each match has a 25 game-minute limit. These are stall checks. Balance needs a larger sample.

## Mobile and gate release
Run `godot --headless -s tests/profile.gd` and `godot --headless -s tests/benchmark.gd` without concurrent browser or movie workloads. These sample runs on the same Linux Cloud computer compare commit 013dcf6 with this gate release. Each scenario ran once per build. Combat changes slightly changed the siege workload.

| Native headless measurement | Prior | Updated |
| --- | ---: | ---: |
| Siege mean tick | 366 µs | 261 µs |
| Siege p95 tick | 1165 µs | 717 µs |
| Visibility rebuild at siege end | 734 µs | 307 µs |
| 200 movers mean tick | 2.7 ms | 0.9 ms |
| 500 movers mean tick | 5.8 ms | 2.4 ms |
| 1000 movers mean tick | 11.7 ms | 4.5 ms |

The sight cache trades some RAM for speed. Native memory increased by 623 KiB during the new siege, compared with 311 KiB previously. Run `godot --headless -s tests/soak.gd` for six victories with minute-by-minute save and reload followed by 30 minutes of peaceful simulation. The run covered 3264 game seconds and reported 26760 KiB of Godot static memory at the end of each siege. This measurement excludes graphics, browser overhead and other process allocations.

Use `python3 scripts/profile_web.py` against the served build. Chromium with software WebGL, a simulated 844×390 viewport and device scale factor 3 reported a drawing buffer of 2532×1170 before and 844×390 after. The pixel count per frame fell by 89%. Browser callback timing is sensitive to the host load. These checks cannot establish device heat, Safari stability or the cause of the reported phone crash.

Run `python3 scripts/gate_touch.py` to capture wall dragging, gate placement and autosave restoration. Check the screenshots under build/touch-*.png. tests/gates.gd checks permissions, crossed obstacles, animation, selection of defensive targets and resuming work. Use tests/animations.gd on a display to render each attack phase.

## Archer raid and mobile frame pacing
Run `scripts/test.sh` to generate `build/raid.save`. The fixture plays seed 73 until 3:15, stages a gate, walls and extra troops for 36 friendly units against 25 rivals including twelve extra archers, and orders the assault. It stresses combat and rendering independent of training costs. The test runs the next 150 game seconds with a save and reload every 15 seconds, checks for a volley, casualties on both sides and survival of the match. The separate mobile test drives the game loop with 60 and 120 callbacks per second and checks quiet redraw frequency, elapsed simulation time, input, pause and fast-forward.

After `scripts/web.sh`, serve the build with `scripts/serve.sh`. Run `python3 scripts/raid_web.py http://127.0.0.1:3000/ 250` for a longer test. Use a trailing slash. The script seeds only a disposable browser profile, taps Resume, tracks WebGL calls and context loss, checks that a new checkpoint was written, reloads and captures the recovered match. Inspect build/raid-5.png, build/raid-250.png and build/raid-recovered.png. Keep debug drawing off during comparisons.

| Calls per rendered frame, first 35 seconds after warm-up | 200eced | Optimized renderer |
| --- | ---: | ---: |
| WebGL createBuffer | 875.23 | 0 |
| WebGL createVertexArray | 438.47 | 0 |
| Draw submissions | 591.54 | 170.48 |

Both use the same staged encounter in software WebGL on Chromium at 844×390 with a simulated 3× device scale. Frame counts are browser animation callbacks containing draw calls. The final renderer sample preceded a small timing tolerance fix for 120 Hz callbacks. Resource creation can still occur at startup or as the engine expands batches. Call counts measure browser workload. They cannot identify the termination reason on a phone. Check sustained play in Safari on hardware, including a background and restore cycle and a second battle. For a recurring restart record the model, browser, OS version, time, speed and whether Resume succeeds.

## Production regression
The headless production test builds two barracks, a range, a stable and a forge. With the Hall, all six produce at once. It checks payment, housing reservations, completion order, spawn locations, independent rallies, destruction, upgrades, legacy save conversion and four Hall hit regions. Run `python3 scripts/production_web.py` after tests and web export with the local server running. Optionally pass the Pages URL with its trailing slash. The script uses a disposable profile and a staged town from build/workshops.save. Inspect build/queue-*.png for the rear barracks, Hall, second barracks and new order. Confirm the two barracks have different waiting counts before adding the extra guard.

## Realm and recovery checks
The regular suite includes tests/realms.gd. It covers the realm atlas, all nine buildable types, failed and repeated purchases, restored beds and income, gates, legacy health and debris, mid-work saves, free clearance, rider hit geometry and both end states. Run `godot --headless -s tests/skirmish.gd` to compare open-ground groups. With the current starting positions, four Rowan archers fell to four Saffron guards with two guards left. The old quartet won intact. Six Rowan archers now finish the same fight with five survivors. Four Slate guards survived four Saffron riders and four Slate riders survived four Rowan archers. These are deterministic examples. Compare different terrain, approach directions and mixed formations before further adjustments.

After tests and web export, run `python3 scripts/realm_review.py` for the Hall and build menu captures, and `python3 scripts/realms_web.py` for the saved level-three cottage and broken wall on a touch canvas. Both default to the local server and accept a deployment URL with trailing slash. Inspect the screenshots under build/. The 40-second Chromium raid sample with the realm atlas measured no new buffers or vertex arrays per rendered frame after warm-up. The checkpoint reloaded successfully. Software WebGL does not predict physical Safari temperature or frame rate.

## Map and free-for-all checks
The regression suite includes tests/frontier.gd. It starts 96 skirmishes across four layouts, three sizes, two opponent counts and four seeds. Check routes between starts, accessible resources and clear unit spawns. Regenerate one seed per combination for deterministic comparison. Additional fixtures cover independent economies, spotting, NPC-on-NPC attacks, varied scouting, siege escorts and reserves, known fortification costs, saving before and after elimination, building on reclaimed land, victory and a steward resuming a wall behind a tree.

Run `python3 scripts/frontier_web.py` against the local release or pass a deployed URL. Inspect build/frontier-*.png for changed terrain after reroll, Both realms, 100×100, the chosen Frontier seed in the pause menu, the save confirmation and portrait layout. The automated browser uses touch emulation in Chromium.

## Multiplayer
`scripts/test.sh` runs tests/online.gd for seat ownership, malformed packets, human-only control, independent farms, fog, NPC planning, guest victory and continued play after host elimination. Tests compare the same ordered input on two independent simulations.

Serve the normal export and run `python3 scripts/rooms_web.py` for two browser profiles and one NPC. To exercise an open three-player lobby, use `python3 scripts/rooms_web.py http://127.0.0.1:3000/ three`. Both accept a deployed URL. The tests create transient PeerJS rooms with random names. Inspect build/room-*.png. Verify the password check, distinct player views, completed farms and matching frame hashes.

For #37 use `scripts/verify.py release menu seat` for controlled host checks, including stale channels, build rejection and expiry. Run `python3 scripts/rooms_web.py http://127.0.0.1:3000/ local recover` against the served export for locked-room backgrounding and refresh. The local option substitutes a same-origin BroadcastChannel for PeerJS and duplicates each guest order. Omit local to use real signaling and WebRTC. Chromium lifecycle freezing simulates backgrounding. Check real mobile calls, different networks and long matches separately.

The managed Chromium profile blocks direct UDP. When necessary supply a working test relay as an RTCIceServer JSON object in the ROOM_TEST_TURN environment variable. This affects only the test browser’s routing. Use a local, authenticated TCP TURN server restricted to the test clients. Never commit relay secrets. Local verification used public PeerJS signaling and a loopback-only test relay. Actual mobile networks, default TURN availability, long sessions and Safari remain separate acceptance gates.

## Nightfall and the Crown
The default suite runs tests/crown.gd. It checks 480 directed crossings across all four layouts, three sizes, two realm counts and five fortress offsets. Test every segment of the returned routes against the firing radius. The same suite checks both realms’ scouts under the Bastion, a nearby guard still taking damage, pickup restrictions, removal of path penalties on breach, formation of a new wave without double-counting committed troops on all difficulties, night vision, returning fog, wolves, dawn, drops, raid interruption, saves and two online seats through five minutes of defense. The small assault uses three guards and two rams. Six guards and three rams can break through on the same approach. These are fixtures, not promised outcomes for all factions.

Run `godot --headless -s tests/coronation.gd` for two Expert simulations with ordinary costs. River Valley seed 73 breached at 308 seconds and seat zero won via the Crown at 616. Seed 42 with three realms breached at 305 seconds, changed hands and ended by conquest at 597. The 20-minute limit detects stalls. Test more seeds before drawing balance conclusions.

Run `godot --headless -s tests/crown_pressure.gd` to isolate the response to a defended Crown. At 350 game seconds the fixture transfers the Crown to a fortified player Hall. It measures earlier scout and military contact, committed squad counts and how many enemies reach the last 12 cells together. The opposing NPC uses normal resources. On River Valley 73, Easy launched groups of 11, 7 and 7 with a peak of six near the Hall. On Wildwood 117, Normal launched 9, 8, 8, 4 and 4 with a peak of eight. The two smaller groups left in the last minute. These are targeted regressions, not a win-rate estimate.

After the suite has generated build/crown.save, run `python3 scripts/crown_web.py` on the served export. Inspect build/crown-*.png for the rules panel, day HUD, portrait layout, public objective in fog, the Explorer inside the road, nighttime resume and siege. The save stages a force near the Bastion in a disposable browser profile. Run `python3 scripts/rooms_web.py http://127.0.0.1:3000/ crown` to test hosting and joining a locked Crown match with an NPC, rejecting the wrong password, constructing farms and comparing checksums. Keep the server URL's trailing slash.

## Building removal
The default suite includes tests/demolition.gd. It covers all nine buildable types, loss of beds, archer evacuation, training and upgrades, farm income, construction crews, gates, continued wall work, reuse and save/load. It checks UI cancellation, protected targets, repeated commands and ownership in two synchronized Crown simulations.

Run `python3 scripts/demolition_web.py` with the export served locally. Inspect build/demolition-*.png for canceling on an unfinished site, letting the farm finish, rotating the confirmation to portrait and clearing the tile. Add `crown demolish` after the server URL in scripts/rooms_web.py to check a live host demolition, command receipt and matching checksums.

## Map editing and five players
The headless suite includes tests/cartography.gd. It checks each brush, strokes, undo and redo, safe starts, route validation, save replacement, JSON round trips, tampered starting cells, playtest sight, large-match restoration, four active NPCs and five matching clients through construction and elimination. It samples the larger Crown maps for safe approaches.

Run `python3 scripts/editor_web.py http://127.0.0.1:3000/` against the release build. It uses a disposable touch Chromium profile, reads the map document from IndexedDB, reloads and opens a five-seat draft, plays, returns and rotates the viewport. Inspect build/editor-*.png. Test pinch and persistence on real Safari separately.

Run `python3 scripts/rooms_web.py http://127.0.0.1:3000/ five` for five clients sharing Rowan Kin. This requires enough memory for five simultaneous WebAssembly instances. It checks the 80-cell minimum, five roster entries and hashes at ticks 0 and 160. Inspect build/room-duplicate*.png and build/room-five-live.png for matching colours. This is an opening synchronization check. Run longer battles and measure frame pacing on separate mobile devices before making performance claims.

## Hall and Crown warnings
Run `python3 scripts/alert_web.py` against the locally served export after `scripts/test.sh` creates `build/alert.save`. The fixture records a ram strike and timber delivery on the same tick. The browser test resumes the game, pauses, jumps away on the minimap and checks that tapping the warning restores the same view. Inspect `build/alert-portrait.png` for fit. The defenses and Crown suites check repeated strikes, fog, expiry, save restoration, interrupted theft and successful theft.

## Mixer
Run `python3 scripts/mixer_web.py http://127.0.0.1:3000/` against the served export. Compare build/mix-start.png, mix-changed.png and mix-restored.png. tests/mixer.gd uses temporary silent loops to check routing and crossfade lifecycle.

Run `python3 scripts/audio_web.py http://127.0.0.1:3000/` to check simulated page-cache and visibility events, two real Chromium pages, and a second launch stalled on the Godot splash. The previous context should suspend before the new engine loads. Switching windows should resume only the selected game.

On iPad, quit earlier copies once so every session has the fix. From the Home Screen, start a match, background and reopen it several times, then repeat after an update. Check for a silent splash, a single score after interaction, and silence when muted. Safari and an installed app can have separate storage. Chromium cannot validate iPadOS process suspension.

Run `python3 scripts/sound_web.py http://127.0.0.1:3000/` after the raid fixture is generated. The probe samples the Web Audio mix in Chromium before and after muting. The cue suite compares the same siege with and without playback, checks fog at both ends of a shot and exercises a delivery during a horn warning.

## Score

Run `python3 scripts/check_score.py` with FFmpeg, libmp3lame and NumPy to inspect the decoded loop boundaries and produce build/Valley.mp3 and build/two-cycles.mp3. The latter is a 10-minute offline test arrangement with two day cycles and an interrupted Crown finale. Listen for seams, transitions and fatigue in addition to the peak and RMS checks. The separate headless test advances the real score selector for 12,000 ticks and checks result and theft transitions. These are independent of phone speaker and hardware performance testing.

## Army spacing

Run `godot --headless -s tests/spacing.gd`. To compare with commit 195477b, copy the same test into a separate checkout at that revision and add `-- baseline`. The trial clears props from the test patch, preserves the River Valley ford in the ford case and supplies a controlled barrier for the gate. It counts extra units sharing a rounded cell each tick for 250 ticks, including after arrival. Clear time is the tick the last unit crosses the reference row. A unit over three cells from the goal at the end counts as stuck.

| Seed 73 | Clear tick before / after | Shared cell counts | Unique arrivals | Stuck | Mean µs per economy tick before / after |
| --- | --- | --- | --- | --- | --- |
| Gate | 71 / 82 | 1524 / 236 | 1 / 9 | 0 / 0 | 52 / 94 |
| Ford | 67 / 67 | 1398 / 119 | 1 / 9 | 0 / 0 | 53 / 64 |
| Hall | 67 / 67 | 1401 / 66 | 1 / 9 | 0 / 0 | 58 / 65 |

Costs are medians of three desktop runs, excluding drawing and initial path planning. The separate march case checks a working gate, denied hostile entry, a loaded steward, a save mid-crossing and host and guest simulation checksums.

## Keystone breach comparison

Run tests/warden.gd. The target is a finished 264 HP Slate palisade with a stationary Ram already in reach. Time starts on first impact. This isolates wall damage and excludes the time to approach or kill defenders. No repairs or research on the attacking side.

| Defenders | Impacts to breach | Time from first hit |
| --- | --- | --- |
| None | 3 | 2.8 s |
| Two Guards | 3 | 2.8 s |
| One Warden holding adjacent | 4 | 4.2 s |
| Two overlapping Wardens | 4 | 4.2 s |
| One Warden on another segment | 3 | 2.8 s |

Two Guards and one Warden each cost 70 food and 10 gold in total. The Warden uses one bed, trains for 17.5 seconds at a level one Barracks and needs Hall 2 plus Iron hinges (20 timber, 20 stone, 20 seconds). It moves at 1.8 cells/s against 2.55 for Guards and has no anti-rider multiplier. A Ram still wins, a flank avoids the brace and moving or killing the Warden immediately removes protection. The AI recruits a single Warden when it has the unlock, a finished wall, a free Barracks and spare resources. It walks to an accessible segment and holds. This measures one siege scenario. Human recognition and wider match balance remain unverified.

## Rowan on Wildwood

Run tests/woodland_trials.gd for seeded 60-cell Wildwood duels at difficulty 4. Both sides use the same AI planner. The initial AI saved too much timber and produced no Thornbows in four trials. Prioritizing Pack frames at Hall 2 and allowing one fielded or queued specialist gave the following results.

| Seed | Rowan seat | Thornbows observed | Finish tick | Winner |
| --- | --- | --- | --- | --- |
| 73 | 1 | 2 | 7530 | Slate |
| 73 | 0 | 3 | 20377 | Rowan |
| 117 | 1 | 1 | 7558 | Slate |
| 117 | 0 | 1 | 7060 | Rowan |

Seat zero won every rematch. This small sample warrants more starting-position checks before drawing conclusions about faction balance. The unit test checks both tree families. At 20 Hz, one tick along a tree line advances 0.169 cells, dropping to 0.130 on the tick after logging. Riders retain the Archer damage multiplier. A Rowan Archer has 58 HP, 12 base damage and 2.75 speed against the Thornbow's 48 HP, 10 base damage and 2.6 open-ground speed. Both receive Rowan's bow bonus. Human recognition and responsiveness to ambushes still need playtesting.

## Windrider reinforcement

Run tests/wind.gd. Time from paid recruitment at a level one Stable to contact with a waiting Guard ten cells from the spawn point, at 20 ticks/s. The raider gets first strike.

| Raider | Training | Arrival | Guard HP left |
| --- | --- | --- | --- |
| Rider | 13 s | 15.5 s | 19 |
| Windrider | 14 s | 16 s | 55 |
| Windrider after Remounts | 10.5 s | 12.5 s | 55 |

The Guard wins all three. Remounts costs 30 timber and 15 gold plus 20 seconds of study once per realm. It saves 3.5 seconds per subsequent Windrider at this tier without changing payment, beds, Rider orders or other Stable clocks. The test also checks AI spending and recruitment and independent queues. One-on-one results do not establish balance for mass raids.

## Rival scouting and recovery

Run tests/rival_trials.gd for mirrored Wildwood games. Contact is the first observed enemy Hall for each seat, in ticks at 20 Hz. Switches count changes in the objectives of successive waves across both armies. The cutoff is 24,000 ticks (20 game minutes). Seat one takes the other faction.

| Difficulty | Seed | Seat zero | Contact 0 / 1 | Switches | End tick | Outcome |
| --- | --- | --- | --- | --- | --- | --- |
| 2 | 73 | Slate | 1403 / 1164 | 4 | 11243 | Rowan |
| 2 | 73 | Rowan | 801 / 503 | 9 | 22421 | Rowan |
| 2 | 117 | Slate | 1063 / 1079 | 14 | 24000 | Cutoff |
| 2 | 117 | Rowan | 985 / 579 | 2 | 11119 | Rowan |
| 4 | 73 | Slate | 1403 / 1164 | 5 | 16329 | Slate |
| 4 | 73 | Rowan | 801 / 503 | 14 | 24000 | Cutoff |
| 4 | 117 | Slate | 1063 / 1079 | 2 | 7558 | Slate |
| 4 | 117 | Rowan | 985 / 579 | 9 | 16892 | Rowan |

Before alternate Forge sites and flank objectives, the same eight runs had zero switches and two cutoffs. Two runs still reached the time limit. The difficulty 2 seed 117 replay ended at tick 26365 with a Rowan win when allowed 36,000 ticks. The difficulty 4 seed 73 replay ended at tick 24489 with a Rowan win. The seat and difficulty results merit wider balance trials.

### Save recovery (#39)

Run `scripts/verify.py release menu recovery`. The headless recovery suite damages a five-seat save and checks rotation, a rejected replacement, a missing primary and fallback exhaustion. Production covers schema 5 migration. The Chromium check uses a fresh touch profile, two manual saves and scheduled autosaves. It limits the origin to one byte, expects a visible warning on both write paths, closes without unload handlers and truncates both primaries in IndexedDB. Inspect `build/recovery-auto.png` and `build/recovery-manual.png` for the backup notice and different match clocks. This does not simulate device eviction or establish Safari durability.

## Connected walls (#100)

Run `scripts/verify.py focus defenses gates interface online` for diagonal reversal, overlaps, blocked and enclosed work sites, costs, reload, gate travel, interrupted drags and guest orders. Run `scripts/verify.py release menu walls seat`. Inspect build/wall-*.png for a five-tile diagonal, red Hall overlap, Undo and Cancel. An eight-tile loop should retain its 56 timber price through pinch and rotation, leave 14 after Build and close around an empty center.

With build/web served locally, run `python3 scripts/rooms_web.py http://127.0.0.1:3000/ local wall`. Check the guest zigzag costs 35, finishes and matches the host frame stream. This uses in-memory channels. Repeat on separate networks for #42.

## Reproduce a web opening (#46, #47)

Open the in-match menu and choose **Report a bug**. Copy the text, then use the GitHub form. The build is the room protocol ID derived from the export and room script. Use the same build, add `?seed=73` to the game URL (replace 73 with the reported seed, 1–99999), then choose Skirmish. Match the map, size, realm (zero-based), seats and mode. The query only sets the initial seed. Copy orders and timing separately. A seed cannot reconstruct custom terrain, a save or remote players' actions.

Run `scripts/verify.py release menu opening` locally or `scripts/verify.py browser opening` against an existing build/web. In a clean 390×844 touch profile the latter starts River Valley 60, seed 73, Settlement, verifies the copied zero-food report, places a farm at (250,520), accelerates time and checks farm completion and harvest. Continue after reload must recover a productive farm and at least one autosave interval. Inspect build/opening-*.png and build/verify-browser-opening.log. This is Chromium emulation.

Negative control in a disposable checkout after export: replace build/web/index.html with a blank canvas and rerun the browser command. Expect nonzero exit and opening-failure.png. In CI the browser step precedes artifact upload and deploy requires the build job to succeed.

## Web workload measurements (#40)

Run `scripts/verify.py release workloads menu opening` on an otherwise idle machine. For repeats use `scripts/verify.py browser workloads` with the same export and fixtures. The long check loads each save into fresh Chromium storage, taps Settings and reloads for each nondefault mode, then taps Continue. Inspect build/profile-*.json and matching PNGs. The optional EmberProfiler listener measures the first 100 ticks only after loading an autosave. Ordinary play does not collect samples or send telemetry.

Cases use seed 73. Raid is the existing 3:15 mixed battle with 36 friendlies. Archers attacks the Hall with 36 enemy archers. Movers start with the same alternating orders as tests/benchmark.gd, already issued before loading. Large is a 100×100 Conquest duel. The browser compares a digest of both sides' persisted simulation fields, visible and explored cells, map nodes, wolves, Crown and milestones at tick 100 of the sample, plus the count of ticks showing a Hall warning. The mobile suite separately checks redraw pacing and immediate input, fog and alarm refresh.

Frame intervals span animation callbacks with WebGL draws. Hz is effective simulation ticks per wall second, targeting 20. Tick costs time sim.step alone. Route time is a separate batch of 100 successful map.route calls from four spawn tiles toward (13,5) or (27,5) with radius one after the sample. It excludes issuing orders. Memory is sampled at the end of each case. Values are single runs including startup effects and scheduler noise, unsuitable for ranking small differences.

Cloud Linux, Xeon Platinum 8573C (2 CPU quota, 8 GiB container), Chromium 156.0.8078.79, SwiftShader WebGL2, simulated 844×390 touch at DPR 1, Godot 4.7.2 Compatibility. Before choosing effects limits, the instrumented baseline EV-644a04dcbe4ffcd6a151 averaged 250 ms/frame in Raid and 186 ms in Archers. The 1000 movers needed 32.76 ms/step on average and 59.50 ms at p95. This motivated trimming decorative work without changing orders or the 50 ms simulation step.

The final export EV-bb6c8570721acb44b3cc matched state and warning counts across all three modes for every workload. All 36-archer captures show the Hall alarm and minimap ring (96 warning ticks). Heap is Chromium performance.memory.usedJSHeapSize in MiB, sensitive to garbage collection and excluding total process and GPU footprint. Raw JSON also contains CDP heap and backing store measurements. Times are milliseconds, pairs show mean / p95.

| Workload | Mode | Frame | Hz | Step | 100 routes | Heap MiB |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| raid | full | 222.2/266.7 | 12.4 | 7.90/33.80 | 4.60 | 32.1 |
| raid | reduced | 227.3/283.3 | 12.1 | 9.36/33.30 | 4.10 | 22.9 |
| raid | battery | 236.1/333.3 | 11.4 | 10.33/37.70 | 4.60 | 69.8 |
| archers | full | 252.3/500.0 | 11.0 | 6.56/30.60 | 20.80 | 75.0 |
| archers | reduced | 217.6/333.2 | 12.6 | 7.28/32.90 | 47.10 | 69.5 |
| archers | battery | 193.2/266.7 | 13.7 | 6.20/26.50 | 11.90 | 69.5 |
| 200 | full | 219.9/283.3 | 12.6 | 11.05/36.20 | 11.10 | 69.6 |
| 200 | reduced | 205.1/266.7 | 13.4 | 9.26/36.80 | 9.50 | 96.7 |
| 200 | battery | 223.3/350.0 | 12.5 | 11.35/42.90 | 46.00 | 34.0 |
| 500 | full | 303.2/383.3 | 9.0 | 19.91/47.80 | 26.50 | 21.4 |
| 500 | reduced | 292.1/416.6 | 9.3 | 19.41/50.60 | 8.40 | 76.4 |
| 500 | battery | 395.4/483.4 | 6.9 | 22.04/50.50 | 21.70 | 76.4 |
| 1000 | full | 612.0/766.7 | 4.5 | 41.34/74.30 | 35.30 | 22.2 |
| 1000 | reduced | 513.4/699.9 | 5.4 | 44.70/89.30 | 33.00 | 22.7 |
| 1000 | battery | 532.4/666.7 | 5.1 | 38.71/75.40 | 19.80 | 35.5 |
| large | full | 177.3/233.3 | 15.8 | 2.06/7.40 | 14.50 | 32.9 |
| large | reduced | 177.8/216.7 | 15.7 | 1.48/6.00 | 21.30 | 95.9 |
| large | battery | 174.5/233.3 | 15.8 | 1.03/6.80 | 41.10 | 79.7 |

This software-rendered machine did not sustain 20 Hz. The redraw cap applies only to quiet views that could otherwise render faster than 10 Hz. Neither option consistently sped up the stress cases. Repeat on target hardware for #41 before drawing battery or mobile performance conclusions.

## Paired AI trials (#43)

See [the scenario matrix and replay instructions](BALANCE.md). The long comparisons use room starts. The standard suite runs tests/regroup.gd with an ordinary solo rival and tests/formation.gd with host/guest movement through a one-cell gate.

## Shipped notices and release footage

Run `scripts/verify.py release credits menu opening`. Export fails on an unreviewed import, changed browser dependency, incomplete notice or missing link. The credits check follows the four links from Settings and checks Host and Join before connection. Verify readability in build/credits.png and both build/privacy-*.png. Check the private captures and terminal checksum against [the Crown shot list](CINEMA.md#crown-match-for-review-48). Keep all renders outside build/web.

## Hall choices and passive production

Run `scripts/verify.py focus industry research realms demolition`. The industry test raises a Hall from level 2, builds each producer in peaceful play and Conquest, saves one tick before payout, checks all four levels and demolishes each site. Two clients place a Mine, study Deep shafts and compare earnings and checksums. The research suite covers mutually exclusive choices across all realms, out-of-order studies, specialist requirements, mid-study persistence, faster gathering and training, increased vision, harvest bonuses and combat damage. Existing realms and demolition cases cover restoration and cleanup.

Use `scripts/verify.py release industry research menu` to export and inspect the new cards and Hall panel in Chromium. Check build/industry-quarry-landscape.png and build/industry-clear-portrait.png for five Settlement cards. The research check uses the idle fixture, inspects the Hall requirement, previews a future level, pays for a study and verifies that trying another choice leaves the stock unchanged.

After adding the three producers, `tests/rivals.gd` completed Expert duels on seeds 73, 42 and 109 in 439, 680 and 463 game seconds. Both sides earned all four resources. Wildwood 117 ended at 917 seconds with 7, 7 and 6 waves. These four results check for stalls. Human balance and physical-device readability still need playtesting.
