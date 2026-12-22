extends RefCounted

# Seed 73 has a natural crossing at the western bend. Only this scenario
# concentrates gold on the far bank, so earned gold measures real deliveries.
const RIVER:={"seed":73,"ford":Vector2i(13,11),"cache":Vector2i(13,7),"goal":30,"limit":6000}

static func prepare(s:RefCounted,rules:Dictionary=RIVER)->void:
	s.guided=true
	s.river={"rules":rules.duplicate(),"scouted":false,"outcome":""}
	var ford:Vector2i=rules.ford
	for p:Vector2i in s.map.nodes.keys():
		if s.map.nodes[p].kind==2 or (abs(p.x-ford.x)<=1 and p.y>=rules.cache.y and p.y<=s.home.y):
			s.map.nodes.erase(p)
			s.map.block(p,false)
	s.map.add_node(rules.cache,2,5)
	s.vision_nodes.clear()
	s.map.explored.clear()
	s.refresh()

static func advance(s:RefCounted)->void:
	var state:Dictionary=s.river
	if state.outcome!="": return
	if not state.scouted:
		for u:Dictionary in s.units.values():
			if s.cell(u).distance_to(state.rules.ford)<=1.5:
				state.scouted=true
				s.event="Ford found • follow the path up-right to gold"
				break
	if state.scouted and s.earned[2]>=state.rules.goal:
		state.outcome="complete"
	elif s.ticks>=state.rules.limit:
		state.outcome="failed"
	if state.outcome!="": s.event="Beyond the River • "+state.outcome

static func unlocked(s:RefCounted)->int:
	if not s.guided: return 1
	if s.river:
		return 3 if s.river.rules==RIVER and s.river.outcome=="complete" else 1
	if s.earned[3]>0 and s.earned[0]>0 and s.trained>=2:
		for p in s.levels:
			if s.kind_at(p)=="Cottage": return 2
	return 1
