"""Measure real WebGL activity in a disposable Chromium profile during a saved raid."""
import base64
import sys
from pathlib import Path
from playwright.sync_api import sync_playwright

url = sys.argv[1] if len(sys.argv)>1 else 'http://127.0.0.1:3000/'
duration = int(sys.argv[2]) if len(sys.argv)>2 else 40
fixture=Path("build/raid.save").read_bytes()
with sync_playwright() as pw:
    browser=pw.chromium.launch(executable_path="/usr/bin/chromium",args=[
        "--enable-unsafe-swiftshader","--use-angle=swiftshader","--enable-precise-memory-info"])
    page=browser.new_page(viewport={"width":844,"height":390},has_touch=True,is_mobile=True,device_scale_factor=3)
    errors=[]
    page.on("pageerror",lambda e:errors.append(str(e)))
    page.on("console",lambda msg:errors.append(msg.text[:300]) if msg.type=="error" else None)
    page.on("crash",lambda _:errors.append("Page crashed"))
    # Initialize the web exporter’s IDBFS mount before loading Godot.
    page.route("**/seed.html",lambda route:route.fulfill(content_type="text/html",body="<title>Fixture</title>"))
    page.goto(url+"seed.html")
    page.evaluate("""payload=>new Promise((resolve,reject)=>{
        const r=indexedDB.open('/userfs',21);
        r.onupgradeneeded=()=>r.result.createObjectStore("FILE_DATA").createIndex("timestamp","timestamp");
        r.onerror=()=>reject(r.error);
        r.onsuccess=()=>{
            const tx=r.result.transaction("FILE_DATA","readwrite");
            const root="/userfs/godot/app_userdata/Embervale";
            const store=tx.objectStore("FILE_DATA");
            for(const dir of ["/userfs/godot","/userfs/godot/app_userdata",root]) store.put({timestamp:new Date(),mode:16895},dir);
            store.put({timestamp:new Date(),mode:33206,
                contents:Uint8Array.from(atob(payload),c=>c.charCodeAt(0))},root+"/auto");
            tx.oncomplete=()=>{r.result.close();resolve()};
            tx.onabort=()=>reject(tx.error);
        };
    })""",base64.b64encode(fixture).decode())
    page.add_init_script("""{
        const gl=WebGL2RenderingContext.prototype;
        const stats=window.stats={frames:0,draws:0,buffers:0,deleted:0,vaos:0,highestId:0,lost:0};
        document.addEventListener('webglcontextlost',()=>stats.lost++,true);
        let rendered=false;
        function next(){ if(rendered)stats.frames++;rendered=false;requestAnimationFrame(next) }
        requestAnimationFrame(next);
        for(const [method,key] of Object.entries({createBuffer:'buffers',deleteBuffer:'deleted',
            createVertexArray:'vaos',drawArrays:'draws',drawElements:'draws',drawArraysInstanced:'draws',
            drawElementsInstanced:'draws'})){
            const fn=gl[method];
            gl[method]=function(...args){
                stats[key]++;
                if(key==='draws')rendered=true;
                if(key==='deleted')stats.highestId=Math.max(stats.highestId,args[0]?.name||0);
                return fn.apply(this,args);
            };
        }
    }""")
    page.goto(url,timeout=90000)
    page.wait_for_selector('#status',state='hidden',timeout=90000)
    page.wait_for_timeout(2000)
    page.touchscreen.tap(193,48)
    page.wait_for_timeout(1200)
    def sample():
        s=page.evaluate('()=>({...stats,heapMiB:Math.round(performance.memory.usedJSHeapSize/1048576)})')
        print(s,flush=True)
        assert not errors and not s['lost'],errors[:5]
        return s
    start=sample()
    for t in range(0,duration,5):
        page.wait_for_timeout(5000)
        end=sample()
        if t==0 or t+5>=duration: page.screenshot(path=f"build/raid-{t+5}.png",scale="css")
    frames=end['frames']-start['frames']
    assert frames>0, "Could not resume the staged battle"
    print("Per frame", {k:round((end[k]-start[k])/frames,2) for k in ['buffers','vaos','draws']})
    assert (end["buffers"]-start["buffers"] + end["vaos"]-start["vaos"]) < frames, "Transient mesh churn"
    if duration>=30:
        updated=page.evaluate("""()=>new Promise((resolve,reject)=>{
            const r=indexedDB.open("/userfs");
            r.onsuccess=()=>{
                const q=r.result.transaction("FILE_DATA").objectStore("FILE_DATA").get("/userfs/godot/app_userdata/Embervale/auto");
                q.onsuccess=()=>{r.result.close();resolve(q.result.contents.byteLength)};
                q.onerror=()=>reject(q.error);
            };
        })""")
        assert updated != len(fixture), "No new raid checkpoint"
        page.reload(timeout=90000)
        page.wait_for_selector('#status',state='hidden',timeout=90000)
        page.wait_for_timeout(2200)
        before_resume=sample()
        page.touchscreen.tap(193,48)
        page.wait_for_timeout(3000)
        assert sample()['frames']-before_resume['frames']>4, "Recovered game did not resume"
        page.screenshot(path="build/raid-recovered.png",scale="css")
        assert not errors, errors[:5]
        print("Reloaded checkpoint",updated,"bytes")
    browser.close()
