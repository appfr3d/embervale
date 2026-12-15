extends SceneTree
# Build a real mid-match save for mobile browser stress and recovery tests.
const Siege=preload("res://sim/siege.gd")
const Save=preload("res://sim/storage.gd")

func _init()->void:
	var run:=Siege.new()
	for i in 3900: run.advance()
	var s:=run.s
	var e:RefCounted=s.rival
	for x in range(14,23):
		var p:=Vector2i(x,21)
		if s.map.grid.is_point_solid(p): continue
		s.structures[p]="Gate" if x==19 else "Wall"
		s.levels[p]=1
		s.health[p]=s.capacity(p)
		s.map.sites[p]=s.BUILD_TIME
		s.map.grid.set_point_solid(p)
		if x==19: s.map.gates[p]=true
	for i in 2:
		for x in range(14,22):
			s.spawn(Vector2i(x,19+i),"Archer" if x!=14 else "Guard")
	while s.units.size()<36: s.spawn(Vector2i(16+s.units.size()%6,16),"Steward")
	s.cap=40
	for i in 12:
		var p:=Vector2i(13+i%8,25+i/8)
		if s.map.grid.is_point_solid(p): p=Vector2i(18,26)
		e.spawn(p,"Archer")
	e.refresh()
	s.refresh()
	e.tactics.offensive=true
	e.tactics.keep=s.home
	s.War.march(e,e.troops(false),s.home)
	if not Save.save(s,"raid_test"):
		quit(1)
		return
	var origin:=ProjectSettings.globalize_path("user://raid_test")
	var save_path:=ProjectSettings.globalize_path("res://build/raid.save")
	if DirAccess.copy_absolute(origin,save_path)!=OK:
		quit(1)
		return
	s=Save.load_slot("raid_test")
	print("Raid save at 195s, troops ",s.units.size()," vs ",e.units.size())
	var peak:=0
	for i in 3000:
		s.step()
		peak=maxi(peak,s.rival.impacts.size())
		if s.ticks%300==0:
			if not Save.save(s,"raid_test"):
				quit(1)
				return
			s=Save.load_slot("raid_test")
		if s.ticks%400==0:
			print(s.ticks/20,"s  ",s.units.size()," vs ",s.rival.units.size(),"  kills ",s.kills,"  losses ",s.losses)
		if s.result!="": break
	print("Peak hits ",peak)
	if peak<6 or s.kills==0 or s.losses==0 or s.ticks<6900:
		quit(1)
		return
	print("ALL PASSED")
	quit()
