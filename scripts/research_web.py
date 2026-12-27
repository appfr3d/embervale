"""Check Hall research and locked technologies in Chromium."""
from pathlib import Path
from PIL import Image
import sys
from playwright.sync_api import sync_playwright
from browser_save import seed_save

url = sys.argv[1] if len(sys.argv) > 1 else "http://127.0.0.1:3000/"
errors = []
with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path="/usr/bin/chromium",
        args=["--enable-unsafe-swiftshader", "--use-angle=swiftshader"])
    page = browser.new_page(viewport={"width":844,"height":390},has_touch=True,is_mobile=True)
    page.on("console",lambda m: errors.append(m.text[:240]) if m.type=="error" else None)
    page.on("pageerror",lambda e: errors.append(str(e)))
    seed_save(page,url,Path("build/idle.save").read_bytes())
    page.goto(url,timeout=90000)
    page.wait_for_selector("#status",state="hidden",timeout=90000)
    page.wait_for_timeout(2000)
    page.touchscreen.tap(590,140)
    page.wait_for_timeout(1700)
    page.touchscreen.tap(815,28)
    page.wait_for_timeout(900)

    def tap(x,y):
        page.touchscreen.tap(x,y)
        page.wait_for_timeout(750)
    def capture(name):
        path=f"build/research-{name}.png"
        page.screenshot(path=path)
        assert not errors,errors[:5]
        with Image.open(path) as img:
            return img.crop((180,8,234,48)).tobytes()

    page.keyboard.press("b")
    page.wait_for_timeout(800)
    tap(420,305)
    capture("hall-required")
    tap(643,43)
    page.keyboard.press("h")
    page.wait_for_timeout(800)
    tap(774,283)
    initial=capture("panel")
    tap(360,120)
    tap(615,181)
    assert capture("locked")==initial
    tap(235,120)
    page.mouse.click(615,181)
    page.wait_for_timeout(900)
    paid=capture("started")
    assert paid!=initial
    tap(615,240)
    assert capture("excluded")==paid
    tap(615,181)
    assert capture("duplicate")==paid
    browser.close()
