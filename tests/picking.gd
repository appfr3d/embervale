extends SceneTree
const Game=preload("res://ui/game.gd")
const Save=preload("res://sim/storage.gd")
const Sim=Game.Sim

func structure(s:Sim,p:Vector2i,kind:String)->void:
	s.map.nodes.erase(p)
	s.structures[p]=kind
	s.levels[p]=1
	s.health[p]=s.capacity(p)
	s.map.sites[p]=Sim.BUILD_TIME
	s.map.block(p)

func _init()->void:
	var g:=Game.new()
	var s:=g.sim
	s.start_war(0,1)
	var tower:=Vector2i(16,20)
	var gate:=Vector2i(20,16)
	var wall:=Vector2i(21,18)
	var tree:=wall+Vector2i.ONE
	s.units.clear()
	s.spawn(Vector2i(16,16))
	var worker:=s.next_id-1
	structure(s,tower,"Watchtower")
	s.spawn(tower,"Archer")
	var archer:=s.next_id-1
	s.garrison[tower]=archer
	s.units[archer].job="Garrison"
	structure(s,gate,"Gate")
	s.map.open_gate(gate)
	structure(s,wall,"Wall")
	s.levels.erase(wall)
	s.map.sites[wall]=Sim.BUILD_TIME*.5
	s.map.add_node(tree,0,40)
	s.refresh()
	assert(Save.save(s,"pick_test"))
	var file:=ProjectSettings.globalize_path("user://pick_test")
	assert(DirAccess.copy_absolute(file,ProjectSettings.globalize_path("res://build/picks.save"))==OK)
	var pos:=g.project(s.home)
	var rect:=Rect2(pos-Vector2(48,100),Vector2(96,100))
	g.picks=[[rect,s.home,0,false,s],[rect,s.cell(s.units[worker]),worker,false,s],[rect,tree,0,false,s],[rect,tree,0,false,s],[rect,s.rival.home,0,true,s.rival]]
	g.hud.choices=g.options_at(pos-Vector2(1,30))
	assert(g.hud.choices.size()==3)
	g.resolve_pick(1)
	assert(g.selected==[worker])
	g.hud.choices=g.options_at(pos-Vector2(1,30))
	g.resolve_pick(2)
	assert(g.focus==s.home and g.selected.is_empty())
	g.hud.choices=g.options_at(pos-Vector2(1,30))
	s.units.erase(worker)
	g.resolve_pick(1)
	assert(g.selected.is_empty())
	g.hud.free()
	g.mixer.free()
	g.free()
	print("Picking ALL PASSED")
	quit()
