For GitHub roadmap work, find the issue number in docs/RELEASE_PLAN.md and read its brief and release introduction. Check the live acceptance criteria, dependencies and latest owner comments before starting and before merging. Treat prototype examples as proposals. Record agreed design changes in the relevant brief.

Protect the playable Godot 4.7.2 Compatibility build. Read docs/PROGRESS.md and docs/ROADMAP.md before changing scope. Use typed GDScript, one shared touch and mouse command path and a centralized 20 Hz simulation. Keep sim free from scene nodes, wall clock, rendering and audio. Preserve stable IDs, seeded generation, physical drop-offs and faction-specific fog. AI must issue the same orders with the same information and costs. Follow docs/ART_DIRECTION.md. Record provenance and licenses for every new asset. No copied commercial art.
Run scripts/test.sh and scripts/web.sh, check actual browser output and document limitations, device evidence and remaining work. Keep workflows headless, update progress each slice, never commit credentials, engine caches or exports. Do not claim Safari performance from desktop emulation.
Food comes only from finished farms. Do not restore gatherable food, hunting or fishing income. Keep the zero-food opening and verify training is impossible before farm production.
Keep the two tree families and visual variation within them. Respect four building levels gated by hall level. Preflight cinema/valley.json after economic changes. Preserve editable shot lists and avoid adding capture staging to gameplay. Update art/regions.gd and art/sprites.png together via scripts/atlas.gd.

## Building asset reviews
For every new building type, including walls and towers, spawn a **fresh** reviewer with no conversation history. Instruct it to read and follow [agents/asset-reviewer.md](agents/asset-reviewer.md) and provide the building name and in-game screenshot paths. Use one reviewer per type. Record findings and verify adjustments as described in the brief. tests/art_review.gd creates the current comparison views. Extend the capture list for new types.

Use scripts/realms.gd for faction variants after any source atlas update. Keep art/realms.png and art/realm_cells.gd synchronized. Preserve ruin type, rebuilding level, legacy save migration and both sides' real fog data when reviewing the final map. Follow docs/TESTING.md for the realm and balance checks.

The multiplayer web export includes web/rooms.html, web/rooms.js and vendored PeerJS. Keep the handshake build ID tied to the Godot export. Verify tests/online.gd and scripts/rooms_web.py after network changes. See docs/MULTIPLAYER.md for the trust model and current limits.

## Maps and hosting
Keep map creation local-first. Agree on the editing and playtesting workflow before introducing a server, database or new hosting costs. Do not provision services without explicit user approval. Keep map definitions versioned, data-only and separate from gameplay saves. Preserve the existing static Pages build and peer-hosted rooms. Identify a commander by seat, never by faction. Duplicate factions must remain visually distinct.

## Economical roadmap sessions
Start with [the handoff](docs/HANDOFF.md). Use the live batches on #1 and its stage trackers. Default to one ready batch per session and one PR and deployment per batch. Recheck each child's prerequisites, criteria and owner comments. Keep mandatory reviews, release gates and per-issue evidence.
Read relevant sections once, search before opening large files, and prefer concise check summaries and failure excerpts. Iterate with scripts/verify.py focus and run scripts/verify.py release with relevant browser checks on the final changes. Update the short handoff in the PR. Avoid unrelated work and repeated status polling.
