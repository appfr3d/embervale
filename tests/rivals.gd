extends SceneTree
# Optional longer stress test. Give the player the same planner as the NPC.
const Sim=preload("res://sim/match.gd")

func _init()->void:
	var failed:=0
	for seed_value in [73,42,109]:
		var s:=Sim.new(seed_value)
		s.start_war(seed_value%3,(seed_value+1)%3)
		s.tactics.difficulty=4
		s.rival.tactics.difficulty=4
		for tick in 14400:
			Sim.War.think(s,s.rival)
			s.step()
			if s.result!="": break
		var a:int=s.health[s.home]
		var b:int=s.rival.health[s.rival.home]
		print("Seed ",seed_value," ",s.result," at ",s.ticks/20,"s, halls ",a," / ",b,", trained ",s.trained," / ",s.rival.trained,", income ",s.earned," / ",s.rival.earned)
		if s.result=="" or mini(s.trained,s.rival.trained)==0 or mini(s.earned.min(),s.rival.earned.min())==0:
			failed+=1
			print("Stall ",s.tactics," / ",s.rival.tactics," buildings ",s.structures," / ",s.rival.structures)
	if not failed: print("ALL PASSED")
	quit(failed)
