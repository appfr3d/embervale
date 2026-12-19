extends SceneTree
const Sim=preload("res://sim/match.gd")
const Save=preload("res://sim/storage.gd")
const R=Sim.Research
const A:=Vector2i(20,22)
const B:=Vector2i(17,22)

func stable()->Sim:
	var s:=Sim.new()
	s.start_war(2,2,[2,2])
	s.units.clear()
	s.rival.units.clear()
	s.levels[s.home]=2
	s.bank=[90,0,100,180]
	for x in range(15,31):
		for y in range(20,26):
			s.map.nodes.erase(Vector2i(x,y))
			s.map.block(Vector2i(x,y),false)
	for p in [A,B]:
		s.structures[p]="Stable"
		s.map.sites[p]=Sim.BUILD_TIME
		s.levels[p]=1
		s.health[p]=s.capacity(p)
		s.map.block(p)
	return s

func raid(role:String,bonus:bool)->int:
	var s:=stable()
	var e:Sim=s.rival
	if bonus:
		R.start(s,R.REMOUNTS)
		for tick in 400: R.step(s)
	var id:=s.next_id
	assert(s.train(role,A)==role+" queued")
	var guard:=e.next_id
	e.spawn(Vector2i(30,23),"Guard")
	e.units[guard].job="Hold"
	for tick in 400:
		s.economy()
		if not s.units.has(id): continue
		var u:Dictionary=s.units[id]
		if u.job=="Idle" and u.pos.x<20: s.order([id],"Move",Vector2i(29,23))
		if u.pos.x!=29: continue
		s.refresh()
		e.refresh()
		s.targets[id]=guard
		e.targets[guard]=id
		for frame in 120:
			Sim.War.advance(s,e)
			Sim.War.advance(e,s)
			if not s.units.has(id): break
		assert(e.units.has(guard) and not s.units.has(id))
		print(role," Remounts ",bonus," arrival ",tick+1," Guard HP ",e.units[guard].hp)
		return tick+1
	return -1

func _init()->void:
	var normal:=raid("Rider",false)
	var first:=raid("Windrider",false)
	var next:=raid("Windrider",true)
	assert(normal>0 and next>0 and first-next==70)
	var s:=stable()
	s.faction=1
	assert(R.start(s,R.REMOUNTS)=="Unavailable" and s.train("Windrider",A)!="Windrider queued")
	s.faction=2
	s.levels[s.home]=1
	assert(R.start(s,R.REMOUNTS)=="Locked")
	s.levels[s.home]=2
	s.cap=2
	R.consider(s)
	assert(s.studies.active==R.REMOUNTS and s.bank==[60,0,85,180])
	for i in 400: R.step(s)
	s.train("Windrider",A)
	s.train("Rider",B)
	assert(s.queued==2 and s.bank==[60,0,45,70] and s.train("Windrider",B)!="Windrider queued")
	for i in 210: s.produce()
	assert(not s.queues.has(A) and s.queues[B].elapsed==210 and s.queued==1)
	for i in 50: s.produce()
	assert(s.queued==0 and s.units.size()==2)
	s=stable()
	s.spawn(A+Vector2i.RIGHT,"Archer")
	s.ticks=4000
	Sim.War.Strategy.initialize(s)
	Sim.War.Strategy.economy(s,2)
	assert(s.queues.has(A) and s.queues[A].roles[0]=="Windrider")
	s=stable()
	s.spawn(A+Vector2i.RIGHT,"Windrider")
	s.rival.spawn(A+Vector2i(3,-1),"Windrider")
	s.refresh()
	s.rival.refresh()
	assert(s.side_color!=s.rival.side_color)
	assert(Save.save(s,"wind_test"))
	assert(DirAccess.copy_absolute(ProjectSettings.globalize_path("user://wind_test"),ProjectSettings.globalize_path("res://build/wind.save"))==OK)
	print("Windrider ALL PASSED")
	quit()
