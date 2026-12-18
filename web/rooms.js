// PeerJS handles signalling. The host alone assigns seats and orders commands.
// No passwords, join proofs or room names are sent to the signalling server.
(() => {
  "use strict";
  const protocol="EV-BUILD";
  const byId=id=>document.getElementById(id);
  const dialog=byId("rooms"), form=byId("lobbyForm"), title=byId("roomTitle");
  const note=byId("roomStatus"), start=byId("launch"), copy=byId("copyRoom");
  const roomField=byId("roomName"), pass=byId("roomKey"), player=byId("commander");
  const num=id=>Number(byId(id).value);
  const realms=["Slate Concord","Rowan Kin","Saffron Host"];
  const colors=["Blue","Red","Violet","Green","Gold"];
  const livery=["#5db5ff","#ff6156","#d697ff","#60e392","#ffce4d"];
  const maps=["River Valley","Mirror Lakes","Wildwood","Frontier"];
  const levels=["Relaxed","Easy","Normal","Hard","Expert"];
  const clean=x=>typeof x==="string"?x.trim().replace(/[\u0000-\u001f\u007f-\u009f\u202a-\u202e\u2066-\u2069]/g,"").replace(/\s+/g," "):"";
  const normalized=x=>clean(x).normalize("NFKC").toLowerCase();
  const encoder=new TextEncoder();
  const hex=b=>Array.from(new Uint8Array(b),x=>x.toString(16).padStart(2,"0")).join("");
  const digest=async x=>hex(await crypto.subtle.digest("SHA-256",encoder.encode(x)));
  const random=()=>hex(crypto.getRandomValues(new Uint8Array(16)));
  async function derive(password,salt) {
    const material=await crypto.subtle.importKey("raw",encoder.encode(password),"PBKDF2",false,["deriveKey"]);
    return crypto.subtle.deriveKey({name:"PBKDF2",salt:encoder.encode(salt),iterations:210000,hash:"SHA-256"},
      material,{name:"HMAC",hash:"SHA-256",length:256},false,["sign"]);
  }
  const proof=async (key,nonce)=>hex(await crypto.subtle.sign("HMAC",key,encoder.encode(nonce)));
  const validName=x=>typeof x==="string" && x.length>0 && x.length<=18 && clean(x)===x;
  function validConfig(c) {
    return c && typeof c.crown==="boolean" && [2,3,4,5].includes(c.humans) && [0,1,2,3].includes(c.bots) && c.humans+c.bots<=5 &&
      (c.humans+c.bots<=3||c.size>=80) && Array.isArray(c.realms) && c.realms.length===c.humans+c.bots &&
      c.realms.every(id=>[0,1,2].includes(id)) && c.realms[0]===c.realm &&
      [60,80,100].includes(c.size) && [0,1,2,3].includes(c.map) && [0,1,2].includes(c.realm) &&
      Number.isInteger(c.seed) && c.seed>0 && c.seed<100000 && [0,1,2,3,4].includes(c.difficulty) &&
      typeof c.room==="string" && clean(c.room)===c.room && c.room.length<=32 && typeof c.locked==="boolean" &&
      Array.isArray(c.names) && c.names.length===c.humans && c.names.every(n=>!n||validName(n));
  }
  let hosting=true, peer=null, channel=null, connections=new Map(), config=null, message="", challengeKey, salt;
  let running=false, done=false, ready="", incoming=[], commands=[], timer, last=0, seat=0, generation=0;
  let nextFrame=0;
  const invite=()=>new URLSearchParams(location.hash.slice(1)).get("room");
  function inviteURL(){
    return location.origin+location.pathname+"#room="+encodeURIComponent(config.room);
  }
  function mode(host){
    hosting=host;
    byId("hostFields").hidden=!host;
    byId("seed").disabled=!host;
    byId("createRoom").setAttribute("aria-pressed",host);
    byId("joinRoom").setAttribute("aria-pressed",!host);
    byId("submitRoom").textContent=host?"Create room":"Join room";
    note.textContent=host?"Leave the password blank for an open room.":"Enter the host’s room name or paste an invitation link.";
    if(!host && !roomField.value) roomField.focus();
  }
  function goodbye(){
    if(!done&&!hosting&&channel?.open){
      try{channel.send({type:"leave"})}catch{}
    }
  }
  window.addEventListener("pagehide",goodbye);
  function stop(){
    goodbye();
    ++generation;
    clearTimeout(timer);
    running=false;done=false;ready="";nextFrame=0;
    commands=[];incoming=[];challengeKey=null;pass.value="";
    const old=peer;
    peer=channel=config=null;connections.clear();
    if(old) old.destroy();
  }
  function reset(msg=""){
    stop();
    form.hidden=false;byId("waiting").hidden=true;start.hidden=copy.hidden=true;byId("submitRoom").hidden=false;
    byId("submitRoom").disabled=false;
    byId("roomBack").textContent="Back";
    title.textContent="Multiplayer";
    mode(hosting);
    if(msg) note.textContent=msg;
  }
  function error(msg){
    if(done)return;
    if(running){stop();message=msg}
    else reset(msg);
  }
  function open(str){
    const prefs=JSON.parse(str);
    byId("realm").value=prefs.realm;
    byId("mapType").value=prefs.map;
    byId("extent").value=prefs.size;
    limits();
    byId("difficulty").value=prefs.difficulty;
    byId("seed").value=prefs.seed;
    if(invite()){
      hosting=false;roomField.value=clean(invite()).slice(0,32);
      history.replaceState(null,"",location.pathname+location.search);
    }
    dialog.showModal();reset();
  }
  function close(){
    if(running)return;
    stop();dialog.close();byId("canvas").focus();
  }
  function roster(){
    form.hidden=true;byId("waiting").hidden=false;byId("submitRoom").hidden=true;
    title.textContent=config.room;
    byId("roomBack").textContent=hosting?"Close room":"Leave";
    byId("rules").textContent=[config.locked?"Locked":"Open",config.crown?"Crown":"Conquest",maps[config.map],config.size+" × "+config.size,"Seed "+config.seed].join("  •  ");
    const list=byId("seats");list.replaceChildren();
    for(let i=0;i<config.humans+config.bots;i++){
      const row=document.createElement("li"),flag=document.createElement("b"),tag=document.createElement("span");
      const id=config.realms[i];
      flag.textContent=["●","■","▲","◆","✚"][i]+" "+colors[i]+" · "+(i<config.humans&&!config.names[i]?"Open":realms[id]);
      flag.style.color=livery[i];
      tag.textContent=i>=config.humans?"NPC · "+levels[config.difficulty]:
        (config.names[i]||"Waiting…")+(i===seat?" (you)":"")+(i===0?" · Host":"");
      row.append(flag,tag);list.append(row);
    }
    start.hidden=copy.hidden=!hosting;
    start.disabled=config.names.some(n=>!n);
    note.textContent=hosting?(start.disabled?"Invite friends by link or room name.":"Everyone is here. Start when ready."):"Waiting for the host to start.";
  }
  function announce(){
    roster();
    for(const [c,idx] of connections)c.send({type:"roster",config,seat:idx});
  }
  function begin(){
    running=true;last=Date.now();nextFrame=0;
    ready=JSON.stringify({config,seat});
    dialog.close();byId("canvas").focus();
  }
  function reject(c,text){
    if(c.open)c.send({type:"reject",text});
    setTimeout(()=>c.close(),400);
  }
  // A tab can disappear without a final WebRTC close event. Remove its
  // binding once, whether it quit, timed out or signalled transport loss.
  function departed(c){
    const idx=connections.get(c);
    if(!idx||done)return;
    connections.delete(c);
    if(running)commands.push([idx,["resign",[],-1,-1,"",0]]);
    else{config.names[idx]="";announce()}
  }
  function accept(c,epoch){
    if(!hosting||epoch!==generation||running||peer.connections && Object.keys(peer.connections).length>16){c.close();return}
    let nonce=random(),used=false,deadline=setTimeout(()=>c.close(),18000);
    c.on("open",()=>c.send({type:"hello",protocol,nonce,salt}));
    c.on("data",async data=>{
      if(epoch!==generation||!data||typeof data!=="object")return;
      if(data.type==="leave"){departed(c);c.close();return}
      if(running){
        const idx=connections.get(c);
        if(idx && data.type==="ack"){c.silentFrames=0;return}
        if(idx && !done && data.type==="order" && commands.length<72 && validOrder(data.packet)){
          if(commands.filter(row=>row[0]===idx).length<24)commands.push([idx,data.packet]);
        }
        return;
      }
      if(used||data.type!=="join")return;
      used=true;
      if(data.protocol!==protocol)return reject(c,"Different game version. Both players should reload.");
      if(!validName(data.name)||![0,1,2].includes(data.realm))return reject(c,"Choose a player name.");
      if(challengeKey && data.proof!==await proof(challengeKey,nonce))return reject(c,"Incorrect room password.");
      if(epoch!==generation||!c.open)return;
      if(running)return reject(c,"Already in play.");
      const idx=config.names.indexOf("");
      if(idx<1)return reject(c,"Room full.");
      if(config.names.some(n=>normalized(n)===normalized(data.name)))return reject(c,"Player name taken.");
      clearTimeout(deadline);
      connections.set(c,idx);config.realms[idx]=data.realm;config.names[idx]=data.name;
      announce();
    });
    c.on("close",()=>{
      clearTimeout(deadline);
      if(epoch===generation)departed(c);
    });
    c.on("error",()=>c.close());
  }
  function join(id,secret,epoch){
    channel=peer.connect(id,{reliable:true,serialization:"json"});
    const c=channel;
    c.on("data",async data=>{
      if(epoch!==generation||!data||typeof data!=="object"||done)return;
      if(running){
        if(data.type==="frame"){
          if(!Number.isSafeInteger(data.hash)||data.tick!==nextFrame || incoming.length>=300 || !Array.isArray(data.moves) || data.moves.length>80 ||
            !data.moves.every(row=>Array.isArray(row)&&Number.isInteger(row[0])&&row[0]>=0&&row[0]<config.humans&&validOrder(row[1]))){
            error("Match stopped • lost synchronization");return;
          }
          if(data.tick%20===0 && c.open)c.send({type:"ack"});
          last=Date.now();nextFrame+=2;
          incoming.push([data.tick,data.moves,data.hash]);
        }
        return;
      }
      if(data.type==="hello" && typeof data.nonce==="string" && data.nonce.length===32){
        if(data.protocol!==protocol)return error("Different game version. Both players should reload.");
        if(data.salt && !secret)return error("This room is locked. Enter its password.");
        const response=data.salt?await proof(await derive(secret,data.salt),data.nonce):"";
        secret="";
        if(epoch===generation&&c.open)c.send({type:"join",protocol,proof:response,name:clean(player.value),realm:num("realm")});
      }else if(data.type==="reject")error(String(data.text).slice(0,80));
      else if(data.type==="roster" && validConfig(data.config) && Number.isInteger(data.seat) && data.seat>0 && data.seat<data.config.humans && data.config.names[data.seat]===clean(player.value)){
        clearTimeout(timer);config=data.config;seat=data.seat;roster();
      }else if(data.type==="start" && config && config.names.every(validName))begin();
    });
    c.on("close",()=>{if(epoch===generation)error("The host closed the room.")});
    c.on("error",()=>{if(epoch===generation)error("Could not reach the host.")});
  }
  function validOrder(p){
    return Array.isArray(p)&&p.length===6&&typeof p[0]==="string"&&p[0].length<=12&&Array.isArray(p[1])&&
      p[1].length<=256&&p[1].every(Number.isSafeInteger)&&Number.isInteger(p[2])&&Number.isInteger(p[3])&&
      typeof p[4]==="string"&&p[4].length<=18&&(Number.isInteger(p[5])||Array.isArray(p[5])&&p[5].length===2&&p[5].every(Number.isInteger));
  }
  const problems={"unavailable-id":"That room name is in use.","peer-unavailable":"Room not found. Check the name and try again.",
    "browser-incompatible":"This browser does not support WebRTC.","network":"Network unavailable. Try again."};
  form.addEventListener("submit",async e=>{
    e.preventDefault();
    if(peer||byId("submitRoom").disabled)return;
    const name=clean(player.value);
    let room=clean(roomField.value);
    if(room.includes("#room="))room=clean(new URLSearchParams(room.split("#")[1]).get("room"));
    if(!validName(name)||!room||room.length>32){note.textContent="Enter your name and a room name (up to 32 characters).";return}
    const host=hosting,epoch=++generation;
    const secret=pass.value;
    byId("submitRoom").disabled=true;
    note.textContent=host?"Opening room…":"Connecting to host…";
    timer=setTimeout(()=>error("Connection timed out. Check your network or try another Wi-Fi."),21000);
    try{
      const id="embervale-"+(await digest(normalized(room))).slice(0,40);
      if(epoch!==generation)return;
      if(host){
        seat=0;salt=secret?random():"";
        const key=secret?await derive(secret,salt):null;
        if(epoch!==generation)return;
        challengeKey=key;
        const seed=num("seed");
        config={room,seed,crown:byId("victory").value==="crown",realm:num("realm"),humans:num("humans"),bots:num("bots"),size:num("extent"),
          map:num("mapType")===4?seed%4:num("mapType"),difficulty:num("difficulty"),locked:!!secret,
          realms:Array.from({length:num("humans")+num("bots")},(_,i)=>(num("realm")+i)%3),
          names:[name,...Array(num("humans")-1).fill("")]};
        if(!validConfig(config))return error("Choose a seed from 1 to 99999.");
      }
      pass.value="";
      const defaults=peerjs.util.defaultConfig;
      const iceServers=defaults.iceServers.map(service=>{
        if(!Array.isArray(service.urls)||!service.username)return service;
        const tcp=service.urls.filter(u=>u.startsWith("turn:")&&!u.includes("?")).map(u=>u+"?transport=tcp");
        return {...service,urls:[...service.urls,...tcp]};
      });
      peer=new Peer(host?id:"guest-"+random(),{debug:0,config:{...defaults,iceServers}});
      peer.on("open",()=>{
        if(epoch!==generation)return;
        if(host){clearTimeout(timer);announce()}
        else join(id,secret,epoch);
      });
      peer.on("connection",c=>accept(c,epoch));
      peer.on("error",err=>{
        if(epoch!==generation||running||host&&err.type==="webrtc")return;
        error(problems[err.type]||"Could not open the room. Please try again.");
      });
      peer.on("disconnected",()=>{if(epoch===generation&&!running)error("Room service disconnected. Try again.")});
    }catch{if(epoch===generation)error("Use HTTPS and a WebRTC-enabled browser.")}
  });
  function limits(){
    const max=5-num("humans");
    const bots=byId("bots");
    if(num("bots")>max)bots.value=String(max);
    for(const opt of bots.options)opt.disabled=Number(opt.value)>max;
    bots.disabled=!max;
    byId("difficulty").disabled=!num("bots");
    const large=num("humans")+num("bots")>3;
    if(large&&num("extent")===60)byId("extent").value="80";
    byId("extent").options[0].disabled=large;
  }
  byId("hostFields").addEventListener("change",limits);
  byId("roll").onclick=()=>byId("seed").value=1+Math.floor(Math.random()*99999);
  byId("createRoom").onclick=()=>{hosting=true;reset()};
  byId("joinRoom").onclick=()=>{hosting=false;reset()};
  byId("roomBack").onclick=close;
  dialog.oncancel=e=>{e.preventDefault();close()};
  dialog.addEventListener("keydown",e=>e.stopPropagation());
  start.onclick=()=>{
    if(!hosting||!config||running||config.names.some(n=>!n))return;
    for(const c of connections.keys())c.send({type:"start"});
    begin();
  };
  copy.onclick=async()=>{
    const url=inviteURL();
    try{await navigator.clipboard.writeText(url);note.textContent="Invitation copied. Send the password separately."}
    catch{note.textContent=url;note.style.userSelect="all"}
  };
  window.EmberRooms={
    open,stop,
    invited:()=>!!invite(),visible:()=>dialog.open,
    takeStart(){const text=ready;ready="";return text},
    problem(){
      if(running&&!hosting&&!done&&Date.now()-last>30000)error("No response from host.");
      const text=message;message="";return text;
    },
    post(str){
      if(!running||done)return;
      const packet=JSON.parse(str);
      if(hosting){if(commands.length<72)commands.push([0,packet])}
      else if(channel.open)channel.send({type:"order",packet});
    },
    turn(tick,hash){
      for(const c of connections.keys()){
        c.silentFrames=(c.silentFrames||0)+1;
        if(c.silentFrames>300){departed(c);c.close()}
      }
      const moves=commands;commands=[];
      for(const c of connections.keys())if(c.open)c.send({type:"frame",tick,moves,hash});
      return JSON.stringify(moves);
    },
    takeFrames(){const list=incoming;incoming=[];return JSON.stringify(list)},
    finished(){done=true},
  };
})();
