extends SceneTree
const Game=preload("res://ui/game.gd")
const Sim=Game.Sim

func check_assignments()->void:
	var s:=Sim.new(73)
	assert(s.resource_workers()==[[],[],[]])
	assert(s.order([1,2],"Field",Sim.Valley.START[0]))
	assert(s.order([3],"Gather",Sim.Valley.START[1]))
	assert(s.resource_workers()==[[1,2],[3],[]])
	var u:Dictionary=s.units[1]
	u.load=5
	assert(s.order([1],"Field",Sim.Valley.START[2]))
	assert(u.returning and s.resource_workers()==[[2],[3],[1]])
	u.defense={"job":u.job,"goal":u.goal}
	u.job="Defending"
	s.idle(s.units[2])
	s.units.erase(3)
	assert(s.resource_workers()==[[],[],[1]])

func check_visibility()->void:
	var s:=Sim.new()
	s.units.clear()
	s.map.nodes.clear()
	var start:=s.home+Vector2i(12,0)
	for x in range(2,24): s.map.block(s.home+Vector2i(x,0),false)
	var worker:=s.next_id
	s.spawn(start)
	var u:Dictionary=s.units[worker]
	var first:=start+Vector2i.DOWN
	var second:=start+Vector2i(3,0)
	var hidden:=start+Vector2i(10,0)
	for field in [first,second,hidden]:
		s.map.add_node(field,2,40)
		s.map.nodes[field].amount=1
	s.map.add_node(start+Vector2i.UP,1,40)
	s.refresh()
	s.map.explored[hidden]=true
	assert(s.map.visible.has(second) and not s.map.visible.has(hidden))
	assert(s.auto_gather([worker],2)=="")
	assert(u.goal==first)
	const Save=preload("res://sim/storage.gd")
	var old:=Save.snapshot(s).duplicate(true)
	old.player.units[worker].erase("auto_kind")
	old.player.units[worker].single_field=true
	var restored:=Save.from_snapshot(old)
	assert(restored.units[worker].auto_kind==2)
	assert(not restored.units[worker].has("single_field"))
	var delivered:=false
	for tick in 800:
		s.economy()
		if s.earned[2]==1 and not delivered:
			delivered=true
			assert(u.goal==second and not s.map.visible.has(second))
		if u.job=="Idle": break
	assert(delivered and s.earned[2]==2 and u.job=="Idle")
	assert(s.map.nodes[hidden].amount==1 and s.earned[1]==0)

func _init()->void:
	check_assignments()
	check_visibility()
	var g:=Game.new()
	g.hud.game=g
	g.mixer.muted=true
	var s:=g.sim
	s.start_war(0,1)
	s.units.clear()
	s.rival.units.clear()
	var p:=Vector2i(20,20)
	var worker:=s.next_id
	s.spawn(p)
	var u:Dictionary=s.units[worker]
	var node:=p+Vector2i.RIGHT
	s.map.nodes.clear()
	s.map.add_node(node,0,40)
	s.map.nodes[node].amount=1
	s.refresh()
	assert(s.order([worker],"Gather",node))
	for tick in 15:
		s.economy()
		if u.returning: break
	assert(u.returning and u.load==1 and s.free_workers().is_empty())
	for tick in 40: s.economy()
	assert(s.free_workers()==[worker] and u.load==0 and s.bank[0]==71)
	var wall:=Vector2i(20,22)
	assert(s.fortify([worker],[wall,wall+Vector2i.RIGHT])=="Wall started")
	assert(s.free_workers().is_empty())
	for tick in 420:
		s.economy()
		if not s.levels.has(wall+Vector2i.RIGHT): assert(s.free_workers().is_empty())
	assert(s.free_workers()==[worker])
	s.rival.spawn(s.cell(u),"Guard")
	s.refresh()
	s.ticks+=posmod(-s.ticks-worker,5)
	Sim.War.self_defense(s,s.rival,u)
	assert(u.job=="Defending" and s.free_workers().is_empty())
	s.rival.units.clear()
	Sim.War.self_defense(s,s.rival,u)
	assert(s.free_workers()==[worker])
	var other:=s.next_id
	s.spawn(p)
	var guard:=s.next_id
	s.spawn(p,"Guard")
	const Save=preload("res://sim/storage.gd")
	var fresh:=Sim.new()
	fresh.start_war(0,1)
	fresh.spawn(Vector2i(20,22),"Guard")
	assert(fresh.auto_gather([1,2],0)=="")
	assert(Save.save(fresh,"idle_test"))
	assert(DirAccess.copy_absolute(ProjectSettings.globalize_path("user://idle_test"),ProjectSettings.globalize_path("res://build/idle.save"))==OK)
	var view:=g.camera
	g.choose([guard])
	g.command("idle_cycle")
	assert(g.selected==[worker])
	g.command("idle_cycle")
	assert(g.selected==[other])
	g.command("back_army")
	assert(g.selected==[guard] and g.camera==view)
	g.choose([worker])
	s.map.add_node(node,0,40)
	s.map.nodes[node].amount=1
	var next:=p+Vector2i(0,-4)
	s.map.add_node(next,0,40)
	s.refresh()
	g.command("gather_menu")
	assert(g.gathering)
	g.command("gather:0")
	assert(u.goal==node and u.auto_kind==0)
	assert(s.order([other],"Field",node))
	var saved_camera:=g.camera
	g.hud.zones["workers:0"]=Rect2(0,0,100,50)
	var point:=Vector2(30,20)
	g.begin(point)
	g.finish(point)
	assert(g.selected==[other])
	g.begin(point)
	g.finish(point)
	assert(g.selected==[worker])
	g.begin(point)
	g.press_started-=500
	g.finish(point)
	assert(g.selected==[worker,other] and g.camera==saved_camera)
	g.command("workers:2")
	assert(g.selected==[worker,other])
	g.choose([worker])
	g.begin(point)
	g.drag(point+Vector2(12,0))
	g.finish(point)
	assert(g.selected==[worker])
	s.idle(s.units[other])
	g.choose([guard])
	g.choose([worker])
	assert(u.auto_kind==0 and not g.gathering)
	for tick in 180:
		s.economy()
		if u.goal==next and not u.returning: break
	assert(u.goal==next and u.job=="Gather" and u.auto_kind==0)
	s.map.add_node(node,0,40)
	s.map.nodes[node].amount=1
	assert(s.order([worker],"Field",node) and u.goal==node and u.auto_kind==0)
	for tick in 180:
		s.economy()
		if u.goal==next and not u.returning: break
	assert(u.job=="Gather" and u.goal==next and not u.returning)
	g.choose([guard])
	s.eliminated=true
	g.command("idle_cycle")
	assert(g.selected==[guard] and s.free_workers().is_empty())
	g.hud.free()
	g.mixer.free()
	g.free()
	print("Idle transitions ALL PASSED")
	quit()
