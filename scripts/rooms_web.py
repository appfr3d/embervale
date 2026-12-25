"""Exercise the real release, encrypted PeerJS connections and the local Godot simulation."""
import secrets, sys, os
from playwright.sync_api import sync_playwright

url=sys.argv[1] if len(sys.argv)>1 else "http://127.0.0.1:3000/"
room="Briar "+secrets.token_hex(5)
password=secrets.token_hex(12)
errors=[]
three="three" in sys.argv[2:]
local="local" in sys.argv[2:]
def choose(page,field,target):
    for _ in range(5):
        if page.input_value(field)==target:
            return
        page.tap(field+"Choice")
    assert page.input_value(field)==target

def player(key,link):
    page=context.new_page() if local else b.new_page(**mobile)
    if local:
        page.route("**/peerjs.min.js",lambda r:r.fulfill(
            body="window.peerjs={util:{defaultConfig:{iceServers:[]}}};"+open("scripts/room_loopback.js").read(),
            content_type="application/javascript"))
    if os.getenv("ROOM_TEST_TURN"):
        # Supply only ICE routing to the real browser peer connections. This
        # makes CI possible when the test browser forbids direct UDP.
        import json
        ice=json.loads(os.environ["ROOM_TEST_TURN"])
        page.add_init_script("""window.RTCPeerConnection=class extends RTCPeerConnection {
          constructor(config){super({...config,iceTransportPolicy:'relay',iceServers:[%s]})}
        }""" % json.dumps(ice))
    page.on("console",lambda e:errors.append((key,e.text[:180])) if e.type=="error" else None)
    page.on("pageerror",lambda e:errors.append((key,str(e)[:180])))
    page.set_default_timeout(26000)
    page.goto(link,timeout=70000)
    page.wait_for_selector("#status",state="hidden",timeout=80000)
    page.wait_for_timeout(1600)
    # Observe frames at the language bridge without changing their content.
    page.evaluate("""() => {
        const bridge=window.EmberRooms;
        window.observed={hashes:{},builds:[],demolished:[],closed:false,finished:false,exits:[]};
        function record(tick,moves,hash){
            observed.tick=tick;
            if(hash)observed.hashes[tick]=hash;
            for (const [seat,command] of moves){
                if(command[0]==='wall')observed.wall=[seat,command];
                if(command[0]==='hold')observed.hold=(observed.hold||[]).concat(seat);
                if(command[0]==='build')observed.builds.push(seat);
                if(command[0]==='demolish')observed.demolished.push(seat);
                if(command[0]==='resign')observed.exits.push(seat);
            }
        }
        const turn=bridge.turn, take=bridge.takeFrames, stop=bridge.stop, finished=bridge.finished;
        bridge.finished=()=>{observed.finished=true;finished()};
        bridge.turn=(tick,hash)=>{const text=turn(tick,hash);record(tick,JSON.parse(text),hash);return text};
        bridge.takeFrames=()=>{const text=take();for(const frame of JSON.parse(text))record(...frame);return text};
        bridge.stop=()=>{observed.closed=true;stop()};
    }""")
    return page

def shot(page,name):
    if "recover" in sys.argv and name not in ["returned","endHost","endGuest"]: return
    page.wait_for_timeout(600)
    page.screenshot(path="build/room-"+name+".png",scale="css")
    print(name,page.locator("#roomStatus").inner_text() if page.locator("#rooms").is_visible() else "in game",errors[:2],flush=True)

