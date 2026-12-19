"""Exercise actual IDBFS commits in a disposable Chromium origin."""
import sys
from playwright.sync_api import sync_playwright

url = sys.argv[1]
with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path="/usr/bin/chromium",
                                 args=["--enable-unsafe-swiftshader", "--use-angle=swiftshader"])
    context = browser.new_context(viewport={"width":844,"height":390},has_touch=True,is_mobile=True)

    def start():
        page = context.new_page()
        page.goto(url)
        page.wait_for_selector("#status", state="hidden", timeout=90000)
        page.wait_for_timeout(1800)
        return page

    def tap(x,y):
        page.touchscreen.tap(x,y)
        page.wait_for_timeout(700)

    def save():
        page.keyboard.press("Escape")
        page.wait_for_timeout(500)
        tap(320,183)

    def slots():
        return page.evaluate("""()=>new Promise(resolve=>{
            const req=indexedDB.open('/userfs');
            req.onsuccess=()=>{
                const tx=req.result.transaction('FILE_DATA');
                const keys=tx.objectStore('FILE_DATA').getAllKeys();
                tx.oncomplete=()=>{req.result.close();resolve(keys.result.map(k=>k.split('/').pop()))};
            };
        })""")

    page = start()
    tap(500,194)
    tap(755,30)
    tap(755,30)
    save()
    save()
    for _ in range(60):
        if 'auto.bak' in slots():
            break
        page.wait_for_timeout(1000)
    assert {'manual1','manual1.bak','auto','auto.bak'} <= set(slots())
    session = context.new_cdp_session(page)
    session.send("Storage.overrideQuotaForOrigin", {"origin":url,"quotaSize":1})
    page.wait_for_selector("#storageWarning",timeout=60000)  # scheduled autosave
    page.locator("#storageWarning").click()
    save()
    page.wait_for_selector("#storageWarning",timeout=15000)
    page.close(run_before_unload=False)

    # Damage only the primary files while Godot is stopped.
    page = context.new_page()
    page.goto(url+"index.png")
    context.new_cdp_session(page).send("Storage.overrideQuotaForOrigin", {"origin":url})
    page.evaluate("""()=>new Promise((resolve,reject)=>{
        const req=indexedDB.open('/userfs');
        req.onsuccess=()=>{
            const tx=req.result.transaction('FILE_DATA','readwrite');
            const store=tx.objectStore('FILE_DATA');
            for(const slot of ['auto','manual1']){
                const key='/userfs/godot/app_userdata/Embervale/'+slot;
                const read=store.get(key);
                read.onsuccess=()=>{
                    const file=read.result;
                    file.contents=file.contents.slice(0,17);
                    store.put(file,key);
                };
            }
            tx.onabort=()=>reject(tx.error);
            tx.oncomplete=()=>{req.result.close();resolve()};
        };
    })""")
    page.close()
    page = start()
    tap(590,140)
    page.screenshot(path='build/recovery-auto.png')
    page.keyboard.press("Escape")
    page.wait_for_timeout(500)
    tap(530,183)
    page.screenshot(path='build/recovery-manual.png')
    browser.close()
