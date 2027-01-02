# Playable conquest build
This file describes the current build. The [release plan](RELEASE_PLAN.md) maps GitHub issues to proposed player experiences and playtests. The [engineering roadmap](ROADMAP.md) tracks technical milestones.

## Mobile controls

Two fingers moving together draw a box between the starting and current midpoints. Pinching still zooms. Hold on troops or open terrain for 450 ms to grow a circle. Gold rings and a live count preview the selection. Both gestures prioritize combat troops and pass the chosen IDs to the existing formation and order controls. Portrait and landscape input tests cover splitting a squad, advancing in formation and leaving a ram on Hold. Chromium touch emulation at 844 × 390 selected four of six soldiers by box and offered only Guard and Archer leads. The growing circle selected all six without the scout. Physical phone testing remains open.

Idle and Army have traded positions. With troops selected, Formations shows the current marching order. Free restores independent speed. The other cards show larger left-facing troops with a gold chevron ahead of the leader. The front is on the left and the rear is on the right. Three types have six orders. Larger selections choose the lead type. Units remember their preference across selection changes and saves. Direct Move, Advance and Attack orders share a pace and relax near the destination. Queued orders still start per unit, and terrain or combat can split ranks.

The 20-unit siege test checks the lead at six seconds, ram attacks and Hall destruction. Formation coverage also exercises save restoration and matching peer checksums. Chromium touch emulation at 844 × 390 showed the picker and selected order. Local room loopback passed. Physical phones and live network play remain unverified.

Order queues live on units and advance on simulation ticks. Tests cover wall lines, delivery, expired targets, movement, combat, capacity, saves and multiplayer checksum agreement. The idle browser check exercises the toggle and replacement on a paused landscape layout. Physical phone and live peer playtests remain open.

Resource taps cycle assigned stewards and a hold selects all. The steward panel omits Stop and Hall, and Gather opens just the three resources.

The resource bar tracks current assignments for timber, stone and gold. Focused idle and interface checks cover the counts and HUD. Physical device checks remain open.

## The Fall of Embervale · The Exiles
The [Mission button](screenshots/mission-button.png) shows **!** at the start of a run. Its [numbered badge](screenshots/mission-updates.png) counts objectives completed since you last opened the checklist, including optional goals. Tap the button or badge to clear it. The adjacent warning shows where raids are coming from and when. A Hall attack takes priority. The field disappears when there are no threats to report.

Open the [checklist](screenshots/mission-progress.png) for objective progress and time remaining. The battle pauses until you close the panel or use Locate to center an outpost. Keyboard players can use M to toggle the panel and Escape to close it. Completed objectives stay checked after casualties. Optional goals have their own section and never block victory.

