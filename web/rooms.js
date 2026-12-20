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
  // Only the tab keeps the credential. Never put it in the invitation.
  const storageKey="embervale-return";
  const resume=byId("resumeSeat"), notice=byId("recovery");
  let ticket=null, returning=null, sequence=0, catching=false, more=false;
  const seats=new Map(), journal=new Map();
  try{ticket=JSON.parse(sessionStorage.getItem(storageKey))}catch{}
  function remember(value){
    ticket=value;
    try{
      if(value)sessionStorage.setItem(storageKey,JSON.stringify(value));
      else sessionStorage.removeItem(storageKey);
    }catch{}
  }
  const responseFor=async (key,nonce)=>proof(await derive(key,"Embervale seat"),nonce);
  function warn(text=""){
    notice.hidden=!text;
    notice.textContent=text;
  }
  function reconnect(){
    if(running && !hosting && !done && ticket){
      warn("Disconnected · "+Math.max(0,30-Math.floor((Date.now()-last)/1000))+"s estimated · Tap to reconnect");
    }
  }
  notice.onclick=()=>{if(!hosting&&ticket&&(!channel.open||Date.now()-last>3000))location.reload()};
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
  window.addEventListener("pagehide",()=>{
    if(!running)goodbye();
    else if(!hosting)channel?.close();
  });
  function stop(){
    if(running&&!hosting)remember(null);
    goodbye();
    seats.clear();journal.clear();warn();
    returning=null;sequence=0;catching=false;more=false;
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
    resume.hidden=!ticket;
    if(ticket)resume.textContent="Return to "+ticket.room;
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
    byId("difficulty").value=prefs.difficulty;
    limits();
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
    resume.hidden=true;form.hidden=true;byId("waiting").hidden=false;byId("submitRoom").hidden=true;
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
  // Retain only nonempty orders and periodic checksums. Send historical
  // frames in bounded windows before switching to live delivery.
  function replay(c){
    const end=Math.min(nextFrame,c.cursor+200);
    for(;c.cursor<end;c.cursor+=2){
      const frame=journal.get(c.cursor);
      if(frame)c.send(frame);
    }
    c.live=end===nextFrame;
    c.send({type:"through",end,live:c.live});
  }
  function resign(idx){
    if(seats.delete(idx))commands.push([idx,["resign",[],-1,-1,"",0]]);
  }
  // A tab can disappear without a final WebRTC close event. Remove its
  // binding once, whether it quit, timed out or signalled transport loss.
  function departed(c,quit=false){
    const idx=connections.get(c);
    if(!idx||done)return;
    connections.delete(c);
    if(running){
      if(quit)resign(idx);
      else if(seats.has(idx))seats.get(idx).channel=null;
    }
    else{config.names[idx]="";announce()}
  }
  function accept(c,epoch){
    if(!hosting||epoch!==generation||done||peer.connections && Object.keys(peer.connections).length>16){c.close();return}
    let nonce=random(),used=false,deadline=setTimeout(()=>c.close(),18000);
    c.on("open",()=>c.send({type:"hello",protocol,nonce,salt}));
    c.on("data",async data=>{
      if(epoch!==generation||!data||typeof data!=="object")return;
      if(data.type==="leave"){departed(c,true);c.close();return}
      if(running){
        const idx=connections.get(c);
        if(done)return;
        if(!idx){
          if(used)return;
          used=true;
          if(data.protocol!==protocol)return reject(c,"Different game version. Both players should reload.");
          const slot=seats.get(data.seat);
          if(data.type!=="return"||!slot||data.proof!==await responseFor(slot.key,nonce))
            return reject(c,"Seat unavailable or expired.");
          if(epoch!==generation||done||!c.open||seats.get(data.seat)!==slot)return reject(c,"Seat expired.");
          if(slot.channel && slot.silent<30)return reject(c,"Seat still connected. Retry in three seconds.");
          if(slot.channel){
            connections.delete(slot.channel);
            slot.channel.close();
          }
          clearTimeout(deadline);
          connections.set(c,data.seat);
          slot.channel=c;slot.silent=0;
          c.send({type:"resume",config,seat:data.seat,sequence:slot.sequence});
          c.cursor=0;
          replay(c);
          return;
        }
        const slot=seats.get(idx);
        if(!slot)return;
        if(data.type==="more"&&!c.live){slot.silent=0;replay(c);return}
        if(!c.live)return;
        if(data.type==="ack"){slot.silent=0;return}
        if(data.type==="order" && Number.isSafeInteger(data.sequence) && data.sequence>slot.sequence &&
          commands.length<72 && validOrder(data.packet) && commands.filter(row=>row[0]===idx).length<24){
          slot.sequence=data.sequence;
          commands.push([idx,data.packet]);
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
        if(data.type==="through" && returning && !more){
          if(!Number.isSafeInteger(data.end)||data.end<nextFrame||data.end-nextFrame>200||data.end%2)
            return error("Invalid recovery window.");
          fill(data.end);
          last=Date.now();
          if(data.live)returning=null;
          else more=true;
          return;
        }
        if(data.type==="frame"){
          if(returning && Number.isSafeInteger(data.tick)&&data.tick-nextFrame<=200)fill(data.tick);
          if(!Number.isSafeInteger(data.hash)||data.tick!==nextFrame || (!catching && incoming.length>=300) || !Array.isArray(data.moves) || data.moves.length>80 ||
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
        if(returning){
          const proof=await responseFor(returning.key,data.nonce);
          if(epoch===generation&&c.open)c.send({type:"return",protocol,seat:returning.seat,proof});
          return;
        }
        if(data.salt && !secret)return error("This room is locked. Enter its password.");
        const response=data.salt?await proof(await derive(secret,data.salt),data.nonce):"";
        secret="";
        if(epoch===generation&&c.open)c.send({type:"join",protocol,proof:response,name:clean(player.value),realm:num("realm")});
      }else if(data.type==="reject")error(String(data.text).slice(0,80));
      else if(data.type==="resume" && returning && validConfig(data.config) && data.seat===returning.seat &&
        data.config.room===returning.room && Number.isSafeInteger(data.sequence)){
        clearTimeout(timer);config=data.config;seat=data.seat;sequence=data.sequence;
        catching=true;warn("Synchronizing…");begin();
      }
      else if(data.type==="roster" && validConfig(data.config) && Number.isInteger(data.seat) && data.seat>0 && data.seat<data.config.humans && data.config.names[data.seat]===clean(player.value)){
        clearTimeout(timer);config=data.config;seat=data.seat;roster();
      }else if(data.type==="start" && config && config.names.every(validName)){
        remember({room:config.room,seat,key:data.key});
        begin();
      }
    });
    function fill(end){
      while(nextFrame<end){incoming.push([nextFrame,[],0]);nextFrame+=2}
    }
    c.on("close",()=>{if(epoch===generation){
      if(running)reconnect();
      else error("The host closed the room.");
    }});
    c.on("error",()=>{if(epoch===generation&&!running)error("Could not reach the host.")});
  }
  function validOrder(p){
    return Array.isArray(p)&&p.length===6&&typeof p[0]==="string"&&p[0].length<=12&&Array.isArray(p[1])&&
      p[1].length<=256&&p[1].every(Number.isSafeInteger)&&Number.isInteger(p[2])&&Number.isInteger(p[3])&&
      typeof p[4]==="string"&&p[4].length<=18&&(Number.isInteger(p[5])||Array.isArray(p[5])&&(p[0]==="wall"?p[5].length>0&&p[5].length<32:p[5].length===2)&&p[5].every(Number.isSafeInteger));
  }
  const problems={"unavailable-id":"That room name is in use.","peer-unavailable":"Room not found. Check the name and try again.",
    "browser-incompatible":"This browser does not support WebRTC.","network":"Network unavailable. Try again."};
  resume.onclick=()=>{
    if(!ticket||peer||byId("submitRoom").disabled)return;
    mode(false);roomField.value=ticket.room;returning=ticket;
    connect();
  };
  form.addEventListener("submit",e=>{
    e.preventDefault();
    if(hosting&&!byId("seed").validity.valid){
      note.textContent="Choose a whole seed from 1 to 99999.";
      byId("seed").focus();
      return;
    }
    connect();
  });
  async function connect(){
    if(peer||byId("submitRoom").disabled)return;
    const name=clean(player.value);
    let room=clean(roomField.value);
    if(room.includes("#room="))room=clean(new URLSearchParams(room.split("#")[1]).get("room"));
    if((!returning&&!validName(name))||!room||room.length>32){note.textContent="Enter your name and a room name (up to 32 characters).";return}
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
  }
  // Keep a single source for allowed values, including seat and map limits.
  const choices=Array.from(form.querySelectorAll("select"),select=>{
    const label=select.parentElement;
    const name=label.firstChild.textContent.trim();
    const button=document.createElement("button");
    button.type="button";
    button.className="choice";
    button.id=select.id+"Choice";
    const value=document.createElement("span");
    const crest=new Image();
    crest.alt="";
    if(select.id==="realm")button.append(crest);
    button.append(value);
    select.hidden=true;
    form.append(select);
    label.append(button);
    function cycle(step){
      const options=Array.from(select.options).filter(o=>!o.disabled);
      const index=options.indexOf(select.selectedOptions[0]);
      select.value=options[(index+step+options.length)%options.length].value;
      select.dispatchEvent(new Event("change",{bubbles:true}));
    }
    button.onclick=()=>cycle(1);
    button.onkeydown=e=>{
      if(e.key==="ArrowLeft"||e.key==="ArrowRight"){
        e.preventDefault();
        cycle(e.key==="ArrowLeft"?-1:1);
      }
    };
    return ()=>{
      value.textContent=select.selectedOptions[0].text;
      button.disabled=select.disabled;
      button.setAttribute("aria-label",name+", "+value.textContent);
      if(select.id==="realm")crest.src="crest"+select.value+".png";
    };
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
    choices.forEach(refresh=>refresh());
  }
  form.addEventListener("change",limits);
  byId("roll").onclick=()=>byId("seed").value=1+Math.floor(Math.random()*99999);
  byId("createRoom").onclick=()=>{hosting=true;reset()};
  byId("joinRoom").onclick=()=>{hosting=false;reset()};
  byId("roomBack").onclick=close;
  dialog.oncancel=e=>{e.preventDefault();close()};
  dialog.addEventListener("keydown",e=>e.stopPropagation());
  start.onclick=()=>{
    if(!hosting||!config||running||config.names.some(n=>!n))return;
    for(const [c,idx] of connections){
      const key=random();
      seats.set(idx,{key,channel:c,silent:0,sequence:0});
      c.live=true;
      c.send({type:"start",key});
    }
    begin();
  };
  copy.onclick=async()=>{
    const url=inviteURL();
    try{await navigator.clipboard.writeText(url);note.textContent="Invitation copied. Send the password separately."}
    catch{note.textContent=url;note.style.userSelect="all"}
  };
  window.EmberRooms={
    seed(){const s=new URLSearchParams(location.search).get("seed");return /^[1-9][0-9]{0,4}$/.test(s)?Number(s):0},
    report:data=>window.showBugReport(protocol,JSON.parse(data)),
    open,stop,
    invited:()=>!!invite()||!!ticket,visible:()=>dialog.open,
    takeStart(){const text=ready;ready="";return text},
    problem(){
      if(running&&!hosting&&!done){
        if(!channel.open||Date.now()-last>3000)reconnect();
        else if(!catching)warn();
      }
      const text=message;message="";return text;
    },
    post(str){
      if(!running||done)return;
      const packet=JSON.parse(str);
      if(hosting){if(commands.length<72)commands.push([0,packet])}
      else if(channel.open&&!catching&&Date.now()-last<3000)channel.send({type:"order",packet,sequence:++sequence});
    },
    turn(tick,hash){
      const absent=[];
      for(const [idx,slot] of seats){
        if(++slot.silent>=300){
          resign(idx);
          connections.delete(slot.channel);
          slot.channel?.close();
        }else if(!slot.channel||slot.silent>=30){
          absent.push(config.names[idx]+" disconnected · "+Math.ceil((300-slot.silent)/10)+"s");
        }
      }
      warn(absent.join(" / "));
      const moves=commands;commands=[];
      const frame={type:"frame",tick,moves,hash};
      if(moves.length||hash)journal.set(tick,frame);
      nextFrame=tick+2;
      for(const c of connections.keys())if(c.open&&c.live)c.send(frame);
      return JSON.stringify(moves);
    },
    takeFrames(){const list=incoming;incoming=[];return JSON.stringify(list)},
    progress(clock){
      if(!catching||!channel.open)return;
      // Let Godot drain the replay before asking for another window.
      if(more&&nextFrame-clock<=100){
        more=false;
        channel.send({type:"more"});
      }
      if(!returning&&nextFrame-clock<=2){
        catching=false;warn();
      }
    },
    finished(){done=true;warn();if(!hosting)remember(null)},
  };
})();
