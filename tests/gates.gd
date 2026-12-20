extends SceneTree
const Sim=preload("res://sim/match.gd")
const Save=preload("res://sim/storage.gd")
const War=Sim.War
const Motion=preload("res://ui/motion.gd")
const P:=Vector2i(20,22)
var failures:=0

func check(ok:bool,label:String)->void:
	if ok: return
	failures+=1
	printerr("FAILED ",label)

func _init()->void:
	var s:=Sim.new()
	s.start_war(0,1)
	var a:=P+Vector2i.UP
	var b:=P+Vector2i.DOWN
	var line:=s.wall_cells(P-Vector2i(2,0),P+Vector2i(2,0))
	check(not s.unlocked("Stable") and not s.unlocked("Forge") and s.unlocked("Gate"),"tier locks")
	check(s.build([1],P,"Forge")=="Upgrade the hall to level 2","lock enforced")
	check(s.fortify([1],line)=="Wall started","palisade starts")
	for i in 500: s.economy()
	check(s.levels.has(P) and s.map.blocked(P),"solid wall")
	check(s.price(P)==[15,10,5],"wall upgrade price")
	check(s.build([1],P,"Gate")=="Foundation placed" and s.bank[0]==7,"replace wall with gate")
	check(s.map.blocked(P) and not s.levels.has(P),"no access during work")
	for i in 320: s.economy()
	check(not s.map.blocked(P) and s.rival.map.blocked(P),"only owner allowed")
	check(s.map.route(a,b,0).size()==3 and s.map.route(a,b,0).has(P),"direct friendly route")
	check(not s.rival.map.route(a,b,0).has(P) and s.rival.map.route(a,b,0).size()>3,"hostile route detours")
	check(not s.map.can_step(a,a+Vector2i.ONE) and not s.rival.map.can_step(a,P),"blocked diagonal and stale routes")
	check(not s.valid(P) and not s.valid(P,"Gate"),"cannot double place")
	check(Save.save(s,"gate_test"),"save gate")
	s=Save.load_slot("gate_test")
	check(not s.map.blocked(P) and s.rival.map.blocked(P),"movement permissions survive restore")
	var join:=s.wall_path([P+Vector2i.RIGHT,P-Vector2i(3,0)])
	check(s.fortify([1],join)=="Wall started" and s.bank[0]==0,"pay only for new section across gate")
	check(s.kind_at(P)=="Gate" and s.map.gates.has(P) and s.map.route(a,b,0).has(P),"joined gate remains open")
	var e:RefCounted=s.rival
	s.units.clear()
	e.units.clear()
	s.spawn(a)
	e.spawn(b,"Guard")
	var id:int=s.next_id-1
	var foe:int=e.next_id-1
	s.refresh()
	e.refresh()
	var hp:int=e.units[foe].hp
	for i in 75:
		War.advance(s,e)
		s.economy()
	check(not s.targets.has(id) and s.cell(s.units[id])==a and e.units[foe].hp==hp,"no auto chase through friendly gate")
	check(not War.clear_line(s.map,a+Vector2i.RIGHT,b+Vector2i.RIGHT),"no defense through wall")
	s.order([id],"Move",b)
	var used_gate:=false
	var moved:=false
	var fully_open:=false
	for i in 30:
		s.economy()
		if s.cell(s.units[id])==P: used_gate=true
		var door:Vector3=s.gate_motion[P]
		if door.y>0 and door.y<1: moved=true
		if door.y==1 and e.map.blocked(P): fully_open=true
	check(moved and fully_open,"hinges open in stages without granting hostile entry")
	for i in 18: s.economy()
	check(s.gate_motion[P].y==0,"gate closes after passage")
	check(s.new_walls(s.wall_cells(P-Vector2i.RIGHT,P+Vector2i.RIGHT)).is_empty(),"wall drag preserves gate")
	check(used_gate and s.cell(s.units[id])==b,"actual gate crossing")
	var enemy:Dictionary=e.units[foe]
	enemy.pos=Vector2(b-Vector2i(2,0))
	s.refresh()
	for i in 30:
		War.advance(s,e)
		s.economy()
	check(enemy.hp<hp and s.targets.has(id),"auto engage within three cells")
	enemy.pos=Vector2(a)
	for i in 6:
		War.advance(s,e)
		s.economy()
	check(not s.targets.has(id),"drop target across defenses")
	War.hit(e,s,Vector2(b),P,999)
	check(not s.map.gates.has(P) and not e.map.blocked(P),"breach open to both")
	test_worker()
	for role in ["Steward","Guard","Archer","Rider"]:
		var poses:={}
		for t in 12:
			var delay:int=Sim.ROLES[role].delay
			poses[Motion.attack_pose({"role":role,"cool":delay-t,"route":[]},delay)]=true
		check(poses.size()==4 and poses.has(Motion.ATTACK_START[role]),role+" attack frames")
	if failures==0: print("ALL PASSED")
	quit(failures)

func test_worker()->void:
	var s:=Sim.new()
	s.start_war(1,0)
	var e:RefCounted=s.rival
	e.units.clear()
	var tree:=Sim.Valley.START[0]
	s.order([1],"Gather",tree)
	for i in 60: s.economy()
	var cargo:int=s.units[1].load
	e.spawn(s.cell(s.units[1])+Vector2i.RIGHT,"Guard")
	var enemy:Dictionary=e.units[e.next_id-1]
	enemy.hp=1
	for i in 10:
		War.advance(s,e)
		s.economy()
	check(s.kills==1 and s.units[1].job=="Gather" and s.units[1].goal==tree and s.units[1].load>=cargo,"resume work with cargo")
