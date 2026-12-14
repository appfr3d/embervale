# Distribution
Use single-thread WebAssembly and WebGL 2. Serve via HTTP locally and HTTPS remotely with application/wasm. Keep canvas resize enabled and avoid dependence on fullscreen. Use normal browser storage with a stable origin. Test Safari itself before claiming support.
For GitHub Pages create an empty GitHub repository, enable Actions and select GitHub Actions in Settings → Pages → Build and deployment. Set origin to that repository and push main. The deployment job reports the public URL. Branch builds should be downloadable as artifacts.

## Local and Cloud
Use the README commands in order. The setup script accepts a matching installed Godot or puts the official Linux executable in .tools. It verifies the full template archive hash and extracts Web templates to the versioned user data directory. Keep XDG_DATA_HOME the same across scripts if overriding. Keep at least 2 GB free. The Godot editor import may need local loopback socket permission. No editor interaction is needed.

The server binds 0.0.0.0 on port 3000 and serves only build/web. Use the authenticated HTTPS preview from the Cloud environment on iPad while the server is running. On a trusted LAN you can also use http://HOST:3000 for basic smoke tests. Avoid file URLs. Safari needs WebGL 2, WebAssembly and storage permission. The Godot shell has loading progress and an initialization error panel. Allow the roughly 38 MiB wasm download to finish. The build uses no threads or cross-origin isolation requirement. Prefer landscape. Audio starts on interaction. No fullscreen gesture is required. Browser eviction or changing origins can lose saves.

## Publish independently of Cloud
No remote was supplied with this workspace. Use an empty GitHub repository you control. After selecting Pages as described above, run the following inside the project, replacing OWNER and REPO.

```sh
git remote add origin https://github.com/OWNER/REPO.git
git push -u origin main
```

The checked-in workflow tests and exports all pushes and pull requests. Only successful main builds deploy. Branch and PR artifacts contain a static web directory to extract and serve. Deployment requires Pages enabled and the github-pages environment allowed to deploy main. If the first run predates Pages activation, rerun it after enabling Pages. Confirm the URL from the deployment job.

## Native roadmap
Use the same project with the corresponding official template set. Android will need Java and Android SDK paths and a signing keystore. iOS requires an Xcode host, provisioning and a team identifier. Windows and macOS releases need platform presets and release signing, plus notarization for macOS. These targets have no tested packages yet.
