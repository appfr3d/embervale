extends SceneTree
const Sim=preload("res://sim/match.gd")
const Campaign=preload("res://ui/campaign.gd")
var prefix:="user://exiles_test_%d_"%Time.get_ticks_usec()

func _init()->void:
	var c:=Campaign.new(prefix)
	var s:=c.standalone("exiles")
	assert(s.units.size()==9 and s.workers().size()==6 and s.troops(false).size()==2)
	assert(s.bank[3]==0 and s.train("Guard",s.scenario.cells.barracks)=="Need 35 food")
	assert(s.scenario.done.is_empty() and c.profile.wins.is_empty())
	for t in 8000:
		s.step()
		if s.result: break
	assert(s.result=="Defeat" and s.health[s.home]<=0)
	print("Hands off defeat at ",s.ticks)
	var broken:Dictionary=s.scenario.definition.duplicate(true)
	broken.waves[0].source="village"
	assert(Sim.Scenario.validate(broken).contains("waves[0].source"))
	broken=s.scenario.definition.duplicate(true)
	broken.objectives[5].units=[999]
	assert(Sim.Scenario.validate(broken).contains("objectives[5].units"))
	for early in [true,false]: play(early)
	print("Exiles ALL PASSED")
	quit()

func play(early:bool)->void:
	var slot:=prefix+str(early)
	var c:=Campaign.new(slot)
	var s:=c.launch()
	assert(s and not c.replay and not s.guided)
	assert(c.raid_notice()=="Raid from the east in 75s")
	# One builder expands food production, housing and military capacity.
	var projects:=[["Farm",Vector2i(18,22)],["Farm",Vector2i(16,24)],["Farm",Vector2i(13,17)],["Cottage",Vector2i(23,20)],["Range",Vector2i(20,23)],["Cottage",Vector2i(14,23)],["Cottage",Vector2i(23,15)],["Cottage",Vector2i(17,14)]]

	s.order([9],"Move",s.scenario.cells.village)
	s.auto_gather([1,2,5,6],0)
	s.auto_gather([7],2)
	var last:=-500
	for t in 18000:
		# On the second run keep the original archers away from the front.
		if not early and t==1600: assert(s.order([3,4],"Move",Vector2i(6,18)))
		if t==3100:
			assert(c.save())
			c=Campaign.new(slot)
			s=c.launch(true)
			assert(s and s.ticks==t and s.scenario.fired.size()==2)
		if t%100==0:
			if projects and s.units.has(8) and s.units[8].job=="Idle":
				var a:Array=projects[0]
				var msg:=s.build([8],a[1],a[0])
				if msg=="Foundation placed": projects.pop_front()
				else: assert(msg.begins_with("Need"),msg)
			if not s.queues.has(s.scenario.cells.barracks): s.train("Guard",s.scenario.cells.barracks)
			if not s.queues.has(Vector2i(20,23)): s.train("Archer",Vector2i(20,23))
			var troops:=s.troops(false)
			if not early:
				troops.erase(3)
				troops.erase(4)
			if t-last>480 and troops.size()>=(10 if early else 16):
				for key in ["east","south"]:
					if s.scenario.done.has(key): continue
					s.War.march(s,troops,s.scenario.cells[key])
					last=t
					break
		# The east barracks is down before the third wave in this opening.
		if early and t==4799:
			assert(s.scenario.done.has("east"))
			var before:int=s.rival.next_id
			s.step()
			assert(s.rival.next_id==before)
			continue
		# Save 5.5 seconds before the population goal for the browser pause check.
		if early and t==7120:
			assert(c.save())
			var file:=FileAccess.open("res://build/exiles.save",FileAccess.WRITE)
			file.store_buffer(FileAccess.get_file_as_bytes(c.path))
			file.close()
		s.step()
		if s.result: break
	print("Early attack " if early else "Build first ",s.result," tick ",s.ticks," trained ",s.trained," ",s.scenario.done)
	assert(s.won and s.trained>=10 and s.scenario.done.has_all(["people","force","east","south","refuge"]))
	assert((s.scenario.done.people>s.scenario.done.south)==early)
	assert(c.save())
	assert(c.profile.wins.exiles.flags.has("settlers")== (not early))
	assert(c.launch().ticks==0 and c.replay)
	assert(c.retry().units.size()==9)
	for suffix in ["",".bak"]: DirAccess.remove_absolute(c.path+suffix)
