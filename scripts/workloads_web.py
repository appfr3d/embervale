"""Profile the first 100 ticks after loading each synthetic save in Chromium."""
from pathlib import Path
from statistics import mean
import json
import sys
from playwright.sync_api import sync_playwright
from browser_save import seed_save

url = sys.argv[1] if len(sys.argv)>1 else "http://127.0.0.1:3000/"
modes = sys.argv[2:] or ["full", "reduced", "battery"]
probe = """
let active=false, frames=[], last=-1;
function frame(t){ last=t; requestAnimationFrame(frame) }
requestAnimationFrame(frame);
for (const key of ["drawArrays","drawElements","drawArraysInstanced","drawElementsInstanced"]){
  const gl=WebGL2RenderingContext.prototype, draw=gl[key];
  gl[key]=function(...args){
    if(active && frames.at(-1)!==last) frames.push(last);
    return draw.apply(this,args);
  };
}
window.EmberProfiler={
  begin(reduced,battery){ active=true; this.mode=battery?"battery":reduced?"reduced":"full" },
  end(){ active=false },
  finish(data){ window.result={...JSON.parse(data),mode:this.mode,frames,heap:performance.memory.usedJSHeapSize} }
};
"""

def run(browser, name, mode):
    page = browser.new_page(viewport={"width":844,"height":390}, has_touch=True, is_mobile=True)
    errors = []
    page.on("pageerror", lambda e: errors.append(str(e)))
    page.on("console", lambda e: errors.append(e.text) if e.type=="error" else None)
    seed_save(page, url, Path(f"build/{name}.save").read_bytes())
    page.add_init_script(probe)

    def start():
        page.goto(url, timeout=90000)
        page.wait_for_selector("#status", state="hidden", timeout=90000)
        page.wait_for_timeout(2200)

    def tap(x,y):
        page.touchscreen.tap(x,y)
        page.wait_for_timeout(800)

    start()
    if mode != "full":
        tap(510,304)
        tap(675,128 if mode=="reduced" else 185)
        page.wait_for_timeout(2300)
        start()
    tap(590,140)
    page.wait_for_function("window.result", timeout=120000)
    data = page.evaluate("result")
    data["memory"] = page.context.new_cdp_session(page).send("Runtime.getHeapUsage")
    page.screenshot(path=f"build/profile-{name}-{mode}.png")
    page.close()
    assert not errors, errors
    assert data["mode"]==mode, data["mode"]
    assert data["extent"]==(100 if name=="large" else 60)
    if name=="archers": assert data["warnings"]>0
    times = data["frames"]
    intervals = sorted(b-a for a,b in zip(times,times[1:]))
    assert intervals and len(data["steps"])==100 and data["paths"]>0, data
    print(name,mode,"frame mean/p95 ms %.1f/%.1f Hz %.1f tick mean/p95 ms %.2f/%.2f routes %d/100 %.2f ms heap %.1f MiB warning %d"%(
        mean(intervals),intervals[int(.95*len(intervals))],1e8/data["elapsed"],
        mean(data["steps"])/1000,sorted(data["steps"])[94]/1000,data["paths"],
        data["route_us"]/1000,data["heap"]/1048576,data["warnings"]),flush=True)
    Path(f"build/profile-{name}-{mode}.json").write_text(json.dumps(data))
    return data["state"],data["warnings"]

with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path="/usr/bin/chromium",args=[
        "--enable-unsafe-swiftshader","--use-angle=swiftshader","--enable-precise-memory-info"])
    print(browser.version,flush=True)
    for name in ["raid","archers","200","500","1000","large"]:
        states = [run(browser,name,mode) for mode in modes]
        assert len(set(states))==1, (name,states)
    browser.close()
