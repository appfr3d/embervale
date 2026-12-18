extends SceneTree
const Score=preload("res://ui/score.gd")
const Sim=Score.Sim
var failed:=false

func check(ok:bool,why:String)->void:
	if not ok:
		printerr("Failed ",why)
		failed=true

func _init()->void:
	run.call_deferred()

func run()->void:
	var s:=Sim.new()
	s.start_war(1,2)
	Sim.Crown.setup(s)
	var mixer:=Score.Mixer.new()
	root.add_child(mixer)
	var score:=Score.new()
	score.setup(mixer)
	var center:=Vector2(s.home)
	await process_frame
	score.advance(s,true,false,center,.1)
	check(score.active=="","no autoplay before unlock")
	score.unlock()
	score.unlock()
	await process_frame
	score.advance(s,true,false,center,.1)
	check(score.active=="menu","main theme")
	var prior:=""
	var transitions:=0
	var start:=Time.get_ticks_usec()
	for tick in Sim.Night.PERIOD*2:
		s.ticks=tick
		score.advance(s,false,false,center,.05)
		if prior!=score.active:
			transitions+=1
			await process_frame
			prior=score.active
		if tick==4400: check(score.insects.volume_linear>.95,"night insects")
	print("Score scheduling for 12000 ticks in usec ",Time.get_ticks_usec()-start)
	check(transitions==5,"two full day/night cycles without repeated restarts")
	await process_frame
	score.advance(s,false,true,center,.1)
	var fade:=mixer.fade
	await process_frame
	score.advance(s,false,true,center,.1)
	check(score.active=="battle" and mixer.fade==fade,"battle stable")
	s.crown.owner=0
	s.crown.held=4799
	await process_frame
	score.advance(s,false,false,center,.1)
	check(score.active=="crown","secured")
	s.crown.held=4800
	await process_frame
	score.advance(s,false,false,center,.1)
	check(score.active=="final","last minute")
	s.crown.raid=20
	await process_frame
	score.advance(s,false,false,center,.1)
	check(score.active=="battle","threat interrupts finale")
	s.crown.raid=0
	s.crown.owner=1
	s.crown.held=0
	await process_frame
	score.advance(s,false,false,center,.1)
	check(score.active=="crown","stolen resets finale")
	s.result="Defeat"
	check(Score.theme(s,false,false)=="defeat","defeat")
	s.won=true
	check(Score.theme(s,false,false)=="victory","coronation")
	await process_frame
	score.advance(s,true,false,center,.1)
	check(score.active=="menu" and mixer.ambience.playing,"back to menu with ambience")
	for key:String in Score.TRACKS:
		if key not in ["victory","defeat"]:
			check(absf(Score.TRACKS[key].get_length()-64.*2./3.)<.01,key+" duration")
	await create_timer(.25).timeout
	mixer.queue_free()
	await create_timer(.45).timeout
	if not failed: print("ALL PASSED")
	quit(int(failed))
