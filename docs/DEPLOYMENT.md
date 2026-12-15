# Distribution
Use single-thread WebAssembly and WebGL 2. Serve via HTTP locally and HTTPS remotely with application/wasm. Keep canvas resize enabled and avoid dependence on fullscreen. Use normal browser storage with a stable origin. Test Safari itself before claiming support.
## Local and Cloud
Use the README commands in order. The setup script accepts a matching installed Godot or puts the official Linux executable in .tools. It verifies the full template archive hash and extracts Web templates to the versioned user data directory. Keep XDG_DATA_HOME the same across scripts if overriding. Keep at least 2 GB free. The Godot editor import may need local loopback socket permission. No editor interaction is needed.

The server binds 0.0.0.0 on port 3000 and serves only build/web. Use the authenticated HTTPS preview from the Cloud environment on iPad while the server is running. On a trusted LAN you can also use http://HOST:3000 for basic smoke tests. Avoid file URLs. Safari needs WebGL 2, WebAssembly and storage permission. The Godot shell has loading progress and an initialization error panel. Allow the roughly 38 MiB wasm download to finish. The build uses no threads or cross-origin isolation requirement. Prefer landscape. Audio starts on interaction. No fullscreen gesture is required. Browser eviction or changing origins can lose saves.

## GitHub Pages
[Play the public build](https://appfr3d.github.io/embervale/) on iPad or desktop. The public origin has its own browser storage. Saved games from a private Cloud preview stay on that origin.

The repository uses **Settings → Pages → Build and deployment → GitHub Actions**. Pushing to main runs the tests, exports the game and publishes the resulting web directory. Check [the workflow runs](https://github.com/appfr3d/embervale/actions/workflows/web.yml) for deployment status. Other branches and pull requests produce downloadable build artifacts.

After deployment, use the Chromium setup in TESTING.md and run `python3 scripts/touch_smoke.py https://appfr3d.github.io/embervale/`. Inspect build/choose.png, build/skirmish.png and build/progress.png for the setup screen, opening settlement and active farm construction. Omitting the URL tests the local server. If the first deployment failed because Pages was disabled, select GitHub Actions as the source and rerun the failed deployment job.

## Native roadmap
Use the same project with the corresponding official template set. Android will need Java and Android SDK paths and a signing keystore. iOS requires an Xcode host, provisioning and a team identifier. Windows and macOS releases need platform presets and release signing, plus notarization for macOS. These targets have no tested packages yet.