def five(host):
    # Preload the other four instances before opening the transient room.
    pages=[host]+[player(name,url) for name in ("Fir","Elm","Pine","Ash")]
    for i,p in enumerate(pages):
        p.touchscreen.tap(508,250)
        if i: p.tap("#joinRoom")
        p.fill("#commander",["Alder","Fir","Elm","Pine","Ash"][i])
        p.fill("#roomName",room)
        choose(p,"#realm","1")
        if not i:
            choose(p,"#humans","5")
            assert p.is_disabled("#botsChoice") and p.input_value("#extent")=="80"
            p.fill("#seed","117")
            shot(p,"five-options")
        p.tap("#submitRoom")
        p.wait_for_selector("#waiting")
        print("Joined",i+1,flush=True)
    host.wait_for_selector("#launch:enabled")
    for p in pages:
        p.wait_for_function("document.querySelector('#seats').textContent.split('Rowan Kin').length===6")
    shot(host,"five-seats")
    host.tap("#launch")
    for p in pages:
        p.wait_for_selector("#rooms",state="hidden")
        p.wait_for_function("Object.keys(observed.hashes).length>=2",timeout=110000)
    observations=[p.evaluate("window.observed") for p in pages]
    print(observations,flush=True)
    assert all(not obs["closed"] and obs["hashes"]["160"]==observations[0]["hashes"]["160"] for obs in observations)
    assert all(obs["hashes"]["0"]==observations[0]["hashes"]["0"] for obs in observations)
    for i,p in enumerate(pages): shot(p,"duplicate"+str(i))
    pages[-1].touchscreen.tap(797,28)
    shot(pages[-1],"five-live")
    assert not errors,errors[:4]

