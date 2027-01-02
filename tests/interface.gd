extends SceneTree
const Sim=preload("res://sim/match.gd")
const Save=preload("res://sim/storage.gd")
const Game=preload("res://ui/game.gd")

func _init()->void:
	var s:=Sim.new(117,80,2,4)
	s.start_war(1,1,[1,1,1,1,1])
	Sim.Crown.setup(s)
	Sim.Crown.breach(s,s.sides(),s.crown)
	s.crown.owner=0
	s.crown.held=4900
	s.crown.pos=s.home
	for team in s.sides():
		team.ticks=Sim.Night.DARK
		team.spawn(s.home+Vector2i(team.seat-1,4-team.seat),"Guard")
		team.refresh()
		assert(team.heraldry and team.faction==1)
	assert(Save.save(s,"hud_test"))
	var file:=ProjectSettings.globalize_path("user://hud_test")
	assert(DirAccess.copy_absolute(file,ProjectSettings.globalize_path("res://build/hud.save"))==OK)
	var g:=Game.new()
	g.hud.game=g
	g.hud.zones.menu=Rect2(7,7,48,46)
	g.hud.chart=Rect2(8,250,92,92)
	for factor in g.hud.SCALES:
		g.hud.position=Vector2(24,9)
		g.hud.scale=Vector2.ONE*factor
		assert(g.hud.action(g.hud.position+Vector2(30,30)*factor)=="menu")
		g.navigate(g.hud.position+g.hud.chart.get_center()*factor)
		assert(g.inverse(g.camera).is_equal_approx(Vector2(29.5,29.5)))
	for viewport:Vector2 in [Vector2(844,390),Vector2(390,844)]:
		g.screen=viewport
		for lift in 2: pinch(g,lift)
		wheel(g)
	wall_gesture(g)
	squad_gestures(g)
	g.hud.free()
	g.mixer.free()
	g.free()
	print("HUD transforms ALL PASSED")
	quit()

func finger(g:Game,id:int,p:Vector2,down:bool)->void:
	var e:=InputEventScreenTouch.new()
	e.index=id
	e.position=p
	e.pressed=down
	g._input(e)

func slide(g:Game,id:int,p:Vector2)->void:
	var e:=InputEventScreenDrag.new()
	e.index=id
	e.position=p
	g._input(e)

func pinch(g:Game,lift:int)->void:
	g.score.unlocked=true
	g.placing=lift==1
	g.blueprint="Wall"
	g.zoom=1.
	g.camera=Vector2.ZERO
	var mid:=g.screen/2
	var a:=mid-Vector2(100,0)
	var b:=mid+Vector2(100,0)
	finger(g,0,a,true)
	finger(g,1,b,true)
	slide(g,0,a+Vector2(40,0))
	slide(g,1,b+Vector2(80,0))
	var drift:=(g.camera*g.zoom+Vector2(60,0)).length()
	finger(g,lift,g.held[lift],false)
	var before:=g.camera
	var p:Vector2=g.held[1-lift]+Vector2(10,0)
	slide(g,1-lift,p)
	var jump:=((g.camera-before)*g.zoom+Vector2(10,0)).length()
	finger(g,1-lift,p,false)
	print(g.screen," drift ",drift," pan error ",jump)
	assert(g.placing==(lift==1) and g.wall_line.is_empty())
	assert(drift<.01 and jump<.01 and g.held.is_empty())

func wheel(g:Game)->void:
	g.zoom=1.
	var e:=InputEventMouseButton.new()
	e.position=g.screen-Vector2(4,6)
	e.pressed=true
	var offset:=e.position-g.screen/2
	var anchor:=g.camera+offset/g.zoom
	for direction in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		e.button_index=direction
		for step in 32:
			g._input(e)
			assert(((anchor-g.camera)*g.zoom-offset).length()<.01)
		assert(is_equal_approx(g.zoom,3.6 if direction==MOUSE_BUTTON_WHEEL_UP else .55))

