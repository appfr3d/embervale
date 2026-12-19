"""First visit and return across landscape and portrait."""
from pathlib import Path
from playwright.sync_api import sync_playwright
from browser_save import seed_save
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
        page.screenshot(path="build/menu-"+name+".png")
        assert not errors,errors[:4]
    def tap(x,y):
        page.touchscreen.tap(x,y)
        page.wait_for_timeout(550)
    start()
    capture("first")
    tap(670,250)
    capture("editor")
    tap(630,73)
    capture("back")
    tap(590,137)
    capture("learn")
    tap(500,306)
    tap(670,194)
    capture("skirmish")
    tap(640,40)
    tap(510,304)
    capture("settings")
    tap(580,185)
    capture("audio")
    tap(675,310)
    tap(590,310)
    page.set_viewport_size({"width":390,"height":844})
    capture("portrait")
    seed_save(page,url,Path("build/idle.save").read_bytes())
    start()
    capture("return")
    tap(195,500)
    capture("continued")
    page.goto("about:blank")
    page.goto(url+"#room=Windmill")
    page.wait_for_selector("#rooms",state="visible",timeout=90000)
    assert page.input_value("#roomName").lower()=="windmill"
    capture("invite")
    browser.close()