with sync_playwright() as pw:
    b=pw.chromium.launch(executable_path="/usr/bin/chromium",args=["--enable-unsafe-swiftshader","--use-angle=swiftshader","--disable-renderer-backgrounding","--disable-background-timer-throttling"])
    mobile=dict(viewport={"width":844,"height":390},has_touch=True,is_mobile=True)
    if local: context=b.new_context(**mobile)
    h=player("host",url)
    if "five" in sys.argv[2:]:
        five(h)
        b.close()
        sys.exit(0)
    g=None
    try:
        shot(h,"menu")
        h.touchscreen.tap(508,250)
        shot(h,"host")
        h.fill("#commander","Alder")
        h.fill("#roomName",room)
        if three:
            choose(h,"#humans","3")
            assert not h.is_disabled("#botsChoice")
        else:
            h.fill("#roomKey",password)
            choose(h,"#bots","1")
        if "crown" in sys.argv[2:]: choose(h,"#victory","crown")
        choose(h,"#mapType","2")
        h.fill("#seed","117")
        h.tap("#submitRoom")
        h.wait_for_selector("#waiting")
        assert h.is_disabled("#launch")
        if "crown" in sys.argv[2:]: assert "Crown" in h.inner_text("#rules")
        shot(h,"waiting")
        g=player("guest",url+"#room="+room.replace(" ","%20"))
        shot(g,"invite")
        assert g.input_value("#roomName")==room
        g.fill("#commander","Birch")
        if not three:
            g.fill("#roomKey","wrong")
            g.tap("#submitRoom")
            g.wait_for_function("document.querySelector('#roomStatus').textContent.includes('Incorrect')")
            assert h.is_disabled("#launch")
            shot(g,"wrong")
            g.fill("#roomKey",password)
        g.tap("#submitRoom")
        g.wait_for_selector("#waiting")
        if three:
            assert h.is_disabled("#launch")
            t=player("third",url)
            t.touchscreen.tap(508,250)
            t.tap("#joinRoom")
            t.fill("#commander","Cedar")
            t.fill("#roomName",room.lower())
            t.tap("#submitRoom")
            t.wait_for_selector("#waiting")
            shot(t,"third")
        shot(h,"full")
        shot(g,"joined")
        h.tap("#launch")
        g.wait_for_selector("#rooms",state="hidden")
        h.wait_for_timeout(1200)
        shot(h,"realm0")
        shot(g,"realm1")
        if "wall" in sys.argv[2:]:
            for x,y in [(440,350),(600,95),(240,210),(317,225),(370,254),(343,269),(370,284)]:
                g.touchscreen.tap(x,y)
                g.wait_for_timeout(600)
            shot(g,"wall")
            g.touchscreen.tap(540,350)
            for page in (h,g):
                page.wait_for_function("observed.wall && observed.tick>=480 && Object.keys(observed.hashes).length>=3",timeout=120000)
            shot(g,"wall-built")
            first,second=[p.evaluate("observed") for p in (h,g)]
            seat,packet=first["wall"]
            assert seat==1 and len(packet[5])==3 and first["wall"]==second["wall"]
            assert not first["closed"] and not second["closed"] and not errors,errors[:4]
            assert all(first["hashes"][k]==v for k,v in second["hashes"].items())
            print("Synchronized guest wall",packet,flush=True)
            sys.exit(0)
        for p in (h,g):
            p.keyboard.press("f")
            p.wait_for_timeout(400)
            p.touchscreen.tap(317,254)
            p.wait_for_timeout(550)
            shot(p,"plan"+str(p==g))
            p.touchscreen.tap(692,350)
            p.wait_for_timeout(900)
        if "recover" in sys.argv:
            h.wait_for_function("observed.builds.length>=2 && observed.tick>=220",timeout=150000)
        else: h.wait_for_timeout(12500)
        shot(h,"later0")
        shot(g,"later1")
        if "recover" in sys.argv[2:]:
            assert sorted(h.evaluate("observed.builds"))==[0,1]
            client=g.context.new_cdp_session(g)
            print("before freeze",h.evaluate("observed"))
            if local: g.evaluate("window.suspended=true")
            client.send("Page.setWebLifecycleState",{"state":"frozen"})
            try:
                h.wait_for_selector("#recovery",timeout=90000)
            finally:
                client.send("Page.setWebLifecycleState",{"state":"active"})
                if local: g.evaluate("window.suspended=false")
            h.wait_for_selector("#recovery",state="hidden",timeout=60000)
            tick=h.evaluate("observed.tick")
            print("refresh at",tick)
            g.reload()
            g.wait_for_selector("#resumeSeat",timeout=80000)
            g.wait_for_timeout(1800)
            g.tap("#resumeSeat")
            g.wait_for_selector("#rooms",state="hidden")
            g.wait_for_selector("#recovery",state="hidden",timeout=90000)
            g.evaluate("""() => {
              const progress=EmberRooms.progress;
              EmberRooms.progress=t=>{window.clock=t;progress(t)};
              EmberRooms.post(JSON.stringify(["hold",[],-1,-1,"",0]));
            }""")
            g.wait_for_function(f"window.clock>{tick+10}",timeout=120000)
            h.wait_for_function("observed.hold")
            assert h.evaluate("observed.hold")==[1]
            shot(g,"returned")
            assert sorted(h.evaluate("observed.builds"))==[0,1]
            assert not h.evaluate("observed.exits")
            assert not errors,errors[:4]
            print("PASS background, refresh and replay",flush=True)
            sys.exit(0)
        if "demolish" in sys.argv[2:]:
            for x,y,label in [(317,242,"farm"),(780,349,"remove"),(510,265,"cleared")]:
                h.touchscreen.tap(x,y)
                h.wait_for_timeout(900)
                shot(h,label)
            g.wait_for_function("observed.demolished.length>0")
            g.wait_for_timeout(10500)
        first,second=[p.evaluate("window.observed") for p in (h,g)]
        print(first,second,flush=True)
        assert not first["closed"] and not second["closed"]
        assert sorted(first["builds"])==sorted(second["builds"])==[0,1]
        if "demolish" in sys.argv[2:]:
            assert first["demolished"]==second["demolished"]==[0]
            assert len(second["hashes"])>=3
        assert len(second["hashes"])>=2
        assert all(first["hashes"][k]==v for k,v in second["hashes"].items())
        if three:
            shot(t,"third-battle")
            third=t.evaluate("window.observed")
            assert not third["closed"] and sorted(third["builds"])==[0,1]
            assert len(third["hashes"])>=2
            # Use the confirmed exit button for one guest and simulate a
            # lost connection for the other. Wait through WebRTC recovery.
            t.touchscreen.tap(31,32)
            t.wait_for_timeout(900)
            t.touchscreen.tap(523,313)
            t.wait_for_timeout(800)
            t.touchscreen.tap(523,313)
            t.wait_for_function("observed.closed")
            h.wait_for_function("observed.exits.includes(2)",timeout=95000)
            t.close()
            g.close()
            g=None
            h.wait_for_function("observed.finished",timeout=95000)
            assert sorted(h.evaluate("observed.exits"))==[1,2]
            shot(h,"victory")
        assert not errors,errors[:4]
    finally:
        if g: shot(g,"endGuest")
        shot(h,"endHost")
        b.close()
