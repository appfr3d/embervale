# Directing footage
The director runs the actual game scene code in Movie Maker mode. It owns a separate clock and overrides input, camera and autosave. Capture orders spend resources, workers travel and construction takes time. No external game footage or stock video is used. The supplied 18-second montage accelerates time and stages extra materials for the upgrades. Describe it as development footage. It does not show a standard starting balance or iOS capture.

## Pipeline
Install Godot as in README. On Linux without a display also install Xvfb, xauth and Mesa. Run scripts/test.sh to import assets. Run scripts/film.sh cinema/valley.json. The output is build/capture.avi. Copy it aside before the next render. Use scripts/promo.sh for the supplied 18-second edit. It needs Python 3, numpy, FFmpeg with libx264 and drawtext, and the C059 Roman font from fonts-urw-base35 or a TITLE_FONT path. This produces build/Embervale.mp4 with synthesized stereo score and title. The Godot recording can also be used clean in an editor. The title font is supplied by the system. C059 is a URW Base35 font. See https://github.com/ArtifexSoftware/urw-base35-fonts for licensing.

## Shot list
Duplicate cinema/valley.json. Set seconds, fps, seed and speed. Optional stock order is timber, stone, gold, food. A camera key is [second, grid x, grid y, zoom at 1280 width]. Interpolation uses smoothstep. Add a fifth value "cut" at the destination for an instant transition. Put keys and action cues in ascending time order. Coordinates refer to the 60×60 grid. Hall is [18,18]. The initial worker IDs are 1 through 4.
* [time, "Farm", x, y, [worker IDs]] places and builds. Cottage works the same way.
* Gather, Move, Build and Idle use the same argument order. Build assists a foundation.
* [time, "upgrade", x, y] starts normal paid work. [time, "train"] queues a steward.
* [time, "hud", true] toggles the overlay. [time, "select", 18, 18] selects the hall. Use [-1,-1] as the cell to clear, optionally followed by a list of worker IDs.
* [time, "speed", factor] changes simulation speed independently of the camera.

Preflight with godot --headless --fixed-fps 30 cinema/stage.tscn -- cinema/valley.json. The director reports rejected orders and exits nonzero. Preflight cannot detect poor framing. Review the full cut, particularly the timing of occlusion, UI and cuts. For a store submission, capture a native build on the intended device and check current Apple requirements. Do not represent staged desktop footage as iOS capture.

## Siege of the Southern Hall
Run `scripts/film.sh cinema/siege.json`, then `scripts/promo.sh siege`. The output is build/Embervale-Siege.mp4, 18 seconds at 1280×720 and 30 fps with the original score. The siege uses the same paid orders as Watch Siege. A seek action takes the requested game second and fast-forwards by executing every intervening tick. Seek forward only. The edit cuts out long production intervals and accelerates some shots. This is Linux gameplay footage with the HUD hidden, suitable as a preview clip. Check platform-specific submission rules separately.

## Gate close-up
Use `xvfb-run -a godot --fixed-fps 30 --write-movie build/gate.avi cinema/passage.tscn` on headless Linux. The shot stages an existing wall and two travelers and issues actual move orders in both directions. It has no HUD or soundtrack. Encode with `ffmpeg -i build/gate.avi -an -c:v libx264 -pix_fmt yuv420p -crf 18 -movflags +faststart build/Gate.mp4`.

## Crown match for review (#48)

Run scripts/coronation.sh with a Linux display (or Xvfb) after import. It writes a private review set in build/review. The 390×844 portrait stills use the actual game viewport in desktop Godot. The 1280×720 movie uses Godot Movie Maker at 24 fps. FFmpeg adds the original battle cue. No physical mobile capture, network participants or performance benchmark is implied.

cinema/coronation.json follows the R4 Mirror Lakes Easy rematch, seed 42, Saffron against Rowan. Both seats use the regular planner. The director plays every tick once and skips intervening footage. No units, resources, damage or victory state are injected. Change shot lengths, tick ranges, center or bearer tracking and zoom in the JSON. Keep tick ranges increasing and update still selections in the shell script if cuts move. The terminal checksum must match the balance run. Preflight with `godot --headless --fixed-fps 24 cinema/coronation.tscn -- cinema/coronation.json 24`.

Breach occurs at 9725, pickup at 9730, delivery at 10066, theft at 14347 and renewed hold at 14539. The night alarm sounds in gameplay at 16644 and victory comes at 20539. The on-screen clock reflects game time. Label the edit accelerated desktop gameplay. Review the attached credits with any footage before public release.
