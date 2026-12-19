"""Check guided restart, skip and free play."""
from pathlib import Path
from playwright.sync_api import sync_playwright
import sys

url=sys.argv[1] if len(sys.argv)>1 else "http://127.0.0.1:3000/"
with sync_playwright() as pw:
    browser=pw.chromium.launch(executable_path="/usr/bin/chromium",args=["--enable-unsafe-swiftshader","--use-angle=swiftshader"])
    page=browser.new_page(viewport={"width":844,"height":390},has_touch=True,is_mobile=True)
    errors=[]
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
    tap(660,300)
    capture("start")
    tap(30,30)
    capture("pause")
    tap(520,230)
    capture("confirm")
    tap(520,230)
    capture("restart")
    tap(30,30)
    tap(520,275)
    capture("free")
    browser.close()
