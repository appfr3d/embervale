extends SceneTree
const Sim=preload("res://sim/match.gd")
const V=Sim.Valley
var failed:=0

func check(ok:bool,label:String)->void:
	if not ok:
		failed+=1
		printerr("FAILED ",label)

func run(s:Sim,n:int)->void:
	for i in n: s.step()

func _init()->void:
	for i in 200:
		var world:=V.new(i)
		for p in V.START:
			check(world.nodes.has(p) and not world.route(V.SPAWN[0],p,1).is_empty(),"resource seed %d"%i)
		check(world.route(V.SPAWN[0],Vector2i(13,5),0).size()>0,"ford %d"%i)
		check(world.route(V.SPAWN[0],Vector2i(43,44),0).size()>0,"southern crossing %d"%i)
	var s:=Sim.new()
	var motion=preload("res://ui/motion.gd")
	var actor:Dictionary=s.units[1].duplicate(true)
	for job in ["Move","Build","Gather"]:
		actor.job=job
		actor.kind=0
		actor.route=[V.HOME] if job=="Move" else []
		var poses:={}
		for frame in 20: poses[motion.pose(actor,frame)]=true
		check(poses.size()==4,job+" cycle")
	actor.kind=2
	check(motion.pose(actor,0) in [56,57,58,59],"pickaxe")
	for tree in s.map.nodes.values():
		if tree.kind==0: check(tree.sprite>=32 and tree.sprite<48,"oak or fir")
	check(s.map.nodes==V.new(73).nodes,"deterministic")
	check(s.units.size()==4 and s.cap==4,"initial state")
	s.train()
	check(s.queued==0,"cap")
	for i in 3: s.order([i+1],"Gather",V.START[i])
	while s.units[1].load==0 and s.ticks<200: s.step()
	check(s.units[1].load>0 and s.earned[0]==0,"in transit")
	run(s,1600)
	check(s.earned.slice(0,3).min()>=50,"delivery "+str(s.earned))
	check(not s.map.nodes.has(V.START[0]),"depletion")
	check(s.earned[0]>70,"retarget")
	var p:=Vector2i(21,21)
	check(not s.valid(V.HOME) and s.valid(p),"placement")
	var initial:int=s.bank[0]
	s.build([1,2],p)
	check(s.bank[0]==initial-50 and s.map.grid.is_point_solid(p),"payment and obstacle")
	run(s,250)
	check(s.cap==8,"construction")
	s.train()
	check(s.bank[3]==0 and s.queued==0,"no food without farms")
	var farm:=Vector2i(23,19)
	s.build([4],farm,"Farm")
	run(s,60)
	check(s.bank[3]==0 and s.map.farms[farm]==0,"no harvest during construction")
	for i in 400:
		if s.map.sites[farm]>=Sim.BUILD_TIME: break
		s.step()
	run(s,99)
	check(s.bank[3]==0 and s.cap==8,"full growing period")
	s.step()
	check(s.bank[3]==10,"first harvest")
	run(s,500)
	check(s.bank[3]==60,"passive production")
	for node in s.map.nodes.values(): check(node.kind<3,"no wild food")
	s.train()
	s.train()
	run(s,290)
	check(s.units.size()==6 and s.won,"training and objective")
	s.order([1],"Move",Vector2i(13,5))
	run(s,500)
	var far:=Vector2i(13,5)
	check(s.map.visible.has(far),"scouting")
	s.order([1],"Move",V.SPAWN[0])
	run(s,500)
	check(s.map.explored.has(far) and not s.map.visible.has(far),"returning fog")
	check(s.upgrade(farm)=="Upgrade the hall first","hall prerequisite")
	s.bank=[500,500,500,30]
	s.upgrade(V.HOME)
	check(s.bank==[440,460,475,30] and s.levels[V.HOME]==1,"upgrade payment")
	run(s,160)
	s.upgrade(farm)
	s.upgrade(p)
	run(s,160)
	check(s.levels[farm]==2 and s.cap==10 and s.train_ticks()==120,"upgrade effects")
	var food:int=s.bank[3]
	run(s,100)
	check(s.bank[3]==food+15,"improved yield")
	s.upgrade(V.HOME)
	var store=preload("res://sim/storage.gd")
	check(store.save(s,"suite"),"save")
	var loaded=store.load_slot("suite")
	check(loaded.units==s.units and loaded.map.nodes==s.map.nodes and loaded.map.sites==s.map.sites and loaded.map.explored==s.map.explored,"load")
	run(loaded,80)
	run(s,80)
	check(loaded.units==s.units and loaded.bank==s.bank,"continue")
	check(loaded.upgrades==s.upgrades and loaded.levels==s.levels,"upgrade persistence")
	run(loaded,100)
	check(loaded.levels[V.HOME]==3,"resume upgrade")
	loaded.upgrade(V.HOME)
	run(loaded,160)
	check(loaded.art_at(V.HOME)==0 and loaded.upgrade(V.HOME)=="Maximum level","final hall")
	if failed==0: print("ALL PASSED")
	quit(failed)
