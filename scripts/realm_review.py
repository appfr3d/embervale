"""Normal zoom review captures for all three starting Halls and palettes."""
from playwright.sync_api import sync_playwright
import sys

url = sys.argv[1] if len(sys.argv) > 1 else "http://127.0.0.1:3000/"
with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path="/usr/bin/chromium",
        args=["--enable-unsafe-swiftshader", "--use-angle=swiftshader"])
    page = browser.new_page(viewport={"width":1180,"height":760}, has_touch=True)
    errors = []
    page.on("pageerror", lambda error: errors.append(str(error)))
    page.on("console", lambda msg: errors.append(msg.text[:250]) if msg.type=="error" else None)
    page.goto(url,timeout=90000)
    page.wait_for_selector("#status",state="hidden",timeout=90000)
    page.wait_for_timeout(2000)

    def tap(x,y):
        page.touchscreen.tap(x,y)
        page.wait_for_timeout(500)

    def capture(name):
        page.screenshot(path="build/"+name+".png")
        assert not errors, errors[:4]

    for i,x in enumerate([590,764,414]):
        name=["rowan","saffron","slate"][i]
        tap(908,380)
        tap(x,337)
        tap(700,520)
        capture(name+"-hall")
        page.set_viewport_size({"width":844,"height":390})
        page.wait_for_timeout(800)
        capture(name+"-phone")
        page.set_viewport_size({"width":1180,"height":760})
        page.wait_for_timeout(800)
        tap(550,700)
        capture(name+"-palette")
        tap(822,228)
        tap(40,42)
        tap(495,456)
        tap(495,456)
    browser.close()
