extends SceneTree

const Campaign=preload("res://ui/campaign.gd")
const Sim=Campaign.Sim
const Game=preload("res://ui/game.gd")
class TestGame extends Game:
	func resize()->void: pass

func cross(s:Sim)->void:
	assert(s.order([1],"Move",Vector2i(13,11)))
	for t in 350: s.step()
	assert(s.scenario.done.has("scout"))
	assert(s.order([1],"Gather",Vector2i(13,7)))

func win(s:Sim)->void:
	for t in 4000:
		if s.result: break
		s.step()
	assert(s.won and s.scenario.outcome=="complete")

func run(prefix:String,bonus:bool)->void:
	var c:=Campaign.new(prefix,"res://scenarios/preview.json")
	assert(c.profile.wins.is_empty() and c.selected==0)
	c.selected=1
	assert(not c.launch())
	var practice:=c.standalone("stand",{"escort":true,"unknown":true})
	assert(practice.units.size()==3)
	win(practice)
	assert(not c.save() and not FileAccess.file_exists(c.path))
	c.selected=0
	var s:=c.launch()
	assert(c.save())
	if not bonus:
		for t in 3400: s.step()
	cross(s)
	assert(c.save())
	var resumed:=Campaign.new(prefix,"res://scenarios/preview.json")
	s=resumed.launch(true)
	assert(s and s.ticks==(350 if bonus else 3750))
	win(s)
	assert(resumed.save() and resumed.committed)
	var first:=resumed.profile.duplicate(true)
	assert(resumed.save() and resumed.profile==first)
	c=Campaign.new(prefix,"res://scenarios/preview.json")
	assert(c.selected==1 and c.incoming(1).has("escort")==bonus)
	c.difficulty=1 if bonus else 0
	s=c.launch()
	var count:=4 if bonus else 2
	assert(s.units.size()==count)
	var opening:=s.units.duplicate(true)
	for i in 100: s.step()
	assert(c.save())
	if bonus:
		var file:=FileAccess.open("res://build/campaign.save",FileAccess.WRITE)
		file.store_buffer(FileAccess.get_file_as_bytes(c.path))
		file.close()
	var forged:=c.profile.duplicate(true)
	forged.run.entry.flags.unknown=true
	assert(not c.valid(forged))
	forged=c.profile.duplicate(true)
	forged.run.save.player.scenario.definition.id="copy"
	assert(not c.valid(forged))
	var checkpoint:=FileAccess.get_file_as_bytes(c.path)
	c.selected=0
	s=c.launch()
	assert(c.replay)
	cross(s)
	win(s)
	assert(c.save() and FileAccess.get_file_as_bytes(c.path)==checkpoint)
	c=Campaign.new(prefix,"res://scenarios/preview.json")
	s=c.launch(true)
	assert(s.ticks==100 and s.scenario.fired.has("first"))
	s.health[s.home]=0
	s.step()
	assert(not s.won and c.save() and not c.profile.run and c.profile.wins==first.wins)
	s=c.retry()
	assert(s.ticks==0 and not s.scenario.fired and s.units==opening)
	win(s)
	assert(c.save())
	c=Campaign.new(prefix,"res://scenarios/preview.json")
	assert(c.profile.wins.size()==2 and not c.profile.run)
	s=c.launch()
	assert(c.replay and s.units.size()==2+int(bonus))
	assert(c.retry().units.size()==s.units.size())
	for suffix in ["",".bak"]:
		DirAccess.remove_absolute(c.path+suffix)

func _init()->void:
	var prefix:="user://test_%d_"%Time.get_ticks_usec()
	run(prefix+"bonus_",true)
	run(prefix+"plain_",false)
	var g:=TestGame.new()
	g.hud.game=g
	g.hud.setup=true
	g.hud.home_page="campaigns"
	g.hud.campaign=Campaign.new(prefix,"res://scenarios/preview.json")
	g.command("mission_begin")
	assert(g.hud.in_campaign() and not g.sim.guided)
	g.sim.step()
	assert(g.autosave())
	g.command("auto")
	assert(g.hud.in_campaign() and g.sim.ticks==1)
	g.command("mission_exit")
	assert(g.hud.setup and g.hud.home_page=="campaigns")
	g.command("mission_continue")
	assert(g.sim.ticks==1)
	g.command("mission_retry")
	assert(g.sim.ticks==0)
	var career:=g.hud.career.data.duplicate(true)
	cross(g.sim)
	win(g.sim)
	g.record_result()
	assert(g.hud.career.data==career and g.hud.campaign.profile.wins.size()==1)
	g.command("mission_next")
	assert(g.hud.campaign.selected==1 and g.hud.setup)
	for suffix in ["",".bak"]: DirAccess.remove_absolute(g.hud.campaign.path+suffix)
	g.hud.campaign.path="user://missing_directory_for_test/no_slot"
	g.command("mission_begin")
	g.command("mission_exit")
	assert(g.hud.in_campaign() and g.hud.campaign.discard_pending)
	g.command("mission_exit")
	assert(g.hud.setup and not g.hud.in_campaign())
	g.hud.free()
	g.mixer.free()
	g.free()
	print("Campaign ALL PASSED")
	quit()
