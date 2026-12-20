# Seat swaps on the web release rules

R4 and strategy review T1, based on 5b457ff, Godot 4.7.2. Reproduce with `godot --headless -s tests/balance.gd`. Pass `-- conquest 2 3` to repeat the two capped pairs, or `-- crown` for the Crown half. These long runs stay outside the quick suite. Every TRIAL line includes the final room checksum, bank gold, attack waves and the longest quiet interval.

Use the live room simulation so all seats have two starting deposits per mineral and play continues after the host falls. The host gets the same AI planner as the other seats, the same difficulty and its own fog. Each pair rotates realm assignments by one seat without changing terrain or seed. S is Slate, R Rowan, H Saffron Host. Read letters from seat zero. Winners and gold events use zero-based seats. Contact is the first one-second sample with a rival unit or Hall in sight. Empty gold records each active seat's first sampled zero balance after a gold delivery. It can reflect spending and does not prove the map ran dry.

## Twenty matches

| Mode | Difficulty | Seed, size, layout | Seats | Contact s | Duration s | Route, winning seat | Empty gold (seat @ s) | Checksum |
| --- | --- | --- | --- | ---: | ---: | --- | --- | ---: |
| Conquest | Relaxed | 73, 60, River Valley | SR | 58 | 798.35 | halls 1 | 0 @ 774 | 1658301567 |
| Conquest | Relaxed | 73, 60, River Valley | RS | 26 | 775.05 | halls 0 | 0 @ 742, 1 @ 703 | 2023895952 |
| Conquest | Easy | 42, 80, Mirror Lakes | RH | 60 | 893.15 | halls 0 | — | 530753879 |
| Conquest | Easy | 42, 80, Mirror Lakes | HR | 36 | 914.3 | halls 1 | — | 2971226094 |
| Conquest | Normal | 109, 100, Frontier | HS | 41 | 688.35 | halls 1 | 1 @ 647 | 3910322441 |
| Conquest | Normal | 109, 100, Frontier | SH | 69 | 1500.0 | cap | 1 @ 437 | 2086089849 |
| Conquest | Hard | 117, 80, Wildwood | SRHSR | 40 | 1500.0 | cap | 2 @ 589 | 1873672261 |
| Conquest | Hard | 117, 80, Wildwood | RHSRS | 28 | 788.75 | halls 3 | 1 @ 452 | 3426652746 |
| Conquest | Expert | 73, 60, River Valley | SR | 58 | 582.15 | halls 1 | 1 @ 419 | 303195220 |
| Conquest | Expert | 73, 60, River Valley | RS | 26 | 701.8 | halls 0 | 0 @ 518 | 4236377863 |
| Crown | Relaxed | 73, 60, River Valley | SR | 58 | 921.85 | halls 0 | 0 @ 709 | 793847439 |
| Crown | Relaxed | 73, 60, River Valley | RS | 25 | 918.7 | hold 0 | 1 @ 707 | 1960192541 |
| Crown | Easy | 42, 80, Mirror Lakes | RH | 61 | 647.75 | halls 0 | 0 @ 480, 1 @ 492 | 931288047 |
| Crown | Easy | 42, 80, Mirror Lakes | HR | 36 | 1026.95 | hold 0 | 0 @ 487 | 125868340 |
| Crown | Normal | 109, 100, Frontier | HS | 42 | 743.0 | hold 1 | — | 3563531968 |
| Crown | Normal | 109, 100, Frontier | SH | 78 | 728.2 | hold 0 | — | 2898788062 |
| Crown | Hard | 117, 80, Wildwood | SRHSR | 40 | 1025.75 | hold 3 | 0 @ 382, 1 @ 415, 2 @ 459 | 137256096 |
| Crown | Hard | 117, 80, Wildwood | RHSRS | 29 | 877.8 | hold 0 | 0 @ 512, 1 @ 349, 4 @ 477 | 2937938996 |
| Crown | Expert | 73, 60, River Valley | SR | 58 | 427.9 | halls 1 | — | 393454079 |
| Crown | Expert | 73, 60, River Valley | RS | 25 | 401.3 | halls 0 | — | 2334595326 |

## Interpretation

Six Crown matches ended by holding the Crown, four by destroying Halls. Eight Conquest matches finished. Both 25-minute timeouts were Conquest. No trial went 120 seconds without a change in the sampled activity total (income, kills, buildings destroyed and surviving Hall HP). Continuous farm production can mask a military stalemate, so retain both timeouts for investigation.

Rowan won all six two-seat Conquest games it entered. Four of those were on the same River Valley seed against Slate. On the same terrain in Crown, seat zero won both Relaxed games while Rowan won both Expert games. The planner also varies with faction and seat. Treat this as a Rowan advantage to investigate on more independent maps, with no broad damage change from this small sample. Keep both timeouts visible in release review. No unit or economy tuning in this batch.

### Replayed outliers

- Frontier 109, Normal Conquest, SH. The rerun reproduced checksum 2086089849. Hall HP was 203 vs 1110 after 9 vs 10 waves. Both armies lacked rams. Slate had 71 gold but no timber, Saffron had 17 gold. A ram costs 35 timber and 20 gold. This is a siege supply constraint, with no evidence for changing rider damage.
- Wildwood 117, Hard Conquest, SRHSR. The rerun reproduced checksum 1873672261. Only the two Slate seats survived, each with 1443 Hall HP. They still had three and four rams and had launched 12 and six waves. The rotated starting order ended at 788.75 s. Check long-range target selection and approach routes before changing Slate defenses.
- Mirror Lakes 42, Easy Crown, HR. An independent replay reproduced checksum 125868340 including a stolen Crown and a second full hold. This is the match used for R5 review.

## Default rules review

Retain the three existing bonuses and their research-gated specialists. The [mechanic trials](TESTING.md#keystone-breach-comparison) give specific counters. Slate's Warden delays the protected segment from 2.8 to 4.2 seconds without stacking. Flank the brace. Rowan's Thornbow loses its speed advantage when the adjacent trees fall. Saffron's optional Remounts accelerates Windrider reinforcement while a Guard still wins the duel. These are available choices, not guarantees that every bot recruited a specialist.

In tests/formation.gd, three Guards, an Archer, Rider and Ram reissue Spread in reversed order, cross the one-tile gate and reach their assigned slots by tick 250. Host and guest checksums match. In tests/regroup.gd the Expert opponent on seed 73 loses all four members of its first sortie at tick 3376 and sends a newly trained Guard on the next march at tick 5101. No replacement resources are injected.
