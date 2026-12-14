# Distribution
Use single-thread WebAssembly and WebGL 2. Serve via HTTP locally and HTTPS remotely with application/wasm. Keep canvas resize enabled and avoid dependence on fullscreen. Use normal browser storage with a stable origin. Test Safari itself before claiming support.
For GitHub Pages create an empty GitHub repository, enable Actions and select GitHub Actions in Settings → Pages → Build and deployment. Set origin to that repository and push main. The deployment job reports the public URL. Branch builds should be downloadable as artifacts.
