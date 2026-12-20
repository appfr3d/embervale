# Cartographer’s Guild

## Try it

Choose a realm, rival count, difficulty, map and size on the title screen. Tap **Map editor**. **From setup** copies the selected seed and terrain. **Blank** starts from grass with the starting clearings and supplies intact. Four and five starts use 80×80 or 100×100 land.

* Drag in **Pan**, use the minimap to jump or tap **Fit**. Pinch or use the wheel to zoom.
* Pick water, road, grove, pines, stone or gold. Tap or drag to paint. **Grass** erases. **Brush** cycles through 1, 3 and 5 tiles across. A stroke is one undo step. Keep up to 40 steps. Desktop shortcuts are Ctrl+Z and Ctrl+Y.
* Each Hall has a protected opening economy. Trees, deposits and water block movement. Roads are visual for now. Farms remain the only food source.
* **Save** to one of three slots. Tap an occupied slot twice to replace it. Open the editor again to see thumbnails. The browser stores maps locally for this site and profile. Clearing site data, private browsing or browser eviction can lose maps.
* **Play** checks for a continuous ground route between all starts and launches a solo Conquest copy using the current realm and difficulty. A blocked map can still be saved. Return via **Menu → Return to editor**. Matches on custom terrain never overwrite the regular match slots or autosave.

## Share a web map

Open any draft and use **Save → Export** to download the current terrain, including unsaved strokes. All Halls must be connected. You can still save unfinished maps locally.

Choose **Import** in the editor library and select a UTF-8 JSON file up to 32 KiB. Check the dimensions and connected start count in the preview and inspect Hall markers on the minimap. **Back → Discard** leaves your drafts alone. **Save** lets you choose a slot and confirm replacement of an occupied one. Import and export run locally.

## Format and future hosting

Version 1 is a JSON object. The fields are version, size, seed, layout, players and rows. Each row runs west to east along grid x, ordered by increasing y. A dot is grass, ~ water, = road, S stone, G gold, a through h broadleaf and i through p conifers. Starting locations and protected supplies follow the v1 generator for that size and player count. Preserve those rules or migrate existing documents when changing generation. No executable content, player accounts, room secrets, units, fog or simulation state belong in map documents.

No account, upload or database is needed. Before adding services, playtest how painting feels on a phone, how much control players want over starts and supply patches, and whether to allow custom Crown objectives. Local naming, symmetry tools, validation of chokepoints and recovery after a browser interruption are candidates for the next iteration.

Keep storage independent of match hosting. A later map library could assign each published revision a stable ID and content hash and keep creator, title, visibility and moderation metadata outside the terrain. Revalidate on upload and pin the revision before multiplayer launch. An authoritative game server can later run the shared simulation with that document. Any online service or cost needs a separate decision first.
