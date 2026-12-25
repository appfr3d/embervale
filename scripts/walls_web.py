"""Mouse and two-contact touch checks on the unmodified web export."""
import sys
from playwright.sync_api import sync_playwright

url=sys.argv[1] if len(sys.argv)>1 else "http://127.0.0.1:3000/"
errors=[]
with sync_playwright() as pw:
    browser=pw.chromium.launch(executable_path="/usr/bin/chromium",args=["--enable-unsafe-swiftshader","--use-angle=swiftshader"])
    page=browser.new_page(viewport={"width":844,"height":390},has_touch=True,is_mobile=True)
    page.on("console",lambda e:errors.append(e.text[:200]) if e.type=="error" else None)
    page.on("pageerror",lambda e:errors.append(str(e)))
    page.goto(url,timeout=90000)
    page.wait_for_selector("#status",state="hidden",timeout=90000)
    page.wait_for_timeout(1900)
    def shot(name):
        page.wait_for_timeout(700)
        page.screenshot(path="build/wall-"+name+".png")
        assert not errors,errors[:4]
    def tap(x,y):
        page.touchscreen.tap(x,y)
        page.wait_for_timeout(650)
    tap(670,195)
    tap(600,330)
    tap(440,350)
    tap(600,95)
    tap(240,210)
    page.mouse.move(317,225)
    page.mouse.down()
    page.mouse.move(317,284,steps=6)
    page.mouse.up()
    shot("diagonal")
    tap(422,195)
    shot("blocked")
    tap(650,350)
    shot("undo")
    tap(780,350)
    shot("cancel")
    tap(440,350)
    tap(600,95)
    tap(240,210)
    for p in [(317,225),(370,254),(317,284),(265,254),(317,225)]:
        tap(*p)
    shot("loop")
    cdp=page.context.new_cdp_session(page)
    for i in range(6):
        points=[{"id":0,"x":240-14*i,"y":230},{"id":1,"x":400+14*i,"y":230}]
        cdp.send("Input.dispatchTouchEvent",{"type":"touchStart" if not i else "touchMove","touchPoints":points})
        page.wait_for_timeout(100)
    cdp.send("Input.dispatchTouchEvent",{"type":"touchEnd","touchPoints":[]})
    shot("zoom")
    page.set_viewport_size({"width":390,"height":844})
    shot("portrait")
    tap(160,810)
    shot("paid")
    page.wait_for_timeout(30000)
    shot("built")
    browser.close()
