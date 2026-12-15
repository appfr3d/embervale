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
scripts/test.sh also checks the southern crossing, tests/defenses.gd, tests/conquest.gd and both shot lists. The defense fixture isolates a target and checks an empty tower, garrison fire, evacuation, wall blocking, queue persistence, fog and defeat. The conquest case runs ordinary player commands with no bonus stock. On seed 73, Slate Concord vs Easy Rowan Kin, five rams departed at 216 game seconds. The opponent had a wall and a stationed archer. The opposing hall fell to zero at 244 seconds with seven units trained and two lost.

With the Web build served locally, run `python3 scripts/touch_smoke.py` for setup, construction and compact views. Run `python3 scripts/replay.py` to tap Watch, check for the victory event and inspect build/victory.png and build/ruins.png. Watch runs at a target 12×, subject to browser performance. Headless tests run as quickly as possible. Neither changes in-game production time.

For a longer simulation run `godot --headless -s tests/rivals.gd`. Both sides use the same planner at Expert. Seeds 73, 42 and 109 ended after 626, 452 and 283 game seconds respectively, with both sides training troops and earning all four resources. These three duels are a stall check, not a statistical balance study.
