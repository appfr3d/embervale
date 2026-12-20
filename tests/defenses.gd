extends SceneTree
const Sim=preload("res://sim/match.gd")
const Save=preload("res://sim/storage.gd")
const War=Sim.War
var failures:=0

func check(ok:bool,what:String)->void:
	if not ok:
		failures+=1
		printerr("FAILED ",what)

func warnings()->void:
	var s:=Sim.new(73)
	s.start_war(0,1)
	s.human_seats=2
	s.step() # A hit on tick one used to be discarded.
	var worker:Dictionary=s.units[1]
	worker.job="Deliver"
	worker.returning=true
	worker.kind=0
	worker.load=10
	var enemy:=s.rival
	enemy.spawn(s.home+Vector2i(2,0),"Ram")
	enemy.refresh()
	War.attack(enemy,s,[enemy.next_id-1],s.home)
	s.step()
	check(s.event=="+10 Timber" and s.hall_warning,"delivery and Hall strike in one tick")
	check(not enemy.hall_warning,"warning belongs only to victim")
	var first:=s.hall_warning_until
	check(not s.map.visible.has(enemy.home),"distant source hidden")
	War.hit(enemy,s,Vector2(enemy.home),s.home,1)
	check(s.hall_warning_until>first and not s.map.visible.has(enemy.home) and not s.memory.has(enemy.home),"repeat hit extends warning without revealing source")
	check(Save.save(s,"alert_test"),"save ongoing attack")
	var restored:=Save.load_slot("alert_test")
	check(restored.hall_warning_until==s.hall_warning_until,"restore warning deadline")
	var fixture:=ProjectSettings.globalize_path("res://build/alert.save")
	check(DirAccess.copy_absolute(ProjectSettings.globalize_path("user://alert_test"),fixture)==OK,"web alert fixture")
	for i in Sim.HALL_WARNING_TICKS: s.economy()
	check(not s.hall_warning,"quiet Hall clears")

func connected_walls()->void:
	var s:=Sim.new()
	s.start_war(0,1)
	var a:=Vector2i(17,21)
	var b:=a+Vector2i(2,0)
	var c:=b+Vector2i(0,2)
	var d:=a+Vector2i(0,2)
	for delta:Vector2i in [Vector2i(2,2),Vector2i(-3,7),Vector2i(7,-3),Vector2i(-4,-4),Vector2i(20,0)]:
		var steps:=s.wall_cells(a,a+delta)
		check(steps.size()==1+absi(delta.x)+absi(delta.y) and steps.back()==a+delta,"unclipped heading")
		for i in range(1,steps.size()): check(steps[i].distance_to(steps[i-1])==1,"edge connected")
		steps.reverse()
		check(steps==s.wall_cells(a+delta,a),"retracing diagonal")
	check(s.wall_path([a,b,c,c+Vector2i.RIGHT]).size()==6,"zigzag")
	var ring:=s.wall_path([a,b,c,d,a,b,a])
	check(ring.size()==8,"closed outline and overlaps")
	var bank:=s.bank.duplicate()
	var sites:=s.map.sites.duplicate()
	var buried:=s.wall_path([a,b,c,d,a,a+Vector2i.ONE])
	check(s.wall_errors(s.cell(s.units[1]),buried).has(a+Vector2i.ONE),"mark buried preview")
	var oversize:=s.wall_path([Vector2i.ZERO,Vector2i(59,59),Vector2i(0,59)])
	check(s.fortify([1],oversize)=="Limit 128 wall tiles","reject whole oversize path")
	check(s.fortify([1],buried)=="No builder access","center inaccessible after foundations")
	check(s.bank==bank and s.map.sites==sites and not s.map.blocked(a),"access failure rolls back")
	check(s.fortify([1],s.wall_path([a,b,s.home]))=="Wall needs open ground","blocked final leg")
	check(s.bank==bank and s.map.sites==sites,"blocked plan atomic")
	s.bank[0]=55
	check(s.fortify([1],ring)=="Need 56 timber" and s.bank[0]==55 and s.map.sites==sites,"unaffordable outline")
	s.bank[0]=70
	check(s.fortify([1],ring)=="Wall started" and s.bank[0]==14,"unique costs")
	for i in 30: s.economy()
	check(Save.save(s,"ring_test"),"save connected queue")
	s=Save.load_slot("ring_test")
	for i in 950: s.economy()
	for p in ring: check(s.levels.has(p),"finished enclosure "+str(p))
	check(s.map.route(a+Vector2i.ONE,a-Vector2i.ONE,0).is_empty(),"sealed enclosure")
	check(s.fortify([1],s.wall_path([a,b,b+Vector2i.RIGHT]))=="Wall started" and s.bank[0]==7,"extend without replacing")
	check(s.levels.has(a) and s.levels.has(b),"existing levels intact")

