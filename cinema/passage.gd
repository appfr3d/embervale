extends "res://ui/game.gd"
# In-engine gate close-up. Stage the line once, then use ordinary Move orders.
const GATE:=Vector2i(22,18)
var frame:=0

func _ready()->void:
	super()
	set_process_input(false)
	hud.visible=false
	choose([])
	sim.units.clear()
	for x in range(20,26):
		var p:=Vector2i(x,18)
		sim.structures[p]="Gate" if p==GATE else "Wall"
		sim.levels[p]=1
		sim.health[p]=sim.capacity(p)
		sim.map.sites[p]=sim.BUILD_TIME
		sim.map.grid.set_point_solid(p)
	sim.map.gates[GATE]=true
	sim.spawn(GATE+Vector2i(0,-3))
	sim.spawn(GATE+Vector2i(-1,-3),"Guard")
	sim.spawn(Vector2i(17,20))
	sim.refresh()
	camera=project(Vector2(21.6,17.4))
	zoom=3.25

func _process(_delta:float)->void:
	if frame==16: sim.order([5],"Move",GATE+Vector2i(0,3))
	if frame==47: sim.order([6],"Move",GATE+Vector2i(-1,3))
	if frame==150: sim.order([5],"Move",GATE+Vector2i(0,-3))
	if frame>=268:
		get_tree().quit()
		return
	while sim.ticks<frame*2/3: sim.step()
	blend=fposmod(frame*2./3.,1.)
	update_view(1./30.)
	frame+=1
