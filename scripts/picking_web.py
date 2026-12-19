"""Capture deliberate picks using both input paths in the mobile Web build."""
from pathlib import Path
import sys
from playwright.sync_api import sync_playwright
from browser_save import seed_save

url = sys.argv[1] if len(sys.argv) > 1 else "http://127.0.0.1:3000/"
errors = []
with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path="/usr/bin/chromium",
        args=["--enable-unsafe-swiftshader", "--use-angle=swiftshader"])
    page = browser.new_page(viewport={"width":844,"height":390},has_touch=True,is_mobile=True)
    page.on("console",lambda m: errors.append(m.text[:250]) if m.type=="error" else None)
    page.on("pageerror",lambda e: errors.append(str(e)))
    seed_save(page,url,Path("build/picks.save").read_bytes())
    page.goto(url,timeout=90000)
    page.wait_for_selector("#status",state="hidden",timeout=90000)
    page.wait_for_timeout(2000)
    page.touchscreen.tap(590,140)
    page.wait_for_timeout(1800)
    touch = page.context.new_cdp_session(page)
    for layout,w,h,zoom in [("wide",844,390,.82),("tall",390,844,1.12)]:
        page.set_viewport_size({"width":w,"height":h})
        page.wait_for_timeout(1400)
        page.screenshot(path=f"build/pick-{layout}.png")
        for name,x,y in [("hall",0,-86),("tower",-128,-58),("gate",128,-25),("wall",96,31)]:
            x,y=round(w/2+x*zoom),round(h/2+y*zoom)
            if layout=="wide":
                page.mouse.move(x,y)
                page.mouse.down()
                page.wait_for_timeout(900)
                page.mouse.up()
            else:
                touch.send("Input.dispatchTouchEvent",{"type":"touchStart","touchPoints":[{"x":x,"y":y}]})
                page.wait_for_timeout(900)
                touch.send("Input.dispatchTouchEvent",{"type":"touchEnd","touchPoints":[]})
            page.wait_for_timeout(750)
            page.screenshot(path=f"build/pick-{layout}-{name}.png")
            page.touchscreen.tap(25,h//2)
            page.wait_for_timeout(700)
            assert not errors,errors[:4]
    browser.close()
    print("Inspect build/pick-*.png for both orientations")
