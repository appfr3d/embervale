# Local scenario format v1

Start with [ford](../scenarios/ford.json) or [hold](../scenarios/hold.json). These are engine fixtures. Copy the JSON, give it a new ASCII identifier and increment its positive revision when changing it. The scenario, map and saved run have independent identities. No service, executable expressions, resource paths or user callbacks are involved.

## Authoring and playtesting

Read local JSON with Godot's JSON parser. Pass the parsed value to `Sim.Scenario.prepare(Sim.new(), value)`, retaining the fresh match only when the returned diagnostic is empty. This checks the schema and resolves actual map cells and deposits. Discard the match on error. Use `JSON.stringify(value)` for local export. See [the test harness](../tests/scenario.gd) for issuing orders, stepping, saving to an isolated slot and restarting from the original definition. Run `scripts/verify.py focus scenario lesson` from the repository root. No campaign flags are read or granted by the runner.

Version 1 supports two built-in map references at revision 1. Both use default River Valley seed 73. `valley-73` preserves generated resources. `river-73` uses the legacy lesson clearing and one marked gold cache. Preserve these layouts when adding map revisions. External map bundles and the visual editor remain future work.

| Author control | Meaning |
| --- | --- |
| seats | Array index is seat identity. Seat 0 is the player. Optional seat 1 is a scripted rival. Both can select the same realm index. Each starts with a Hall, up to four roster roles on the standard spawn cells in order, and a bank of timber, stone, gold and zero food. |
| sites, ruins | Each seat can name up to 24 regions for finished structures and 24 for abandoned structures. Map each name to an existing building kind other than Gate. Cells must be open and distinct. Farms start with an empty harvest clock. |
| groups, sentries | Add up to 24 groups keyed by region. Each lists 1–12 roles deployed nearby in order. Sentries names the seat’s occupied watchtowers. Each starts with one archer. |
| regions | Up to 64 named [x,y] cells in the 60×60 map. A name can be reused across rules. |
| deadline | Last playable tick, from 1 to 144000 at 20 Hz. Use `null` for an untimed mission. Scheduled ticks and waves still have a maximum tick of 144000. |
| objectives | One to 32 one-shot rules, with at least one required. Set optional to true for bonus goals. Each has a unique id. An empty after field activates immediately. Otherwise name an earlier completed required objective to reveal and activate this one. |
| earn | Accumulate `amount` of `resource` (0 timber, 1 stone, 2 gold, 3 food) from deliveries or harvests. Starting supplies do not count. Spending does not reduce progress. |
| build | Have a finished structure of the specified `building` kind when active. |
| enter | Complete when a player unit occupies a cell within 1.5 cells of the region while active. |
| deliver | Complete when cumulative physical deliveries from the exact deposit reach amount. Count each harvested portion at friendly drop-off, even for mixed loads. Credit persists through spending and can accrue before activation. |
| tick | Complete on or after the absolute tick when active. |
| population, army | Latch when the living headcount reaches amount. Army excludes explorers and stewards. Garrisoned soldiers count, queued units do not. |
| muster | Field the exact roles listed in `party`. Extra troops are allowed. Each living unit counts once and queued recruits do not count. |
| raze | Mark a rival seat and one of its starting sites by region. Complete on destruction. Set `clear` to true to also require that the defending seat has no surviving units. Use this for a single isolated outpost. A defeated rival loses its remaining structures. A marked site is public objective information, while enemy units remain subject to fog. |
| preserve | Optional only. List original unit IDs from the player’s ordered opening roster, starting at 1. Check survival when victory is resolved. Replacements have different IDs. |
| waves | Up to 64 one-shot reinforcements. At tick, spawn one role for the rival seat at region and issue the ordinary March order toward target. Alternatively supply a party of 1–12 role names to march together. An optional source names a rival site. Destroying it cancels that wave and all later waves from it. A blocked spawn or eliminated seat consumes the event without spawning. |

