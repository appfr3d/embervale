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
	g.hud.free()
	g.mixer.free()
	g.free()
	print("HUD transforms ALL PASSED")
	quit()
