"""Tap through the Hall roof to a training barracks on a phone-sized canvas."""
from pathlib import Path
from PIL import Image
import sys
from playwright.sync_api import sync_playwright
from browser_save import seed_save

url = sys.argv[1] if len(sys.argv)>1 else "http://127.0.0.1:3000/"
with sync_playwright() as pw:
    browser=pw.chromium.launch(executable_path="/usr/bin/chromium",args=[
        "--enable-unsafe-swiftshader","--use-angle=swiftshader"])
    page=browser.new_page(viewport={"width":844,"height":390},has_touch=True,is_mobile=True,device_scale_factor=3)
    errors=[]
    page.on("pageerror",lambda e:errors.append(str(e)))
    page.on("console",lambda msg:errors.append(msg.text[:250]) if msg.type=="error" else None)
    seed_save(page,url,Path("build/workshops.save").read_bytes())
    page.goto(url,timeout=90000)
    page.wait_for_selector('#status',state='hidden',timeout=90000)
    page.wait_for_timeout(1900)
    def tap(x,y,name=None):
        page.touchscreen.tap(x,y)
        page.wait_for_timeout(650)
        if name:
            page.screenshot(path=f"build/queue-{name}.png",scale="css")
            assert not errors, errors[:3]
    tap(590,140)
    tap(814,28,"start")
    tap(399,110,"rear")
    tap(424,162,"hall")
    page.set_viewport_size({"width":390,"height":844})
    page.wait_for_timeout(900)
    page.screenshot(path="build/queue-portrait.png",scale="css")
    page.set_viewport_size({"width":844,"height":390})
    page.wait_for_timeout(900)
    tap(560,186,"other")
    tap(570,350,"added")
    def crop(name,box):
        with Image.open(f"build/queue-{name}.png") as image:
            return image.crop(box).tobytes()
    portrait=(124,323,164,376)
    status=(175,350,375,368)
    # Both barracks have the same portrait. Only the rear one starts with
    # a second guard waiting. Pausing makes their clock percentages equal.
    assert crop("rear",portrait)==crop("other",portrait)!=crop("hall",portrait)
    assert crop("rear",status)!=crop("other",status)
    assert crop("rear",status)==crop("added",status)
    tap(814,28)
    page.wait_for_timeout(9000)
    page.screenshot(path="build/queue-progress.png",scale="css")
    assert not errors, errors[:3]
    print("Phone selection and production capture complete",page.url)
    browser.close()
