"""Touch a real wall and gate, run past an autosave and check browser restoration."""
from playwright.sync_api import sync_playwright
import sys

with sync_playwright() as pw:
    browser=pw.chromium.launch(executable_path="/usr/bin/chromium", args=["--enable-unsafe-swiftshader","--use-angle=swiftshader"])
    page=browser.new_page(viewport={"width":1180,"height":760},has_touch=True,is_mobile=True,device_scale_factor=2)
    session=page.context.new_cdp_session(page)
    errors=[]
    page.on("crash",lambda _:errors.append("Page crashed"))
    page.on("pageerror",lambda err:errors.append(str(err)))
    page.on("console",lambda msg:errors.append(msg.text[:240]) if msg.type=="error" else None)
    def ready():
        page.wait_for_selector("#status",state="hidden",timeout=60000)
        page.wait_for_timeout(2200)
    def tap(x,y):
        page.touchscreen.tap(x,y)
        page.wait_for_timeout(620)
    def shot(name):
        page.wait_for_timeout(900)
        page.screenshot(path="build/touch-"+name+".png",scale="css")
        assert not errors, errors[:4]
    page.goto(sys.argv[1] if len(sys.argv)>1 else "http://127.0.0.1:3000/")
    ready()
    tap(908,380)
    tap(692,520)
    tap(1088,36)
    tap(1088,36)
    tap(550,700)
    tap(412,402)
    for kind,x,y in [("Start",394,490),("Move",492,545),("Move",541,573),("End",0,0)]:
        session.send("Input.dispatchTouchEvent",{"type":"touch"+kind,"touchPoints":[] if kind=="End" else [{"x":x,"y":y,"id":1}]})
        page.wait_for_timeout(200)
    shot("line")
    tap(770,700)
    page.wait_for_timeout(6200)
    shot("wall")
    tap(550,700)
    tap(590,401)
    tap(492,524)
    shot("gate-preview")
    tap(770,700)
    page.wait_for_timeout(5100)
    shot("gate")
    page.wait_for_timeout(16000)
    shot("later")
    page.reload()
    ready()
    shot("resume")
    tap(361,231)
    shot("restored")
    print("Checked gate and reload",errors)
    browser.close()
