extends SceneTree

const Game=preload("res://ui/game.gd")
const Sim=Game.Sim
const Save=preload("res://sim/storage.gd")
const Online=preload("res://sim/online.gd")

func builders()->void:
	var s:=Sim.new()
	var farm:=Vector2i(22,17)
	var cottage:=Vector2i(22,21)
	s.bank[0]=500
	assert(s.build([1],farm,"Farm",false,true)=="Foundation placed")
	assert(s.build([1],cottage,"Cottage",false,true)=="Foundation placed")
	assert(s.enqueue([1],"Auto",Sim.NONE,0)=="Order queued")
	assert(1 not in s.free_workers())
	assert(s.bank[0]==500-Sim.BUILDINGS.Farm.timber-Sim.BUILDINGS.Cottage.timber)
	s.economy()
	assert(s.units[1].goal==farm and s.units[1].pending.size()==2)
	var loaded:=Save.from_snapshot(Save.snapshot(s).duplicate(true))
	for tick in 1800:
		loaded.economy()
		if not loaded.levels.has(farm): assert(loaded.map.sites[cottage]==0)
		if loaded.earned[0]>0: break
	assert(loaded.levels.has(cottage) and loaded.earned[0]>0)
	assert(not loaded.units[1].has("pending"))
	loaded.enqueue([1],"Auto",Sim.NONE,2)
	for tick in 500:
		loaded.economy()
		if loaded.earned[2]>0: break
	assert(loaded.earned[2]>0)

func movement()->void:
	var s:=Sim.new()
	var a:=Vector2i(20,20)
	var b:=Vector2i(21,21)
	for i in Sim.ORDER_LIMIT:
		assert(s.enqueue([1],"Move",a)=="Order queued")
	assert(s.enqueue([1],"Move",b)=="Order queue full")
	assert(s.order([1],"Move",a))
	assert(not s.units[1].has("pending"))
	s.enqueue([1],"Field",Sim.Valley.START[0])
	s.map.nodes.erase(Sim.Valley.START[0])
	s.enqueue([1],"Move",b)
	var seen:=false
	for tick in 400:
		s.economy()
		if s.units[1].pos==Vector2(a): seen=true
	assert(seen and s.units[1].pos==Vector2(b))

func multiplayer()->void:
	var options:={"humans":2,"bots":0,"realm":2,"map":2,"seed":117,"difficulty":2,"size":60,"names":["Oak","Pine"]}
	var host:=Online.new(options,0)
	var peer:=Online.new(options,1)
	for game:Online in [host,peer]:
		for seat in 2:
			var s:Sim=game.teams[seat]
			var p:=s.home+Vector2i(0,3)
			var packet:=["queue_build",[1],p.x,p.y,"Farm",0]
			assert(game.execute(seat,JSON.parse_string(JSON.stringify(packet)))=="Foundation placed")
			assert(game.execute(seat,["enqueue",[1],-1,-1,"Auto",0])=="Order queued")
			assert(game.execute(seat,["enqueue",[1],1,1,"Attack",[seat,"bad"]])=="")
			assert(game.execute(seat,["enqueue",[1],1,1,"Auto",3])=="")
			assert(s.units[1].pending.size()==2)
	assert(host.checksum()==peer.checksum())
	for tick in 600:
		host.tick()
		peer.tick()
	assert(host.checksum()==peer.checksum())
	assert(host.local.earned[0]>0 and peer.local.earned[0]>0)

func army()->void:
	var s:=Sim.new()
	s.start_war(0,1)
	var id:=s.next_id
	s.spawn(Vector2i(20,20),"Guard")
	var enemy:Sim=s.rival
	var target:=enemy.next_id
	enemy.spawn(Vector2i(22,21),"Guard")
	s.refresh()
	var p:=Vector2i(21,20)
	s.enqueue([id],"Move",p)
	assert(s.enqueue([id],"Attack",Vector2i(22,21),[enemy.seat,target])=="Order queued")
	for tick in 100:
		s.economy()
		if s.targets.has(id): break
	assert(s.cell(s.units[id])==p and s.targets[id]==target)
	s.enqueue([id],"March",Vector2i(20,20))
	s.War.march(s,[id],Vector2i(21,22))
	assert(not s.units[id].has("pending"))
	var path:=[Vector2i(20,22),Vector2i(21,22)]
	assert(s.fortify([1],path,true)=="Wall started")
	s.enqueue([1],"Move",p)
	for tick in 650: s.economy()
	assert(s.levels.has(path[0]) and s.levels.has(path[1]) and s.cell(s.units[1])==p)

func controls()->void:
	var g:=Game.new()
	g.hud.game=g
	g.mixer.muted=true
	g.sim.start_war(0,1)
	g.choose([1])
	g.command("queue_orders")
	g.command("build")
	assert(g.queue_orders)
	g.hud.palette=false
	g.blueprint="Farm"
	g.candidate=Vector2i(22,17)
	g.command("confirm")
	g.command("gather_menu")
	g.command("gather:0")
	assert(g.sim.units[1].pending.size()==2)
	g.choose([2])
	assert(not g.queue_orders)
	g.hud.free()
	g.mixer.free()
	g.free()

func _init()->void:
	army()
	controls()
	builders()
	movement()
	multiplayer()
	print("Sequential orders ALL PASSED")
	quit()
