"""Open Audio, drag Music, mute and check persistence in Chromium."""
from playwright.sync_api import sync_playwright
from PIL import Image, ImageChops
import sys

with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path="/usr/bin/chromium",
        args=["--enable-unsafe-swiftshader", "--use-angle=swiftshader",
              "--autoplay-policy=user-gesture-required"])
    page = browser.new_page(viewport={"width":844,"height":390},has_touch=True,is_mobile=True)
    errors = []
    page.on("pageerror",lambda e: errors.append(str(e)))
    page.on("console",lambda e: errors.append(e.text) if e.type=="error" else None)
    page.add_init_script("""window.contexts=[];
        window.AudioContext=class extends AudioContext {
            constructor(...args){super(...args); contexts.push(this)}
        }""")
    page.goto(sys.argv[1] if len(sys.argv)>1 else "http://127.0.0.1:3808/")

    def tap(x,y):
        page.touchscreen.tap(x,y)
        page.wait_for_timeout(600)

    def panel():
        page.wait_for_selector("#status",state="hidden",timeout=90000)
        page.wait_for_timeout(1900)
        tap(670,195)
        page.wait_for_timeout(600)
        tap(590,340)
        tap(29,32)
        tap(300,230)
        assert page.evaluate("contexts.filter(c=>c.state==='running').length") == 1

    def shot(name):
        path = "build/mix-"+name+".png"
        page.screenshot(path=path)
        return Image.open(path).convert("RGB").crop((221,83,618,340))

    panel()
    start = shot("start")
    page.mouse.move(480,115)
    page.mouse.down()
    page.mouse.move(355,115,steps=4)
    page.mouse.up()
    tap(311,308)
    changed = shot("changed")
    assert ImageChops.difference(start,changed).getbbox()
    page.wait_for_timeout(1500)
    page.reload()
    panel()
    restored = shot("restored")
    assert not ImageChops.difference(changed,restored).getbbox()
    assert not errors, errors[:4]
    browser.close()
    print("Audio unlock, mixer and reload passed")
