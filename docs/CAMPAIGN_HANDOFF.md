# Campaign handoff — The Fall of Embervale

**Next session · M2 — Build Beyond the River with contested mining, capture and source-specific deliveries.** Check current main and the session log before starting. This is a design and implementation plan. No mission or playtime is certified by this document.

## Paste into a new session

> Work on The Fall of Embervale in appfr3d/embervale. Read AGENTS.md, docs/HANDOFF.md and docs/CAMPAIGN_HANDOFF.md. Use the campaign work queue below. Take the named batch or the next ready one. Check current main, related GitHub issues, owner comments and existing work first. Build and verify one batch. Keep scenario rules reusable by community authors. Update the queue, session log and next-session line with evidence, remaining gaps and the next concrete task. Preserve unrelated work.

To request a specific mission, append for example “Build M3, The Long Night. Use a standalone scenario test if M2 is unfinished.” If a capability is missing, implement the smallest reusable part that unblocks that mission and record what remains.

## Creative direction

> The capital has fallen. Three rival realms fight over its remains, and the wilderness grows increasingly dangerous. Lead the survivors into the valley, reclaim their lands and restore the kingdom.

A separate single-player campaign available from **Campaigns**. Start with a functioning settlement and meaningful military decisions. Leave Learn to Play, A New Home and First Siege independently accessible. No tutorial prerequisite, scripted taps or lessons on basic controls.

Tell the story through changing terrain, occupied settlements, visible threats and the outcome of each battle. Use a short skippable opening, clear objectives and a closing line that leads into the next map. No named heroes, dialogue trees, branching plot or persistent armies required.

