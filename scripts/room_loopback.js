// Test-only ordered transport for isolated tabs without signaling or ICE.
// Exercise the exported lobby, handshake, replay and actual Godot bridge.
class Events {
  handlers={};
  on(event,fn){this.handlers[event]=fn}
  emit(event,data){this.handlers[event]?.(data)}
}
class Link extends Events {
  constructor(bus,source,target){
    super();
    this.bus=bus;this.source=source;this.target=target;
  }
  send(data){
    if(window.suspended)return;
    this.bus.postMessage({source:this.source,target:this.target,data});
    if(data.type==="order")this.bus.postMessage({source:this.source,target:this.target,data});
  }
  close(){
    if(!this.open)return;
    this.open=false;
    this.bus.postMessage({source:this.source,target:this.target,close:true});
    this.emit("close");
  }
}
window.Peer=class extends Events {
  links=new Map();
  bus=new BroadcastChannel("room-test");
  constructor(id){
    super();this.id=id;
    this.bus.onmessage=({data:m})=>{
      if(m.target!==id)return;
      if(m.connect){
        const link=new Link(this.bus,id,m.source);
        this.links.set(m.source,link);
        this.emit("connection",link);
        link.open=true;link.emit("open");
      }else{
        const link=this.links.get(m.source);
        if(m.close)link.close();
        else link.emit("data",m.data);
      }
    };
    setTimeout(()=>this.emit("open"));
  }
  connect(target){
    const link=new Link(this.bus,this.id,target);
    this.links.set(target,link);
    link.open=true;
    this.bus.postMessage({source:this.id,target,connect:true});
    return link;
  }
  destroy(){
    for(const link of this.links.values())link.close();
    this.bus.close();
  }
};
