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
            seed_save(page, url, Path("build/campaign.save").read_bytes(), "campaign_valley_trials")
        page.goto(url, timeout=90000)
        page.wait_for_selector("#status", state="hidden", timeout=90000)
        page.wait_for_timeout(2000)

        def press(x, y):
            (page.touchscreen.tap if touch else page.mouse.click)(x,y)
            page.wait_for_timeout(850)

        def capture(name):
            page.screenshot(path=f"build/campaign-{name}.png")
            assert not errors, errors[:4]

        press(686,78)
        capture("start" if touch else "resume")
        if touch:
            press(725,115)
            capture("locked")
            press(455,115)
            press(680,308)
            press(590,250)
            capture("ford")
            assert any("Campaign launch crossing Story" in m for m in messages), messages[-5:]
            press(28,28)
            capture("pause")
            press(420,300)
            capture("saved")
            page.set_viewport_size({"width":390,"height":844})
            page.wait_for_timeout(1200)
            capture("portrait")
        else:
            press(510,250)
            capture("defence")
            assert any("Campaign launch stand Story" in m for m in messages), messages[-5:]
            for _ in range(90):
                page.wait_for_timeout(1000)
                if any("Campaign result stand Victory" in m for m in messages):
                    break
            else:
                raise AssertionError(messages[-5:])
            page.wait_for_timeout(850)
            capture("result")
            press(320,286)
            capture("replay")
        page.close()
    browser.close()
