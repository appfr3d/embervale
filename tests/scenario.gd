extends SceneTree
const Sim=preload("res://sim/match.gd")
const Rules=preload("res://sim/scenario.gd")
const Save=preload("res://sim/storage.gd")

func start(d:Dictionary)->Sim:
	var s:=Sim.new()
	var error:=Rules.prepare(s,d)
	assert(error=="",error)
	assert(s.ticks==0 and not s.scenario.done and not s.scenario.fired)
	return s

func resume(s:Sim)->Sim:
	assert(Save.save(s,"scenario_test"))
	return Save.load_slot("scenario_test")

func finish(s:Sim,copy:Sim)->void:
	for i in 2400:
		if s.result!="": break
		s.step()
		copy.step()
	assert(s.result=="Victory" and copy.result==s.result)
	assert(s.scenario==copy.scenario and s.ticks==copy.ticks)
	for side in s.sides():
		var other:Sim=copy.sides()[side.seat]
		assert(side.units==other.units and side.health==other.health and side.bank==other.bank)
	assert(Sim.Chronicles.unlocked(s)==1)

func _init()->void:
	var ford:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(Rules.FORD))
	var crossing:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(Sim.Chronicles.CROSSING))
	assert(Rules.validate(crossing)=="")
	crossing.objectives[0].resource=4
	assert("resource" in Rules.validate(crossing))
	crossing.objectives[0].resource=0
	crossing.objectives[2].building="Unknown"
	assert("building" in Rules.validate(crossing))
	var hold:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(Rules.HOLD))
	for edit in [{"version":2},{"map_revision":2},{"objectives":[]},{"script":"run"},{"waves":hold.waves},{"deadline":0}]:
		var bad:=ford.duplicate(true)
		bad.merge(edit,true)
		assert(Rules.validate(bad).contains(edit.keys()[0]))
	var broken:=ford.duplicate(true)
	broken.objectives[0].after="supply"
	assert(Rules.validate(broken).contains("objectives[0].after"))
	broken.objectives[0].after=""
	broken.objectives[1].region="missing"
	assert(Rules.validate(broken).contains("objectives[1].region"))
	broken.objectives[1].region="ford"
	assert(Rules.prepare(Sim.new(),broken).contains("regions.ford"))
	for goal in [30,10]:
		ford.objectives[1].amount=goal
		var s:=start(ford)
		s.bank[2]=100
		assert(s.order([1],"Move",Vector2i(13,11)))
		for i in 350: s.step()
		assert(s.scenario.done.has("scout"))
		assert(s.order([1],"Gather",Vector2i(13,7)))
		for i in 600:
			s.step()
			if s.units[1].load==10: break
		assert(s.units[1].load==10 and not s.scenario.delivered and not s.result)
		finish(s,resume(s))
		assert(s.earned[2]==goal)
	# A different deposit of the same kind cannot satisfy this objective.
	var other:=start(ford)
	other.map.add_node(Vector2i(21,18),2,5)
	assert(other.order([1],"Gather",Vector2i(21,18)))
	for i in 450: other.step()
	assert(other.earned[2]>=10 and not other.scenario.delivered.has(Vector2i(13,7)))
	# A pre-engine lesson saved while carrying ore resumes without restarting.
	var legacy:=Sim.new()
	Sim.Chronicles.prepare(legacy)
	legacy.river.scouted=true
	legacy.earned[2]=10
	legacy.units[1].kind=2
	legacy.units[1].load=5
	legacy.scenario={}
	legacy=resume(legacy)
	assert(legacy.scenario.done.has("scout") and legacy.scenario.delivered[Vector2i(13,7)]==10)
	assert(legacy.units[1].sources[Vector2i(13,7)]==5)
	ford.deadline=3
	var lost:=start(ford)
	for i in 3: lost.step()
	assert(lost.result=="Defeat")
	for at in [20,80]:
		hold.waves[0].tick=at
		var s:=start(hold)
		assert(s.side_color!=s.rival.side_color)
		for i in at: s.step()
		assert(s.scenario.fired=={"first":at} and s.rival.units[1].job=="March")
		finish(s,resume(s))
		assert(s.scenario.fired.second==240 and s.ticks==600)
	var exposed:=hold.duplicate(true)
	exposed.seats[0].units=[]
	var undefended:=start(exposed)
	undefended.health[undefended.home]=1
	for i in 600: undefended.step()
	assert(undefended.result=="Defeat" and undefended.health[undefended.home]<=0)
	var siege:=start(hold)
	siege.rival.health[siege.rival.home]=0
	for i in 599: siege.step()
	assert(siege.result=="")
	siege.health[siege.home]=0
	siege.step()
	assert(siege.result=="Defeat")
	print("Scenario ALL PASSED")
	quit()
