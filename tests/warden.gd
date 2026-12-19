extends SceneTree
const Sim=preload("res://sim/match.gd")
const Save=preload("res://sim/storage.gd")
const P:=Vector2i(20,22)
const Q:=P+Vector2i.RIGHT

func setup()->Sim:
	var s:=Sim.new()
	s.start_war(0,1)
	s.units.clear()
	s.rival.units.clear()
	s.levels[s.home]=2
	s.studies.done=[Sim.Research.HINGES]
	for x in range(17,24):
		for y in range(19,26):
			s.map.nodes.erase(Vector2i(x,y))
			s.map.block(Vector2i(x,y),false)
	for p in [P,P+Vector2i(0,2)]:
		s.structures[p]="Wall"
		s.levels[p]=1
		s.health[p]=s.capacity(p)
		s.map.sites[p]=Sim.BUILD_TIME
		s.map.block(p)
	return s

func brace(s:Sim,p:Vector2i,role:="Warden")->int:
	var id:=s.next_id
	s.spawn(p,role)
	s.units[id].job="Hold"
	return id

func breach(mode:String)->int:
	var s:=setup()
	var enemy:Sim=s.rival
	if mode=="Guards":
		brace(s,Q,"Guard")
		brace(s,P+Vector2i.UP,"Guard")
	if mode in ["One","Two","Flank"]:
		brace(s,Q)
		if mode=="Two": brace(s,P+Vector2i.UP)
	var target:=P+Vector2i(0,2) if mode=="Flank" else P
	var ram:=enemy.next_id
	enemy.spawn(target+Vector2i.LEFT,"Ram")
	enemy.refresh()
	enemy.targets[ram]=target
	for tick in 160:
		Sim.War.advance(enemy,s)
		if not s.health.has(target): return tick
	return -1

func _init()->void:
	for mode in ["Bare","Guards","One","Two","Flank"]:
		var time:=breach(mode)
		print(mode," breach on tick ",time)
		assert(time==(84 if mode in ["One","Two"] else 56))
	var s:=setup()
	var id:=brace(s,Q)
	assert(Sim.Keystone.braced(s,P))
	s.rival.map.visible.erase(Q)
	assert(not Sim.Keystone.braced(s,P,s.rival))
	s.order([id],"Move",Q+Vector2i.RIGHT)
	assert(not Sim.Keystone.braced(s,P))
	s.order([id],"Idle",Sim.NONE)
	s.units[id].job="Hold"
	Sim.War.hit(s.rival,s,Vector2(P),id,999)
	assert(not Sim.Keystone.braced(s,P))
	var b:=Vector2i(17,21)
	s.structures[b]="Barracks"
	s.map.sites[b]=Sim.BUILD_TIME
	s.health[b]=s.capacity(b)
	s.levels[b]=1
	s.map.block(b)
	s.bank=[0,0,30,100]
	s.studies.done=[]
	assert(s.train("Warden",b)!="Warden queued")
	s.studies.done=[Sim.Research.HINGES]
	s.faction=1
	assert(s.train("Warden",b)!="Warden queued")
	s.faction=0
	s.cap=6
	Sim.Keystone.recruit(s)
	assert(s.queued==1 and s.bank==[0,0,20,30])
	for tick in s.train_ticks(b): s.produce()
	var u:Dictionary=s.units[s.next_id-1]
	for tick in 220:
		if tick%10==0: Sim.Keystone.defend(s,u)
		s.economy()
	assert(Sim.Keystone.post(s,u)!=Sim.NONE)
	s=setup()
	brace(s,Q)
	brace(s,P+Vector2i(2,-2),"Guard")
	s.refresh()
	assert(Save.save(s,"warden_test"))
	assert(DirAccess.copy_absolute(ProjectSettings.globalize_path("user://warden_test"),ProjectSettings.globalize_path("res://build/warden.save"))==OK)
	print("Iron Warden ALL PASSED")
	quit()
