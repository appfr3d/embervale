"""Cycle through free workers, then recover the army on the original view."""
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
    for name,tap in [("touch",page.touchscreen.tap),("mouse",page.mouse.click)]:
        shots=[]
        for step,y in enumerate([81,185,185,81]):
            tap(790,y)
            page.wait_for_timeout(800)
            path=f"build/idle-{name}-{step}.png"
            page.screenshot(path=path)
            with Image.open(path) as img:
                shots.append((img.crop((135,318,308,372)).tobytes(),img.crop((315,125,530,255)).tobytes()))
            assert not errors,errors[:4]
        assert shots[0]==shots[3], "army and original camera must return"
        assert shots[0][0]!=shots[1][0], "worker selection"
        assert shots[1][1]!=shots[2][1], "worker cycle"
    # The fixture has two lumberjacks. Compare the selected unit title only.
    def selection(name):
        page.wait_for_timeout(650)
        path=f"build/resource-{name}.png"
        page.screenshot(path=path)
        with Image.open(path) as image:
            return image.crop((175,325,295,346)).tobytes()
    page.touchscreen.tap(195,30)
    one=selection("one")
    page.mouse.move(195,30)
    page.mouse.down()
    page.wait_for_timeout(580)
    page.mouse.up()
    assert selection("all")!=one, "hold selects both"
    page.mouse.click(195,30)
    assert selection("cycle")==one, "tap returns to one"
    assert not errors,errors[:4]
    # While paused, append two waypoints and then replace them.
    def queue_state(name):
        selection(name)
        with Image.open(f"build/resource-{name}.png") as image:
            return image.crop((733,267,828,307)).tobytes()
    off=queue_state("off")
    page.touchscreen.tap(775,286)
    on=queue_state("on")
    page.touchscreen.tap(530,245)
    first=queue_state("first")
    page.touchscreen.tap(600,220)
    second=queue_state("second")
    assert len({off,on,first,second})==4, "queue toggle and counts"
    page.touchscreen.tap(775,286)
    page.touchscreen.tap(530,245)
    assert queue_state("replace")==off, "replace queued orders"
    assert not errors,errors[:4]
    browser.close()
    print("Touch and mouse return to the same paused army view")
