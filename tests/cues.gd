extends SceneTree
const Mixer=preload("res://ui/mixer.gd")
const Cues=preload("res://ui/cues.gd")
const Save=preload("res://sim/storage.gd")
var failed:=false

func check(ok:bool,why:String)->void:
	if not ok:
		printerr(why)
		failed=true

func _init()->void:
	run.call_deferred()

func run()->void:
	var mix:=Mixer.new()
	root.add_child(mix)
	var cues:=Cues.new()
	cues.setup(mix)
	var s:=Cues.Sim.new()
	s.start_war(0,1)
	var home:=Vector2(s.home)
	s.rival.impacts.append([0,Vector2(s.rival.home),home,"Archer"])
	cues.observe(s,home)
	check(cues.next_play.is_empty() and cues.danger_until==0.,"hidden attack silent")
	for i in 36: s.impacts.append([0,home,home+Vector2.RIGHT,"Archer"])
	s.ticks+=1
	cues.observe(s,home)
	check(cues.variation==1 and cues.next_play.has("bow"),"one bow in volley")
	check(cues.play("delivery") and cues.play("horn") and not cues.play("steel"),"horn priority")
	for p in cues.pool: check(not p.playing,"clear active effects during warning")
	var peak:=0.
	for clip:AudioStreamWAV in cues.clips.values():
		var bytes:=clip.data
		for i in range(0,bytes.size(),2): peak=maxf(peak,absf(bytes.decode_s16(i)/32768.))
	check(peak>.1 and peak<=.33,"signal with headroom")
	cues.reset()
	var fixture:=ProjectSettings.globalize_path("res://build/raid.save")
	if DirAccess.copy_absolute(fixture,ProjectSettings.globalize_path("user://cues_test"))!=OK:
		printerr("Run tests/raid.gd first")
		quit(1)
		return
	var live:=Save.load_slot("cues_test")
	var quiet:=Save.load_slot("cues_test")
	for i in 200:
		live.step()
		quiet.step()
		cues.clock+=.05
		cues.observe(live,Vector2(live.home))
	check(live.health==quiet.health and live.units==quiet.units and live.rival.units==quiet.rival.units,"playback cannot alter raid")
	cues.reset()
	await create_timer(.45).timeout
	cues=null
	mix.queue_free()
	await create_timer(.2).timeout
	if not failed: print("ALL PASSED")
	quit(int(failed))
