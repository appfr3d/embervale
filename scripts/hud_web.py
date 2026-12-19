"""Inspect safe areas and large HUD in a staged same-realm Crown match."""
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
    page.on("console",lambda m: errors.append(m.text[:240]) if m.type=="error" else None)
    page.on("pageerror",lambda e: errors.append(str(e)))
    seed_save(page,url,Path("build/hud.save").read_bytes())
    page.goto(url,timeout=90000)
    page.wait_for_selector("#status",state="hidden",timeout=90000)
    page.wait_for_timeout(1800)
    def tap(x,y):
        page.touchscreen.tap(x,y)
        page.wait_for_timeout(1200)
    def shot(name):
        page.screenshot(path=f"build/hud-{name}.png")
        assert not errors, errors[:4]
    tap(590,140)
    tap(812,29)
    shot("standard")
    tap(28,30)
    tap(560,136)
    shot("menu")
    tap(340,128)
    shot("large")
    page.add_style_tag(content="div[style*='safe-area-inset-top']{padding:12px 8px 16px 20px!important}")
    for name,w,h in [("phone",720,375),("portrait",375,720)]:
        page.set_viewport_size({"width":w,"height":h})
        page.wait_for_timeout(1600)
        shot(name)
        tap(383 if name=="phone" else 164,315 if name=="phone" else 664)
        shot(name+"-costs")
        page.keyboard.press("Escape")
        page.wait_for_timeout(700)
    browser.close()
    print("Inspect build/hud-*.png for badges, costs and timers")
