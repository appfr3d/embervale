"""Inspect the combined lesson after the ford unlocks. Run tests/lesson.gd first."""
from pathlib import Path
import sys
from browser_save import seed_save
from playwright.sync_api import sync_playwright

url = sys.argv[1]
with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path="/usr/bin/chromium",
                                args=["--enable-unsafe-swiftshader", "--use-angle=swiftshader"])
    for touch, stage in [(False, "tutorial-complete"), (True, "escort"), (True, "ford"), (False, "ford")]:
        page = browser.new_page(viewport={"width": 844, "height": 390},
                                has_touch=touch, is_mobile=touch)
        errors = []
        page.on("console", lambda msg: errors.append(msg.text) if msg.type == "error" else None)
        page.on("pageerror", lambda exc: errors.append(str(exc)))
        seed_save(page, url, Path(f"build/{stage}.save").read_bytes())
        page.goto(url, timeout=90000)
        page.wait_for_selector("#status", state="hidden", timeout=90000)
        page.wait_for_timeout(2000)
        press = page.touchscreen.tap if touch else page.mouse.click
        mode = "touch" if touch else "mouse"
        press(590, 140)
        page.wait_for_timeout(2400)
        page.screenshot(path=f"build/{stage}-{mode}.png")
        if stage == "tutorial-complete":
            page.set_viewport_size({"width":390, "height":844})
            page.wait_for_timeout(1200)
            page.screenshot(path="build/tutorial-ending-portrait.png")
            press(280, 517)
            page.wait_for_timeout(1200)
            page.screenshot(path="build/tutorial-menu.png")
            assert not errors, errors[:4]
            page.close()
            continue
        if stage == "escort":
            press(784, 85)  # Select Army before opening Mission.
            page.wait_for_timeout(600)
        press(75, 84)
        page.wait_for_timeout(850)
        page.screenshot(path=f"build/{stage}-{mode}-mission.png")
        page.set_viewport_size({"width":390, "height":844})
        page.wait_for_timeout(1300)
        page.screenshot(path=f"build/{stage}-{mode}-portrait.png")
        if touch:
            page.set_viewport_size({"width":844, "height":390})
            page.wait_for_timeout(1200)
            press(605, 345 if stage == "escort" else 246)  # Locate
            page.wait_for_timeout(900)
            page.screenshot(path=f"build/{stage}-located.png")
            for _ in range(2):
                press(756, 28)
                page.wait_for_timeout(500)
            if stage == "escort":
                press(440, 347)  # Advance
                page.wait_for_timeout(800)
                press(370, 195)
                page.wait_for_timeout(9500)
            else:
                press(422, 184)
            page.wait_for_timeout(6000)
            page.screenshot(path=f"build/{stage}-order.png")
            press(*((320, 290) if stage == "escort" else (75, 84)))
            page.wait_for_timeout(850)
            page.screenshot(path=f"build/{stage}-progress.png")
        assert not errors, errors[:4]
        page.close()
    browser.close()
