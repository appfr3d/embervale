extends SceneTree
const Sim=preload("res://sim/match.gd")
const Planner=Sim.War.Strategy
const F=Planner.Frontiers
const P:=Vector2i(40,39)

func _init()->void:
	var s:=Sim.new(73,80,2,2)
	s.start_war(0,1)
	Planner.initialize(s)
	var t:=s.tactics
	var first:Vector2i=s.rival.home
	var second:Vector2i=s.third.home
	s.memory[first]="Hall"
	s.memory[second]="Hall"
	var initial:=F.objective(s,false)
	var route:=F.lookout(s,s.home,P)
	var q:=P+Vector2i.LEFT*4
	s.rival.structures[q]="Watchtower"
	s.rival.health[q]=200
	s.map.block(q)
	Sim.War.observe(s,s.rival)
	assert(not s.memory.has(q) and F.lookout(s,s.home,P)==route and F.objective(s,false)==initial)
	s.map.visible[q]=true
	Sim.War.observe(s,s.rival)
	assert(F.risk(s,P,false)==6.)
	s.map.visible.erase(q)
	s.rival.health.erase(q)
	Sim.War.observe(s,s.rival)
	assert(F.risk(s,P,false)==6.)
	s.map.visible[q]=true
	Sim.War.observe(s,s.rival)
	assert(F.risk(s,P,false)==0.)
	t.missed=route
	assert(F.lookout(s,s.home,P)!=route)
	t.erase("missed")
	for x in range(-8,9):
		for y in range(-8,9): s.map.explored[P+Vector2i(x,y)]=true
	assert(F.lookout(s,s.home,P)!=P)
	s.memory[initial+Vector2i.UP]="Wall"
	t.sortie=[s.next_id]
	t.last_goal=initial
	s.spawn(s.home+Vector2i(2,0),"Ram")
	F.regroup(s)
	assert(not t.has("failed"))
	s.units.erase(t.sortie.front())
	F.regroup(s)
	assert(t.need_ram and t.failed==initial and F.objective(s,false)!=initial)
	var scout:int=s.units.keys().back()
	assert(s.units[scout].role=="Explorer")
	t.wait=0
	t.route=[P,Vector2i(25,25)]
	t.scout_index=0
	t.erase("keep")
	for x in range(-8,9):
		for y in range(-8,9): s.map.block(P+Vector2i(x,y))
	Planner.scout(s)
	assert(t.has("missed"))
	for x in range(-4,5):
		for y in range(-4,5): s.map.block(Vector2i(25+x,25+y),false)
	Planner.scout(s)
	assert(not t.has("missed") and not s.units[scout].route.is_empty())
	print("Frontier scoring ALL PASSED")
	quit()
