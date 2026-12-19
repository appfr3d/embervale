"""Smoke test with the real mobile web shell and a native nighttime save."""
from pathlib import Path
import sys
from playwright.sync_api import sync_playwright
from browser_save import seed_save

url = sys.argv[1] if len(sys.argv) > 1 else "http://127.0.0.1:3000/"
errors = []

def shot(name, delay=500):
    page.wait_for_timeout(delay)
    page.screenshot(path="build/crown-"+name+".png")

with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path="/usr/bin/chromium", args=["--enable-unsafe-swiftshader","--use-angle=swiftshader"])
    for fixture in [False, True]:
        page = browser.new_page(viewport={"width":844,"height":390},has_touch=True,is_mobile=True)
        page.on("console",lambda e: errors.append(e.text[:240]) if e.type=="error" else None)
        page.on("pageerror",lambda e: errors.append(str(e)[:240]))
        if fixture:
            seed_save(page,url,Path("build/crown.save").read_bytes())
        page.goto(url,timeout=90000)
        page.wait_for_selector("#status",state="hidden",timeout=90000)
        tap=page.touchscreen.tap
        shot("resume" if fixture else "menu",1600)
        if not fixture:
            tap(670,195)
            page.wait_for_timeout(600)
            tap(422,330)
            shot("rules")
            tap(510,330)
            shot("day",1350)
            tap(409,80)
            shot("map")
            tap(790,132)
            page.wait_for_timeout(600)
            tap(409,80)
            shot("scout-hint")
            # Just beyond the keep's touch bounds, well inside bow range.
            tap(512,244)
            shot("scout-road",11500)
            page.set_viewport_size({"width":390,"height":844})
            shot("portrait",1200)
        else:
            tap(590,140)
            shot("night",1400)
            tap(790,81)
            shot("army")
            tap(770,350)
            page.wait_for_timeout(600)
            tap(409,80)
            shot("battle",6500)
        page.close()
    browser.close()
    assert not errors,errors[:6]
    print("Crown touch run finished. Inspect build/crown-*.png")
