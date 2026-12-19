extends SceneTree
const Sim=preload("res://sim/match.gd")
const Save=preload("res://sim/storage.gd")
const P:=Vector2i(22,18)

func breach(level:int)->int:
	var s:=Sim.new()
	s.start_war(1,2)
	s.rival.units.clear()
	s.structures[P]="Wall"
	s.levels[P]=level
	s.health[P]=s.capacity(P)
	s.map.sites[P]=Sim.BUILD_TIME
	s.map.block(P)
	s.map.block(P+Vector2i.RIGHT,false)
	var id:int=s.rival.next_id
	s.rival.spawn(P+Vector2i.RIGHT,"Ram")
	s.rival.refresh()
	s.rival.targets[id]=P
	for tick in 160:
		Sim.War.advance(s.rival,s)
		if not s.health.has(P):
			assert(s.fell[P].level==level)
			if level==3:
				s.bank=[200,200,100,0]
				var cost:=s.repair_price(P)
				assert(s.repair(P)=="Foundation placed")
				assert(s.bank[0]==200-cost[0] and s.bank[1]==200-cost[1])
				for i in 460: s.economy()
				assert(s.levels[P]==3 and s.health[P]==400)
			return tick
	return -1

func _init()->void:
	assert(breach(2)==56 and breach(3)==84)
	var s:=Sim.new()
	s.start_war(0,1)
	s.bank=[250,200,150,0]
	s.levels[s.home]=2
	s.health[s.home]=s.capacity(s.home)
	for x in range(14,26):
		for y in range(14,26):
			var q:=Vector2i(x,y)
			if s.map.nodes.erase(q): s.map.block(q,false)
	var line:=s.wall_cells(P+Vector2i.UP*2,P+Vector2i.DOWN*2)
	assert(s.fortify([1,2],line)=="Wall started")
	for tick in 600: s.economy()
	for q in line:
		assert(s.upgrade(q).begins_with("Upgrading"))
	for tick in Sim.UPGRADE_TIME: s.economy()
	assert(s.price(P)==[30,20,10] and s.upgrade(P)=="Upgrade the hall first")
	s.levels[s.home]=3
	s.health[s.home]=s.capacity(s.home)
	s.bank=[500,500,500,0]
	for q in line:
		if q!=P: assert(s.upgrade(q).begins_with("Upgrading"))
	for tick in Sim.UPGRADE_TIME: s.economy()
	assert(s.levels[P+Vector2i.UP]==3 and s.health[P+Vector2i.UP]==480)
	assert(s.build([1],P,"Gate")=="Foundation placed")
	for tick in 400: s.economy()
	var a:=P+Vector2i.LEFT
	var b:=P+Vector2i.RIGHT
	assert(s.map.route(a,b,0).has(P) and not s.rival.map.route(a,b,0).has(P))
	for q in [Vector2i(23,20),Vector2i(24,20),Vector2i(18,22),Vector2i(16,20),Vector2i(15,20),Vector2i(14,20)]:
		s.structures[q]="Wall"
		s.levels[q]=2 if q.x<=16 else 3
		s.health[q]=s.capacity(q)
		s.map.sites[q]=Sim.BUILD_TIME
		s.map.block(q)
	s.refresh()
	assert(Save.save(s,"stone_test"))
	assert(DirAccess.copy_absolute(ProjectSettings.globalize_path("user://stone_test"),ProjectSettings.globalize_path("res://build/stone.save"))==OK)
	var old:=Save.pack(s)
	old.erase("stone_walls")
	var post:=P+Vector2i.UP
	old.health[post]=340
	Save.restore(s,old)
	assert(s.health[post]==460)
	Save.restore(s,Save.pack(s))
	assert(s.health[post]==460)
	print("Stone walls ALL PASSED")
	quit()
