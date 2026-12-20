"""Check realm selection, restoring a cottage and clearing a wall in the web export."""
from pathlib import Path
from PIL import Image
import sys
from playwright.sync_api import sync_playwright
from browser_save import seed_save

url = sys.argv[1] if len(sys.argv) > 1 else "http://127.0.0.1:3000/"
with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path="/usr/bin/chromium",
        args=["--enable-unsafe-swiftshader", "--use-angle=swiftshader"])
    page = browser.new_page(viewport={"width":1180,"height":760}, has_touch=True, is_mobile=True)
    errors = []
    page.on("pageerror", lambda error: errors.append(str(error)))
    page.on("console", lambda msg: errors.append(msg.text[:250]) if msg.type=="error" else None)
    seed_save(page,url,Path("build/ruins.save").read_bytes())
    page.goto(url,timeout=90000)
    page.wait_for_selector("#status",state="hidden",timeout=90000)
    page.wait_for_timeout(2000)

    def snap(name):
        page.wait_for_timeout(700)
        page.screenshot(path=f"build/realm-{name}.png",scale="css")
        assert not errors, errors[:4]

    def tap(x,y,name):
        page.touchscreen.tap(x,y)
        snap(name)

    tap(908,380,"setup")
    for i,x in enumerate([414,590,764]):
        tap(x,337,str(i))
    tap(810,225,"back")
    tap(826,325,"saved")
    tap(785,468,"picked")
    tap(658,700,"work")
    tap(395,484,"wall")
    tap(780,695,"clear")
    page.wait_for_timeout(14500)
    snap("done")
    def region(name,box):
        with Image.open(f"build/realm-{name}.png") as screen:
            return screen.crop(box).tobytes()
    # The first action spends timber. The second clears the breach for free.
    wood = (358,25,419,55)
    portrait = (233,670,292,730)
    assert region("picked",wood)!=region("work",wood)==region("clear",wood)
    assert len({region(name,portrait) for name in ["picked","work","wall","clear"]})==4
    assert region("clear",(373,472,414,492))!=region("saved",(373,472,414,492))
    # Beds appear only after the cottage completes.
    population = (817,26,863,55)
    assert region("saved",population)==region("work",population)!=region("done",population)
    print("Touch review complete",page.url)
    browser.close()
