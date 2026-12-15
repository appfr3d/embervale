extends RefCounted
# Recorded strategy expressed only in ordinary player commands. Used by Watch and CI.
const Sim=preload("res://sim/match.gd")
const War=Sim.War
const KEEP=War.KEEP
const V=Sim.Valley
const FORGE=Vector2i(20,15)
const BARRACKS=Vector2i(22,17)
const RANGE=Vector2i(18,22)
const TOWER=Vector2i(21,23)

var s:=Sim.new(73)
var launched:=false
var assault_tick:=-1
var plans:=[[Vector2i(22,21),"Cottage"],[BARRACKS,"Barracks"],[Vector2i(16,15),"Farm"],[FORGE,"Forge"],[Vector2i(14,16),"Cottage"],[RANGE,"Range"],[TOWER,"Watchtower"]]

func _init()->void:
	s.start_war(0,1)
	s.rival.tactics.difficulty=1
	s.build([1],Vector2i(15,20),"Farm")
	s.order([2,3,4],"Gather",V.START[0])
	s.order([5],"Move",Vector2i(43,38))

func advance()->void:
	var tick:=s.ticks
	if tick==320:
		s.order([1],"Gather",V.START[2])

	if tick%20==0:
		if s.levels[s.home]==1 and s.levels.has(BARRACKS): s.upgrade(s.home)
		if plans.size() and s.units.has(2) and s.units[2].job not in ["Build","Defending"]:
			var job:Array=plans[0]
			if s.build([2],job[0],job[1])=="Foundation placed":
				plans.pop_front()
		for id in s.workers():
			if s.units[id].job=="Idle":
				var resource:int=2 if id==1 and s.earned[2]<160 else (1 if id==2 and s.earned[1]<100 else 0)
				for p in s.map.visible:
					if s.map.nodes.has(p) and s.map.nodes[p].kind==resource:
						s.order([id],"Gather",p)
						break
		if not s.queues.has(FORGE):
			if s.levels.has(FORGE) and s.troops(false).filter(func(id:int)->bool:return s.units[id].role=="Ram").size()<6:
				s.train("Ram",FORGE)
			elif s.levels.has(BARRACKS) and s.levels.has(FORGE) and not s.queues.has(BARRACKS): s.train("Guard",BARRACKS)
		if not launched and s.troops(false).size()>=6:
			launched=true
			assault_tick=tick
			s.order(s.troops(),"Move",Vector2i(47,48))
		if launched and s.map.visible.has(KEEP):
			for id in s.troops():
				if not s.targets.get(id) is Vector2i or s.targets[id]!=KEEP: War.attack(s,s.rival,[id],KEEP)
	s.step()
