extends SceneTree
const Sim=preload("res://sim/match.gd")
const Save=preload("res://sim/storage.gd")
const Siege=preload("res://sim/siege.gd")

func _init()->void:
	var baseline:=0
	var total:=0
	for replay in 6:
		var run:=Siege.new()
		for tick in 7000:
			run.advance()
			if run.s.ticks%1200==0:
				if not Save.save(run.s,"soak"):
					quit(1)
					return
				run.s=Save.load_slot("soak")
			if run.s.result!="": break
		if run.s.result!="Victory":
			printerr("Unexpected outcome after restore at ",run.s.ticks)
			quit(1)
			return
		total+=run.s.ticks
		var used:=OS.get_static_memory_usage()
		if replay==0: baseline=used
		print("Replay ",replay+1," after minute saves, native memory KiB ",used/1024)
		if used>baseline+2048*1024:
			printerr("Native allocations grew by over 2 MiB")
			quit(1)
			return
	var s:=Sim.new()
	s.build([1],Vector2i(15,20),"Farm")
	for i in 3: s.order([i+2],"Gather",s.Valley.START[i])
	for tick in 36000:
		s.step()
		if s.ticks%1200==0:
			if not Save.save(s,"soak"):
				quit(1)
				return
			s=Save.load_slot("soak")
	total+=s.ticks
	print("Simulated seconds ",total/20,". ALL PASSED")
	quit()
