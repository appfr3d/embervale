# Embervale session handoff

## Steward controls

The idle button shows free/total stewards. Gather assigns a resource type, while tapping a field limits work to that field. See docs/screenshots/steward-*.png for Chromium captures of this build.

## Paste into a fresh Codex session

> In appfr3d/embervale, follow AGENTS.md and docs/HANDOFF.md. Read GitHub #1 and the relevant parent’s session batches. Take the first ready batch, check blockers and owner comments, implement and verify it, update the handoff, open one PR, merge to main after checks, verify Pages and post evidence before closing completed issues. Stop after one batch. Report links and exceptions briefly.

## Current checkpoint

- Menu fixes combine finished-match filtering, Skirmish-style room choices and a raised Local history editor. Include name entry with the software keyboard in the next physical-device pass.
- #5 R5 (#45 and #48) adds Credits & data, lobby disclosures and export checks. The Crown review set stays private. Recreate it from docs/CINEMA.md. See docs/BALANCE.md for the two R4 timeouts.
- Next is #5 R6 (#41 and #42) with physical devices and real players. Check evidence and dependencies, then R7 (#44) if newcomers are available. Keep R8 blocked until its gates pass. Review #4 completion separately.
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
