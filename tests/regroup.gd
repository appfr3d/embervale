extends SceneTree
const Sim=preload("res://sim/match.gd")

func _init()->void:
	var s:=Sim.new(73)
	s.start_war(0,1)
	var bot:Sim=s.rival
	bot.tactics.difficulty=4
	var first:=0
	var next_id:=0
	for i in 22000:
		s.step()
		if not first and bot.tactics.get("waves",0)==1:
			first=s.ticks
			next_id=bot.next_id
			# Remove the first sortie without giving either side any resources.
			var party:Array=bot.tactics.squads.keys()
			if party.is_empty(): break
			for id:int in party:
				if bot.units.has(id): Sim.War.wound(bot,bot.units[id],bot.units[id].hp)
			print("Lost ",party.size()," at ",first)
		elif first and bot.tactics.waves>=2:
			for id:int in bot.tactics.squads:
				if id>=next_id and bot.units.has(id) and bot.units[id].job=="March":
					print("Replacement ",bot.units[id].role," marching at ",s.ticks)
					print("ALL PASSED")
					quit()
					return
		if s.result!="": break
	push_error("No replacement raid")
	quit(1)
