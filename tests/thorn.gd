extends SceneTree
const Sim=preload("res://sim/match.gd")
const Save=preload("res://sim/storage.gd")
const P:=Vector2i(20,22)
const TREE:=P+Vector2i.UP

func forest(sprite:int)->Sim:
	var s:=Sim.new(73,60,2)
	s.start_war(1,1,[1,1])
	s.units.clear()
	s.rival.units.clear()
	for x in range(17,25):
		for y in range(19,26):
			s.map.nodes.erase(Vector2i(x,y))
			s.map.block(Vector2i(x,y),false)
	s.map.add_node(TREE,0,sprite)
	s.spawn(P,"Thornbow")
	s.refresh()
	return s

func move(sprite:int)->void:
	var s:=forest(sprite)
	var id:=s.next_id-1
	var u:Dictionary=s.units[id]
	assert(s.canopy(P) and s.map.blocked(TREE))
	assert(not s.order([id],"Move",TREE))
	assert(s.order([id],"Move",P+Vector2i.RIGHT*3))
	s.economy()
	assert(is_equal_approx(u.pos.x-P.x,.169))
	var start:Vector2=u.pos
	s.spawn(P)
	var worker:Dictionary=s.units[s.next_id-1]
	worker.kind=0
	worker.goal=TREE
	worker.clock=9
	s.map.nodes[TREE].amount=1
	s.gather(worker)
	assert(not s.canopy(P) and not s.map.blocked(TREE))
	s.economy()
	assert(absf(u.pos.x-start.x-.13)<.00001)
	var e:Sim=s.rival
	e.spawn(P+Vector2i.RIGHT,"Rider")
	var rider:=e.next_id-1
	e.refresh()
	e.targets[rider]=id
	e.map.visible.erase(P)
	Sim.War.advance(e,s)
	assert(u.hp==48 and not e.targets.has(rider))
	e.refresh()
	e.targets[rider]=id
	Sim.War.advance(e,s)
	assert(u.hp==48-roundi(Sim.ROLES.Rider.damage*1.4))
	assert(s.side_color!=e.side_color)

func _init()->void:
	move(32)
	move(40)
	var s:=forest(40)
	var at:=P+Vector2i.LEFT*2
	s.structures[at]="Range"
	s.levels[at]=1
	s.map.sites[at]=Sim.BUILD_TIME
	s.health[at]=s.capacity(at)
	s.map.block(at)
	s.bank=[80,0,0,80]
	assert(s.train("Thornbow",at)!="Thornbow queued")
	s.levels[s.home]=2
	s.studies.done=[Sim.Research.PACKS]
	assert(s.train("Thornbow",at)=="Thornbow queued")
	assert(s.bank==[60,0,0,45])
	s.spawn(P+Vector2i(2,-2),"Archer")
	s.rival.spawn(P+Vector2i(3,-1),"Thornbow")
	s.rival.units[s.rival.next_id-1].job="Hold"
	s.rival.refresh()
	s.refresh()
	assert(Save.save(s,"thorn_test"))
	var restored:=Save.load_slot("thorn_test")
	assert(restored.heraldry and restored.side_color!=restored.rival.side_color)
	assert(DirAccess.copy_absolute(ProjectSettings.globalize_path("user://thorn_test"),ProjectSettings.globalize_path("res://build/thorn.save"))==OK)
	print("Thornbow ALL PASSED")
	quit()
