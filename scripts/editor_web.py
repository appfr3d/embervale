"""Exercise the release build with touch, local IndexedDB persistence and a solo playtest."""
import sys, json
from playwright.sync_api import sync_playwright

url=sys.argv[1] if len(sys.argv)>1 else "http://127.0.0.1:3000/"
errors=[]

def shot(key, wait=520):
    page.wait_for_timeout(wait)
    page.screenshot(path="build/editor-"+key+".png",scale="css")
    print(key,errors[:2],flush=True)

def launch():
    page.goto(url,timeout=90000)
    page.wait_for_selector("#status",state="hidden",timeout=90000)
    page.wait_for_timeout(1600)

def tap(x,y):
    page.touchscreen.tap(x,y)
    page.wait_for_timeout(480)

def read_map(number=1):
    return page.evaluate("""number => new Promise((resolve,reject)=>{
        const r=indexedDB.open('/userfs');
        r.onsuccess=()=>{
            const db=r.result, store=db.transaction("FILE_DATA").objectStore("FILE_DATA");
            const root="/userfs/godot/app_userdata/Embervale/";
            const slot=store.get(root+"cartography-"+number+".json");
            slot.onsuccess=()=>resolve(slot.result ? JSON.parse(new TextDecoder().decode(slot.result.contents)) : {});
            db.close();
        };r.onerror=()=>reject(r.error);
    })""",number)

with sync_playwright() as pw:
    browser=pw.chromium.launch(executable_path="/usr/bin/chromium",args=["--enable-unsafe-swiftshader","--use-angle=swiftshader"])
    page=browser.new_page(viewport={"width":844,"height":390},has_touch=True,is_mobile=True)
    page.on("console",lambda e:errors.append(e.text[:220]) if e.type=="error" else None)
    page.on("pageerror",lambda e:errors.append(str(e)[:220]))
    launch()
    shot("title")
    tap(670,195)
    for i in range(4): tap(488,266)
    shot("setup")
    tap(640,40)
    tap(670,250)
    shot("library")
    tap(540,158)
    shot("blank")
    tap(263,350)
    tap(742,350)
    cdp=page.context.new_cdp_session(page)
    for i in range(9):
        cdp.send('Input.dispatchTouchEvent',{'type':'touchMove' if i else 'touchStart','touchPoints':[{'x':321+22*i,'y':136+10*i}]})
        page.wait_for_timeout(90)
    cdp.send('Input.dispatchTouchEvent',{'type':'touchEnd','touchPoints':[]})
    shot("river")
    tap(291,26)
    shot("undo")
    tap(372,26)
    tap(423,350)
    tap(520,122)
    shot("trees")
    tap(558,27)
    shot("save")
    with page.expect_download() as download:
        tap(546,74)
    raw=download.value.path().read_bytes()
    assert set(json.loads(raw))=={"version","size","seed","layout","players","rows"}
    tap(256,280)
    shot("saved",1800)
    data=read_map()
    print("stored",list(data.keys()),flush=True)
    assert data.get("players")==5 and data["size"]==80
    assert json.loads(raw)==data
    cells="".join(data["rows"])
    assert cells.count("~")>=15 and any(c in cells for c in "abcdefgh")
    page.reload()
    page.wait_for_selector("#status",state="hidden",timeout=90000)
    page.wait_for_timeout(1600)
    tap(670,250)
    shot("reload")
    for name,content in [("invalid",b"{"),("large",raw+b" "*32768),("preview",raw)]:
        with page.expect_file_chooser() as chooser:
            tap(546,74)
        chooser.value.set_files({"name":"map.json","mimeType":"application/json","buffer":content})
        shot(name,1000)
        assert read_map()==data and not read_map(2)
    tap(558,27)
    tap(420,280)
    shot("loaded",1800)
    assert read_map(2)==data
    tap(647,28)
    shot("battle",1100)
    tap(30,30)
    shot("menu")
    tap(420,291)
    shot("back")
    assert data==read_map()
    page.set_viewport_size({"width":390,"height":844})
    shot("portrait",900)
    assert not errors,errors[:3]
    browser.close()
