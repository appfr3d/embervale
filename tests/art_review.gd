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
	s.levels[s.home]=1
	g.selected=[]
	s.units[4].pos=Vector2(21,15)
	s.units[4].prev=s.units[4].pos
	for type in ["Barracks","Range","Stable","Forge","Watchtower","Occupied","Wall"]:
		s.structures.clear()
		s.garrison.clear()
		s.levels={s.home:1}
		s.map.sites.clear()
		var ps:=[Vector2i(22,18)]
		if type=="Wall": ps=[Vector2i(22,16),Vector2i(22,17),Vector2i(22,18),Vector2i(22,19),Vector2i(23,19),Vector2i(24,19),Vector2i(18,22)]
		for p in s.health.keys():
			if p!=s.home: s.health.erase(p)
		for p in ps:
			s.structures[p]="Watchtower" if type=="Occupied" else type
			if type=="Occupied": s.garrison[p]=5
			s.health[p]=s.capacity(p)
			s.levels[p]=1
			s.map.sites[p]=s.BUILD_TIME
		g.camera=g.project(Vector2(19,18))
		g.zoom=2
		g.update_view(0)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/"+type+".png")
	quit()
