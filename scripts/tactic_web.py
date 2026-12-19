"""Use both input paths to issue tactical orders and stop a patrol."""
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
        path=f"build/tactic-{name}.png"
        page.screenshot(path=path)
        assert not errors,errors[:5]
        with Image.open(path) as img:
            return (img.crop((135,318,308,372)).tobytes(),img.crop((219,201,305,258)).tobytes())

    tap(790,81)
    original=capture("guard")
    tap(50,210)
    tap(270,75)
    capture("orders")
    tap(423,130)
    tap(490,224)
    tap(610,216)
    patrol=capture("patrol")
    assert original[0]!=patrol[0]
    tap(660,348)
    assert capture("stop")[0]==original[0]
    for x,y in [(50,210),(270,75),(423,306),(589,192)]:
        page.mouse.click(x,y)
        page.wait_for_timeout(750)
    assert capture("retreat")[0]!=original[0]
    browser.close()
    print("Touch patrol, stop and mouse retreat passed")
