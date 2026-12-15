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
	var s:=g.sim
	s.start_war(0,1)
	s.Crown.setup(s)
	s.crown.fort=Vector2i(23,15)
	s.crown.pos=s.crown.fort
	for p in s.map.nodes.keys():
		if p.distance_to(s.crown.fort)<4: s.map.nodes.erase(p)
	s.units[4].pos=Vector2(23,17)
	s.units[4].prev=s.units[4].pos
	s.units[2].pos=Vector2(21,14)
	s.units[2].prev=s.units[2].pos
	s.structures[Vector2i(18,22)]="Watchtower"
	s.levels[Vector2i(18,22)]=1
	s.map.sites[Vector2i(18,22)]=s.BUILD_TIME
	s.health[Vector2i(18,22)]=100
	g.camera=g.project(Vector2(19,17))-Vector2(0,36)
	for view in ["Bastion","Moon","Behind","Dawn"]:
		g.selected=[2] if view=="Behind" else [4]
		g.zoom=1.6
		s.ticks={"Bastion":100,"Moon":4350,"Behind":4800,"Dawn":5800}[view]
		s.refresh()
		g.update_view(0)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/"+view+".png")
	quit()
