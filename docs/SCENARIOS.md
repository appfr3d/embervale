# Local scenario format v1

Start with [ford](../scenarios/ford.json) or [hold](../scenarios/hold.json). These are engine fixtures. Copy the JSON, give it a new ASCII identifier and increment its positive revision when changing it. The scenario, map and saved run have independent identities. No service, executable expressions, resource paths or user callbacks are involved.

## Authoring and playtesting

Read local JSON with Godot's JSON parser. Pass the parsed value to `Sim.Scenario.prepare(Sim.new(), value)`, retaining the fresh match only when the returned diagnostic is empty. This checks the schema and resolves actual map cells and deposits. Discard the match on error. Use `JSON.stringify(value)` for local export. See [the test harness](../tests/scenario.gd) for issuing orders, stepping, saving to an isolated slot and restarting from the original definition. Run `scripts/verify.py focus scenario lesson` from the repository root. No campaign flags are read or granted by the runner.

Version 1 supports two built-in map references at revision 1. Both use default River Valley seed 73. `valley-73` preserves generated resources. `river-73` uses the legacy lesson clearing and one marked gold cache. Preserve these layouts when adding map revisions. External map bundles and the visual editor remain future work.

| Author control | Meaning |
| --- | --- |
| seats | Array index is seat identity. Seat 0 is the player. Optional seat 1 is a scripted rival. Both can select the same realm index. Each starts with a Hall, up to four roster roles on the standard spawn cells in order, and a bank of timber, stone, gold and zero food. |
| regions | Up to 64 named [x,y] cells in the 60×60 map. A name can be reused across rules. |
| deadline | Last playable tick, from 1 to 144000 at 20 Hz. |
| objectives | One to 32 required one-shot rules. Each has a unique id. An empty after field activates immediately. Otherwise name an earlier completed objective to reveal and activate this one. |
| enter | Complete when a player unit occupies a cell within 1.5 cells of the region while active. |
| deliver | Complete when cumulative physical deliveries from the exact deposit reach amount. Count each harvested portion at friendly drop-off, even for mixed loads. Credit persists through spending and can accrue before activation. |
| tick | Complete on or after the absolute tick when active. |
| waves | Up to 64 one-shot reinforcements. At tick, spawn one role for the rival seat at region and issue the ordinary March order toward target. Repeat rows with distinct ids for multiple troops. A blocked spawn or eliminated seat consumes the event without spawning. |

After combat and economy, player Hall destruction takes precedence. Otherwise process due waves in array order, then objectives in array order. Later objectives can activate in the same tick. All complete wins, including on the deadline. Otherwise reaching the deadline loses. No re-entry, loops or rescheduling. Eliminating the rival alone never awards victory.

Inspect `scenario.done` and `scenario.fired` for trigger ticks by id, `delivered` for counts by cell and `outcome` for the terminal state. Match saves pin the definition and these fields together with the clock and per-worker cargo origins. Only the guided lesson adapter translates this state into legacy UI and unlocks. Old guided saves infer historical credit from earned gold because their map had one gold source.

Validation checks references and bounds. It does not prove reachability or balance. A future file picker should cap input bytes before parsing and keep community playtests outside normal autosaves, history and progression. Do not import gameplay saves as scenario definitions.
