extends SceneTree
const Game=preload("res://ui/game.gd")
const Sim=Game.Sim
const Save=Game.Storage

func key(g:Game,ctrl:bool,shift:bool)->void:
	var e:=InputEventKey.new()
	e.keycode=KEY_1
	e.pressed=true
	e.ctrl_pressed=ctrl
	e.shift_pressed=shift
	g.score.unlocked=true
	g._input(e)

func _init()->void:
	run.call_deferred()

func run()->void:
	var g:=Game.new()
	root.add_child(g)
	g.hud.setup=false
	g.mixer.muted=true
	var s:=g.sim
	s.start_war(0,1)
	var tower:=Vector2i(21,17)
	s.structures[tower]="Watchtower"
	s.map.sites[tower]=Sim.BUILD_TIME
	s.levels[tower]=1
	s.health[tower]=s.capacity(tower)
	s.map.block(tower)
	var a:=s.next_id
	s.spawn(tower+Vector2i.LEFT,"Archer")
	var b:=s.next_id
	s.spawn(Vector2i(23,17),"Guard")
	g.choose([a,b,1])
	key(g,true,false)
	assert(s.groups[1]==[a,b,1])
	g.choose([])
	var camera:=g.camera
	g.command("groups")
	g.command("group:1")
	assert(g.selected==[a,b,1] and g.camera==camera)
	key(g,false,true)
	assert(g.camera!=camera)
	g.command("groups")
	g.command("mode:Assign")
	g.command("group:9")
	assert(Save.save(s,"group_test"))
	var loaded:=Save.load_slot("group_test")
	assert(loaded.groups==s.groups)
	g.reset(Sim.new())
	assert(g.sim.groups.is_empty())
	g.reset(loaded)
	key(g,false,false)
	assert(g.selected==[a,b,1])
	key(g,true,true)
	assert(not loaded.groups.has(1))
	loaded.station(tower,[a])
	for i in 50: loaded.economy()
	assert(loaded.units[a].job=="Garrison" and loaded.groups[9]==[b,1])
	loaded.station(tower,[])
	Sim.War.hit(loaded.rival,loaded,Vector2(tower),b,999)
	loaded.spawn(Vector2i(23,17),"Guard")
	g.use_group(9,"Recall")
	assert(g.selected==[1])
	g.command("groups")
	g.command("mode:Clear")
	g.command("group:9")
	assert(loaded.groups.is_empty())
	g.free()
	print("Group controls ALL PASSED")
	quit()
