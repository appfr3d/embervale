"""Drag across the river near the starting Hall on seed 73 and inspect the resulting crossing."""
import sys
from playwright.sync_api import sync_playwright

url=sys.argv[1] if len(sys.argv)>1 else "http://127.0.0.1:3000/"
errors=[]
with sync_playwright() as pw:
    browser=pw.chromium.launch(executable_path="/usr/bin/chromium",args=["--enable-unsafe-swiftshader","--use-angle=swiftshader"])
    page=browser.new_page(viewport={"width":844,"height":390},has_touch=True,is_mobile=True)
    page.on("console",lambda e:errors.append(e.text[:200]) if e.type=="error" else None)
    page.on("pageerror",lambda e:errors.append(str(e)))
    page.goto(url+"?seed=73",timeout=90000)
    page.wait_for_selector("#status",state="hidden",timeout=90000)
    page.wait_for_timeout(1900)
    def shot(name):
        page.wait_for_timeout(700)
        page.screenshot(path="build/bridge-"+name+".png")
        assert not errors,errors[:4]
    def tap(x,y):
        page.touchscreen.tap(x,y)
        page.wait_for_timeout(650)
    tap(670,195)
    tap(600,330)
    tap(440,350)
    shot("palette")
    page.set_viewport_size({"width":390,"height":844})
    shot("settlement")
    tap(195,264)
    shot("military")
    tap(108,561)
    shot("locked")
    tap(310,264)
    shot("structures")
    page.set_viewport_size({"width":844,"height":390})
    shot("landscape")
    tap(285,305)
    shot("start")
    page.mouse.move(632,136)
    page.mouse.down()
    page.mouse.move(711,92,steps=6)
    page.mouse.up()
    shot("preview")
    tap(540,350)
    shot("paid")
    page.wait_for_timeout(23000)
    shot("built")
    browser.close()
