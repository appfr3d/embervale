"""Drive the exported host with a controlled clock and in-memory guest channels."""
import sys
from pathlib import Path
from playwright.sync_api import sync_playwright

with sync_playwright() as pw:
    browser=pw.chromium.launch(executable_path="/usr/bin/chromium")
    page=browser.new_page()
    page.goto(sys.argv[1]+"rooms.js")
    page.set_content('<canvas id="canvas"></canvas>'+Path("web/rooms.html").read_text().split("<script")[0])
    page.add_script_tag(path="scripts/room_loopback.js")
    page.evaluate("""() => {
      window.peerjs={util:{defaultConfig:{iceServers:[]}}};
      window.Peer=class extends Peer { constructor(id){super(id);window.host=this} };
    }""")
    page.add_script_tag(url=sys.argv[1]+"rooms.js")
    page.evaluate('EmberRooms.open(JSON.stringify({realm:0,map:2,size:60,difficulty:2,seed:117}))')
    page.fill("#commander","Oak")
    page.fill("#roomName","test")
    page.click("#submitRoom")
    page.wait_for_selector("#waiting")
    page.evaluate("""async () => {
      function check(ok,why){if(!ok)throw Error(why)}
      function connect(){
        const c=new Events();
        c.open=true;
        c.close=()=>{c.open=false;c.emit("close")};
        c.send=p=>c[p.type]=p;
        host.emit("connection",c);
        c.emit("open");
        return c;
      }
      const first=connect(), protocol=first.hello.protocol;
      await first.handlers.data({type:"join",name:"Ash",realm:0,protocol});
      document.querySelector("#launch").click();
      const encoder=new TextEncoder();
      async function attempt(version=protocol,token=first.start.key){
        const c=connect();
        const material=await crypto.subtle.importKey("raw",encoder.encode(token),"PBKDF2",false,["deriveKey"]);
        const key=await crypto.subtle.deriveKey({name:"PBKDF2",salt:encoder.encode("Embervale seat"),
          iterations:210000,hash:"SHA-256"},material,{name:"HMAC",hash:"SHA-256",length:256},false,["sign"]);
        const mac=await crypto.subtle.sign("HMAC",key,encoder.encode(c.hello.nonce));
        const proof=Array.from(new Uint8Array(mac),v=>v.toString(16).padStart(2,"0")).join("");
        await c.handlers.data({type:"return",seat:1,proof,protocol:version});
        return c;
      }
      check((await attempt("old")).reject.text.includes("version"),"wrong build");
      check((await attempt()).reject.text.includes("still connected"),"second occupant");
      const order={type:"order",sequence:1,packet:["move",[],1,1,"",0]};
      first.emit("data",order);
      first.close();
      check((await attempt(protocol,"invalid")).reject,"invalid credential");
      const returned=await attempt();
      check(returned.resume.seat===1 && returned.resume.sequence===1,"seat and last receipt");
      returned.emit("data",order);
      first.emit("data",{...order,sequence:2});
      returned.emit("data",{...order,sequence:2});
      const turn=t=>JSON.parse(EmberRooms.turn(t,0));
      const accepted=turn(0);
      check(accepted.length===2 && accepted.every(([seat])=>seat===1),"duplicate or stale command");
      returned.close();
      for(let t=2;t<598;t+=2)check(!turn(t).length,"early forfeit");
      check(document.querySelector("#recovery").textContent.includes("1s"),"countdown");
      check(turn(598)[0][1][0]==="resign" && !turn(600).length,"single forfeit");
      check((await attempt()).reject,"expired seat");
    }""")
    browser.close()
print("PASS seat authorization, sequencing and expiry")
