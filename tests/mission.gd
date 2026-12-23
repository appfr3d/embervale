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
	var rows:=campaign.checklist()
	assert(rows.size()==6 and rows[0].status=="9 / 25" and rows[1].status=="2 / 12")
	assert(rows[2].region=="east" and rows[3].region=="south")
	assert(rows[4].optional and rows[5].optional and not rows[5].failed)
	for was_paused in [true,false]:
		g.hud.paused=was_paused
		g.command("mission")
		assert(g.hud.mission_open and not g.can_zoom())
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
	g.sim.scenario.done={"force":1,"east":2,"refuge":3}
	g.sim.units.erase(3)
	g.sim.spawn(Vector2i(20,18),"Archer")
	rows=campaign.checklist()
	assert(rows[1].done and rows[2].done and rows[2].region=="")
	assert(rows[4].done and rows[5].failed)
	g.command("mission")
	g.reset(Game.Sim.new())
	assert(not g.hud.mission_open and not g.hud.in_campaign())
	g.free()
	print("Mission overlay ALL PASSED")
	quit()
