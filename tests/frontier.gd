extends SceneTree
const Game=preload("res://ui/game.gd")
const Sim=Game.Sim
const V=Sim.Valley
const Save=preload("res://sim/storage.gd")
var failures:=0

func check(ok:bool,why:String)->void:
	if not ok:
		printerr("FAILED ",why)
		failures+=1

func maps()->void:
	var total:=0
	for style in 4:
		for n in V.SIZES:
			for count in [1,2]:
				for i in 4:
					var seed_id:int=73+i*419
					var s:=Sim.new(seed_id,n,style,count)
					s.start_war(0,1)
					var m:=s.map
					var info:=" style %d size %d count %d seed %d"%[style,n,count,seed_id]
					check(m.grid.region.size==Vector2i.ONE*n and not m.water_cells.is_empty(),"layout"+info)
					for side in s.sides():
						var start:Vector2i=side.home+Vector2i(1,2)
						check(not m.route(V.SPAWN[0],start,0).is_empty(),"reachable"+info+str(start))
						for u in side.units.values():
							check(not m.blocked(side.cell(u)),"spawn"+info)
						var stocks:={}
						for p in side.map.visible:
							if side.map.nodes.has(p) and side.home.distance_to(p)<6.4:
								if side.map.route(start,p,1).size(): stocks[side.map.nodes[p].kind]=true
						check(stocks.size()==3,"starter deposits"+info)
					if i==0:
						var again:=Sim.new(seed_id,n,style,count)
						again.start_war(0,1)
						check(m.nodes==again.map.nodes and m.water_cells==again.map.water_cells,"determinism"+info)
					total+=1
	print("Validated ",total," skirmishes")

func ffa()->void:
	var s:=Sim.new(32,80,3,2)
	s.start_war(2,0)
	var a:RefCounted=s.rival
	var b:RefCounted=s.third
	check(a.faction==0 and b.faction==1 and a.map.grid==b.map.grid,"three realms share one terrain")
	for tick in 610: s.step()
	check(a.earned[0]>0 and b.earned[0]>0 and a.tactics.route!=b.tactics.route,"independent plans and economies")
	check(not s.memory.has(b.home) and not s.memory.has(a.home),"no early reveal")
	b.spawn(a.home+Vector2i(2,1),"Guard")
	b.refresh()
	s.War.observe(b,a)
	var raider:int=b.next_id-1
	s.War.attack(b,a,[raider],a.home)
	var hp:int=a.health[a.home]
	s.War.advance(b,s)
	check(a.health[a.home]<hp and b.memory_owner[a.home]==a.seat,"NPC attacks another NPC")
	var revision:int=s.map.changes[0]
	check(Save.save(s,"three"),"save FFA")
	s=Save.load_slot("three")
	check(s.map.changes[0]==revision,"restore siege route revision")
	check(s.map.extent==80 and s.map.layout==3 and s.third.tactics==b.tactics and s.rival.units==a.units and s.third.memory==b.memory,"restore three armies and map")
	a=s.rival
	b=s.third
	s.War.hit(b,a,Vector2(a.home),a.home,99999)
	s.step()
	check(a.eliminated and a.units.is_empty() and s.result=="" and s.enemies_left()==1,"first elimination")
	check(not a.map.grid.is_point_solid(a.home),"fallen hall releases blocked cells")
	s.spawn(a.home+Vector2i(0,2))
	s.refresh()
	var reclaimed:Vector2i=a.home+Vector2i(0,1)
	check(s.fortify([s.next_id-1],[reclaimed])=="Wall started","reclaim enemy land")
	Save.save(s,"three")
	s=Save.load_slot("three")
	check(s.rival.eliminated and not s.map.blocked(s.rival.home),"persist elimination")
	check(s.map.blocked(reclaimed),"new construction survives elimination reload")
	s.War.hit(s,s.third,Vector2.ZERO,s.third.home,99999)
	s.step()
	check(s.won and s.result=="Victory","last opponent defeated")

func sorties()->void:
	var s:=Sim.new(117,80,2,2)
	s.start_war(0,1)
	var a:RefCounted=s.rival
	var b:RefCounted=s.third
	var plan=Sim.War.Strategy
	plan.initialize(a)
	a.ticks=13000
	a.memory={s.home:"Hall",b.home:"Hall"}
	a.memory_owner={s.home:0,b.home:2}
	for x in range(-4,5):
		var q:=s.home+Vector2i(x,5)
		a.memory[q]="Watchtower" if x%2==0 else "Wall"
		a.memory_owner[q]=0
	a.spawn(a.home+Vector2i(-2,1),"Ram")
	var ram:int=a.next_id-1
	plan.campaign(a,s,4)
	check(a.tactics.waves==0 and a.units[ram].job=="Idle","no solo ram attack")
	for i in 6: a.spawn(a.home+Vector2i(i-2,3),"Guard")
	plan.campaign(a,s,4)
	check(a.tactics.waves==1 and a.tactics.squads.size()>=4 and a.tactics.squads.size()<7,"send escorts and keep reserves")
	check(a.tactics.squads.get(ram)==b.home,"attack the exposed rival")
	for id in a.tactics.squads:
		check(a.units[id].escort and a.units[id].job=="March","coordinated march")
	# An experienced force should exploit a nearby gap instead of peeling
	# off to remove every visible wall segment in the loaded town.
	a.tactics.waves=3
	a.units[ram].pos=Vector2(b.home+Vector2i(0,7))
	a.refresh()
	a.memory[b.home+Vector2i(1,6)]="Wall"
	a.memory_owner[b.home+Vector2i(1,6)]=b.seat
	plan.campaign(a,s,4)
	check(a.targets.get(ram)==b.home,"use the breach")
	var orders:={}
	for i in 6:
		var duel:=Sim.new(31+i)
		duel.start_war(0,1)
		plan.initialize(duel.rival)
		var t:Dictionary=duel.rival.tactics
		orders[t.route[0]]=t.wait
	check(orders.size()>1 and orders.values().min()!=orders.values().max(),"varied scouting")

func selection()->void:
	var g:=Game.new()
	var s:=g.sim
	g.mixer.muted=true
	g.screen=Vector2(1180,760)
	var p:=Vector2i(22,18)
	var tree:=p+Vector2i.ONE
	s.map.add_node(tree,0,40)
	s.refresh()
	check(s.fortify([1],[p])=="Wall started","start wall")
	for i in 45: s.economy()
	s.order([1],"Gather",tree)
	var at:=g.project(p)
	g.picks=[[Rect2(at-Vector2(20,41),Vector2(40,47)),p,0,false,s],[Rect2(at-Vector2(32,51),Vector2(64,90)),tree,0,false,s]]
	g.tap((at-Vector2(0,22)-g.camera)*g.zoom+g.screen/2)
	check(s.units[1].job=="Build" and s.units[1].goal==p,"resume behind a canopy")
	for i in 150: s.economy()
	check(s.levels.has(p),"finish interrupted wall")
	g.tap((g.project(tree)-g.camera)*g.zoom+g.screen/2)
	check(s.units[1].job=="Gather" and s.units[1].goal==tree,"tree root still selectable")
	g.hud.free()
	g.mixer.free()
	g.free()

func _init()->void:
	selection()
	sorties()
	ffa()
	maps()
	if not failures: print("ALL PASSED")
	quit(failures)
