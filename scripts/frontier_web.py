"""Touch through a 100-cell free-for-all on the actual WebAssembly export."""
import sys
from playwright.sync_api import sync_playwright

url = sys.argv[1] if len(sys.argv)>1 else "http://127.0.0.1:3000/"
with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path="/usr/bin/chromium",
        args=["--enable-unsafe-swiftshader", "--use-angle=swiftshader"])
    page = browser.new_page(viewport={"width":844,"height":390}, has_touch=True, is_mobile=True, device_scale_factor=2)
    errors=[]
    page.on("console",lambda event:errors.append(event.text[:300]) if event.type=="error" else None)
    page.on("pageerror",lambda error:errors.append(str(error)))
    page.on("crash",lambda _:errors.append("Page crashed"))
    page.goto(url,timeout=90000)
    page.wait_for_selector("#status",state="hidden",timeout=90000)
    page.wait_for_timeout(1900)
    def shot(name):
        page.wait_for_timeout(700)
        page.screenshot(path=f"build/frontier-{name}.png",scale="css")
        assert not errors,errors[:3]
    def tap(x,y):
        page.touchscreen.tap(x,y)
        page.wait_for_timeout(430)
    shot("menu")
    tap(670,195)
    page.wait_for_timeout(600)
    tap(351,268)
    tap(351,268)
    tap(489,268)
    tap(489,268)
    tap(214,264)
    shot("map")
    tap(284,331)
    shot("reroll")
    tap(554,248)
    shot("setup")
    tap(552,328)
    shot("start")
    tap(28,29)
    shot("pause")
    tap(312,184)
    tap(801,32)
    page.set_viewport_size({"width":390,"height":844})
    shot("portrait")
    print("Frontier touch flow",page.url)
    browser.close()
