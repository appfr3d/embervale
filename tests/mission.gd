extends SceneTree
const Game=preload("res://ui/game.gd")
const Campaign=preload("res://ui/campaign.gd")

func _init()->void:
	check.call_deferred()

func check()->void:
	var g:=Game.new()
	root.add_child(g)
	g.set_process(false)
	var campaign:=Campaign.new("user://mission_test_%d_"%Time.get_ticks_usec())
	g.hud.campaign=campaign
	g.reset(campaign.launch())
	g.hud.layout()
	assert(campaign.mission_badge()=="!")
	g.command("raid_notice")
	assert(not g.hud.mission_open and campaign.mission_badge()=="!")
	var rows:=campaign.checklist()
	assert(rows.size()==6 and rows[0].status=="9 / 25" and rows[1].status=="2 / 12")
	assert(rows[2].region=="east" and rows[3].region=="south")
	assert(rows[4].optional and rows[5].optional and not rows[5].failed)
	for was_paused in [true,false]:
		g.hud.paused=was_paused
		g.command("mission")
		assert(g.hud.mission_open and not g.can_zoom() and campaign.mission_badge()=="")
		var before:=g.sim.ticks
		g._process(.25)
		assert(g.sim.ticks==before)
		g.command("pause")
		g.command("mission_close")
		assert(g.hud.paused==was_paused and not g.hud.mission_open)
		g._process(.25)
		assert((g.sim.ticks==before)==was_paused)
	var key:=InputEventKey.new()
	key.keycode=KEY_M
	key.pressed=true
	g.score.unlocked=true # Keep simulated keyboard input from starting ambient audio.
	g._input(key)
	assert(g.hud.mission_open)
	g.command("locate:south")
	assert(g.camera==g.project(g.sim.scenario.cells.south) and not g.hud.mission_open)
	g.sim.scenario.done.force=1
	assert(campaign.mission_badge()=="1")
	g.sim.scenario.done.east=2
	g.sim.scenario.done.refuge=3
	assert(campaign.mission_badge()=="3")
	g.sim.units.erase(3)
	g.sim.spawn(Vector2i(20,18),"Archer")
	rows=campaign.checklist()
	assert(rows[1].done and rows[2].done and rows[2].region=="")
	assert(rows[4].done and rows[5].failed)
	g.command("mission")
	assert(campaign.mission_badge()=="")
	g.reset(Game.Sim.new())
	assert(not g.hud.mission_open and not g.hud.in_campaign())
	g.start_lesson()
	assert(g.sim.guided and g.has_mission() and not g.hud.in_campaign())
	g._input(key)
	assert(g.hud.mission_open and g.sim.lesson_seen==0)
	var lesson_tick:=g.sim.ticks
	g.command("locate:camp")
	g._process(.25)
	assert(g.hud.mission_open and g.sim.ticks==lesson_tick)
	g.command("mission_close")
	g.sim.earned[0]=20
	g._process(.1)
	assert(g.sim.scenario.done.has("timber") and "20 timber" in g.hud.toast)
	g.command("mission")
	assert(g.sim.lesson_seen==1)
	g.command("mission_close")
	g.command("skip_lesson")
	assert(not g.has_mission() and not g.sim.scenario)
	g.free()
	check_alerts()
	print("Mission overlay ALL PASSED")
	quit()

func check_alerts()->void:
	var prefix:="user://mission_alerts_%d_"%Time.get_ticks_usec()
	var c:=Campaign.new(prefix)
	var s:=c.launch()
	assert(c.mission_badge()=="!" and c.raid_notice()=="Raid from the east in 75s")
	c.mark_read()
	assert(s.order([9],"Move",s.scenario.cells.village))
	for i in 120: s.step()
	assert(c.mission_badge()=="1" and c.save())
	var legacy:=c.profile.duplicate(true)
	legacy.run.erase("seen_completed")
	assert(c.valid(legacy))
	legacy.run.seen_completed=2
	assert(not c.valid(legacy))
	c=Campaign.new(prefix)
	s=c.launch(true)
	assert(c.mission_badge()=="1")
	c.mark_read()
	assert(c.save())
	c=Campaign.new(prefix)
	s=c.launch(true)
	assert(c.mission_badge()=="")
	s.ticks=1500
	assert(c.raid_notice()=="Incoming raid from the east")
	s.ticks=1900
	assert(c.raid_notice()=="Raid from the south in 55s")
	s.ticks=17000
	assert(c.raid_notice()=="Siege • east + south in 50s")
	s.ticks=18000
	assert(c.raid_notice()=="Incoming siege • east + south")
	s.ticks=18400
	assert(c.raid_notice().is_empty())
	s=c.retry()
	assert(c.mission_badge()=="!")
	s.rival.structures.erase(s.scenario.cells.east)
	assert(c.raid_notice()=="Raid from the south in 150s")
	s.rival.structures.erase(s.scenario.cells.south)
	assert(c.raid_notice().is_empty())
	for suffix in ["",".bak"]: DirAccess.remove_absolute(c.path+suffix)
