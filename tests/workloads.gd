extends SceneTree
# Disposable saves for the release browser profiler. Keep staging out of play.
const Sim=preload("res://sim/match.gd")
const Storage=preload("res://sim/storage.gd")

func fixture(s:Sim,label:String)->bool:
	s.refresh()
	if not Storage.save(s,"perf_temp"): return false
	return DirAccess.copy_absolute(ProjectSettings.globalize_path("user://perf_temp"),
		ProjectSettings.globalize_path("res://build/"+label+".save"))==OK

func _init()->void:
	for count:int in [200,500,1000]:
		var s:=Sim.new()
		for i in count-4: s.spawn(Sim.Valley.SPAWN[i%4])
		for id:int in s.units:
			s.order([id],"Move",Vector2i(13 if id%2 else 27,5))
		if not fixture(s,str(count)):
			quit(1)
			return
	var large:=Sim.new(73,100)
	large.start_war(0,1)
	if not fixture(large,"large"):
		quit(1)
		return
	var raid:=Sim.new()
	raid.start_war(0,1)
	var enemy:Sim=raid.rival
	for i in 36:
		var tile:=Vector2i(14+i%8,23+i/8)
		if raid.map.grid.is_point_solid(tile): tile=Sim.Valley.SPAWN[i%4]
		enemy.spawn(tile,"Archer")
	enemy.refresh()
	enemy.tactics.offensive=true
	enemy.tactics.keep=raid.home
	raid.War.march(enemy,enemy.troops(false),raid.home)
	if not fixture(raid,"archers"):
		quit(1)
		return
	print("ALL PASSED")
	quit()
