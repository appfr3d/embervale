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
    cdp=page.context.new_cdp_session(page)
    def pinch(x,y,lift,steps):
        def send(kind,points):
            cdp.send("Input.dispatchTouchEvent",{"type":kind,"touchPoints":points})
            page.wait_for_timeout(90)
        def pair(t):
            return [{"id":0,"x":x-70-20*t,"y":y},{"id":1,"x":x+70+60*t,"y":y}]
        send("touchStart",pair(0))
        for step in range(1,steps+1):
            send("touchMove",pair(step/steps))
        remaining=pair(1)[1-lift]
        send("touchEnd",[])
        # CDP ends all active contacts on touchEnd. Resume a single pan.
        send("touchStart",[remaining])
        send("touchMove",[{**remaining,"x":remaining["x"]-15}])
        send("touchEnd",[])
    start()
    capture("first")
    tap(670,250)
    capture("campaign")
    tap(510,304)
    tap(510,304)
    capture("editor")
    tap(630,73)
    capture("back")
    tap(590,137)
    capture("learn")
    tap(500,306)
    tap(670,194)
    capture("skirmish")
    tap(600,130)
    tap(620,240)
    tap(640,40)
    tap(670,194)
    capture("reentry")
    tap(640,40)
    tap(670,304)
    capture("settings")
    tap(580,185)
    capture("audio")
    tap(675,310)
    tap(510,310)
    page.set_viewport_size({"width":390,"height":844})
    capture("portrait")
    tap(270,555)
    capture("portrait-setup")
    tap(86,560)
    capture("settlement")
    tap(160,808)
    capture("farm")
    pinch(190,420,0,8)
    capture("farm-zoom")
    tap(220,600)
    capture("farm-site")
    tap(200,810)
    capture("first-order")
    start()
    tap(270,555)
    capture("remembered")
    tap(300,560)
    capture("conquest")
    page.set_viewport_size({"width":844,"height":390})
    capture("landscape")
    pinch(190,170,1,1)
    pinch(420,195,0,4)
    capture("landscape-zoom")
    page.set_viewport_size({"width":390,"height":844})
    seed_save(page,url,Path("build/idle.save").read_bytes())
    start()
    capture("return")
    tap(270,555)
    capture("saved-setup")
    tap(320,268)
    tap(291,440)
    capture("continued")
    page.goto("about:blank")
    page.goto(url+"#room=Windmill")
    page.wait_for_selector("#rooms",state="visible",timeout=90000)
    assert page.input_value("#roomName").lower()=="windmill"
    capture("invite")
    page.close()
    page=browser.new_page(viewport={"width":844,"height":390})
    page.on("pageerror",lambda e:errors.append(str(e)))
    start()
    for x,y in [(670,195),(422,330),(510,330)]:
        page.mouse.click(x,y)
        page.wait_for_timeout(850)
    capture("crown")
    page.mouse.move(175,160)
    for direction in [-1,1]:
        for _ in range(18):
            page.mouse.wheel(0,direction*120)
            page.wait_for_timeout(60)
        capture("wheel-in" if direction<0 else "wheel-out")
    browser.close()
