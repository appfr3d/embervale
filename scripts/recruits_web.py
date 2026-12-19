"""Inspect paid orders and cancel waiting and active recruits."""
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
    seed_save(page,url,Path("build/recruits.save").read_bytes())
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
        path=f"build/recruits-{name}.png"
        page.screenshot(path=path)
        assert not errors,errors[:5]
        with Image.open(path) as img:
            return (img.crop((260,128,540,275)).tobytes(),img.crop((518,12,705,49)).tobytes())

    page.keyboard.press("h")
    page.wait_for_timeout(800)
    initial=capture("hall")
    tap(780,284)
    panel=capture("panel")
    tap(420,309)
    assert capture("more")[0]!=panel[0]
    tap(582,146)
    waiting=capture("waiting")
    assert waiting[1]!=panel[1]
    page.mouse.click(582,146)
    page.wait_for_timeout(800)
    assert capture("active")[1]!=waiting[1]
    tap(587,74)
    assert capture("refund")[1]!=initial[1]
    browser.close()
