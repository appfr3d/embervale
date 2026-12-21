extends SceneTree
const Game=preload("res://ui/game.gd")
const Sim=Game.Sim

func _init()->void:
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
	g.choose([guard])
	g.choose([worker])
	assert(u.auto_kind==0 and not g.gathering)
	for tick in 180:
		s.economy()
		if u.goal==next: break
	assert(u.goal==next and u.job=="Gather" and u.auto_kind==0)
	s.map.add_node(node,0,40)
	s.map.nodes[node].amount=1
	assert(s.order([worker],"Field",node) and not u.has("auto_kind"))
	for tick in 180:
		s.economy()
		if u.job=="Idle": break
	assert(u.job=="Idle" and s.map.nodes.has(next))
	g.choose([guard])
	s.eliminated=true
	g.command("idle_cycle")
	assert(g.selected==[guard] and s.free_workers().is_empty())
	g.hud.free()
	g.mixer.free()
	g.free()
	print("Idle transitions ALL PASSED")
	quit()
