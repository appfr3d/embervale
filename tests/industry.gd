extends SceneTree
const Sim=preload("res://sim/match.gd")
const Save=preload("res://sim/storage.gd")
const Online=preload("res://sim/online.gd")
const R=Sim.Research
const SITE:=Vector2i(18,22)

func production(kind:String,resource:int,base:int,conquest:bool)->void:
	var s:=Sim.new()
	if conquest: s.start_war(0,1)
	s.bank=[800,800,800,0]
	for level in [1,2]:
		s.levels[s.home]=level
		assert(not s.valid(SITE,kind))
		assert(s.build([1],SITE,kind)=="Upgrade the hall to level 3")
		assert(s.bank==[800,800,800,0] and not s.map.sites.has(SITE))
	assert(s.upgrade(s.home)=="Upgrading Hall")
	for tick in Sim.UPGRADE_TIME: s.economy()
	assert(s.build(s.workers(),SITE,kind)=="Foundation placed")
	var before:=s.bank.duplicate()
	var interval:=200 if conquest else 100
	for tick in 300:
		if s.levels.has(SITE): break
		s.economy()
	assert(s.levels.has(SITE) and s.map.farms[SITE]==0 and s.bank==before)
	for tick in interval-1: s.economy()
	assert(s.bank==before and s.earned==[0,0,0,0])
	assert(Save.save(s,"industry_test"))
	s=Save.load_slot("industry_test")
	s.economy()
	before[resource]+=base
	assert(s.bank==before and s.earned[resource]==base)
	for level in [2,3,4]:
		if level==4:
			assert(s.upgrade(SITE)=="Upgrade the hall first")
			s.levels[s.home]=4
		assert(s.upgrade(SITE)=="Upgrading "+kind)
		for tick in Sim.UPGRADE_TIME: s.economy()
		before=s.bank.duplicate()
		for tick in interval: s.economy()
		before[resource]+=base+(level-1)*base/2
		assert(s.bank==before and s.bank[3]==0)
	assert(s.demolish(SITE,kind)==kind+" demolished")
	for tick in interval: s.economy()
	assert(s.bank==before)

func fixture(stage:String,progress:float)->void:
	var s:=Sim.new()
	s.start_war(0,1)
	s.levels[s.home]=3
	s.health[s.home]=s.capacity(s.home)
	s.bank=[500,500,500,0]
	if stage in ["clear","quarry","scaffolds"]:
		for x in range(12,25):
			for y in range(12,25):
				s.map.nodes.erase(Vector2i(x,y))
	for p in [Vector2i(21,16),Vector2i(16,21),Vector2i(19,13),Vector2i(13,19)]:
		s.map.nodes.erase(p)
		s.map.block(p)
		s.structures[p]="Sawmill" if p.x>p.y else "Gold Mine"
		if stage=="quarry" and p.x>p.y: s.structures[p]="Stone Quarry"
		s.map.farms[p]=0
		s.map.sites[p]=Sim.BUILD_TIME*(1. if p.x+p.y>32 else progress)
		if p.x+p.y>32: s.levels[p]=1
		elif stage=="scaffolds":
			s.structures[p]="Stone Quarry"
			s.map.sites[p]=Sim.BUILD_TIME*(.1 if p.x<p.y else .9)
		s.health[p]=s.capacity(p)
	s.refresh()
	assert(Save.save(s,"industry_test"))
	assert(DirAccess.copy_absolute(ProjectSettings.globalize_path("user://industry_test"),ProjectSettings.globalize_path("res://build/industry-"+stage+".save"))==OK)

func online_production(o:Online)->void:
	var s:=o.root
	s.bank=[500,500,500,0]
	var p:=Vector2i(18,22)
	var packet:=["build",[1,2,3,4],p.x,p.y,"Gold Mine",0]
	assert(o.execute(0,packet)=="Upgrade the hall to level 3")
	s.levels[s.home]=3
	assert(o.execute(0,packet)=="Foundation placed")
	assert(o.execute(0,["study",[],18,18,"",R.SHAFTS])=="Studying Deep shafts")
	for tick in 900: o.tick()
	assert(s.earned[2]==20 and s.earned[3]==0)
	assert(o.execute(0,["study",[],18,18,"",R.SAWS])=="Excluded")

func _init()->void:
	var opts:={"humans":2,"bots":0,"realm":0,"map":0,"seed":73,"difficulty":2,"size":60,"names":["A","B"]}
	var host:=Online.new(opts,0)
	var guest:=Online.new(opts,1)
	online_production(host)
	online_production(guest)
	assert(host.checksum()==guest.checksum())
	for conquest in [false,true]:
		production("Sawmill",0,8,conquest)
		production("Gold Mine",2,4,conquest)
		production("Stone Quarry",1,6,conquest)
	fixture("early",.1)
	fixture("mid",.5)
	fixture("late",.9)
	fixture("clear",.5)
	fixture("quarry",.5)
	fixture("scaffolds",.5)
	print("Industry ALL PASSED")
	quit()
