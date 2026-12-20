"""Exercise Web Audio ownership during reload, page cache and a second launch."""
import sys
from playwright.sync_api import sync_playwright

url = sys.argv[1] if len(sys.argv) > 1 else "http://127.0.0.1:3808/"
with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path="/usr/bin/chromium",
        args=["--enable-unsafe-swiftshader", "--use-angle=swiftshader",
              "--autoplay-policy=user-gesture-required"])
    context = browser.new_context(viewport={"width":844,"height":390}, has_touch=True, is_mobile=True)
    context.add_init_script("""window.contexts = [];
        window.AudioContext = class extends AudioContext {
            constructor(...args) { super(...args); contexts.push(this); }
        };""")
    errors = []
    context.on("page", lambda p: p.on("pageerror", lambda error: errors.append(str(error))))

    def state(page, expected):
        page.wait_for_function("s => contexts.length === 1 && contexts[0].state === s",
                               arg=expected, timeout=8000)

    def play(page):
        page.wait_for_selector("#status", state="hidden", timeout=90000)
        page.touchscreen.tap(50, 50)
        state(page, "running")

    game = context.new_page()
    game.goto(url)
    play(game)
    for _ in range(2):
        game.evaluate("dispatchEvent(new PageTransitionEvent('pagehide', {persisted:true}))")
        state(game, "suspended")
        game.evaluate("dispatchEvent(new PageTransitionEvent('pageshow', {persisted:true}))")
        state(game, "running")

    game.evaluate("""() => {
        Object.defineProperty(document, "hidden", {value:true, configurable:true});
        document.dispatchEvent(new Event("visibilitychange"));
    }""")
    state(game, "suspended")
    game.evaluate("""() => {
        delete document.hidden;
        document.dispatchEvent(new Event("visibilitychange"));
    }""")
    state(game, "running")

    # Hold a second launch at the splash. The first page must fall silent
    # even if it stayed foregrounded, before the new engine can run.
    launch = context.new_page()
    game.touchscreen.tap(50, 50)
    state(game, "running")
    pending = []
    launch.route("**/index.wasm", lambda route: pending.append(route))
    with launch.expect_request("**/index.wasm"):
        launch.goto(url, wait_until="commit")
    launch.wait_for_selector("#status", state="visible")
    state(game, "suspended")
    assert launch.evaluate("contexts.length") == 0
    assert pending
    pending.pop().continue_()
    play(launch)
    state(game, "suspended")
    game.touchscreen.tap(50, 50)
    state(game, "running")
    state(launch, "suspended")
    game.evaluate("dispatchEvent(new PageTransitionEvent('pagehide'))")
    state(game, "closed")
    launch.touchscreen.tap(50, 50)
    state(launch, "running")
    assert not errors, errors
    browser.close()
    print("One Web Audio context active across cache restores, loading and relaunch")
