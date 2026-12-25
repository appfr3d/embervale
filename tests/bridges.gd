extends SceneTree
const Sim=preload("res://sim/match.gd")
const Online=preload("res://sim/online.gd")
const Save=preload("res://sim/storage.gd")

func _init()->void:
	var s:=Sim.new()
	s.start_war(0,1)
	s.human_seats=2
	var path:Array=[]
	for a:Vector2i in s.map.visible:
		if s.map.blocked(a): continue
		for axis in [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.UP,Vector2i.LEFT]:
			var b:Vector2i=a+axis
			while s.map.water(b): b+=axis
			var candidate:=s.wall_cells(a,b)
			if candidate.size()>=4 and s.bridge_error(candidate)=="":
				path=candidate
				break
		if path: break
	assert(path.size()>0)
	var banks:=[path.front(),path.back()]
	var anchor:Vector2i=path[1]
	s.bank[0]=500
	s.map.visible.erase(anchor)
	assert(s.bridge([1],banks)=="Need full vision")
	s.map.visible[anchor]=true
	assert(s.bridge([1],[anchor,path.back()])=="Need open banks")
	assert(s.bridge([1],[path.front(),path.front()+Vector2i.ONE])=="Drag straight")
	assert(s.bank[0]==500)
	assert(s.bridge([1],banks)=="Bridge started")
	assert(s.demolish(anchor,"Bridge")=="Bridge demolished")
	assert(s.map.blocked(anchor))
	assert(s.bridge([1],banks)=="Bridge started")
	assert(s.bank[0]==500-24*(path.size()-2))
	assert(s.bridge([1],banks)=="Already bridged")
	s=Save.from_snapshot(Save.snapshot(s).duplicate(true))
	assert(s.map.blocked(anchor))
	for i in 1200:
		s.step()
		if not s.map.blocked(anchor): break
	assert(not s.map.blocked(anchor))
	assert(not s.valid(anchor,"Wall"))
	assert(s.rival.map.route(path.front(),path.back(),0)==path)
	s=Save.from_snapshot(Save.snapshot(s).duplicate(true))
	assert(s.map.route(path.front(),path.back(),0)==path)
	var config:={"humans":2,"bots":0,"realm":0,"map":0,"seed":73,"difficulty":1,"size":60,"names":["A","B"]}
	var host:=Online.new(config,0)
	var guest:=Online.new(config,1)
	var a:Vector2i=banks.front()
	var b:Vector2i=banks.back()
	for peer in [host,guest]:
		var packet:=["queue_bridge",[1],a.x,a.y,"",[b.y*60+b.x]]
		assert(peer.execute(1,packet)=="Need full vision")
		assert(peer.execute(0,JSON.parse_string(JSON.stringify(packet)))=="Bridge started")
		for i in 600: peer.tick()
		assert(not peer.local.map.blocked(anchor))
	assert(host.checksum()==guest.checksum())
	print("BRIDGES ALL PASSED")
	quit()
