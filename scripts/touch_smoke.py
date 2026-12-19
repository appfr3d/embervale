"""Touch smoke test for skirmish setup and construction."""
import sys
from playwright.sync_api import sync_playwright
with sync_playwright() as pw:
    browser=pw.chromium.launch(executable_path='/usr/bin/chromium',args=['--enable-unsafe-swiftshader','--use-angle=swiftshader'])
    page=browser.new_page(viewport={'width':1180,'height':760},has_touch=True)
    errors=[]
    page.on('pageerror',lambda err:errors.append(str(err)))
    page.on('console',lambda msg:errors.append(msg.text[:300]) if msg.type=='error' else None)
    url = sys.argv[1] if len(sys.argv) > 1 else "http://127.0.0.1:3000"
    response = page.goto(url, timeout=60000)
    assert response and response.ok, f"Unable to load {url}"
    print("Testing", page.url, flush=True)
    page.wait_for_selector('#status',state='hidden',timeout=60000)
    def shot(name):
        page.wait_for_timeout(1200)
        page.screenshot(path='build/'+name+'.png')
    def tap(x,y):
        page.touchscreen.tap(x,y)
        page.wait_for_timeout(600)
    shot("choose")
    tap(908,380)
    tap(690,520)
    shot("skirmish")
    tap(550,700)
    shot("structures")
    tap(769,503)
    shot("locked")
    tap(590,302)
    tap(835,435)
    tap(770,700)
    shot("scaffold")
    page.wait_for_timeout(3500)
    shot("progress")
    page.set_viewport_size({'width':844,'height':390})
    shot("small")
    print(errors[:10])
    assert not errors
    browser.close()
