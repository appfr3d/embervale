extends SceneTree
const Game=preload("res://ui/game.gd")
func _init()->void:
	run.call_deferred()

func run()->void:
	var g:=Game.new()
	root.add_child(g)
	g.hud.setup=false
	g.hud.visible=false
	g.hud.paused=true
	g.selected=[]
	var s:=g.sim
	s.units.clear()
	for i in 4:
		s.spawn(Vector2i(17+2*i,22-2*i),["Steward","Guard","Archer","Rider"][i])
	g.camera=g.project(Vector2(19.5,19.5))
	g.zoom=2.0
	s.vision_nodes.clear()
	for frame in 4:
		for actor in s.units.values(): actor.cool=s.ROLES[actor.role].delay-frame*3
		g.update_view(0)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/attack%d.png"%frame)
	quit()
