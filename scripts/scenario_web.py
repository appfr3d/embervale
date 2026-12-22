"""Exercise the exported JSON through the unlocked legacy lesson."""
import sys
from browser_save import seed_save
from playwright.sync_api import sync_playwright

url = sys.argv[1]
with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path="/usr/bin/chromium",
                                args=["--enable-unsafe-swiftshader", "--use-angle=swiftshader"])
    for touch in (True, False):
        page = browser.new_page(viewport={"width": 844, "height": 390},
                                has_touch=touch, is_mobile=touch)
        errors = []
        page.on("console", lambda msg: errors.append(msg.text) if msg.type == "error" else None)
        page.on("pageerror", lambda exc: errors.append(str(exc)))
        seed_save(page, url, b"[campaign]\nchapter=2\n", "preferences.cfg")
        page.goto(url, timeout=90000)
        page.wait_for_selector("#status", state="hidden", timeout=90000)
        page.wait_for_timeout(2000)
        press = page.touchscreen.tap if touch else page.mouse.click
        for y in (140, 145):
            press(590, y)
            page.wait_for_timeout(1200)
        page.screenshot(path="build/ford-%s.png" % ("touch" if touch else "mouse"))
        assert not errors, errors[:4]
        page.close()
    browser.close()
