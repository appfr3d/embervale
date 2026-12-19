"""Check cancellation, removing a farm and rotating the screen on touch screens."""
import sys
from playwright.sync_api import sync_playwright

url=sys.argv[1] if len(sys.argv)>1 else "http://127.0.0.1:3000/"
with sync_playwright() as pw:
    browser=pw.chromium.launch(executable_path="/usr/bin/chromium", args=["--enable-unsafe-swiftshader","--use-angle=swiftshader"])
    page=browser.new_page(viewport={"width":844,"height":390},has_touch=True,is_mobile=True)
    errors=[]
    page.on("pageerror",lambda e:errors.append(str(e)))
    page.on("console",lambda e:errors.append(e.text[:240]) if e.type=="error" else None)
    page.goto(url,timeout=90000)
    page.wait_for_selector("#status",state="hidden",timeout=90000)
    page.wait_for_timeout(1800)

    def tap(x,y,name="",delay=700):
        page.touchscreen.tap(x,y)
        page.wait_for_timeout(delay)
        if name: page.screenshot(path="build/demolition-"+name+".png")
        assert not errors,errors[:5]

    tap(670,195)
    page.wait_for_timeout(600)
    tap(600,330,delay=1400)
    page.keyboard.press("f")
    page.wait_for_timeout(500)
    tap(317,254)
    tap(692,350,delay=900)
    tap(317,242,"site")
    tap(780,349,"cancel-site")
    tap(330,265,"kept",11000)
    tap(317,242,"farm")
    tap(780,349,"confirm")
    page.set_viewport_size({"width":390,"height":844})
    page.wait_for_timeout(950)
    page.screenshot(path="build/demolition-portrait.png")
    tap(279,493,"cleared")
    page.set_viewport_size({"width":844,"height":390})
    page.wait_for_timeout(900)
    tap(264,79,"goal")
    browser.close()
    print("Inspect build/demolition-*.png")
