extends SceneTree
# Long-form balance regression. Both sides pay normal costs and scout normally.
const Sim=preload("res://sim/match.gd")
func _init()->void:
	var errors:=0
	for count in [1,2]:
		var s:=Sim.new(73 if count==1 else 42,60,0,count)
		s.start_war(0,1)
		s.Crown.setup(s)
		for team in s.sides(): team.tactics.difficulty=4
		var breached:=false
		var last:=-1
		for tick in 24000:
			Sim.War.think(s,s.third if s.rival.eliminated else s.rival)
			s.step()
			if s.crown.hp==0 and not breached:
				print("Breach ",s.ticks/20,"s")
				breached=true
			if s.crown.owner!=last:
				last=s.crown.owner
				print("Bearer realm ",last," at ",s.ticks/20,"s")
			if s.result: break
		print(count+1," realms, ",s.result," at ",s.ticks/20,"s, Crown winner ",s.crown.winner)
		if not s.result or not breached or (count==1 and s.crown.winner<0): errors+=1
	if not errors: print("ALL PASSED")
	quit(errors)
