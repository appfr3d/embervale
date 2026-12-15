extends SceneTree
const Siege=preload("res://sim/siege.gd")

func _init()->void:
	var run:=Siege.new()
	var s:=run.s
	var hidden:=not s.map.visible.has(Siege.KEEP)
	var defended:=false
	var stocked:=false
	for tick in 10000:
		run.advance()
		if tick%20==0:
			defended=defended or ("Wall" in s.rival.structures.values() and not s.rival.garrison.is_empty())
			stocked=stocked or s.earned.min()>0
		if s.result!="": break
	print("Assault at ",run.assault_tick/20,"s | wall and stationed archer ",defended," | gathered ",s.earned)
	print(s.result," after ",s.ticks/20,"s | enemy hall ",s.rival.health[Siege.KEEP]," | trained ",s.trained," | losses ",s.losses)
	if not (hidden and stocked and defended and run.assault_tick>2400 and s.result=="Victory" and s.rival.health[Siege.KEEP]==0 and s.rival.trained>0):
		quit(1)
		return
	print("ALL PASSED")
	quit()
