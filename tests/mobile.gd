extends SceneTree
const Game=preload("res://ui/game.gd")
var failures:=0

func _init()->void:
	check_pacing.call_deferred()

func check(ok:bool,label:String)->void:
	if not ok:
		printerr("FAILED ",label)
		failures+=1

func check_pacing()->void:
	var game:=Game.new()
	root.add_child(game)
	game.set_process(false)
	game.touch_screen=true
	game.hud.setup=false
	game.redraw_needed=false
	# The display can fire 120 callbacks a second. A resting camera should
	# redraw at 20 Hz while the clock advances exactly one second.
	for hz in [60,120]:
		var tick:int=game.sim.ticks
		var rendered:=0
		for i in hz:
			game._process(1./hz)
			if game.pending_delta==0.: rendered+=1
		check(rendered==20,"steady touch view at %d Hz"%hz)
		check(game.sim.ticks-tick==20,"game clock at %d Hz"%hz)
	game._process(1./120.)
	check(game.pending_delta>0.,"skip redundant refresh")
	game.redraw_needed=true
	game._process(1./120.)
	check(game.pending_delta==0.,"input bypasses delay")
	game.hud.paused=true
	var before:int=game.sim.ticks
	for i in 120: game._process(1./120.)
	check(game.sim.ticks==before and game.pending_delta==0.,"pause discards idle time")
	game.hud.paused=false
	game.hud.speed=4
	for i in 60: game._process(1./60.)
	check(absi(game.sim.ticks-before-80)<=1,"fast forward still runs at 4x")
	game.free()
	if not failures: print("ALL PASSED")
	quit(failures)
