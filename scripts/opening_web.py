"""Touch-only release gate against an unmodified export and fresh browser storage."""
import os
import re
import sys
from playwright.sync_api import sync_playwright


def exercise(page, url):
    def tap(x, y):
        page.touchscreen.tap(x, y)
        page.wait_for_timeout(700)

    def ready():
        page.wait_for_selector("#status", state="hidden", timeout=90000)
        page.wait_for_timeout(2500)

    def capture(stage):
        page.screenshot(path=f"build/opening-{stage}.png")

    def report(stage):
        tap(30, 82)
        tap(190, 290)
        field = page.locator("#bug textarea")
        field.wait_for(timeout=6000)
        capture(stage)
        details = field.input_value()
        assert "NEVER_INCLUDE" not in details
        if stage == "zero":
            page.locator("#bug button").first.tap()
            page.get_by_role("button", name="Copied", exact=True).wait_for()
            assert page.evaluate("navigator.clipboard.readText()") == details
        print(stage, details, flush=True)
        state = dict(line.split(": ", 1) for line in details.splitlines())
        assert re.fullmatch("EV-[a-f0-9]{20}", state["Build"])
        assert state["Map"] == "River Valley" and state["Seed"] == "73"
        assert state["Mode"] == "Settlement" and state["Size"] == "60"
        page.get_by_role("button", name="Close", exact=True).tap()
        page.wait_for_timeout(500)
        tap(100, 360)
        return state

    page.goto(url + "?seed=73&private=NEVER_INCLUDE", timeout=90000)
    ready()
    tap(270, 555)
    tap(86, 560)
    capture("start")
    start = report("zero")
    assert start["Food"] == start["Finished farms"] == "0"
    tap(160, 808)
    tap(250, 520)
    capture("site")
    tap(145, 810)
    tap(325, 82)
    tap(325, 82)
    page.wait_for_timeout(14000)
    grown = report("harvest")
    assert grown["Finished farms"] == "1" and int(grown["Food"]) >= 10
    assert int(grown["Tick"]) >= 300
    page.wait_for_timeout(2500)
    page.reload(timeout=90000)
    ready()
    capture("return")
    tap(270, 500)
    resumed = report("resume")
    assert resumed["Build"] == start["Build"] == grown["Build"]
    assert resumed["Finished farms"] == "1" and int(resumed["Food"]) >= 10
    assert int(resumed["Tick"]) >= 300


with sync_playwright() as pw:
    browser = pw.chromium.launch(
        executable_path=None if os.getenv("PLAYWRIGHT_BUNDLED") else "/usr/bin/chromium",
        args=["--enable-unsafe-swiftshader", "--use-angle=swiftshader"])
    page = browser.new_page(viewport={"width":390, "height":844}, has_touch=True, is_mobile=True)
    errors = []
    page.context.grant_permissions(["clipboard-read", "clipboard-write"])
    page.on("pageerror", lambda e: errors.append(str(e)))
    page.on("console", lambda m: print(m.type, m.text, flush=True))
    page.on("console", lambda m: errors.append(m.text) if m.type == "error" or "SCRIPT ERROR" in m.text else None)
    try:
        exercise(page, sys.argv[1])
        assert not errors, errors
    except Exception:
        print(errors, flush=True)
        page.screenshot(path="build/opening-failure.png", timeout=5000)
        raise
    finally:
        browser.close()
