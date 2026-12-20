"""Fail the web export if the shipped asset inventory or notices drift."""
from hashlib import sha256
from pathlib import Path
import re

site = Path("build/web")
html = (site / "index.html").read_text()
pack = (site / "index.pck").read_bytes()
imports = {x.decode() for x in re.findall(rb"\.godot/imported/([\w.]+)-[0-9a-f]{32}\.", pack)}
art = "bastion crown grain grass lantern livery nightwolves ramparts realms sprites"
sound = "battle birds crickets crown day defeat final menu night river victory"
expected = {a+".png" for a in art.split()} | {a+".ogg" for a in sound.split()} | {"display.ttf"}
if imports != expected:
    raise SystemExit(f"Review imported assets and update docs/CREDITS.md: {imports ^ expected}")
for name, digest in {
    "peerjs.min.js": "7604d8c31bec4f134b0d15c2d80b1d095ea18af005354f439f14291fcd7b4168",
    "display.ttf": "aac3f559445d23f0f567a243f91f3f6ad6cb4b5cafa1521a3479fffe0637f0bd",
}.items():
    if sha256((site/name).read_bytes()).hexdigest() != digest:
        raise SystemExit(f"Review new distribution terms for {name}")
for source in ["docs/FONT_LICENSE.txt", "web/PEERJS-LICENSE.txt", "web/PEERJS-DEPS.txt"]:
    if Path(source).read_bytes() != (site/Path(source).name).read_bytes():
        raise SystemExit(f"Incorrect exported notice for {source}")
for name, tokens in {
    "GODOT-NOTICES.txt": ["Godot Engine 4.7.2", "Godot Engine logo", "CC-BY-4.0", "OFL-1.1", "Noto Sans"],
    "PEERJS-LICENSE.txt": ["Michelle Bu", "Eric Zhang"],
    "PEERJS-DEPS.txt": ["eventemitter3", "webrtc-adapter", "sdp", "peerjs-js-binarypack"],
    "FONT_LICENSE.txt": ["Bitstream", "DejaVu"],
}.items():
    notice = (site/name).read_text()
    if f'href="{name}"' not in html or not all(token in notice for token in tokens):
        raise SystemExit(f"Incomplete or unlinked notice: {name}")
print("Verified", len(imports), "imports, browser dependencies and four notices")