func wall_gesture(g:Game)->void:
	g.hud.zones.clear()
	g.zoom=1.
	g.camera=g.project(g.sim.home)
	g.placing=true
	g.blueprint="Wall"
	var a:=Vector2i(17,21)
	var b:=Vector2i(19,23)
	var start:=g.screen/2+g.project(a)-g.camera
	var end:=g.screen/2+g.project(b)-g.camera
	finger(g,0,start,true)
	slide(g,0,end)
	assert(g.wall_line.size()==5 and g.wall_points.is_empty())
	finger(g,0,end,false)
	assert(g.wall_points==[a,b])
	finger(g,0,end,true)
	slide(g,0,start+Vector2(70,0))
	finger(g,1,start,true)
	slide(g,0,end+Vector2(90,0))
	finger(g,0,end,false)
	finger(g,1,start,false)
	assert(g.wall_points==[a,b] and g.wall_line==g.sim.wall_cells(a,b))
	assert(g.placing and g.sim.bank[0]==70)

func squad_gestures(g:Game)->void:
	g.mixer.muted=true
	g.placing=false
	g.hud.scale=Vector2.ONE
	g.hud.position=Vector2.ZERO
	var s:=g.sim
	s.start_war(0,1)
	s.units.clear()
	var p:=Vector2i(20,20)
	g.camera=g.project(p)-Vector2(0,18)
	for role in ["Guard","Rider","Ram","Steward","Archer","Explorer"]:
		s.spawn(p,role)
	var ids:=s.units.keys()
	s.units[ids[1]].pos+=Vector2(1,0)
	s.units[ids[2]].pos+=Vector2(3,-1)
	s.units[ids[2]].job="Hold"
	s.units[ids[4]].job="Garrison"
	var party:=ids.slice(0,2)
	for viewport:Vector2 in [Vector2(844,390),Vector2(390,844)]:
		g.screen=viewport
		var center:=viewport/2
		g.choose([])
		finger(g,0,center,true)
		g.press_started-=460
		g.preview_selection()
		assert(g.hud.select_marks.size()==1)
		g.press_started-=500
		g.preview_selection()
		assert(g.hud.select_marks.size()==2)
		finger(g,0,center,false)
		assert(g.selected==party)
		g.choose([])
		var a:=center-Vector2(50,30)
		var b:=center+Vector2(10,-30)
		var delta:=Vector2(80,75)
		var before:=g.camera
		finger(g,2,a,true)
		finger(g,4,b,true)
		slide(g,2,a+Vector2(5,4))
		slide(g,4,b+Vector2(5,4))
		slide(g,2,a+delta)
		slide(g,4,b+delta)
		g.preview_selection()
		assert(g.boxing and g.hud.select_marks.size()==2)
		finger(g,4,b+delta,false)
		slide(g,2,a)
		finger(g,2,a,false)
		assert(g.camera==before and g.selected==party and not g.boxing)
		g.command("formations")
		assert(g.hud.group_mode=="Formations")
		assert(not Sim.Formation.options(s,g.selected).has("Ram"))
		g.command("priority:Guard")
		g.command("march")
		g.tap(center+g.project(Vector2(4,3))+Vector2(0,18))
		for id in party:
			assert(s.units[id].priority=="Guard" and s.units[id].job=="March")
		assert(s.units[ids[2]].job=="Hold" and not s.units[ids[2]].has("priority"))
		assert(s.units[ids[3]].job=="Idle" and s.units[ids[5]].job=="Idle")
		# Interrupted holds and empty circles must never issue a move.
		finger(g,0,center+Vector2(128,-60),true)
		g.press_started-=460
		finger(g,0,center+Vector2(128,-60),false)
		assert(g.selected==party and s.units[party[0]].job=="March")
		finger(g,0,center,true)
		g.press_started-=460
		g.preview_selection()
		var cancel:=InputEventScreenTouch.new()
		cancel.index=0
		cancel.position=center
		cancel.canceled=true
		g._input(cancel)
		g.preview_selection()
		assert(g.selected==party and g.held.is_empty() and g.hud.select_radius==0.)
