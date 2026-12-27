"""Check foreground overlap on industry sites and inspect all three products."""
from pathlib import Path
import sys
from playwright.sync_api import sync_playwright
from browser_save import seed_save

url = sys.argv[1] if len(sys.argv) > 1 else "http://127.0.0.1:3000/"
errors = []


def review(browser, stage):
    page = browser.new_page(viewport={"width":844,"height":390},has_touch=True,is_mobile=True)
    page.on("console",lambda m: errors.append(m.text[:240]) if m.type=="error" else None)
    page.on("pageerror",lambda e: errors.append(str(e)))
    seed_save(page,url,Path(f"build/industry-{stage}.save").read_bytes())
    page.goto(url,timeout=90000)
    page.wait_for_selector("#status",state="hidden",timeout=90000)
    page.wait_for_timeout(2000)
    page.touchscreen.tap(590,140)
    page.wait_for_timeout(1700)
    page.touchscreen.tap(815,28)

    def capture(name):
        page.wait_for_timeout(1000)
        page.screenshot(path=f"build/industry-{stage}-{name}.png")
        assert not errors,errors[:5]

    capture("phone")
    page.set_viewport_size({"width":1180,"height":760})
    capture("tablet")
    if stage=="quarry":
        page.touchscreen.tap(835,365)
        capture("selected")
        page.keyboard.press("i")
        page.wait_for_timeout(700)
        page.keyboard.press("b")
        capture("palette")
        page.set_viewport_size({"width":844,"height":390})
        capture("landscape")
    if stage=="clear":
        page.touchscreen.tap(350,365)
        capture("mine")
        page.touchscreen.tap(835,365)
        capture("mill")
        page.keyboard.press("i")
        page.wait_for_timeout(700)
        page.keyboard.press("b")
        capture("palette")
        page.set_viewport_size({"width":390,"height":844})
        capture("portrait")
    page.close()


with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path="/usr/bin/chromium",
        args=["--enable-unsafe-swiftshader", "--use-angle=swiftshader"])
    for stage in sys.argv[2:] or ["quarry","clear","mid","early","late","scaffolds"]:
        review(browser,stage)
    browser.close()