This six-mission plan supersedes the ten-chapter Last Bell story for Campaign I. Keep the earlier drafts as reference. The old ford lesson from [#50](https://github.com/appfr3d/embervale/issues/50) and [PR #114](https://github.com/appfr3d/embervale/pull/114) is useful regression material. Its 30-gold lesson does not satisfy M2. Preserve existing saves and tutorial progress. Older checkouts may predate that PR.

## Work queue

The IDs below are local planning IDs. Each row can span sessions. Record partial work and the exact next step. Dependencies describe development order. Players unlock M1 through M6 in order.

| ID | Deliverable | Needs | Normal target | Status |
| --- | --- | --- | --- | --- |
| E1 | Shared scenario runner and two contrasting test scenarios | Current code audit | — | Complete · [rules](SCENARIOS.md) and fixtures verified |
| E2 | Campaign menu, mission sequence, save and results | E1 | — | Complete · [Valley Trials preview](../scenarios/preview.json) |
| M1 | The Exiles · expansion under pressure | E1 | 12–15 min | Playable · human tuning pending |
| M2 | Beyond the River · contested resources | E1, capture and delivery rules | 15–20 min | Ready next |
| M3 | The Long Night · wave defence | E1, clock and waves | 12–15 min | Planned |
| M4 | The Broken Kingdom · simultaneous control | M2 capture rules, hold timer | 15–20 min | Planned |
| M5 | The Fallen Bastion · siege | E1, fortifications and reinforcements | 18–25 min | Planned |
| M6 | King of Embervale · Crown warfare | E1, Crown integration and rival AI | 20–30 min | Planned |
| QA | Connect all missions, tune and verify a full run | E2 and M1–M6 | **92–125 min** | Planned |

**Duration goal.** At least 60 minutes of active play for a typical first successful Normal run. Target roughly 90–120 minutes. The individual estimates sum to 92–125. Measure before making a claim. Exclude pauses, menus, retries and cutscenes. Let skilled players finish faster. Add interesting decisions, routes and opposition if missions run short. Avoid padding through waiting or inflated health.

## E1 — One rules engine for everyone

Follow [#91](https://github.com/appfr3d/embervale/issues/91) and [#93](https://github.com/appfr3d/embervale/issues/93). Inspect the current simulation, map format, save path and any existing Chronicles code. Reuse what already works.

- Define versioned, data-only scenarios with stable IDs, map revision, seats, regions, starting forces and resources, AI orders, objectives, events, conditions, actions and outcomes. Reference seats independently of realm. Reject broken references and unbounded rules with an actionable location.
- Run at the existing 20 Hz simulation rate. Order simultaneous events deterministically. Preserve timers, counters, triggered rules and objective state across saves. Keep UI, real time and arbitrary user code out of simulation rules.
- Start with two tiny fixtures. Scout a ford and deliver goods from a marked source. Then defend a Hall against timed waves. Change a delivery target and wave schedule in data alone. Verify victory, loss, restart and identical results after reload. These fixtures are engine tests.
- Grow the rule vocabulary as missions need it. Never branch on an official mission ID inside the simulation. Document each new rule in terms a future visual editor can expose. Keep local import, export and playtesting independent of hosting or payment.

## E2 — Campaign shell and progression

- A manifest owns stable campaign and mission IDs, ordered scenario revisions, introductions, results, next unlocks and allowed reward flags. Show a campaign overview, locked and completed missions, difficulty, Continue, Restart and Replay. M1 starts unlocked.
- Support standalone launch of any mission for development with optional incoming flags. Separate campaign saves from skirmish, tutorial and editor state. Establish an explicit migration policy for legacy progress before touching it.
- Commit a victory once. Retry restores the mission entry state. Losing, quitting, watching a replay or testing a copied scenario cannot award progress. Retain earned bonuses on replay without stacking duplicates. Keep a no-bonus run viable.
- Test with two short fixtures before all six maps exist. Verify unlock, resume, retry, replay and final results. Future purchases under [#95](https://github.com/appfr3d/embervale/issues/95) stay outside mission rules. No checkout or service work here.

## Mission briefs

The quoted text can serve as the opening. Numbers, reward amounts and edge-case rulings are initial tuning proposals. Record changes in this file. Unless specified, losing the player Hall ends the mission. Check Hall destruction before a simultaneous win. Optional objectives never gate progression. Let scenario objectives govern victory even after the last hostile Hall falls.

### M1 — The Exiles · 12–15 minutes

> The capital burns behind you. The northern valley could shelter the survivors, but enemy patrols already hold both roads.

- **Map and start.** Forest valley, narrow passes, abandoned settlement and two enemy outposts. One farm, two cottages, a barracks, six stewards, two archers and one explorer. Start with no guards or food. Recruit the army through normal production.
- **Decision.** Train a raiding party and strike east early, or expand first and weather raids from both roads. Telegraph a southern reinforcement column around the midpoint. Leave a useful way to intercept it.
- **Win.** Reach 25 living population, field 12 soldiers and destroy both marked outpost structures within 30 active minutes. Remember both headcount milestones even after casualties. Exclude queued units.
- **Optional.** Discover the abandoned settlement. Keep both original archers alive.
- **Verify.** Test outposts first and population first. Recruited archers cannot replace the originals for the bonus. Check both openings are viable.
- **Close.** The valley is secure, but the mines lie across the river.

### M2 — Beyond the River · 15–20 minutes

> The valley has timber and food. The gold and stone we need to rebuild lie across the river, under enemy guard.

- **Map and start.** A working south-bank settlement with scarce minerals. Give the player enough to attempt a crossing. The western ford is long and lightly guarded, the central crossing fortified, the eastern forest narrow and dangerous.
- **Decision.** Raid supply lines, force the centre or build a forward base. Enemy counterattacks target the northern mining settlement.
- **Win.** Own the mine settlement, deliver 300 cumulative gold from the marked mines to friendly drop-offs and destroy the enemy military headquarters. Show the delivery count. Spending gold does not reverse progress.
- **Optional.** Control all three crossings simultaneously. Destroy the forward barracks.
- **Verify.** Starting gold, unrelated deposits and undelivered cargo do not count. Preserve delivery credit through recapture. Check sufficient accessible ore, all three routes and victory after destroying headquarters early.
- **Close.** The mines reopen. At dusk, howls echo from the forest.

### M3 — The Long Night · 12–15 minutes

> Something has driven the moonwolves out of the deep forest. For three nights the valley must hold.

- **Map and start.** Isolated Hall, at least three outer cottages, several approaches and discoverable dens. Start at dawn. Use the existing five-minute day cycle.
- **Decision.** Spend daylight repairing and fortifying or send troops out to destroy dens. Each destroyed den removes a visible share of future waves. Keep a baseline threat.
- **Win.** Keep the Hall standing through the third night. Finish at the following dawn. Show the night count and time to the next phase.
- **Pressure.** First night brings small packs from one side, second hits multiple approaches, third sustains attacks from all sides.
- **Optional.** Destroy all dens. Preserve at least three original outer cottages.
- **Verify.** Test zero and all dens cleared. Save across dusk and dawn. No duplicate waves or early victory. Check the clock against actual simulation phases.
- **Close.** Dawn reveals smoke rising from three occupied villages.

### M4 — The Broken Kingdom · 15–20 minutes

> Three villages still fly the occupiers’ banners. Free them and hold the roads between them.

- **Map and start.** Open territory, central staging area and three occupied villages. Farms supply food through production, mines offer stone and gold, and the garrison has usable military buildings.
- **Decision.** Pick the first liberation target, then divide troops between defence and expansion. Enemy columns attempt to retake exposed settlements.
- **Win.** Own all three simultaneously for 180 uninterrupted game seconds. Reset and explain the timer when one changes hands.
- **Optional.** Destroy the enemy command post. Never lose a village after its first liberation.
- **Verify.** Test different capture orders, contested ownership and a loss at 179 seconds. Reclaiming restarts the timer. Buildings must change control without duplicating production.
- **Close.** The villages are free. The Bastion still blocks the capital road.

### M5 — The Fallen Bastion · 18–25 minutes

> The fortress ahead has guarded the mountain pass for centuries. Today its gates must fall.

- **Map and start.** Mountain staging ground with room for a siege economy. Layered walls, guarded entrances, staffed towers, patrols, a supply camp and a central enemy Hall.
- **Decision.** Cut reinforcements, breach a weaker flank or mass rams at the main gate. Protect supply routes and replace losses.
- **Win.** Break an outer gate on a valid approach, open the inner perimeter and destroy the fortress Hall. Mark equivalent breaches so a successful flank cannot leave an impossible checklist.
- **Optional.** Destroy both designated tower positions. Neutralise the supply camp to reduce reinforcements.
- **Verify.** Complete frontal and flank routes. Check ram pathfinding after breaches, camp effects and early Hall destruction. Award equivalent progress for a valid bypass.
- **Close.** The road opens onto the ruined capital. Rival banners are already gathering.

### M6 — King of Embervale · 20–30 minutes

> The capital lies open. The remaining realms have gathered their armies. Bring the Crown home and hold it until the kingdom stands united.

- **Map and start.** Largest supported campaign map, ruined capital, several rival seats, contested resources, night threats and defensible approaches. Use existing Crown mechanics.
- **Decision.** Weaken rivals first or seize the Crown early and face coordinated pressure. Surviving rivals prioritise the holder using normal information rules.
- **Win.** Recover the Crown, return it to the Hall and hold it for five uninterrupted game minutes. Disable the alternate annihilation victory for this scenario only.
- **Optional.** Eliminate every rival kingdom. Reclaim all abandoned settlements.
- **Verify.** Test Crown rush and rivals-first paths, dropped bearer, theft, recovery, timer reset and reload during coronation. Keep the Crown obtainable after eliminating all rivals.
- **Close.** Show the restored kingdom, a short skippable closing shot, mission times, optional objectives and campaign totals. “For the first time in a generation, the banners of Embervale fly above the capital. The long exile is over.”

## Carry-over rewards

Use one boolean per achievement, read only by the next mission. No army transfer. All effects are campaign-only. Tune against a first playthrough without bonuses.

| Earned on victory | Next mission benefit |
| --- | --- |
| M1 · Discover the abandoned settlement and save both original archers | M2 · Extra starting stewards (settlers flag) |
| M2 · Secure all crossings | M3 · Extra starting stone |
| M3 · Destroy every den | M4 · Fewer nighttime threats |
| M4 · Never lose a liberated village | M5 · One allied reinforcement group |
| M5 · Neutralise the supply camp by capture or destruction | M6 · Fewer enemy reinforcements |

**M5 design choice to test.** The original reward idea used destruction while the mission objective used capture. Prefer a single “neutralise supply camp” flag for either outcome. Explain the result before the player attacks.

## Finish each session

1. Check [testing guidance](TESTING.md) and the repository verification instructions. Exercise real orders, scripted tests and the browser UI on touch and desktop. Report emulation separately from hardware evidence.
2. For each mission verify win, loss, retry, save/resume, optional success and failure, incoming bonus on/off and a standalone run with no campaign writes. Confirm unrelated skirmish, tutorial and multiplayer behaviour stays intact.
3. Record Normal active time at 1×, strategy, where the player waited and any unclear objectives. Separate automated results from human timings. Leave missing evidence explicitly pending.
4. Update the queue and next-session line. Link changed scenario/map revisions, reusable rules, tests and any relevant PR. For final QA run M1–M6 in sequence on a fresh profile, then reload and replay. Record combined time, progression integrity and outstanding balance work.

### Session log

#### M1 feedback · Mission notifications and raid warnings · 2026-12-23

- Keep objectives and the mission timer inside the checklist during play. The player wants the adjacent field reserved for threats. New runs show [an exclamation mark](screenshots/mission-button.png), then [a count](screenshots/mission-updates.png) of newly completed required and optional goals. Opening Mission clears it. Checkpoints remember the read state and older saves remain compatible.
- Use short `fronts` directions in future [manifests](SCENARIOS.md#campaign-preview-and-development-runs). Show both directions for simultaneous attacks. Hide the field when the last threat is gone. Hall alarms remain actionable.
- [Mission tests](../tests/mission.gd) cover read state, retry, resume, legacy records and raid timing. [Chromium checks](../scripts/campaign_web.py) exercise the badge with emulated touch and mouse. Physical Safari remains unverified. M2 remains next. Preserve M1 checkpoints when extending the manifest.

#### M1 feedback · Mission checklist · 2026-12-23

- The player liked discovering and repairing abandoned buildings and facing raids from two directions. Preserve opportunities like these in M2. The top-line text was easy to miss.
- Added a sealed-scroll Mission button, paused checklist and outpost Locate actions. The checklist reads existing objective state and original unit IDs. No simulation, save or balance changes. Add `tasks` labels to new missions. Keep the optional section separate. Recheck the layout when introducing missions with more than six objectives.
- [HUD tests](../tests/mission.gd) cover pausing, resuming, camera focus, completed headcounts and loss of original units. [Chromium checks](../scripts/campaign_web.py) cover landscape, portrait, mouse and emulated touch. Physical Safari remains unverified. M2 is still next.

#### M1 · 2026-12-22 · [0d6da80](https://github.com/appfr3d/embervale/commit/0d6da8083b443f41474905f1e4c42dec7b854d06)

- Player feedback changed the opening. The Crossing felt like another tutorial and The Last Watch could win unattended. Leave both as engine tests. Players want to build an army over time and make consequential decisions. Do not put passive timer wins or tiny fixtures back in the campaign.
- Campaigns now opens [The Fall of Embervale](../scenarios/fall.json), with [The Exiles revision 1](../scenarios/exiles.json) on valley-73 revision 1. Only M1 is playable. Old preview saves stay separate. Normal starts with 110 timber, 20 stone, 15 gold. Story adds supplies. Both start at zero food.
- [Reusable rules](SCENARIOS.md) include starting groups, sites, ruins, sentries, optional goals, living population and army milestones, marked destruction, original-unit survival and mixed raids tied to source buildings. Locate buttons and map markers show the objectives. Fog still hides troop positions. The south siege column departs at 5:45 if the stable stands.
- [Automated Normal runs](../tests/exiles.gd) at 20 ticks/s, with orders every 5 game seconds and a save/reload at 2:35. No orders lost the Hall at 3:42.5. Early attack won at 6:40.5 with 45 trained, both buildings destroyed before reaching 25. Expanding first and withdrawing the two veterans won at 13:58.4 with 71 trained and the settlers flag. These are simulation times. No human 1× duration, enjoyment, physical touch or Safari claim. Assess whether the second approach demands too much replacement recruiting.
- Godot 4.7.2 headless checks covered real gathering, building, recruitment, marches, source cancellation, save and resume, optional success and failure, and replay. Chromium touch emulation captured the first guard taking army size from 2 to 3, a raid at the barracks, public objective locations in fog, and portrait Save & exit. Desktop continued from the automated checkpoint to victory. Run `scripts/verify.py release campaign menu lesson scenario` for regression.
- Next add a reusable settlement ownership rule, controlled drop-offs and multiple marked mine sources for M2. Preserve existing M1 wins and checkpoints when appending M2. Read the settlers flag once for extra stewards and verify the base opening without it. Keep the short ford lesson independent. Use actual orders to check both approaches before exposing another mission.

#### E2 · 2026-12-22 · [40f3f38](https://github.com/appfr3d/embervale/commit/40f3f38a4dee9d0fb9c530a47b90e683a28c271b)

- Campaigns opens [Valley Trials revision 1](../scenarios/preview.json). This preview uses E1's ford and hold revision 1 without changing either map. The [controller](../ui/campaign.gd) manages mission entries, checkpoints and first-win rewards. The HUD and game handle briefing, objective text, timers, menu, results and replay. [Storage policy and standalone API](SCENARIOS.md#campaign-preview-and-development-runs).
- Normal keeps fixture settings. Story adds crossing time and a defender. Deliver in 3 minutes to earn an optional guard for the second fixture. The preview has a separate ID. Keep Learn to Play, preview and future story progress independent. No entitlement or checkout work.
- [Automated orders](../tests/campaign.gd) covered unlock, a locked standalone run, resume, defeat, retry, replay during another checkpoint, bonus on/off, duplicate result handling, rejected altered records, career isolation, save failure and the final win. No new simulation rules.
- Godot 4.7.2 passed `scripts/verify.py focus campaign scenario lesson` and `scripts/verify.py release campaign menu lesson scenario` (40 suites, both cinema checks, Web export and all four Chromium checks). Inspected emulated touch landscape and portrait, Story Save & exit, and mouse Continue from a seeded checkpoint through the final results and replay menu.
- Automated fixture times only. No Normal human mission time or strategy evidence. Physical device, Safari, storage eviction and human usability checks remain open. #91, #93 and #95 retain their separate scope.
- Next build M1 in a separate campaign namespace. Start by extending the four-unit setup for authored starting positions and finished buildings. Add reusable living-population, marked structure destruction and original-unit survival conditions. Exercise both objective orders and the optional bonus before tuning pressure. Keep the preview available for regression.

#### E1 · 2026-12-22 · [8638daf](https://github.com/appfr3d/embervale/commit/8638daf3e126901bc89ce98b5222aa253366546c)

- Built [runner and validator](../sim/scenario.gd), [format guide](SCENARIOS.md), [ford](../scenarios/ford.json) and [hold](../scenarios/hold.json) v1, both revision 1. Maps are river-73 and valley-73 revision 1. Learn to Play uses the same runner with a legacy progress adapter. Old river saves retain carried and delivered gold.
- [Engine tests](../tests/scenario.gd) issue Move, Gather and March orders. Targets 30/10 and first-wave ticks 20/80 vary in data. Checked invalid definitions, source filtering, timeout, Hall defeat, victory, restart, reload mid-load and after wave spawn, matching final units, health, stores and rule state. Reload testing caught and fixed missing wave sight refresh.
- Godot 4.7.2 passed `scripts/verify.py focus scenario lesson`, `scripts/verify.py release menu lesson` (39 suites, both cinema checks, Web export, Chromium menu and lessons) and `scripts/verify.py browser scenario`. Inspected mouse and emulated-touch screenshots of the unlocked ford at 0/30 gold. Hall defence remains headless.
- Automated fixtures only. No Normal mission timing, human strategy, physical touch, Safari or cross-device import evidence. E1 supports one or two seats and fixed map revisions. Editor, arbitrary maps, capture, hold timers and campaign writes remain outside this batch. Keep #91 and #93 open.
- E2 starts with an ordered two-entry manifest and isolated profile and save slots. Prove standalone play cannot award progress, victory commits once and retry restores entry flags. Preserve Learn to Play separately. Replace test entries before shipping the campaign.

Copy this block per session. Keep the latest entry first.

~~~text
Batch / date / commit or PR:
Completed and changed files:
Reusable rules added or missing:
Tests and observed results:
Normal playtime / device / strategy:
Remaining risks and unverified behaviour:
Next concrete task:
~~~
