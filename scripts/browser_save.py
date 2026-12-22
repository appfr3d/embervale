"""Load a native simulation fixture into a disposable Playwright browser profile."""
import base64


def seed_save(page, url, fixture, filename="auto"):
    # Initialize the web exporter’s IDBFS mount before loading Godot.
    page.route("**/seed.html",lambda route:route.fulfill(content_type="text/html",body="<title>Fixture</title>"))
    page.goto(url+"seed.html")
    page.evaluate("""([payload,filename])=>new Promise((resolve,reject)=>{
        const r=indexedDB.open('/userfs',21);
        r.onupgradeneeded=()=>r.result.createObjectStore("FILE_DATA").createIndex("timestamp","timestamp");
        r.onerror=()=>reject(r.error);
        r.onsuccess=()=>{
            const tx=r.result.transaction("FILE_DATA","readwrite");
            const root="/userfs/godot/app_userdata/Embervale";
            const store=tx.objectStore("FILE_DATA");
            for(const dir of ["/userfs/godot","/userfs/godot/app_userdata",root]) store.put({timestamp:new Date(),mode:16895},dir);
            store.put({timestamp:new Date(),mode:33206,
                contents:Uint8Array.from(atob(payload),c=>c.charCodeAt(0))},root+"/"+filename);
            tx.oncomplete=()=>{r.result.close();resolve()};
            tx.onabort=()=>reject(tx.error);
        };
    })""",[base64.b64encode(fixture).decode(),filename])
