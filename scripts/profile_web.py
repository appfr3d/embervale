"""Compare WebGL drawing buffer and frame costs on the same simulated phone."""
from playwright.sync_api import sync_playwright
import sys
with sync_playwright() as pw:
    browser=pw.chromium.launch(executable_path="/usr/bin/chromium",args=['--enable-unsafe-swiftshader','--use-angle=swiftshader'])
    page=browser.new_page(viewport={"width":844,"height":390}, is_mobile=True,has_touch=True,device_scale_factor=3)
    errors=[]
    page.on("pageerror",lambda error:errors.append(str(error)))
    page.on("console",lambda msg:errors.append(msg.text) if msg.type=='error' else None)
    page.goto(sys.argv[1] if len(sys.argv)>1 else "http://127.0.0.1:3000")
    page.wait_for_selector("#status",state="hidden",timeout=60000)
    page.wait_for_timeout(2400)
    print("canvas",page.locator("canvas").evaluate("c=>[c.width,c.height,c.clientWidth,c.clientHeight]"),flush=True)
    page.touchscreen.tap(670,195)
    page.wait_for_timeout(600)
    page.touchscreen.tap(520,333)
    page.wait_for_timeout(1800)
    page.screenshot(path="build/profile.png",scale="css")
    print(page.evaluate("""async()=>{
        let start=performance.now(),count=0;
        const frames=[];
        let last=start;
        while(performance.now()-start<7000){
          await new Promise(requestAnimationFrame);
          let now=performance.now();frames.push(now-last);last=now;count++;
        }
        frames.sort((a,b)=>a-b);
        return {raf_hz: count*1000/(last-start),median_ms: frames[Math.floor(count/2)], p95_ms: frames[Math.floor(count*.95)]}
    }"""))
    print(errors[:5])
    assert not errors
    browser.close()
