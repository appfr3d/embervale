extends SceneTree
const Drill=preload("res://ui/first_siege.gd")
func _init()->void:
	var d:=Drill.new()
	for phase in Drill.DONE:
		if phase in [Drill.RECOVER,Drill.DEFEND]:
			d.reconsider()
			assert(d.hint!="" and not d.running and d.stage==phase)
		d.act()
		for i in 2000:
			d.advance()
			if not d.running: break
		if d.running:
			printerr("First Siege stalled at ",phase)
			quit(1)
			return
		if d.stage!=phase+1: quit(1); return
		var before:=d.s.ticks
		d.advance()
		assert(before==d.s.ticks)
		match phase:
			Drill.STAFF: assert(d.s.garrison.has(d.tower) and d.s.darkness==4)
			Drill.DROP: assert(d.s.crown.owner==-1)
			Drill.RECOVER: assert(d.s.crown.pos==d.s.home and d.s.crown.owner==0)
			Drill.RAID: assert(d.s.crown.raid>0)
			Drill.DEFEND:
				assert(d.s.crown.raid==0 and d.s.crown.owner==0)
				assert(d.s.units[d.guard].pos.distance_to(d.s.home)<2.9)
				assert(d.s.rival.units.values()[-1].role=="Guard")
	print("ALL PASSED")
	quit()
