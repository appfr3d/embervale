extends SceneTree
const Sim=preload("res://sim/match.gd")

func _init()->void:
	for difficulty in [2,4]:
		for seed_value in [73,117]:
			for faction in [0,1]:
				var s:=Sim.new(seed_value,60,2)
				s.start_war(faction,1-faction,[faction,1-faction])
				var contact:=[-1,-1]
				for side in s.sides(): side.tactics.difficulty=difficulty
				for tick in 24000:
					Sim.War.think(s,s.rival)
					s.step()
					for side in [s,s.rival]:
						if contact[side.seat]<0 and side.tactics.has("keep"): contact[side.seat]=s.ticks
					if s.result: break
				print(difficulty," ",seed_value," ",faction," ",contact," ",s.tactics.get("switches",0)+s.rival.tactics.get("switches",0)," ",s.ticks," ",s.result if s.result else "stalled")
	quit()
