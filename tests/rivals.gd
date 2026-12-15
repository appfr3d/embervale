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
		for tick in 30000:
			Sim.War.think(s,s.rival)
			s.step()
			if s.result!="": break
		var a:int=s.health[s.home]
		var b:int=s.rival.health[s.rival.home]
		print("Seed ",seed_value," ",s.result," at ",s.ticks/20,"s, halls ",a," / ",b,", trained ",s.trained," / ",s.rival.trained,", income ",s.earned," / ",s.rival.earned)
		if s.result=="" or mini(s.trained,s.rival.trained)==0 or mini(s.earned.min(),s.rival.earned.min())==0:
			failed+=1
			print("Stall ",s.tactics," / ",s.rival.tactics," buildings ",s.structures," / ",s.rival.structures)
	failed+=free_for_all()
	if not failed: print("ALL PASSED")
	quit(failed)

func free_for_all()->int:
	var s:=Sim.new(117,80,2,2)
	s.start_war(0,1)
	for side in s.sides(): side.tactics.difficulty=4
	var walls:=[0,0,0]
	for tick in 30000:
		Sim.War.think(s,s.third if s.rival.eliminated else s.rival)
		s.step()
		if tick%100==0:
			for side in s.sides():
				walls[side.seat]=maxi(walls[side.seat],side.structures.values().count("Wall"))
		if s.result!="": break
	var waves:=[s.tactics.waves,s.rival.tactics.waves,s.third.tactics.waves]
	print("Wildwood 117 ",s.result," at ",s.ticks/20,"s. Peak walls ",walls,". Waves ",waves)
	return int(s.result=="" or walls.min()<8 or waves.min()<1)
