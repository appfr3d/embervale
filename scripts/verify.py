#!/usr/bin/env python3
"""Run focused Godot checks or one full local release rehearsal."""
import argparse
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
import os
from pathlib import Path
import re
import subprocess
import sys
from threading import Thread


class QuietHandler(SimpleHTTPRequestHandler):
    def log_message(self, *args):
        pass


def run(name, *cmd, suite=False):
    log = Path("build") / f"verify-{name}.log"
    with log.open("w") as stream:
        try:
            result = subprocess.run(cmd, stdout=stream, stderr=subprocess.STDOUT,
                                    timeout=60 if suite else 900)
        except (OSError, subprocess.TimeoutExpired) as error:
            sys.exit(f"FAIL {name} ({log}) {error}")
    output = log.read_text(errors="replace")
    errors = [line for line in output.splitlines() if "ERROR:" in line or "SCRIPT ERROR" in line]
    if result.returncode or errors or (suite and "ALL PASSED" not in output):
        print(f"FAIL {name} ({log}, exit {result.returncode})", file=sys.stderr)
        sys.exit("\n".join(errors[:5] or output.splitlines()[-10:])[:1500] or "No output")
    count = f" ({output.count('ALL PASSED')} suites + cinema)" if name == "regression" else ""
    print(f"PASS {name}{count}", flush=True)


def main():
    os.chdir(Path(__file__).resolve().parents[1])
    os.environ["PATH"] = str(Path(".tools").resolve()) + os.pathsep + os.environ["PATH"]
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=["focus", "release", "browser"])
    parser.add_argument("names", nargs="*", help="test names for focus, browser names for release (default menu)")
    args = parser.parse_args()
    focus = args.mode == "focus"
    if focus and not args.names:
        parser.error("Supply at least one suite, e.g. focus lesson idle")
    names = args.names or ["menu"]
    for name in names:
        source = Path(f"tests/{name}.gd" if focus else f"scripts/{name}_web.py")
        if not re.fullmatch(r"[a-zA-Z0-9_]+", name) or not source.is_file():
            parser.error(f"Unknown check {name}")
    Path("build").mkdir(exist_ok=True)
    if focus:
        run("validate", "scripts/validate.sh")
        for name in names:
            run("test-" + name, "godot", "--headless", "-s", f"tests/{name}.gd", suite=True)
        return

    if args.mode == "release":
        run("regression", "scripts/test.sh")
        run("export", "scripts/web.sh")
    handler = partial(QuietHandler, directory="build/web")
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        Thread(target=server.serve_forever, daemon=True).start()
        try:
            for name in names:
                run("browser-" + name, sys.executable, f"scripts/{name}_web.py",
                    f"http://127.0.0.1:{server.server_port}/")
        finally:
            server.shutdown()


if __name__ == "__main__":
    main()
