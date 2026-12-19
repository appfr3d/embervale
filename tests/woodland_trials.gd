extends SceneTree
const Sim=preload("res://sim/match.gd")

func _init()->void:
	for seed_value in [73,117]:
		for faction in [0,1]:
			var s:=Sim.new(seed_value,60,2)
			s.start_war(faction,1-faction,[faction,1-faction])
			var rowan:Sim=s if faction==1 else s.rival
			var seen:={}
			for side in s.sides(): side.tactics.difficulty=4
			for tick in 24000:
				Sim.War.think(s,s.rival)
				s.step()
				if tick%20==0:
					for u in rowan.units.values():
						if u.role=="Thornbow": seen[u.id]=true
				if s.result: break
			print("Wildwood ",seed_value," Rowan seat ",rowan.seat," at ",s.ticks," outcome for seat 0 ",s.result," Thornbows ",seen.size()," studies ",rowan.studies.done," Hall ",rowan.levels.get(rowan.home,0))
	quit()
