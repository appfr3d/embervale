extends SceneTree
const Drill=preload("res://ui/first_siege.gd")
func _init()->void:
	var d:=Drill.new()
	assert(d.s.bank[3]==0 and d.s.train("Guard",d.barracks)!="Guard queued")
	var rider:=0
	var defender:=0
	for phase in Drill.DONE:
		if d.interactive():
			d.commit_order()
			assert(not d.running)
			d.select_group()
			assert(d.picked and not d.running)
			if phase==Drill.ATTACK:
				assert(d.party.size()==5 and d.s.units[d.party[0]].role=="Ram")
				rider=d.rider
				assert(rider in d.party)
			if phase==Drill.RECOVER: assert(d.party==[rider])
			if phase==Drill.DEFEND: assert(d.party==[defender])
			d.commit_order()
			assert(d.running)
			if phase==Drill.TRAIN:
				assert(d.s.earned[3]>=35 and d.s.bank[3]==d.s.earned[3]-35 and d.s.bank[2]==0)
			if phase==Drill.ATTACK: assert(d.s.units[rider].job=="Assault")
			if phase==Drill.DEFEND: assert(d.s.targets[defender]==d.raider)
		for i in 2000:
			d.advance()
			if d.stage!=phase: break
		if d.stage!=phase+1:
			printerr("First Siege stalled at ",phase)
			quit(1)
			return
		var before:=d.s.ticks
		d.advance()
		assert(before==d.s.ticks)
		match phase:
			Drill.EXPOSE: assert(not d.s.units.has(d.exposed) and d.s.crown.shot>0)
			Drill.SCOUT:
				var scout:Dictionary=d.s.units[d.scout]
				assert(scout.hp==scout.max_hp and scout.pos.distance_to(d.s.crown.fort)<7)
			Drill.TRAIN:
				defender=d.guard
				assert(d.s.trained==1 and d.s.units[defender].role=="Guard")
			Drill.STAFF: assert(d.s.garrison.has(d.tower) and d.s.darkness==4)
			Drill.DROP: assert(d.s.crown.owner==-1)
			Drill.RECOVER: assert(d.s.crown.pos==d.s.home and d.s.crown.owner==0)
			Drill.RAID: assert(d.s.crown.raid>0)
			Drill.DEFEND:
				assert(d.s.crown.raid==0 and d.s.crown.owner==0)
				assert(d.s.units[d.guard].pos.distance_to(d.s.home)<2.9)
				assert(d.s.units[defender].cool>0 and d.s.rival.units[d.raider].hp<d.s.rival.units[d.raider].max_hp)
	print("ALL PASSED")
	quit()
