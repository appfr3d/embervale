"""Measure the browser's outgoing PCM while the 36-archer fixture runs."""
from pathlib import Path
import sys
from playwright.sync_api import sync_playwright
from browser_save import seed_save

url = sys.argv[1] if len(sys.argv)>1 else 'http://127.0.0.1:3808/'
with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path='/usr/bin/chromium',
        args=['--enable-unsafe-swiftshader','--use-angle=swiftshader'])
    page = browser.new_page(viewport={'width':844,'height':390},has_touch=True,is_mobile=True)
    errors = []
    page.on("pageerror",lambda e:errors.append(str(e)))
    page.on("console",lambda e:errors.append(e.text) if e.type=="error" else None)
    seed_save(page,url,Path('build/raid.save').read_bytes())
    page.add_init_script("""{
        window.peak=0;
        const connect=AudioNode.prototype.connect;
        AudioNode.prototype.connect=function(node,...rest){
            if(node===this.context.destination){
                const meter=this.context.createAnalyser();
                meter.fftSize=8192;
                connect.call(this,meter);
                const data=new Float32Array(meter.fftSize);
                setInterval(()=>{
                    meter.getFloatTimeDomainData(data);
                    for(const n of data) window.peak=Math.max(window.peak,Math.abs(n));
                },40);
            }
            return connect.call(this,node,...rest);
        };
    }""")
    page.goto(url,timeout=90000)
    page.wait_for_selector("#status",state="hidden",timeout=90000)
    page.wait_for_timeout(1900)

    def tap(x,y):
        page.touchscreen.tap(x,y)
        page.wait_for_timeout(600)

    def measure():
        page.wait_for_timeout(1000)
        page.evaluate("window.peak=0")
        page.wait_for_timeout(5000)
        return page.evaluate("window.peak")

    tap(590,140)
    live = measure()
    tap(28,32)
    tap(300,230)
    tap(311,308)
    tap(530,308)
    tap(410,135)
    muted = measure()
    print("Raid peak",live,"muted",muted,"errors",errors[:3])
    browser.close()
    assert not errors and .002 < live < .99 and muted == 0
