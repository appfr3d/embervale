extends SceneTree
const Online=preload("res://sim/online.gd")
const Sim=Online.Sim
const Save=preload("res://sim/storage.gd")
const P:=Vector2i(20,22)

func gate(s:Sim)->void:
	s.units.clear()
	s.map.block(P,false)
	s.map.block(P+Vector2i.RIGHT,false)
	s.spawn(P+Vector2i.RIGHT)
	s.spawn(P+Vector2i.RIGHT)
	s.structures[P]="Gate"
	s.levels[P]=1
	s.map.sites[P]=Sim.BUILD_TIME
	s.map.block(P)
	s.map.open_gate(P)
	s.health[P]=s.capacity(P)-21

func exercise(game:Online)->void:
	var s:=game.root
	gate(s)
	var packet:=["mend",[],P.x,P.y,"",0]
	s.bank[0]=0
	assert(s.mend_cost(P)==2 and game.execute(0,packet).begins_with("Need"))
	assert(s.mend_crew(P)==0)
	s.bank[0]=5
	game.execute(0,packet)
	game.execute(0,packet)
	assert(s.mend_crew(P)==2)
	for i in 19: s.economy()
	assert(s.bank[0]==5)
	game.execute(0,["order",s.workers(),-1,-1,"Idle",0])
	s.economy()
	assert(s.bank[0]==5 and s.mend_crew(P)==0)
	game.execute(0,packet)
	game.execute(0,packet)
	Sim.War.hit(s.rival,s,Vector2(P),P,20)
	for i in 20: s.economy()
	assert(s.bank[0]==3 and s.mend_cost(P)==1 and s.health[P]==s.capacity(P)-1)
	for i in 20: s.economy()
	assert(s.bank[0]==2 and s.health[P]==s.capacity(P) and s.mend_crew(P)==0)
	s.health[P]-=44
	s.bank[0]=1
	game.execute(0,packet)
	game.execute(0,packet)
	for i in 20: s.economy()
	assert(s.bank[0]==0 and s.mend_crew(P)==0 and s.health[P]==s.capacity(P)-24)
	s.bank[0]=20
	game.execute(0,packet)
	s.demolish(P,"Gate")
	assert(s.mend_crew(P)==0 and not s.fell.has(P) and s.bank[0]==20)
	gate(s)
	game.execute(0,packet)
	Sim.War.hit(s.rival,s,Vector2(P),P,9999)
	assert(s.mend_crew(P)==0 and s.fell.has(P) and not s.map.gates.has(P))
	assert(s.mend_cost(P)==0 and s.bank[0]==20 and s.repair_price(P)[0]>0)

func _init()->void:
	var opts:={"humans":2,"bots":0,"realm":0,"map":0,"seed":73,"difficulty":2,"size":60,"names":["A","B"]}
	var host:=Online.new(opts,0)
	var guest:=Online.new(opts,1)
	exercise(host)
	exercise(guest)
	assert(host.checksum()==guest.checksum())
	var s:=Sim.new()
	s.start_war(0,1)
	s.health[s.home]-=51
	assert(Save.save(s,"mend_web"))
	assert(DirAccess.copy_absolute(ProjectSettings.globalize_path("user://mend_web"),ProjectSettings.globalize_path("res://build/mend.save"))==OK)
	s.mend(s.home)
	assert(s.mend_crew(s.home)==1)
	for i in 120: s.economy()
	assert(s.health[s.home]==s.capacity(s.home) and s.bank[0]==67)
	s.bank[0]=70
	gate(s)
	s.mend(P)
	for i in 12: s.economy()
	assert(Save.save(s,"mend_test"))
	s=Save.load_slot("mend_test")
	for i in 8: s.economy()
	assert(s.bank[0]==69 and s.health[P]==s.capacity(P)-1)
	var ai:Sim=s.rival
	gate(ai)
	ai.bank=[5,0,0,0]
	Sim.War.Strategy.initialize(ai)
	Sim.War.Strategy.economy(ai,1)
	assert(ai.mend_crew(P)==1)
	for i in 40: ai.economy()
	assert(ai.bank[0]==3 and ai.health[P]==ai.capacity(P))
	print("Standing repairs ALL PASSED")
	quit()
