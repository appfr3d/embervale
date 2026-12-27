"""Check guided restart, skip and free play."""
from playwright.sync_api import sync_playwright
import sys

url=sys.argv[1] if len(sys.argv)>1 else "http://127.0.0.1:3000/"
with sync_playwright() as pw:
    browser=pw.chromium.launch(executable_path="/usr/bin/chromium",args=["--enable-unsafe-swiftshader","--use-angle=swiftshader"])
    page=browser.new_page(viewport={"width":844,"height":390},has_touch=True,is_mobile=True)
    errors=[]
    messages=[]
    page.on("console",lambda e:messages.append(e.text))
    page.on("console",lambda e:errors.append(e.text[:250]) if e.type=="error" else None)
    page.on("pageerror",lambda e:errors.append(str(e)))
    def start():
        page.goto(url,timeout=90000)
        page.wait_for_selector("#status",state="hidden",timeout=90000)
        page.wait_for_timeout(1800)
    def capture(name):
        page.wait_for_timeout(750)
        page.screenshot(path="build/lesson-"+name+".png")
        assert not errors,errors[:4]
    def tap(x,y):
        page.touchscreen.tap(x,y)
        page.wait_for_timeout(550)
    start()
    tap(590,140)
    capture("intro")
    tap(660,300)
    capture("start")
    tap(75,84)
    capture("objectives")
    tap(610,49)
    tap(30,30)
    capture("pause")
    tap(520,230)
    capture("confirm")
    tap(520,230)
    capture("restart")
    tap(30,30)
    tap(520,275)
    capture("free")
    start()
    tap(670,195)
    tap(422,330)
    capture("crown")
    tap(422,330)
    # Let the camera settle. Tapping the destination first or empty ground
    # after selection must leave the intended order available.
    for phase, delay, unit, target in [
        ("guard", 1200, (256,174), (588,216)),
        ("scout", 6200, (220,195), (624,195)),
        ("tower", 15800, (385,237), (459,153)),
        ("train", 2000, (422,195), (500,355)),
        ("army", 11300, (340,119), (504,233)),
        ("crown", 8800, (367,279), (477,111)),
        ("hall", 9000, (292,193), (552,242)),
    ]:
        page.wait_for_timeout(delay)
        if phase=="army":
            page.set_viewport_size({"width":390,"height":844})
            page.wait_for_timeout(1200)
            capture("army-portrait")
            page.set_viewport_size({"width":844,"height":390})
            page.wait_for_timeout(1200)
        capture("siege-"+phase)
        tap(*target)
        tap(*unit)
        tap(80,180)
        capture("order-"+phase)
        tap(*target)
    page.wait_for_timeout(2800)
    capture("siege-complete")
    tap(500,355)
    capture("siege-exit")
    assert any("First Siege complete" in m for m in messages),messages[-5:]
    browser.close()
