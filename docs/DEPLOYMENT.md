# Distribution
Use single-thread WebAssembly and WebGL 2. Serve via HTTP locally and HTTPS remotely with application/wasm. Keep canvas resize enabled and avoid dependence on fullscreen. Use normal browser storage with a stable origin. Test Safari itself before claiming support.
## Local and Cloud
Use the README commands in order. The setup script accepts a matching installed Godot or puts the official Linux executable in .tools. It verifies the full template archive hash and extracts Web templates to the versioned user data directory. Keep XDG_DATA_HOME the same across scripts if overriding. Keep at least 2 GB free. The Godot editor import may need local loopback socket permission. No editor interaction is needed.

The server binds 0.0.0.0 on port 3000 and serves only build/web. Use the authenticated HTTPS preview from the Cloud environment on iPad while the server is running. On a trusted LAN you can also use http://HOST:3000 for basic smoke tests. Avoid file URLs. Safari needs WebGL 2, WebAssembly and storage permission. The Godot shell has loading progress and an initialization error panel. Allow the roughly 38 MiB wasm download to finish. The build uses no threads or cross-origin isolation requirement. Prefer landscape. Audio starts on interaction. No fullscreen gesture is required. Browser eviction or changing origins can lose saves.

## Publish independently of Cloud
The local main branch is configured for https://github.com/appfr3d/embervale.git. A denied push does not publish a preview. To grant the connector access, open https://github.com/settings/installations/182874795, include embervale under Repository access and save. If prompted, allow contents and workflows write access. In the repository select Settings → Pages → Build and deployment → GitHub Actions. The project already includes .github/workflows/web.yml.

Once the connector can write, push with `git push -u origin main`. From a source archive without Git history, prefer the existing Cloud checkout to preserve commits. The workflow runs tests and exports on pushes and pull requests. Only successful main builds deploy. Download the embervale artifact for branch previews. Confirm the public URL from the deploy job and verify the game loads. If Pages was enabled later, rerun the workflow.

## Native roadmap
Use the same project with the corresponding official template set. Android will need Java and Android SDK paths and a signing keystore. iOS requires an Xcode host, provisioning and a team identifier. Windows and macOS releases need platform presets and release signing, plus notarization for macOS. These targets have no tested packages yet.
