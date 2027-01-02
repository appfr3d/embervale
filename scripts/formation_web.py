"""Preview, turn and commit a formation in a disposable solo game."""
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
    seed_save(page,url,Path("build/formation.save").read_bytes())
    page.goto(url,timeout=90000)
    page.wait_for_selector("#status",state="hidden",timeout=90000)
    page.wait_for_timeout(2000)
    page.touchscreen.tap(686,78)
    page.wait_for_timeout(1700)
    page.touchscreen.tap(815,28)
    page.wait_for_timeout(900)

    def tap(x,y):
        page.touchscreen.tap(x,y)
        page.wait_for_timeout(750)
    def capture(name):
        path=f"build/formation-{name}.png"
        page.screenshot(path=path)
        assert not errors,errors[:5]
        with Image.open(path) as img:
            return (img.crop((391,323,483,371)).tobytes(),img.crop((455,125,645,260)).tobytes())

    touch = page.context.new_cdp_session(page)
    def gesture(kind, *points):
        touch.send("Input.dispatchTouchEvent", {"type": "touch"+kind,
            "touchPoints": [{"x": x, "y": y, "id": i} for i,(x,y) in enumerate(points)]})

    gesture("Start",(310,210),(364,210))
    gesture("Move",(350,238),(404,238))
    gesture("Move",(380,269),(434,269))
    page.wait_for_timeout(400)
    capture("box")
    gesture("End")
    page.wait_for_timeout(650)
    capture("squad")
    tap(790,234)
    capture("squad-orders")
    tap(25,145)
    gesture("Start",(369,232))
    page.wait_for_timeout(850)
    capture("circle")
    gesture("End")
    page.wait_for_timeout(650)
    capture("circle-squad")

    tap(790,185)
    tap(790,234)
    capture("picker")
    tap(422,112)
    capture("priority")
    tap(50,210)
    tap(480,75)
    tap(531,186)
    line=capture("line")
    tap(440,347)
    square=capture("square")
    tap(440,347)
    spread=capture("spread")
    assert len({line[0],square[0],spread[0]})==3, "shape switch"
    tap(550,347)
    assert capture("turn")[1]!=spread[1]
    tap(662,347)
    assert capture("order")[0]!=spread[0]
    browser.close()
    print("Inspect formation-*.png for destinations and formation order")
