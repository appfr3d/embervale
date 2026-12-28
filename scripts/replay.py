"""Run the exported siege using the internal replay flag."""
from playwright.sync_api import sync_playwright
with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path="/usr/bin/chromium",
        args=["--enable-unsafe-swiftshader", "--use-angle=swiftshader"])
    page = browser.new_page(viewport={"width":1180,"height":760}, has_touch=True)
    errors, messages = [], []
    page.on("pageerror", lambda error: errors.append(str(error)))
    page.on("console", lambda msg: (errors if msg.type=="error" else messages).append(msg.text))
    page.add_init_script("window.EmberSiegeReplay = true")
    page.goto("http://127.0.0.1:3000")
    page.wait_for_selector("#status",state="hidden",timeout=60000)
    page.wait_for_timeout(2800)
    for i in range(120):
        page.wait_for_timeout(1000)
        if "Victory by conquest" in messages or errors:
            break
        if i in [11,19,29,39]:
            page.screenshot(path=f"build/siege-{i}.png")
    page.wait_for_timeout(900)
    page.screenshot(path="build/victory.png")
    print(errors[:4],messages[-5:])
    assert not errors and "Victory by conquest" in messages
    page.touchscreen.tap(445,518)
    page.wait_for_timeout(800)
    page.screenshot(path="build/ruins.png")
    browser.close()