func _init()->void:
	connected_walls()
	warnings()
	var s:=Sim.new(73)
	s.start_war(2,1)
	var tower:=Vector2i(22,17)
	var start:=Vector2i(18,22)
	var line:=s.wall_cells(start,Vector2i(21,22))
	check(s.build([2],tower,"Watchtower")=="Need 25 stone","cost check")
	check(s.fortify([5],line)=="Select stewards" and s.bank[0]==70,"explorer cannot build walls")
	s.bank=[100,25,0,0]
	check(s.build([3],tower,"Watchtower")=="Foundation placed","tower placement")
	check(s.fortify([1],line)=="Wall started" and s.bank==[22,0,0,0],"wall cost")
	for tick in 75: s.step()
	check(Save.save(s,"defense_test"),"save wall queue")
	s=Save.load_slot("defense_test")
	check(s.rival.map.grid==s.map.grid and s.lines.has(1),"shared map and wall queue")
	for tick in 450: s.step()
	for p in line:
		check(s.levels.has(p) and s.map.grid.is_point_solid(p),"finished solid wall "+str(p))
	var route:=s.map.route(Vector2i(20,21),Vector2i(20,23),0)
	check(route.size()>3 and not route.any(func(p:Vector2i)->bool:return p in line),"wall detour")
	var e:RefCounted=s.rival
	e.units.erase(5) # Isolate one target from the roaming AI explorer.
	e.spawn(Vector2i(25,17),"Guard")
	var foe:int=e.next_id-1
	var hp:int=e.units[foe].hp
	s.ticks=528
	War.advance(s,e)
	check(e.units[foe].hp==hp,"empty tower silent")
	s.spawn(Vector2i(21,17),"Archer")
	var archer:=s.next_id-1
	check(s.station(tower,[archer])=="Archer sent to tower","station command")
	s.economy()
	check(s.garrison.get(tower)==archer and not archer in s.troops(),"garrison")
	s.ticks=544
	War.advance(s,e)
	check(e.units[foe].hp<hp,"occupied tower fire")
	check(Save.save(s,"defense_test"),"save garrison")
	s=Save.load_slot("defense_test")
	e=s.rival
	check(s.garrison.get(tower)==archer and e.units[foe].hp<hp,"restore damage and garrison")
	War.hit(e,s,Vector2(23,17),tower,s.capacity(tower))
	check(not s.garrison.has(tower) and s.units[archer].job=="Idle" and not s.map.grid.is_point_solid(tower),"tower evacuation")
	check(not s.map.visible.has(e.home) and not s.memory.has(e.home),"enemy starts unseen")
	s.map.visible[e.home]=true
	War.observe(s,e)
	s.refresh()
	War.observe(s,e)
	check(s.memory.has(e.home) and not s.map.visible.has(e.home),"returning fog retains building memory")
	War.hit(e,s,Vector2(20,18),s.home,s.hall_hp())
	s.step()
	check(s.result=="Defeat","loss of home hall")
	if not failures: print("ALL PASSED")
	quit(failures)
