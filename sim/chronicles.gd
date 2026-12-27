extends RefCounted

# Seed 73 has a natural crossing at the western bend. Only this scenario
# concentrates gold on the far bank, so earned gold measures real deliveries.
const RIVER:={"seed":73,"ford":Vector2i(13,11),"cache":Vector2i(13,7),"goal":30,"limit":6000}

const Scenario=preload("res://sim/scenario.gd")

const CROSSING="res://scenarios/crossing.json"

static func begin(s:RefCounted,realm:int=0)->String:
	var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(CROSSING))
	d.seats[0].realm=realm
	d.seats[1].realm=(realm+1)%3
	var error:=Scenario.prepare(s,d)
	if not error: s.guided=true
	return error

static func definition(rules:Dictionary)->Dictionary:
	var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(Scenario.FORD))
	d.objectives[1].amount=rules.goal
	d.deadline=rules.limit
	return d

static func prepare(s:RefCounted,rules:Dictionary=RIVER)->void:
	var error:=Scenario.prepare(s,definition(rules))
	if error:
		push_error(error)
		return
	s.guided=true
	s.river={"rules":rules.duplicate(),"scouted":false,"outcome":""}

# Old lessons had only one gold source. Keep orders and terrain intact.
static func migrate(s:RefCounted)->void:
	var r:Dictionary=s.river
	s.scenario=Scenario.initial_state(definition(r.rules))
	s.scenario.outcome=r.outcome
	if r.scouted: s.scenario.done.scout=s.ticks
	if r.outcome=="complete": s.scenario.done.supply=s.ticks
	s.scenario.delivered[r.rules.cache]=s.earned[2]
	for u in s.units.values():
		if u.kind==2 and u.load: u.sources={r.rules.cache:u.load}

static func advance(s:RefCounted)->void:
	if s.river.outcome!="": return
	if not s.river.scouted and s.scenario.done.has("scout"):
		s.river.scouted=true
		s.event="Ford found • follow the path up-right to gold"
	s.river.outcome=s.scenario.outcome
	if s.river.outcome!="": s.event="Beyond the River • "+s.river.outcome

static func unlocked(s:RefCounted)->int:
	if not s.guided or (s.scenario and not s.river): return 1
	if s.river:
		return 3 if s.river.rules==RIVER and s.river.outcome=="complete" else 1
	if s.earned[3]>0 and s.earned[0]>0 and s.trained>=2:
		for p in s.levels:
			if s.kind_at(p)=="Cottage": return 2
	return 1
