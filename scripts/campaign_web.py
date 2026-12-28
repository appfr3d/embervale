"""Fresh touch campaign, then desktop Continue from a native fixture."""
from pathlib import Path
import sys
from playwright.sync_api import sync_playwright
from browser_save import seed_save

url = sys.argv[1]
with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path="/usr/bin/chromium",
                                 args=["--enable-unsafe-swiftshader", "--use-angle=swiftshader"])
    for touch in (True, False):
        page = browser.new_page(viewport={"width":844,"height":390},
                                has_touch=touch, is_mobile=touch)
        errors = []
        messages = []
        page.on("console", lambda m: messages.append(m.text))
        page.on("console", lambda m: errors.append(m.text) if m.type=="error" else None)
        page.on("pageerror", lambda e: errors.append(str(e)))
        if not touch:
            seed_save(page, url, Path("build/exiles.save").read_bytes(), "campaign_fall_of_embervale")
        page.goto(url, timeout=90000)
        page.wait_for_selector("#status", state="hidden", timeout=90000)
        page.wait_for_timeout(2000)

        def press(x, y):
            (page.touchscreen.tap if touch else page.mouse.click)(x,y)
            page.wait_for_timeout(850)

        def capture(name):
            page.screenshot(path=f"build/campaign-{name}.png")
            assert not errors, errors[:4]

        press(670,250)
        capture("start" if touch else "resume")
        if touch:
            press(680,308)
            press(590,250)
            capture("exiles")
            assert any("Campaign launch exiles Story" in m for m in messages), messages[-5:]
            # Four harvests fund the first guard. Queue it at the barracks.
            press(760,28)
            press(760,28)
            press(568,229)
            page.wait_for_timeout(11000)
            capture("barracks")
            press(440,348)
            page.wait_for_timeout(4800)
            capture("recruit")
            press(135,58)  # Tap the badge just above the button frame.
            capture("objectives")
            page.set_viewport_size({"width":390,"height":844})
            page.wait_for_timeout(1200)
            capture("objectives-portrait")
            press(326,238)
            capture("hud-portrait")
            page.set_viewport_size({"width":844,"height":390})
            page.wait_for_timeout(850)
            press(75,83)
            press(600,199)
            capture("outpost")
            press(28,28)
            capture("pause")
            press(420,300)
            capture("saved")
            page.set_viewport_size({"width":390,"height":844})
            page.wait_for_timeout(1200)
            capture("portrait")
        else:
            press(510,250)
            capture("return")
            assert any("Campaign launch exiles Normal" in m for m in messages), messages[-5:]
            press(145,67)  # Click the unread count outside the right edge.
            capture("objectives-late")
            # The fixture is 5.5 simulation seconds from victory.
            page.wait_for_timeout(6500)
            assert not any("Campaign result" in m for m in messages)
            page.keyboard.press("Escape")
            for _ in range(90):
                page.wait_for_timeout(1000)
                if any("Campaign result exiles Victory" in m for m in messages):
                    break
            else:
                raise AssertionError(messages[-5:])
            page.wait_for_timeout(850)
            capture("result")
            press(320,286)
            capture("replay")
        page.close()
    browser.close()
