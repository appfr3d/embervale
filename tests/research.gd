extends SceneTree
const Online=preload("res://sim/online.gd")
const Sim=Online.Sim
const R=Sim.Research
const Save=preload("res://sim/storage.gd")
const P:=Vector2i(20,22)
const Q:=P+Vector2i.RIGHT

func exercise(game:Online)->void:
	var s:=game.root
	s.cap+=1
	assert(s.bank[3]==0 and s.train()!="Steward queued")
	s.bank=[200,100,100,0]
	for i in 4:
		var packet:=["study",[],s.home.x,s.home.y,"",i]
		if i>0:
			assert(game.execute(0,packet)=="Locked")
			s.levels[s.home]=i+1
		var before:=s.bank.duplicate()
		game.execute(0,packet)
		game.execute(0,packet)
		assert(s.studies.active==i)
		for tick in R.OPTIONS[i].seconds*20-1: R.step(s)
		assert(i not in s.studies.done)
		R.step(s)
		assert(game.execute(0,packet)=="Learned")
		for k in 3: assert(s.bank[k]==before[k]-R.OPTIONS[i].cost[k])
	assert(s.studies.done==[0,1,2,3] and s.bank[3]==0)
	var e:Sim=s.rival
	s.structures[P]="Gate"
	s.health[P]=100
	Sim.War.hit(e,s,Vector2(Q),P,10)
	Sim.War.hit(e,s,Vector2(Q),P,1)
	assert(s.health[P]==91)
	s.units.clear()
	e.units.clear()
	s.map.block(P,false)
	s.map.block(Q,false)
	var guard:=s.next_id
	s.spawn(P,"Guard")
	var enemy:=e.next_id
	e.spawn(Q,"Guard")
	s.refresh()
	var hp:int=e.units[enemy].hp
	s.targets[guard]=enemy
	Sim.War.advance(s,e)
	assert(hp-e.units[enemy].hp==Sim.ROLES.Guard.damage+2)
	s.units.clear()
	s.targets.clear()
	var ram:=s.next_id
	s.spawn(P,"Ram")
	e.structures[Q]="Wall"
	e.health[Q]=1000
	s.targets[ram]=Q
	Sim.War.advance(s,e)
	assert(1000-e.health[Q]==20*Sim.ROLES.Ram.damage+20)
	var id:=s.next_id
	s.spawn(P)
	s.map.add_node(Q,0,50)
	var u:Dictionary=s.units[id]
	u.kind=0
	u.goal=Q
	u.job="Gather"
	for tick in 180:
		s.gather(u)
		if u.returning: break
	assert(u.load==12 and u.returning)

func _init()->void:
	var opts:={"humans":2,"bots":0,"realm":0,"map":0,"seed":73,"difficulty":2,"size":60,"names":["A","B"]}
	var host:=Online.new(opts,0)
	var guest:=Online.new(opts,1)
	exercise(host)
	exercise(guest)
	assert(host.checksum()==guest.checksum())
	var s:=Sim.new()
	s.start_war(0,1)
	var old:=Save.pack(s)
	old.erase("studies")
	Save.restore(s,old)
	assert(s.studies.done.is_empty() and s.studies.active==-1)
	R.start(s,0)
	for tick in 100: s.economy()
	assert(Save.save(s,"study_test"))
	s=Save.load_slot("study_test")
	assert(s.bank[0]==35 and s.studies.ticks==200)
	for tick in 201: s.economy()
	assert(s.studies.done==[0] and s.bank[0]==35 and s.bank[3]==0)
	var ai:Sim=s.rival
	ai.bank=[100,50,50,0]
	R.consider(ai)
	assert(ai.bank==[65,50,50,0] and ai.studies.active==0)
	print("Research ALL PASSED")
	quit()
