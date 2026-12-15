extends SceneTree
const Siege=preload("res://sim/siege.gd")
func _init()->void:
	var game:=Siege.new()
	var sim:=game.s
	var frames:=PackedInt64Array()
	var start:=Time.get_ticks_usec()
	var memory:=OS.get_static_memory_usage()
	while sim.result=="" and sim.ticks<6500:
		var stamp:=Time.get_ticks_usec()
		game.advance()
		frames.append(Time.get_ticks_usec()-stamp)
	var end:=Time.get_ticks_usec()
	frames.sort()
	print("Siege ticks %d, mean %d us, p95 %d us, maximum %d us, memory change %d KiB"%[sim.ticks,(end-start)/frames.size(),frames[frames.size()*95/100],frames[-1],(OS.get_static_memory_usage()-memory)/1024])
	var stamp:=Time.get_ticks_usec()
	for i in 500: sim.refresh()
	print("Visibility rebuild average %d us"%[(Time.get_ticks_usec()-stamp)/500])
	quit()