Campaign opens a settlement under pressure from two outposts. Expand to 25 living people, field 12 soldiers and raze both posts. Each stops sending raiders when destroyed. The old preview is retained for tests only. Learn to Play remains separate. See [campaign saves](SCENARIOS.md#campaign-preview-and-development-runs) and the [campaign queue](CAMPAIGN_HANDOFF.md) for M2 and remaining human balance checks.

## Campaign engine (E1)
The [scenario runner](SCENARIOS.md) drives the existing ford lesson and a headless Hall defence fixture. Both use bounded JSON rules at 20 Hz with saved objective ticks, wave history and delivery origins.

## Learn to Play · Reclaim the Ford

One untimed [scenario](../scenarios/crossing.json) takes the player from four stewards and zero food to clearing the enemy barracks. The settlement, its people and their supplies carry through all ten objectives. Revision 2 adds a Range and requires two Guards and two Archers before the attack objective appears. Defeat the two defending Guards and destroy their barracks in either order. Victory pauses the simulation until the player chooses Continue free play or Main menu. Older saves retain their original objective list. The Mission button, completion badge, paused checklist and Locate controls share the campaign interface. Each locked objective shows `????` until its prerequisite is complete. The opening shows the timber and food goals together so either can be done first. Gold guidance counts physical deliveries from the marked mine, shows remaining loads and explains that the steward repeats the trip automatically.

Guided runs use ordinary save slots. Older standalone settlement and ford saves retain their original goals. Starting a new lesson uses the combined scenario regardless of old chapter preferences. The campaign profile remains separate. The lesson test plays through construction, training, scouting, three gold deliveries and the final assault. Chromium at 844×390 showed [one trip left](screenshots/lesson-delivery.png) and [20 of 30 gold delivered](screenshots/lesson-checklist.png) after a single gather order. Chromium touch emulation covered the final assault and [victory dialog](screenshots/tutorial-ending.png) at 844×390. Continuing kept the army and settlement. Reloading a completed save at 390×844 reopened the choice and Main menu returned to the title screen. The checklist was also checked at 390×844. Physical phone, Safari and first-time player testing remain open.

## Steward controls
Idle shows free/total stewards. Gather assigns the nearest visible reachable timber, stone or gold and searches again after depletion. Timber, Stone and Gold share the same button color. The Active label identifies the current assignment. Direct taps pick the starting field. Stewards choose a visible match before leaving to deposit cargo and retry at the Hall if necessary. Explored terrain under fog does not qualify. The full headless suite and cinema preflights passed. The web export passed Chromium idle cycling with touch and mouse and local loopback rooms. At 844×390, choosing Gold showed Auto • Gold and changed Idle 4/4 to 3/4. Physical phones, Safari and remote peers remain unverified.

| Milestone | State | Evidence and limits |
| --- | --- | --- |
| 0 | Live | [GitHub Pages](https://appfr3d.github.io/embervale/) serves the single-thread Godot export. The main branch runs tests and publishes automatically. |
| 1 | Playable | Illustrated 2D valley, pan, zoom, selection, minimap and touch HUD. |
| 2 | Playable subset | Physical timber, stone and gold runs. Farm-only food. Cottages, construction, beds, independent training queues and rally points. Paid rebuilding and free debris removal. Stewards repair standing buildings. Depots remain open. |
| 3 | Playable subset | Four seeded layouts, three sizes, generated thumbnails, random choice, protected crossings, independent returning fog, resource snapshots and last-seen structures. Home regions are fixed per size and opponent count. |
| 4 | Playable subset | Explorers, guards, archers, riders, rams, counters, group advance and hold, drag palisades, towers staffed by archers, destruction. Animated friendly gates and steward defense are playable. Stone walls unlock at Hall 3. Projectile travel damage remains open. |
| 5 | Playable | One to four NPCs. Seeded scouting, escorted siege waves, reserves, perimeter gates and staffed towers. Conquest requires the last standing Hall. Scouts score unexplored approaches around public starting regions. Square defenses remain predictable. |
| 6 | Partial | Three factions and five recruitment and attack timings. Four hall levels gate building upgrades. Free-for-all shares one difficulty setting. Each Hall level offers a permanent choice of one of three studies. Multiplayer remains free-for-all, including duplicate realms. |
| 7 | Partial | Realm, map, size and opponent setup, persistent preferences, three saves and autosave, results, a fully revealed post-match map and a replay. Persistent four-channel mixer with master mute. Extra settings and score history pending. |
| 8 | Early | Automated seed, defense, conquest, replay, mobile pacing and browser checks. Replaced per-frame WebGL mesh churn in a 36-unit archer raid. No physical iPad sign-off. |
| 9 | Pending | Web is the only configured export. |

## Cartography and five players
[Cartographer’s Guild](MAP_EDITOR.md) is a local-first prototype. Start from a generated map or empty terrain, paint with a choice of brush sizes, undo or redo, keep three drafts on the device and launch solo Conquest playtests. Halls and opening supplies stay fixed. Drafts have separate storage from saves. Sharing, custom Crown maps and custom multiplayer maps are pending design feedback. No new backend has been provisioned.

Up to five seats share one map. Humans can choose the same faction in a room. Colours are assigned in seat order and affect uniforms, portraits, health bars, the roster and minimap. Four or five players require 80×80 or 100×100 terrain. Touch Chromium verified painting, browser reload, launching and returning to a five-seat map. Five separate Chromium profiles joined with Rowan Kin and agreed on state at tick 160 using PeerJS and a temporary local test relay. Physical iOS, sustained five-way battles and cross-network quality remain unverified.

## Building demolition
Select a finished structure or construction site to demolish it in Settlement, Conquest, Crown or multiplayer. The confirmation describes the consequences. The home Hall and neutral Bastion are protected. Crews stop work on the removed tile and continue any other queued wall sections. Voluntary removal leaves no debris, refunds no materials and gives no combat score. A destroyed structure still uses the existing ruin and rebuild flow.

## Nightfall and the Crown
The day cycle affects every game. Contested matches add moonwolves. Watchtower sight falls from 12 to 9 and ordinary structures from 5 to 3. Solo and room hosts can choose the Crown victory rules. Breach the neutral Bastion, escort the bearer and hold the Crown in your Hall for five uninterrupted minutes. An unopposed eight-second raid can take it. Hall destruction remains a victory route. NPCs field siege groups, pursue the public marker and protect their Hall. Late campaigns set aside gold for rams.

Verified with the headless suite, two Expert Crown games, four Expert conquest games and touch Chromium. A locked two-browser room with one NPC synchronized through the opening builds on a test-only loopback relay. The five-minute multiplayer hold is covered by two independent simulated clients. Longer live-network matches and physical iOS testing remain open. The Crown marker is public by design. A direct transfer between friendly bearers is not implemented.

New Crown matches have a marked outer route. Explorers can pass the Bastion without taking its fire. Old saves retain their original shoreline. NPCs scout both flanks, raid discovered settlements and reserve resources for a Forge. Once a rival secures the Crown, idle troops gather at a common exit. The AI counts soldiers already committed separately from the next wave and can send smaller groups in the final minute. Human-built walls and gates can still block the road.

## Multiplayer beta
The [browser lobby](MULTIPLAYER.md) supports named open and password-locked rooms, invitations, two to five humans and up to three NPCs within five total seats. Host-led simulation timing, private camera and fog views, human commands and conquest are playable. Static hosting relies on PeerJS signaling and WebRTC connectivity. Guests can recover their seat in the same tab within 30 game seconds using authenticated replay (#37). A dedicated relay, long-match replay measurements and cross-device validation remain open.

## Constraints and next work
* Units share paths and can overlap in transit. Hall assault positions are distributed, with no general local avoidance. A* uses the true collision grid even in fog. Improve frontier exploration and strategic target choice. Test path service budgets during large battles.
* Most buildings occupy one logical cell despite overhanging art. Taps prioritize units and rear buildings over the Hall roof. Add footprint masks, gate corner pieces and maintenance of damaged buildings before more fortification types. Follow [asset reviews](ASSET_REVIEWS.md) for visual debt.
* Each realm has distinct crests, people, animated actions and buildings. Palisades now have distinct timbers, pillars and shield posts. Scaffolds and gates share geometry with realm trim. Military upgrades reuse the base art within a realm. Add more facings, death animations, work sounds and further tower occupancy cues. Water is tied to simulation time.
* The loader reads schemas 5–10. Schema 10 handles additional rivals. Schema 9 saves up to two rivals, map parameters, memory ownership and elimination. Old debris lacks type information and can only be cleared. Earlier prototypes remain incompatible. Browser storage depends on origin and can be evicted. Touch devices request a pause and autosave on loss of focus. Touch autosaves run every 15 game seconds. Resume is available on the opening screen. Validate Safari storage, audio, gestures, safe areas and sustained performance on physical devices before release.
* The demonstration re-simulates a strategy on seed 73. It is not a general recorder. Keep [cinematic shots](CINEMA.md) and pacing tests synchronized when changing balance.

## Urgent warnings
Hall hits refresh a single four-second warning independently of income notifications. The public Crown countdown turns red during theft. Tap either warning to jump to the threatened location without selecting a new unit. Rings mark only the local Hall or the public Crown. Verified simultaneous timber delivery, repeated hits, save restoration and theft interruption in simulation. Touch Chromium verified the Hall camera jump at 844×390 and the layout at 390×844. Physical mobile and live network checks remain open.

## Audio controls
Menu → Audio controls music, ambience, effects and voices. Settings migrate the prior Sound toggle. The session owns one mixer through restarts, with two music players for crossfades. Headless checks cover channels, interrupted fades and focus changes. Chromium verified a single running audio context after a gesture, touch mute, mouse drag and reload. The web export now suspends Web Audio on focus loss, hiding or page-cache entry and closes it on page disposal. A new foreground launch signals older copies sharing local storage to yield audio before Godot loads. Retest on physical iPadOS after quitting pre-fix windows once.

## Sound effects
Orders, deliveries, axe work, construction, archery, melee, rams and attack warnings have distinct synthesized cues. During the local Chromium raid check, the sampled peak was 0.154 at default levels and 0 after master mute. This is a short desktop browser sample, not a hardware loudness assessment.

## Dusk and adaptive ambience

The menu, day, night, combat, Crown and final-minute arrangements share a melody. Victory and defeat resolve it differently. On Web the first interaction starts the mix. The uncompressed Web pack grew from 8,996,500 to 10,589,980 bytes (1.52 MiB). The mix runs one or two music streams plus three ambience streams. A desktop headless simulation of 12,000 score updates took 0.32 seconds including frame waits, excluding real-time device decoding costs. Offline peak was 0.235 for the two-cycle arrangement. The owner approved the sound for now and reported overlapping music on iPad Home Screen relaunch. Chromium checks cover the browser lifecycle fix. The iPad relaunch still needs confirmation.

## Projectile feedback

Arrows mark the hit immediately and leave a shrinking trail. Rams strike with a larger expanding ring. The renderer uses the original positions and checks current sight along the path. A rider test compares match checksums after moving and removing the target with effects retained or discarded. A 40-second local Chromium raid at 844×390 held steady at 39 WebGL buffers and 12 vertex arrays. Physical phone readability is unverified.

## Defeat and destruction

Defeated units leave orders immediately. Their silhouettes fall for 0.8 seconds in live sight only. The existing faction art folds into the saved ruin over 0.6 seconds, with brief procedural flames and smoke at the edges. No new external assets. Staged Chromium review at 844×390 covered a guard, rider, archer and level-three cottage. The realm tests cover hidden casualties, cleanup, wall clearance and paid rebuilding after reload. The projectile test now sets the clock to full night and checks the computed darkness.

## Crown ownership

The Crown now carries the owner's colour on the map and minimap, with a ring at the public bearer cell. Hidden unit details stay private. Theft and hold clocks share a tile, with a shrinking bar for the last minute. Ownership announcements take priority over a simultaneous delivery. The solo siege and duplicate-faction host and guest simulations cover death, recovery, garrison versus ground defense, interruption and a completed steal.

## Army spacing

Groups moving to open ground spread onto connected cells. At a gate or within four waypoints of arrival, troops sharing a waypoint slow down behind a closer unit. This is soft spacing, so tight queues can still briefly overlap. Workers keep their existing routes. Seed 73 tests with three rams, three archers and three guards ended on nine distinct tiles instead of one at a gate, ford and Hall. None got stuck. The gate took 0.55 seconds longer to clear. See [the comparison](TESTING.md#army-spacing) for costs and limits.

## Choosing crowded targets

Hold for 420 ms and release to inspect overlapping friendly units, buildings, ruins and resources without issuing an order. The list shows unit IDs and grid cells. The occupied tower controls its sheltered archer. Quick taps prefer the nearest unit centre, with narrower tower and gate hit areas. Run scripts/picking_web.py after the suite to capture the Hall, archer tower, gate and unfinished wall beside timber. Reviewed all four in Chromium at 844×390 with mouse input and 390×844 with touch input.

## Interface size and seat markers

The match menu cycles through three saved sizes. The HUD limits enlargement to keep controls inside the available area. Minimap navigation, box selection and audio slider input use the same transform. Seat shapes follow lobby order on health bars, minimap units, the selected group and the live roster. Run scripts/hud_web.py after the suite for a staged five-seat Rowan Kin fight at night. Chromium checks include 720×375 and 375×720 with synthetic insets. Device cutouts and native safe areas remain unverified.

## Idle steward shortcut

The edge button and I key cycle through free workers by stable ID. Builders, queued wall crews, defenders, cargo carriers and eliminated seats are excluded. With an army selected, visiting a free worker offers a return to the previous group and camera. Tests cover depletion followed by delivery, a two-post build, defense, elimination and returning to the army. Run scripts/idle_web.py after the suite for mouse and touch checks.

## Army groups

The Groups panel gives touch and mouse players the same nine slots as the keyboard. Group membership follows stable IDs and drops defeated and garrisoned members. Solo saves retain their groups. New matches start empty and other commanders do not receive local group selections. The headless suite checks mixed groups, persistence and changing matches. Run scripts/groups_web.py after the suite to exercise the panel and keyboard in Chromium.

## Formations

Players can preview a line, square or spread and rotate it in quarter turns before issuing a ground move. Guards lead and archers stand behind the line. Exact legal cells are reserved before displaced troops take nearby open cells. Grey previews are provisional and do not inspect hidden obstacles. Troops use the usual route planner and can separate at different speeds. A sealed destination can still be unreachable. The two-client test repeats orders on a ford and gate and checks settled positions. Run scripts/formation_web.py after the suite for the touch preview.

## Tactical orders

Patrol, Guard and Escort pause to fight within reach and resume after contact. Retreat suppresses attacks during travel. Blocked posts retry, while a failed retreat ends with a warning. The two-client test covers both patrol legs, melee beside a gate, retreat under fire, bearer movement, escort interruptions and stopping all four orders. Run scripts/tactic_web.py after the suite for touch patrol and mouse retreat.

## Repair crews

A damaged structure shows remaining HP, the current cost in timber and crew count. Each worker pays from delivered stock only on completing a batch. Workers resolve in simulation order and stop at full HP, exhaustion of timber or destruction. The AI sends one hand at a time through the same command. Tests cover the Hall footprint, multiplayer gate damage, interruption, short stock, simultaneous workers, ruin versus demolition, save continuity and AI spending. Run scripts/mend_web.py after the suite for the Hall controls in Chromium.

## Production queues

The Queue panel lists three recruits per page with progress, total remaining game time at current levels and full refunds. Stable order IDs survive saves. Legacy queues receive IDs on load. A stale or duplicate cancellation cannot affect a replacement. Tests cover parallel barracks, cottage loss, zero opening food, active and waiting cancellations and two-client agreement. Run scripts/recruits_web.py for a paused Hall with four orders.

## Hall research and production

All four Hall levels have three choices each. Starting a study commits that level. Earlier levels can be chosen later. Original study IDs and paid bonuses survive loading, including old Saffron games with both Iron hinges and Remounts. New Saffron games offer Remounts in place of Apprentices. Pack frames and Iron hinges still gate the Rowan and Slate specialists.

Hall 3 unlocks Sawmills, Stone Quarries and Gold Mines in Build → Settlement. They share the Farm timer and increase output through four building levels. Only finished Farms produce food. Rival planners can spend surplus resources on later Halls, industry and studies. Costs, yields and study times need human balance playtests.

All 45 headless suites, both cinema preflights and the web export passed. Chromium showed the Hall requirement, payment and excluded choices at 844×390 and all five cards at 390×844. The three independent building reviews passed after raising construction progress bars above scenery. See [testing](TESTING.md#hall-choices-and-passive-production) and [asset reviews](ASSET_REVIEWS.md#hall-3-production). Physical phones, Safari and cross-network play remain unverified.

## Slate Concord playtest

Iron Wardens require Iron hinges. Their square shields and the wall clasp are original procedural drawing in ui/world.gd using the existing Guard poses and seat colors. No external assets. The [breach comparison](TESTING.md#keystone-breach-comparison) covers stacking, flanking, equal-cost Guards and AI deployment. Run scripts/warden_web.py after tests for the Chromium comparison.

## Rowan Kin playtest

Thornbows reuse the Archer poses with a procedurally drawn longbow and seat-colored sash in ui/world.gd. No external assets. New saves retain explicit seat choices in same-realm duels. Run scripts/thorn_web.py after tests to compare the two seats. See [Wildwood trials](TESTING.md#rowan-on-wildwood) for the AI comparison and a possible starting-position advantage.

## Saffron Host playtest

Windriders reuse Rider poses with an original streaming seat-colored pennant drawn in ui/world.gd. No external assets. Remounts is a Saffron choice at Hall 2. Run scripts/wind_web.py after tests for opposing pennants and the Stable and Hall prices. The [reinforcement comparison](TESTING.md#windrider-reinforcement) covers timing and defensive counterplay.

## Rival plans

Scouts compare unexplored ground near seeded waypoints, avoid known threats and retry elsewhere after a missed lookout. A lost wave temporarily raises the cost of repeating its objective. The planner can target an observed flank and seek another Forge site. Scoring reads local exploration and remembered buildings. The shared pathfinder handles physical obstacles. Tests hide, reveal and remove a tower, block a route and wipe out a siege force. See [mirrored results](TESTING.md#rival-scouting-and-recovery) for limitations. Chromium exercised the touch free-for-all flow in both orientations.

## Stone defenses

Wall levels three and four use masonry. The existing upgrade adds 100 base HP beyond normal level scaling. Old saves retain absolute damage. Drag building, friendly gates, Warden protection and paid rebuilding still use the Wall type. In tests/stone.gd a Ram breaches a level-two Rowan wall (260 HP) at tick 56 and a level-three wall (400 HP) at tick 84, measured from first impact. Tests also cover upgrade gates, passage, hostile detour, tier restoration and save migration. See [independent art review](ASSET_REVIEWS.md#stone-wall-upgrade).

## Opening screen

The main menu uses the existing valley with a gentle camera drift and animated water, capped at twelve redraws per second. The preview does not tick the simulation. Skirmish keeps the map, opponents, size, realm and difficulty options. Learn to Play spans the first row. Settlement and Skirmish sit above Multiplayer and Campaign, with Map Editor and Settings on the bottom row. Continue appears beside the title when an autosave is available. The siege replay runs only through an internal check. Manual saves remain available through Settings. Verified Campaign, editor return, Settings and portrait resume in desktop Chromium touch emulation with scripts/menu_web.py. The internal replay reached victory. Physical phone testing remains open.

### A New Home (#30)
The original settlement guide remains available to existing saves. Free Settlement remains available in Skirmish. Headless tests cover both opening orders and the zero-food gate. Local Chromium covered restart and skip in landscape. A physical phone playthrough remains outstanding.

### Development workflow
[Session handoff](HANDOFF.md) links the live roadmap and explains focused checks and one full release rehearsal per batch. The local wrapper leaves CI and gameplay unchanged.

### First Siege (#31)
Skirmish → Crown → Practice opens the guided Crown duel. The camera frames each group and its destination before movement. Select the gold-highlighted unit and tap the mint target. Send a lone Guard and then an Explorer down the same road to see who draws fire. Train the Hall defender at the Barracks with farm food and delivered gold. The Ram brings Guards and a Rider. Use that Rider for recovery and target the raider with the trained Guard. Reaching the door interrupts theft even before the first strike. Other map taps have no effect. Orders run at 1.5× and pause between decisions. Explicit moves and assaults into Bastion range use direct legal paths. Passing traffic still avoids fire. The lesson stages dusk, a weakened Bastion, an ambush and a doorstep raid. The normal simulation handles sight, staffing, siege damage, pickup, delivery and theft interruption. Exit discards the session without saving or recording a match. See tests/first_siege.gd and scripts/lesson_web.py. Chromium touch emulation does not establish physical Safari performance or newcomer comprehension.

## Save recovery (#39)

Manual saves and autosaves stage a checksummed record, read it back and rotate one good copy before publishing. Loading falls back automatically and warns that the latest progress may be missing. Existing length-prefixed schemas 5–10 remain readable. The checksum detects accidental damage, not deliberate edits. Editor drafts use separate files.

Web saves live in this browser profile on this origin (scheme, host and port). A different origin starts empty. Return to the original site and profile to look for missing slots. Clearing site data or browser eviction can remove both generations. Wait for browser storage to sync before closing. If a write fails, allow storage or free space elsewhere and save again.

## Local history (#32)

Settings → Local history shows one shared commander per browser origin or local installation. Edit the name, tap the crest to cycle realms and save. Older and Newer browse finished battles. Favorite realm uses games played, with ties going to the first to reach that count. Each delivery to the Hall counts as a capture, even if another seat later wins. Free play has no final result. Lessons, Watch Siege and editor tests earn no records.

Career v1 stores results by match ID outside the slots, using the same checked writes and one backup. Reloading a new match from any slot preserves its ID. Pre-feature saves use a fingerprint of the loaded snapshot, so distinct old snapshots cannot be linked reliably. Unavailable writes leave changes in memory with a warning. Clearing site data removes the profile. Use one tab at a time.

Run scripts/verify.py release menu career. Inspect build/history.png and build/history-portrait.png for Ada, one victory and eight trained after playing the same autosave twice. Browser checks use simulated touch.

### #4 B3 • Rewards and results (#33, #34)

Settings → Local history → Banners shows four one-time honors. Farm production earns Wheat, successful Hall theft Raven, victory with a surviving Hall under 10% Oak and beating four Expert bots Lion. Defeat can earn the first two. The profile derives level (1 plus unique honors) and banners from recorded matches. No backfill for old history. Older saves retain existing food earnings but have no earlier theft or timeline entries.

Skip the 1.8-second ceremony or let it finish. Timeline pages show five events each, numbered by seat, with hold durations in minutes and seconds. View map → Stats returns to results. Eliminated guests use the host simulation clock. Rehearse with scripts/verify.py release menu career editor and inspect build/history-*.png. Browser fixtures use disposable profiles and simulated touch. Online tests cover simulation outcomes including spectators. Physical Safari and cross-network spectator presentation still need device checks.

## Portable maps (#38)

The web editor exports six terrain fields and imports into a fresh, unsaved preview. The browser checks file size, encoding and JSON before the editor verifies the terrain, protected starts and paths. Existing slot confirmation and temporary-file replacement apply. See [map sharing](MAP_EDITOR.md). Chromium touch emulation does not establish physical Safari picker or download behavior.

## Camera and Skirmish (#99, #101)

At 844 × 390 and 390 × 844, start at 1× with fingers 100 px either side of center. Move the left finger 40 px right and the right finger 80 px right. The midpoint drifted 84 px. Lifting the left or right finger and panning 10 px produced another 280 or 40 px of error respectively. The camera now maps the previous midpoint to the current one and pans from the remaining contact. The interface test measures under 0.001 px error before display rounding and checks wheel anchoring through both limits. Verify on hardware in #41.

Skirmish keeps Back, realm and match settings and one action per mode. Continue, Multiplayer and Map Editor stay on the opening menu. With an autosave, choose Skirmish → Settlement for free play. The editor check now selects rivals, returns to the opening menu and opens Map Editor there.

## Connected walls (#100)

Choose Build → Wall. Tap corners or drag the first stretch, then tap or drag to each new endpoint. Pinch to zoom and pan without adding a bend. Undo removes one point. Cancel discards the plan. Gold shows the proposed path, blue marks existing connections and red flags blocked sections. Build confirms the entire outline once.

Each plan allows 32 points and 128 distinct tiles. Diagonal strokes use edge-connected steps. Retracing, closing a loop and crossing owned walls or gates incur no duplicate charges. The first selected steward must reach a work square for every new section after the foundations block movement. Confirmation rechecks access, visibility, occupancy and timber. The normal saved construction queues carry the work through reload.

### Reproducible web opening (#46, #47)

The match menu offers a copyable report and GitHub form. Only fixed labels, numeric game state and coarse browser and viewport details are included. Seed 73 on River Valley reproduced the same farm placement in fresh Chromium profiles. The touch gate checks zero food, a finished farm, positive food and persisted state after Continue. A blank canvas failed locally with screenshots and a traceback. See [testing](TESTING.md) for replay limits and the negative control. Physical Safari remains unverified.

### Web performance settings (#40)

In Settings, tap Effects to switch between Full and Reduced. Reduced removes chimney smoke, drifting leaves, chips, ore sparkle, ambient tree sway and moving water. Harvest feedback, tool motion, projectiles, warning rings and fog remain. Battery saver enables Reduced, slows the menu backdrop to 4 Hz and limits quiet world redraws to 10 Hz. Input, sight updates and active alarms bypass that limit. Switching Battery saver off restores your previous effect preference. Choosing Full turns Battery saver off. Both preferences stay on this device across matches and reloads.

See [web workload measurements](TESTING.md#web-workload-measurements-40). Frame and tick rates on the software renderer fell short of real time under load. Actual battery savings, sustained performance and thermal behavior need device checks in #41.

### Balance review (#43 and #3 T1)

The [paired trials](BALANCE.md) finished 18 of 20 matches in 25 game minutes. Keep the existing research-gated specialists. Follow up on Rowan's six duel Conquest wins and the two timeouts (Frontier 109, Wildwood 117) before broad tuning. The regular suite now destroys an AI's first sortie and checks that a new recruit marches on its next attempt.

### Credits and review footage (#45, #48)

Settings → Credits & data links the exported notices. Host and Join explain local saves, signaling, IP exposure and host trust. See the [inventory](CREDITS.md) and [capture procedure](CINEMA.md#crown-match-for-review-48). The private 25-second review cut follows a real bot match through the first farm, Bastion breach, escort, theft, night defense and coronation. It is accelerated desktop footage with an original music mix. Five desktop and five simulated portrait stills accompany it. No media was published.

### Home, multiplayer and Local history menus

Home checks the validated autosave or its recovery copy against completed match IDs on entry. Manual loading stays available. Room choices cycle with a tap or arrow keys and reuse Skirmish crest cells 79, 1079 and 2079 from the existing project atlases. Local history keeps the name, crest and Save row near the top before keyboard focus.

All 38 Godot suites and both cinema checks passed. The web export and touch-emulated Chromium checks covered completing a saved match, returning to Learn to Play, persisting a name change and reviewing portrait and landscape layouts. Verify the software keyboard on physical phones and Safari separately.

## Shore-to-shore bridges
Stewards can drag or tap two open banks with uninterrupted visible water between them. Straight spans cost 12 timber per water cell. A steward works from the first end, and the world grid opens for all seats on completion. Finished crossings are permanent. Bots can cross but do not plan new bridges. The first version supports player construction only, without scenario pre-placement or demolition of completed crossings.

tests/bridges.gd covers fog, invalid geometry, overlap, cancellation, payment, save and reload during and after work, routes for both seats, queued online orders and matching checksums. scripts/bridges_web.py captured the construction menu, preview, payment and completion on seed 73 in Chromium at 844×390 with touch taps and a mouse drag. A 24-timber crossing left 46 from 70. The local rooms loopback also ran with two browser clients. Native rendering checks used a virtual display. Physical touch dragging, mobile Safari performance and live remote peer play remain unverified.

## Construction tabs and raised bridges
The Build panel opens on Settlement. Military groups the four troop producers. Structures groups Wall, Gate, Bridge and Watchtower. Fixed tabs and Back stay in place when changing categories. Settlement shows beds or production per harvest. Wall and Bridge show per-tile timber prices before placement.

The bridge deck now rises above the water. The world renderer interpolates walker and moonwolf heights between tiles, keeping rings and hit boxes aligned without changing pathfinding or saves. The menu icon shares the same renderer. Chromium tests cover switching tabs, inspecting a locked Stable, selecting Bridge on Structures and dragging between banks. Native checks cover 320×568, 390×844, 844×390 and 1180×820. Physical iOS touch and Safari performance remain unverified.
