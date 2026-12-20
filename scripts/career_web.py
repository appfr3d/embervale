"""Replay the same decisive autosave twice in a disposable browser."""
from pathlib import Path
import sys
from playwright.sync_api import sync_playwright
from browser_save import seed_save

url=sys.argv[1]
with sync_playwright() as pw:
    browser=pw.chromium.launch(executable_path="/usr/bin/chromium",args=["--enable-unsafe-swiftshader","--use-angle=swiftshader"])
    page=browser.new_page(viewport={"width":844,"height":390},has_touch=True,is_mobile=True)
    errors=[]
    page.on("console",lambda e:errors.append(e.text[:250]) if e.type=="error" else None)
    page.on("pageerror",lambda e:errors.append(str(e)))
    def start():
        page.goto(url,timeout=90000)
        page.wait_for_selector("#status",state="hidden",timeout=90000)
        page.wait_for_timeout(1800)
    def tap(x,y):
        page.touchscreen.tap(x,y)
        page.wait_for_timeout(650)
    seed_save(page,url,Path("build/history.save").read_bytes())
    for i in range(2):
        start()
        tap(590,137)
        if i==0:
            page.screenshot(path="build/history-ceremony.png")
            tap(422,324)
        page.wait_for_timeout(2500)
        page.screenshot(path=f"build/history-result{i}.png")
        tap(422,258)
        page.screenshot(path=f"build/history-timeline{i}.png")
        tap(284,334)
        page.screenshot(path="build/history-map.png")
        tap(314,26)
    def history():
        start()
        tap(510,304)
        tap(670,308)
    history()
    tap(495,104)
    page.keyboard.press("Control+a")
    page.keyboard.type("Ada")
    tap(645,104)
    tap(710,104)
    page.screenshot(path="build/history-edit.png")
    page.wait_for_function("""()=>new Promise(resolve=>{
        const request=indexedDB.open('/userfs')
        request.onsuccess=()=>{
            const db=request.result
            const read=db.transaction('FILE_DATA').objectStore('FILE_DATA')
                .get('/userfs/godot/app_userdata/Embervale/career')
            read.onsuccess=()=>{
                db.close()
                const bytes=read.result?.contents
                resolve(bytes && new TextDecoder().decode(bytes).includes('Ada'))
            }
        }
    })""",polling=500,timeout=20000)
    history()
    page.screenshot(path="build/history.png")
    tap(668,190)
    page.screenshot(path="build/history-rewards.png")
    tap(570,308)
    page.set_viewport_size({"width":390,"height":844})
    page.wait_for_timeout(900)
    page.screenshot(path="build/history-portrait.png")
    assert not errors,errors[:4]
    browser.close()
