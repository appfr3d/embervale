# Web distribution audit

The review covers the Godot 4.7.2 Compatibility export, including files outside the pack. Open **Settings → Credits & data** for the notices. The Host and Join forms also show storage and connection risks before submission.

| Shipped content | Origin and distribution basis |
| --- | --- |
| sprites.png, realms.png, livery.png, ramparts.png | Embervale's original OpenAI image generations and project-authored atlas, tint and wall passes. The [source inventory](ART_DIRECTION.md) identifies the masters and build scripts. No external sprite pack. |
| bastion.png, nightwolves.png, crown.png, lantern.png | Project art from the Bastion and wolf masters plus original pixel drawing and procedural light in scripts/crown_art.gd. |
| grass.png, grain.png, terrain shader and drawn HUD, effects and role markers | Project grass artwork, seeded noise and original code, including the pixel-art mission scroll drawn in ui/marks.gd. |
| battle, birds, crickets, crown, day, defeat, final, menu, night, river, victory (.ogg) | Original synthesized Dusk arrangements and ambience from scripts/dusk_music.py. Gameplay sounds in ui/cues.gd and UI tones are synthesized. No sample library or third-party recording. |
| display.ttf in the pack and beside the page | Unchanged DejaVu Serif Bold from Debian fonts-dejavu-core. Bitstream Vera permits distribution with its copyright, trademark and permission notice. DejaVu changes are public domain. See FONT_LICENSE.txt. |
| index.wasm, index.js, HTML shell, audio worklets, embedded fonts, codecs and splash | Godot MIT export templates with the project's own browser integration. GODOT-NOTICES.txt includes the engine's component attribution and license texts including font OFL and Ogg/Vorbis. Unchanged [Godot](https://godotengine.org/) logo by Andrea Calabró, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). |
| peerjs.min.js | Matches the [PeerJS 1.5.5 npm distribution](https://www.npmjs.com/package/peerjs/v/1.5.5) byte for byte. MIT notice in PEERJS-LICENSE.txt. The distribution source map identifies peerjs-js-binarypack, eventemitter3 and sdp (MIT) and webrtc-adapter (BSD). Preserve their copyright, conditions and disclaimers in PEERJS-DEPS.txt. |

Project-authored material and original generations are distributed as part of Embervale. This inventory grants no separate license to extract assets. Capture tools, source masters and review footage stay outside the site. No external music, endorsement or device performance claim is used for review.

Run scripts/web.sh for the export and automated inventory check. scripts/notices.gd takes the license list from the pinned engine, including components that may be compiled out on Web. scripts/check_notices.py compares imported asset names against the actual PCK, pins the font and PeerJS bytes, compares copied notices and checks the four links. On upgrades, compare the new npm archive and source map, refresh the corresponding notices and hashes, then run scripts/verify.py release menu credits opening.

[Multiplayer](MULTIPLAYER.md) explains local storage, guest return and host trust in detail. The shipped game runs on GitHub Pages. Players can open an external GitHub form to submit a report themselves.
