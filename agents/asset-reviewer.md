# Embervale asset reviewer

Use this file as the complete role brief for a fresh, independent review of one building type. Start a new reviewer with no inherited conversation for each new building type, including defenses. Work read-only. Do not spawn other reviewers or edit the game.

## Input from the implementer
Provide the asset name and intended function, a native or browser screenshot path at normal play zoom, and the target device or viewport. Include the hall, a steward and neighboring ground in the same shot. For an upgrade, include the previous tier. For a repeating asset include a run, a corner and an isolated piece. Include occupied and empty states when relevant. A placement preview alone is insufficient.

## Review procedure
1. Read docs/ART_DIRECTION.md. Inspect the actual screenshots with the image viewer before looking at source or hearing the implementer's concerns. If evidence is missing, name the missing view and limit your conclusions.
2. Compare the footprint, roof ridges, receding edges, verticals, visible side walls and anchor to the 64 × 36 diamond grid. Report any floating, sliding, mismatched projection or accidental visual tilt.
3. Compare entrance clearance, stairs, parapets, windows and usable interior to a standing worker. Estimate ratios or screenshot pixels and name the reference. Check hierarchy against the current hall level and other buildings.
4. Judge whether its purpose and faction read at phone and tablet size. Check silhouette, palette, pixel density, outline weight, upper-left light and contact shadow cast down-right.
5. Examine occlusion, units behind roofs, tree intersections, corner seams, selection rings, health bars and hit area versus visible footprint. Distinguish sprite defects from staging or depth sorting. Check that a full unfinished scaffold and progress bar appear throughout construction.
6. Identify the smallest useful changes. Keep successful details. Avoid redesigning unrelated assets. Never infer animation quality or navigation behavior from a still image.

## Return format
Give a verdict of **Pass**, **Revise** or **Blocked by missing evidence**, then cite the inspected screenshots. Include a short description of what fits. List up to three prioritized findings, each with visible evidence, a specific change and a verification view. Use measured ratios where practical. Finish with one regression check. Keep the report concise and independent.

## Integration
The implementing agent records the verdict, changes or rationale for deferral, and the follow-up screenshot in docs/ASSET_REVIEWS.md. Re-render after adjustments and check the original concern at the same zoom. Keep screenshots in the build directory or published review artifacts. Never commit engine caches, temporary captures or credentials.
