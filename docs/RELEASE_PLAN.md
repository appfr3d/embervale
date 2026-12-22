# Embervale release plan

A steward brings home the last load of timber for a cottage. Dusk falls as the first guards leave through the gate. By nightfall an army has broken into the Bastion and the player has to decide whether to chase the Crown or stay home to protect the Hall. That decision is the heart of Embervale.

The first web release should make building a home satisfying on its own, teach players to command an army on a phone and make the Crown worth fighting over. A player should be able to put the game down after a battle and explain why they won or lost.

## How to use these briefs

Find the issue number below. Read its whole section and the introduction to its release. The [GitHub roadmap](https://github.com/appfr3d/embervale/issues/1) tracks live priorities, dependencies and completion. Read the current issue and the owner's latest comments before implementation and again before merge. Keep evidence with the issue. If a decision changes, update the relevant brief so the next session inherits it.

These are design proposals. Examples illustrate a first experiment. Costs, timing, bonuses and exact controls remain open unless established by the game or the owner. Compare with [current progress](PROGRESS.md), [game rules](GAME_DESIGN.md) and the [engineering roadmap](ROADMAP.md). Keep prototypes isolated until playtests support enabling them.

| Stage | Player experience | Issues |
| --- | --- | --- |
| [0.8](#08-game-feel) | Hear danger and act on it quickly | 7–17 |
| [0.9](#09-strategy) | Choose a realm and a way to win | 18–28 |
| [0.95](#095-beta) | Learn the game, return to it and play with friends | 29–34, 37–38 |
| [1.0](#10-web-release) | Finish and resume matches on supported hardware | 39–49, 99–101 |
| [Later](#future-expansions) | Explore independent ideas after web launch | 50–55, 57–59 |

## 0.8 Game feel

[Tracker #2](https://github.com/appfr3d/embervale/issues/2) · Test the whole sequence on a small screen. While ordering troops away from home, hear a threat, locate it, select a defender and react in time. The same decisions must be possible with sound muted.

### [7](https://github.com/appfr3d/embervale/issues/7) · Urgent warnings

A load of timber arrives on the same tick that a ram strikes the Hall. The danger must survive the delivery message. Keep one actionable warning per threat, mark its location on the minimap and let a tap return the camera there. Clear it when danger passes. A warning can identify the damaged building without disclosing the hidden attacker.

### [8](https://github.com/appfr3d/embervale/issues/8) · Audio controls

Give music, ambience, effects and voices separate levels under a master mute. A player who turns off music should still hear work and alarms. Keep settings through reloads. In a browser, use the first gesture to unlock playback and resume a single mix after a call or tab switch. Keep the audio system outside the simulation.

### [9](https://github.com/appfr3d/embervale/issues/9) · The sounds of work and war

Give a short acknowledgment when an order is accepted. Let the player hear the axe at the tree, then the timber arriving at the Hall. Save a distinctive horn for danger. When 36 archers loose a volley, combine nearby shots and vary their timing or pitch slightly so the volley reads as one event. Check whether a Hall warning still cuts through.

### [10](https://github.com/appfr3d/embervale/issues/10) · A continuous living score

Give the valley a short original melody that can sound welcoming at home and urgent during a siege. A starting palette is plucked lute, soft strings and a breathy wooden flute. Leave space for birds and the sound of labor. A familiar phrase returning during coronation should recall the first settlement.

| Moment | Music | World sound |
| --- | --- | --- |
| Menu to settlement | Introduce the theme, then thin it to a quiet accompaniment | Fade into the river, breeze and occasional birds |
| Dusk and night | Keep the pulse, trade the high melody for lower strings | Birds give way to crickets. Reserve wolf warnings for actual danger |
| Combat | Bring percussion in over a phrase, ease it out after sustained calm | Keep weapon impacts local and leave room for the alarm |
| Crown held | Return the theme with a stronger rhythm, build toward the final minute | Let the theft cue cut across the score |
| Hold interrupted or won | Release the tension on a steal or resolve the phrase at coronation | Clear the old owner's countdown cues immediately |

Prepare loops that meet cleanly at the bar line, with matching tempo and key for layers that play together. Fade between unrelated cues. Keep ambience running independently, with occasional calls on varied intervals. Avoid restarting the score on every hit. A player zooming across the map should hear gradual changes in nearby water and work sounds.

Listen through several loop boundaries, two day cycles, repeated steals, pause, backgrounding and return to menu. Check for clicks, duplicated streams, a permanently urgent score and fatigue on headphones and phone speakers. Measure the web download and memory impact. Use original or cleared material and record its source and license. Paid generation requires separate approval.

### [11](https://github.com/appfr3d/embervale/issues/11) · Projectile feedback

A player should be able to trace an arrow back to a visible archer and recognize a ram impact even at low zoom. Align the visual impact with the existing damage event. Test a moving rider and a target that dies before the visual finishes. Clip effects at the limits of the viewer's knowledge.

### [12](https://github.com/appfr3d/embervale/issues/12) · Defeat and destruction

Give soldiers a short fall and buildings a readable collapse into the correct ruin. Leave the breach visible through the smoke. Selection, pathing and paid rebuilding should follow the simulation immediately, even if the drawing is still fading.

### [13](https://github.com/appfr3d/embervale/issues/13) · The Crown under pressure

Make the bearer visible by silhouette, a restrained glow and an owner marker. During a hold, distinguish five minutes to victory from eight seconds to theft. Show why a ground defender stops theft while an archer in a tower can only shoot. Try several drops and pickups in quick succession and check the marker, timer and sound all follow the current owner.

### [14](https://github.com/appfr3d/embervale/issues/14) · Army spacing

Send a ram, archers and guards across a ford and through one friendly gate. Aim for a short queue at the choke and distinct destinations on the far side. Keep a steward's route home viable. Compare stuck units, time to clear the gate and simulation cost against the same seed before changing spacing.

### [15](https://github.com/appfr3d/embervale/issues/15) · Picking through roofs

Let a player rescue a worker standing behind a Hall without repeatedly selecting the roof. Make the chosen target obvious before committing an order. Include an unfinished wall beside a tree and an occupied tower in the same picking tests. Preserve mouse and touch parity.

### [16](https://github.com/appfr3d/embervale/issues/16) · Readable commanders

Try five players using Rowan Kin after dark. Use consistent seat badges or shapes on units, minimap and roster so players can tell allies from rivals without relying on hue. At the largest HUD scale, leave room for a tap on the battlefield and keep timers and costs readable.

### [17](https://github.com/appfr3d/embervale/issues/17) · Idle workers

When the last tree in a patch falls, surface the newly free worker even if the army is selected. Let players cycle through available stewards and return to the battle quickly. A carrier on the way home or a builder walking to the next wall segment is busy.

## 0.9 Strategy

[Tracker #3](https://github.com/appfr3d/embervale/issues/3) · Each realm should ask a different question. Where will Slate hold? Which route will Rowan take? When will Saffron strike? Give an opponent a visible way to answer each one. The same rules, costs and information apply to the AI.

### [18](https://github.com/appfr3d/embervale/issues/18) · Army groups

A player leaves guards at the Hall, sends riders to raid and switches back when the horn sounds. Let them recall either group on touch as easily as on a keyboard. Distinguish selecting a group from centering on it. Avoid reusing a fallen unit's place for an unrelated recruit.

### [19](https://github.com/appfr3d/embervale/issues/19) · Formations

A line screens archers, a compact square protects a rally point and spread reduces exposure to a rider's swing. Preview the occupied ground, compress through a gate and reform in open space. Show the closest legal arrangement when a river blocks part of the requested shape.

### [20](https://github.com/appfr3d/embervale/issues/20) · Tactical orders

Patrol covers a road between two points. Guard stays near a place. Escort follows a moving bearer. Retreat breaks contact toward a chosen safe point. Specify how far a unit may chase and what it does when its charge falls or disappears. An escort should never follow a newly hostile bearer through fog by accident.

### [21](https://github.com/appfr3d/embervale/issues/21) · Repair before the breach

A steward spends time and materials keeping a damaged gate standing. Show the expected cost and what interruption consumes. If the gate falls during repair, stop the job, open the breach and offer the established ruin actions. Avoid giving a free rebuild or charging twice.

### [22](https://github.com/appfr3d/embervale/issues/22) · Production queues

If a rider is needed urgently, show which stable can produce it first. Show the active recruit, waiting roles, reserved beds and the exact refund before cancellation. Confirm that canceling in one building leaves another building's queue alone, including when a cottage just fell.

### [23](https://github.com/appfr3d/embervale/issues/23) · Research and the four Hall levels

Offer a few decisions that compete for materials. For example, invest in supply trips, harden a gate or save for an earlier siege. Relate each choice to a visible change in play. Make it clear whether a benefit affects one building, existing units or future recruits. Keep level requirements and effects visible before payment.

Use this research system to test the next three realm ideas separately. Preserve the basic troop counters and existing realm bonuses as the comparison case. A unique unit should have an opportunity cost even when the player can afford it.

### [24](https://github.com/appfr3d/embervale/issues/24) · Slate Concord and the Iron Warden

An Iron Warden is a proposed slow, expensive infantry defender with a tall squared shield and a visible seat-colored panel. **Keystone** could let a stationary Warden brace beside a finished friendly wall, reducing incoming damage to that segment. Mark the protected segment. Moving or dying ends the benefit. Try allowing only one benefit per segment and keep repairs separate.

Rams approach the north wall while riders circle east. Leaving the Warden in place buys time for archers. Moving it opens a breach. Compare breach times with ordinary Slate defenses, one Warden and an equal-cost group of Guards. Test overlapping Wardens and a second attack elsewhere. Tune the unlock and price so a siege can still succeed.

### [25](https://github.com/appfr3d/embervale/issues/25) · Rowan Kin and the Thornbow

A Thornbow is a proposed lightly armored ranged scout and ambusher. Give it a long bow silhouette and visible seat fabric. **Canopy paths** would let it reposition faster along a living tree line. Try a bonus beside trees that ends when the last adjacent tree is cut. Keep blocked cells blocked. An enemy can clear a flank or catch the unit in open ground with riders.

Compare the same ambush before and after logging, using both tree families. Check whether the existing Rowan vision and bow bonuses already give enough advantage. Record whether opponents could identify the unit and find a response before losing their army.

### [26](https://github.com/appfr3d/embervale/issues/26) · Saffron Host and the Windrider

A Windrider is a proposed mobile raider with a recognizable streaming pennant. The player should want to strike a distant supply line and withdraw before Guards arrive. **Remounts** could shorten the wait for a replacement at a stable after research. Keep the food, gold, beds and independent queue costs visible.

Compare a second raid against the same defended ford with and without Remounts. Measure how long the defender has to recover. If massing riders beats prepared Guards head-on, reduce the advantage before expanding the mechanic.

### [27](https://github.com/appfr3d/embervale/issues/27) · Rival plans

Make an unsuccessful raid teach the rival something it could actually observe. A scout sees a staffed gate, so the next wave looks for a flank or saves for a ram. Compare identical seeds where only an unseen defense changes. The rival should not react to a secret it has yet to discover.

### [28](https://github.com/appfr3d/embervale/issues/28) · Stone walls

Test a costly late upgrade on a timber perimeter with a corner and working gate. Show how continuous masonry connects and where a ram can open a breach. Distinguish the value of upgrading the wall permanently from stationing a Warden there temporarily. Preserve the correct tier in ruins and follow the building review process.

## 0.95 Beta

[Tracker #4](https://github.com/appfr3d/embervale/issues/4) · Follow a new player from the first menu to the end of a match and the next day's return. Then face a friend in a free-for-all. Every human and NPC is an independent rival. Keep each seat’s orders, vision and victory separate even when realms match. Reconsider cooperative play only if players ask for it after launch.

### [29](https://github.com/appfr3d/embervale/issues/29) · First screen

Let a returning player continue a save in one action. Give a newcomer a clear way to learn and an experienced player a direct route to skirmish settings. Surface multiplayer, the editor, settings, Watch Siege and earned achievements without asking everyone to choose a map first. A lightweight settlement backdrop can show what they are about to build.

### [30](https://github.com/appfr3d/embervale/issues/30) · A New Home

The first mission should answer “Why can't I train anyone?” Start with zero food. Place a farm, send a second steward to chop and follow the delivery home. Let the player see the difference between a finished farm producing food and a worker carrying timber. Add beds and train two stewards. Advance on outcomes so an early action counts. Preserve free Settlement play.

### [31](https://github.com/appfr3d/embervale/issues/31) · First siege

Stage a safe practice encounter. Compare a lone Guard and an Explorer on the same road, observe the change in sight at dusk, staff a tower, then train a Guard at the Barracks before bringing a Ram and escort to the Bastion. Recover a dropped Crown with the Rider from the siege party. Have the trained Guard attack the raider directly and show that reaching the door interrupts theft. Explain why destroying every rival Hall remains a second way to win. Frame each group and its objective before movement. Let the player select the highlighted unit and tap only the intended destination or attack target. Run practice at 1.5×. Keep practice shortcuts out of live matches.

### [32](https://github.com/appfr3d/embervale/issues/32) · The returning commander

A player sharing a device should know where their local name, crest and history live. Record each completed game once, including the realm, outcome, victory route, time, units trained and Crowns captured. A replay, imported map test or repeated results visit should leave career totals alone.

### [33](https://github.com/appfr3d/embervale/issues/33) · Achievements

At the first recorded finish per match, award First Harvest for any Farm food produced and Crown Thief for completing a doorstep theft, even on defeat. The Last Stand requires victory with positive Hall health strictly below 10% of its current maximum. Against All Odds requires victory against four Expert bots. Each distinct honor unlocks a local banner and adds one level, from 1 to 5. Keep these in Local history so army markings stay seat-specific.

### [34](https://github.com/appfr3d/embervale/issues/34) · Coronation and defeat

Show how the match turned. A short timeline can mark the breach, the first bearer, a theft and the decisive hold. If a Hall fell before the clock ran out, state which objective ended the match. Let players skip the ceremony, inspect the revealed map, start again or return to their editor draft.

### [37](https://github.com/appfr3d/embervale/issues/37) · A guest returns

A guest takes a call while the host keeps playing. Display the grace period, recover the original seat safely, then reconcile the state before accepting commands. A repeated order cannot spend the same resources twice. Verify that a returning guest keeps their own fog and cannot control another seat with the same realm. Explain what happens after a timeout or when the host leaves. Host migration has its own later decision.

The return action uses the original browser tab. Keep a seat for 30 game seconds after its last acknowledgment. Use a per-seat challenge and replay the host’s accepted orders before enabling new ones. See [multiplayer](MULTIPLAYER.md) for storage, expiry and host departure.

### [38](https://github.com/appfr3d/embervale/issues/38) · Portable maps

A map maker should be able to send a valley to a friend without sharing a save. Export the [versioned terrain format](MAP_EDITOR.md). On import, preview size, starts and connectivity before replacing a draft. Preserve the existing draft if validation or writing fails. Try a malformed file and a five-seat round trip.

## 1.0 Web release

[Tracker #5](https://github.com/appfr3d/embervale/issues/5) · Record the tested commit, scenario, expected and actual result, hardware and any limitations. Use the [testing guide](TESTING.md) for repeatable setups. Preserve failed examples so a fix can be verified against the same conditions.

### [99](https://github.com/appfr3d/embervale/issues/99) · Stable zoom

Pinch toward a worker, release one finger and pan. The map should follow the gesture without a jump or a stray order. Reproduce the reported problem first. Compare moving and stationary pinches with wheel zoom near the screen edges and limits. Share phone viewport checks with #101 in P1.

### [101](https://github.com/appfr3d/embervale/issues/101) · Focused Skirmish setup

Keep the opening menu intact. A player choosing Skirmish should see match choices, a clear way to start and a way back. Remove duplicate Multiplayer and Map Editor shortcuts. Check access to every mode, including free Settlement when Continue is available.

### [100](https://github.com/appfr3d/embervale/issues/100) · Connected walls

In P2, trace a wall around a bend in the river, turn back to an existing gate and close the enclosure in one plan. Show the whole route and cost before committing. Diagonal drags need connected steps. Verify movement through gates, blocked corners, construction access and identical results in a guest room.

### [39](https://github.com/appfr3d/embervale/issues/39) · Recoverable saves

Interrupt a write midway through a large match. Resume should offer the last intact game and explain any lost progress. Validate the new data before discarding the previous good copy. Check old saves, quota exhaustion and a missing browser origin. Explain that clearing browser data can remove every local copy.

### [40](https://github.com/appfr3d/embervale/issues/40) · Performance options

Use the archer raid to isolate rendering costs and the 200, 500 and 1,000 mover scenarios to measure simulation load. Repeat on a large map with effects on and off. Record frame times, memory and 20 Hz tick pacing. A battery option can simplify smoke and water while keeping a raid equally visible and simulation outcomes identical.

### [41](https://github.com/appfr3d/embervale/issues/41) · Real mobile sessions

Test a long siege for 30–60 minutes on physical iPhone, iPad and Android hardware. Record browser and OS versions, heating symptoms, slowdown, rotation, safe areas and resumption after interruption. Treat desktop touch emulation as a separate check. Mark unavailable devices as unverified.

### [42](https://github.com/appfr3d/embervale/issues/42) · Live rooms

Play a duel and a five-player free-for-all across real networks. Cover open rooms, locked invitations, duplicate realms, a guest interruption and a full five-minute Crown hold. Also test a mixed room with independent NPC rivals. Compare seat assignments and settings before play, then elimination, spectator behavior and final results across clients. Record reachability failures and how the room ended. Remove names, invite data and addresses from reports. See the [current trust model](MULTIPLAYER.md).

### [43](https://github.com/appfr3d/embervale/issues/43) · Balance

Swap starting positions and rerun seeds across layouts, sizes, difficulties and enabled realm choices. Compare time to contact, resource exhaustion, victory routes and stalls. Inspect a lopsided seed before changing unit stats. A blocked ford and an overpowered rider can produce the same win rate.

### [44](https://github.com/appfr3d/embervale/issues/44) · First-time playtests

Give a new player a goal, then watch without coaching. Record the first action that fails to convey its purpose, especially the first harvest, the first bed shortage and a contested Crown. Repeat the same steps with new players after changes. Keep observations anonymous.

### [45](https://github.com/appfr3d/embervale/issues/45) · Rights and privacy

Trace each shipped sprite, font, recording, track and dependency to its source and permitted use. Check the actual export for credits and notices. Explain device-local data, signaling, peer address exposure and the host's role before players join a room.

### [46](https://github.com/appfr3d/embervale/issues/46) · Reproducible bug reports

Put a copyable build identifier beside the map, seed and mode. A tester should be able to recreate a faulty ford from a report without a save. Keep secrets, names, addresses and invite links out of the copied text. Preserve multiplayer build compatibility checks.

### [47](https://github.com/appfr3d/embervale/issues/47) · Browser check before deployment

Serve the exact web artifact in CI. Start a game via touch, complete a farm, observe food arriving and reload a saved game. Assert the game state as well as checking browser errors. Demonstrate that a broken opening prevents publication and leaves useful screenshots and logs.

### [48](https://github.com/appfr3d/embervale/issues/48) · Show the game

Use the icon, screenshots and trailer to tell one story from first timber delivery through breach, escort and a night defense. Capture real play at readable scale. Keep [cinematic staging](CINEMA.md) separate, use cleared audio and show only features present in the advertised build.

### [49](https://github.com/appfr3d/embervale/issues/49) · Launch decision

Tie the device matrix, room results, balance findings, rights review and open defects to one candidate. Identify the last restorable build and rehearse recovery. Explain limitations in the release notes. After an approved [deployment](DEPLOYMENT.md), check the public URL, the actual build identifier and the first playable commands.

## Future expansions

[Tracker #6](https://github.com/appfr3d/embervale/issues/6) · These proposals can be explored independently. They carry no commitment to build a service, incur costs or publish to stores.

### [50](https://github.com/appfr3d/embervale/issues/50) · The Embervale Chronicles

The people carry embers from a lost capital. Each mission teaches them one more way to protect a new home. After **A New Home**, build **Beyond the River** first. Have the player scout a ford, protect a distant supply route and return with materials. Test restart, completion and unlocking the next mission.

| Chapter | Lesson |
| --- | --- |
| Beyond the River | Scout the ford and keep a route open for 30 gold to reach the Hall before the caravan leaves in five minutes. |
| The Long Night | Use watchtower vision to intercept moonwolves after dusk. |
| The Broken Gate | Rotate defenders while stewards repair a breached entrance. |
| Enemy Territory | Establish a forward base to sustain a fortress assault. |
| The Three Realms | Scout two independent rivals before choosing whom to engage. |
| The Fallen Bastion | Screen a ram while it opens a breach for the army. |
| The Lost Crown | Escort a vulnerable Crown bearer home. |
| The Last Kingdom | Hold reserves to survive attacks from four rivals. |
| King of Embervale | Defend the Hall throughout coronation. |

The prototype uses the existing River Valley ford and a scenario dictionary for scouting, supplies and timeout. Learn to Play progress stays in local preferences. The separate Campaigns preview uses an [independent profile and mission manifest](SCENARIOS.md#campaign-preview-and-development-runs). A changed delivery target earns no story unlock. Player authoring and standalone launch UI remain optional work under #91 and #93.

### [51](https://github.com/appfr3d/embervale/issues/51) · Veterans

Try a visible, capped rank that makes a player want to withdraw an experienced soldier. Decide how garrison kills and assists count. Compare comeback chances after a lost battle. Drop a combat bonus if the first victory routinely decides the match.

### [52](https://github.com/appfr3d/embervale/issues/52) · A living settlement

Follow a steward from a waving Hall banner to a tree and home carrying timber. Try smoke, lanterns, distant birds and butterflies in that view. Keep the work readable at low zoom. Wildlife remains decorative and farms remain the only food source.

### [53](https://github.com/appfr3d/embervale/issues/53) · Weather

Use a single battlefield to compare mist, rain, a storm and snow. Keep the public Crown marker, targeting rings and seat colors readable. Measure the effect on phones and include reduced and off settings. Start with purely visual changes.

### [54](https://github.com/appfr3d/embervale/issues/54) · Places worth fighting over

Try a neutral ruin beside a ford, then test a bridge that can be destroyed. Ask whether control changes the player's route. Remove the bridge with a bearer on the far bank and verify there is still a way home and a viable AI plan.

### [55](https://github.com/appfr3d/embervale/issues/55) · Custom matches

Test a local map with Crown, then a private room. Agree on the exact validated terrain before play and reject mismatched revisions. Verify protected starts, a clear Bastion site and safe access for every seat. Leave the original draft untouched.

### [57](https://github.com/appfr3d/embervale/issues/57) · Network choices

Separate three failures. A host leaving needs a handoff plan. Two friends unable to connect may need relay coverage. Competitive matchmaking raises questions of authority, privacy and abuse prevention. Compare costs and risks before choosing any service.

### [58](https://github.com/appfr3d/embervale/issues/58) · A map library

Observe how players exchange files before building a gallery. Compare that workflow with searchable revisions, ownership, moderation and removal. Decide what happens when the creator edits a map that friends still play.

### [59](https://github.com/appfr3d/embervale/issues/59) · Native platforms

Compare Windows, macOS, Android and iOS against the web game. Choose one first target based on demand, controls, storage, multiplayer compatibility, signing and test access. Rehearse installation, upgrade and interruption before considering store distribution.
