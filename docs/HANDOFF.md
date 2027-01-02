# Embervale session handoff

Drag two fingers together or hold on troops to select a squad, then use Formations beneath Army. See [Mobile controls](PROGRESS.md#mobile-controls) for siege test results and queued order limitations.

For campaign sessions, use the [Campaign handoff](CAMPAIGN_HANDOFF.md) and its dedicated work queue. The Exiles is playable. Next build M2, Beyond the River. Keep [engine fixtures](SCENARIOS.md) in tests and preserve M1 progress.

## Hall progression

Hall 3 unlocks Sawmills, Stone Quarries and Gold Mines. Each Hall level offers one permanent pick from three studies. See README for yields and choices. Run scripts/verify.py focus industry research realms demolition and scripts/verify.py release menu research industry opening wind realms. Check pacing and the permanent choice warning with players on physical phones.

## Sequential orders

Use Queue above the selection panel for movement, Advance, attacks, construction, walls and harvesting. Test with scripts/verify.py focus orders idle online and scripts/verify.py release idle opening. Check the control on physical phones too.

## Steward controls

Tap to cycle or hold to select the assigned stewards. Timber, stone and gold show assigned steward counts, including return trips and temporary defense. Verify on physical phones after the Chromium pass.

The idle button shows free/total stewards. Gather assigns a resource type, while tapping a field picks the first source. Both continue to visible, reachable fields of the same type. See docs/screenshots/steward-*.png for Chromium captures of this build.

## Paste into a fresh Codex session

> In appfr3d/embervale, follow AGENTS.md and docs/HANDOFF.md. Read GitHub #1 and the relevant parent’s session batches. Take the first ready batch, check blockers and owner comments, implement and verify it, update the handoff, open one PR, merge to main after checks, verify Pages and post evidence before closing completed issues. Stop after one batch. Report links and exceptions briefly.

## Current checkpoint

- Learn to Play starts Reclaim the Ford, one untimed scenario. Revision 2 ends with a mixed army assault and a choice between free play and the main menu. Crown practice lives under Skirmish → Crown. Run `scripts/verify.py focus lesson mission scenario` and `scripts/verify.py release scenario lesson campaign menu`. Check a full newcomer playthrough on a physical phone.
- Next is #5 F6 (#55). Recheck live dependencies, then repeat affected qualification checks. R6 still needs devices and players, R7 newcomers. Keep R8 gated. See docs/BALANCE.md for R4 timeouts.
- #41 and #42 still need physical Safari and cross-network checks, including pinch during wall placement. Retest Home Screen audio on iPad after quitting older copies once. Sustained performance and long-match catch-up remain unverified.
- Update these three bullets in the batch PR with the work included, next candidate and outstanding evidence. Use issue comments for deployment results. Keep this file under 100 lines.

## Find one batch

1. Start from current main. Check open PRs, deployments and any interrupted release first. Finish recovery before starting features. Preserve unrelated work.
2. Read [#1](https://github.com/appfr3d/embervale/issues/1) and follow its tracker order. Each tracker has **Session batches**. Skip closed children and active claims. Take the earliest ready row. Skip a blocked row or do its independently ready subset. Do not pick optional proposals without owner direction.
3. For selected children read acceptance criteria, latest owner comments, native dependencies and text blockers. Check parent comments too. Resolve conflicts before coding. Use the GitHub connector or, with authenticated gh, these compact queries (set n to the issue number).

```sh
gh issue view "$n" --json state,body,comments --jq '[.state,.body,(.comments[] | .author.login+" "+.body)][]'
gh api "repos/appfr3d/embervale/issues/$n/dependencies/blocked_by" --paginate --jq '.[] | select(.state=="open") | .number'
```

4. Use a fresh branch. Read the release introduction and selected briefs in docs/RELEASE_PLAN.md and relevant sections of the progress, roadmap and design docs. Keep per-issue acceptance evidence even when sharing a fixture or PR.

## Verify with compact output

Use Godot 4.7.2 stable and matching web templates (scripts/setup.sh if missing), Python 3 with Playwright and /usr/bin/chromium. Use a disposable test profile. Run from the repo root.

```sh
scripts/verify.py focus lesson idle    # examples, choose affected tests/*.gd by basename
scripts/verify.py release              # full tests, cinema, web export, menu smoke
scripts/verify.py release menu lesson  # alternative with extra scripts/*_web.py checks
```

Run focus while iterating. Pick one release command on the final batch. Named browser checks replace the default, so include menu. Check scenario fixture requirements first. Inspect relevant captures in build/ for visual changes. Only read failing sections of build/verify-*.log and underlying Godot logs. A menu smoke test cannot prove a feature works or replace #47, physical devices, cross-network play or human feedback.

## Publish once

- Update docs/PROGRESS.md and changed briefs. Recheck owner comments, dependencies and main before merging. Split out unfinished work. Link each child with “Refs #N” to prevent premature automatic closure.
- Open one PR with checks per child. Wait for required checks on its exact head, respect reviews and protections, and merge to main. Revalidate if the tested code changes.
- Verify the main workflow build and Pages deployment for the merged SHA. Smoke-test the [live game](https://appfr3d.github.io/embervale/) where reachable. Distinguish local browser checks, deployment evidence and live checks. Report any access limit.
- Post PR, SHA, tests, deployment and limitations on each completed child. Close only when its criteria are met. Keep failed publications and missing required evidence open with the precise next action. Parent reviews are separate.
