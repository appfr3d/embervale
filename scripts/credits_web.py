"""Read the notices and verify disclosure before opening a connection."""
import sys
from playwright.sync_api import sync_playwright

with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path="/usr/bin/chromium", args=[
        "--enable-unsafe-swiftshader", "--use-angle=swiftshader"])
    page = browser.new_page(viewport={"width":844,"height":390},has_touch=True,is_mobile=True)
    errors = []
    page.on("pageerror", lambda e: errors.append(str(e)))
    page.on("console", lambda e: errors.append(e.text) if e.type=="error" else None)
    page.goto(sys.argv[1],timeout=90000)
    page.wait_for_selector("#status",state="hidden",timeout=90000)
    page.wait_for_timeout(2300)

    def tap(x,y):
        page.touchscreen.tap(x,y)
        page.wait_for_timeout(800)

    tap(510,304)
    tap(670,73)
    page.wait_for_selector("#credits[open]", timeout=10000)
    page.screenshot(path="build/credits.png")
    links = page.locator("#credits a").evaluate_all("nodes=>nodes.map(n=>n.href)")
    assert len(links)==4
    for link in links:
        response = page.request.get(link)
        assert response.ok and "opyright" in response.text(), link
    page.tap("#credits button")
    tap(508,304)
    tap(510,250)
    for mode in ["createRoom","joinRoom"]:
        page.tap("#"+mode)
        privacy = page.locator("#roomPrivacy")
        assert privacy.is_visible()
        for term in ["Saves","PeerJS","IP address","host"]:
            assert term in privacy.inner_text()
        assert privacy.bounding_box()["y"] < page.locator("#submitRoom").bounding_box()["y"]
        page.screenshot(path=f"build/privacy-{mode}.png")
    assert not errors, errors
    browser.close()