After combat and economy, player Hall destruction takes precedence. Otherwise process due waves in array order, then objectives in array order. Later objectives can activate in the same tick. Completing all required goals wins, including on the deadline. Otherwise reaching the deadline loses. No re-entry, loops or rescheduling. Eliminating the rival alone never awards victory.

Inspect `scenario.done` and `scenario.fired` for trigger ticks by id, `delivered` for counts by cell and `outcome` for the terminal state. Match saves pin the definition and these fields together with the clock and per-worker cargo origins. The campaign and [Reclaim the Ford](../scenarios/crossing.json) use these same rules for the checklist, progress and map markers. Set `after` to an earlier required ID to hide a row behind `????` and withhold its Locate action. Several rows can depend on the same ID, as the mine and barracks do after scouting. Old guided saves infer historical credit from earned gold because their map had one gold source.

Validation checks references and bounds. It does not prove reachability or balance. A future file picker should cap input bytes before parsing and keep community playtests outside normal autosaves, history and progression. Do not import gameplay saves as scenario definitions.

## Campaign preview and development runs

Campaigns opens [The Fall of Embervale](../scenarios/fall.json) with [The Exiles](../scenarios/exiles.json). [Valley Trials](../scenarios/preview.json) is a test-only manifest used by tests/campaign.gd. The first mission is open on a fresh profile. The order and explicit next IDs must agree. The [controller](../ui/campaign.gd) resolves the bundled scenario by ID, checks its revision, applies difficulty and permitted incoming flags once, then uses the same scenario validator and runner as standalone games. Presentation text belongs in the manifest. Use `goals` for short labels and `tasks` for action phrases in the Mission checklist, both keyed by objective ID. The checklist reads progress from the simulation and offers Locate for outstanding raze goals. Scenario rules cannot write campaign progress.

For raids, map wave source IDs to short directions in the optional manifest field `fronts` (for example, `"east": "east"`). The warning uses the short goal label or source ID as a fallback. It combines simultaneous attacks, skips destroyed outposts and shows an incoming warning for 20 seconds after a wave starts.

Normal uses the authored starting bank. Story gives extra timber, stone and gold. Finding the northern ruins and keeping the two starting archers alive earns the settlers flag. The manifest lists the necessary objective IDs in reward.requires. The reward is optional. Only the immediate successor reads it. Complete each mission once to record its difficulty, ticks and reward flags. Completed missions replay with previously earned incoming bonuses. Replay results leave saved times, rewards and the active checkpoint unchanged.

For development, create a fresh controller and call the standalone method with the **mission** ID, even for a locked mission. The following returns an independent Normal match. Supply a second argument with any flags accepted by the mission. This function returns a simulation without making it the controller's active run.

```gdscript
var campaign := preload("res://ui/campaign.gd").new()
var trial := campaign.standalone("exiles")
```

### Storage and migration policy

- Leave legacy Learn to Play chapters, existing river saves, career records, manual slots, map drafts and the ordinary autosave alone. No prior achievement grants campaign credit. No preview progress carries into The Fall of Embervale. Keep the old preview profile intact.
- The local file `user://campaign_fall_of_embervale` uses schema 1. One checksummed record holds the campaign ID, manifest revision, consecutive wins keyed by mission ID and at most one checkpoint. Saving the first win clears the checkpoint in the same write that grants the unlock. A checkpoint holds the mission entry flags and difficulty plus the normal simulation snapshot. The optional checkpoint field `seen_completed` records how many objectives were complete when the player last opened Mission. A missing field or −1 means the briefing is unread. Continue uses the saved mode. Restart from the overview uses the selected mode. In-match restart and defeat retry rebuild the original entry.
- Validate the profile, pinned definition and flags before resuming. Try the backup if the primary is invalid. If neither existing record is compatible, leave them untouched and report the problem. Future incompatible revisions require an explicit migration or a separate campaign ID. This is local state, with no account recovery or purchase handling.
- Run `scripts/verify.py focus exiles campaign` to generate the isolated desktop checkpoint, then use `scripts/verify.py release campaign menu lesson scenario` to check the exported UI. Browser captures are written to `build/campaign-*.png`.
