"""Check that an off-screen Hall warning takes the camera home in the web export."""
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageStat
from playwright.sync_api import sync_playwright

from browser_save import seed_save

url = sys.argv[1] if len(sys.argv) > 1 else "http://127.0.0.1:3000/"
with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path="/usr/bin/chromium", args=[
        "--enable-unsafe-swiftshader", "--use-angle=swiftshader"])
    page = browser.new_page(viewport={"width": 844, "height": 390},
                            has_touch=True, is_mobile=True)
    errors = []
    page.on("pageerror", lambda err: errors.append(str(err)))
    page.on("console", lambda msg: errors.append(msg.text) if msg.type == "error" else None)
    seed_save(page, url, Path("build/alert.save").read_bytes())
    page.goto(url, timeout=90000)
    page.wait_for_selector("#status", state="hidden", timeout=90000)
    page.wait_for_timeout(1900)

    def tap(x, y):
        page.touchscreen.tap(x, y)
        page.wait_for_timeout(650)

    def scene(name):
        path = f"build/alert-{name}.png"
        page.screenshot(path=path)
        with Image.open(path) as image:
            red, green, blue = image.convert("RGB").getpixel((35, 80))
            assert red > green * 2 and red > blue * 2, "Missing Hall alarm"
            return image.convert("RGB").crop((225, 108, 620, 251))

    tap(590, 140)  # Resume the strike and timber delivery fixture.
    tap(814, 28)  # Pause so both views remain comparable.
    tap(130, 80)
    home = scene("home")
    tap(79, 363)
    away = scene("away")
    tap(130, 80)
    back = scene("back")
    assert sum(ImageStat.Stat(ImageChops.difference(home, away)).mean) > 30
    assert sum(ImageStat.Stat(ImageChops.difference(home, back)).mean) < 5
    page.set_viewport_size({"width": 390, "height": 844})
    page.wait_for_timeout(900)
    page.screenshot(path="build/alert-portrait.png")
    browser.close()
    assert not errors, errors[:3]
    print("Hall warning and camera return passed")
