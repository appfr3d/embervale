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
	for type in ["Stone Quarry","Stone QuarrySite","Sawmill","Gold Mine","SawmillSite","Gold MineSite","StoneWall","StoneGate","StoneOpenGate","RowanWall","SaffronWall","Barracks","Range","Stable","Forge","Watchtower","Occupied","Wall","Gate","QuarterGate","HalfGate","OpenGate","LeftGate","LeftOpenGate","GateSite","WallSite","LeftWallSite","EarlyWallSite","LateWallSite","CottageSite","FarmSite","RangeSite","BarracksSite","StableSite","WatchtowerSite","ForgeSite"]:
		s.faction=1 if type=="RowanWall" else (2 if type=="SaffronWall" else 0)
		s.units[3].pos=Vector2(20,18)
		s.units[3].prev=s.units[3].pos
		s.map.farms.clear()
		s.gate_motion.clear()
		s.structures.clear()
		s.garrison.clear()
		s.levels={s.home:1}
		s.map.sites.clear()
		var ps:=[Vector2i(22,18)]
		if type.ends_with("Wall"): ps=[Vector2i(22,16),Vector2i(22,17),Vector2i(22,18),Vector2i(22,19),Vector2i(23,19),Vector2i(24,19),Vector2i(18,22)]
		if "Gate" in type or type.ends_with("WallSite"):
			var dir:=Vector2i.DOWN if type.begins_with("Left") else Vector2i.RIGHT
			for n in [-2,-1,1,2]: ps.append(Vector2i(22,18)+dir*n)
			var travel:=0.
			if "Open" in type: travel=1.
			if type=="HalfGate": travel=.5
			if type=="QuarterGate": travel=.25
			s.gate_motion[ps[0]]=Vector3(travel,travel,0.)
			if "Open" in type:
				s.units[3].pos=Vector2(22,18)
				s.units[3].prev=s.units[3].pos
		for p in s.health.keys():
			if p!=s.home: s.health.erase(p)
		for p in ps:
			s.structures[p]="Watchtower" if type=="Occupied" else type.trim_suffix("Site")
			if type.ends_with("Wall"): s.structures[p]="Wall"
			if "Gate" in type or type.ends_with("WallSite"):
				s.structures[p]="Gate" if "Gate" in type and p==ps[0] else "Wall"
			if s.BUILDINGS[s.structures[p]].has("output"): s.map.farms[p]=0
			if type=="Occupied": s.garrison[p]=5
			s.health[p]=s.capacity(p)
			if type.ends_with("Site") and (p==ps[0] or type.ends_with("WallSite")):
				s.map.sites[p]=s.BUILD_TIME*(.1 if type=="EarlyWallSite" else (.9 if type=="LateWallSite" else .54))
			else:
				s.levels[p]=3 if type.begins_with("Stone") and s.kind_at(p)=="Wall" else 1
				s.health[p]=s.capacity(p)
				s.map.sites[p]=s.BUILD_TIME
		g.camera=g.project(Vector2(19,18))
		g.zoom=1.25 if s.structures[ps[0]] in ["Gold Mine","Sawmill","Stone Quarry"] else 2.
		g.update_view(0)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/"+type+".png")
	s.map.handmade=true
	for x in range(20,28):
		for y in range(13,23):
			var p:=Vector2i(x,y)
			s.map.nodes.erase(p)
			s.vision_nodes.erase(p)
			s.map.flowers.erase(p)
	for x in range(21,25):
		for y in range(10,28):
			var tile:=Vector2i(x,y)
			s.map.water_cells[tile]=true
			s.map.nodes.erase(tile)
			s.vision_nodes.erase(tile)
	g.configure_map()
	s.units[4].pos=Vector2(23,16)
	s.units[4].prev=s.units[4].pos
	g.selected=[4]
	s.refresh()
	s.structures.clear()
	s.map.sites.clear()
	s.health={s.home:500}
	s.units[3].pos=Vector2(20,18)
	s.units[3].prev=s.units[3].pos
	for realm in 3:
		s.faction=realm
		s.side_color=Color(s.realm().color)
		var wall:=Vector2i(19,16)
		s.structures[wall]="Wall"
		s.levels[wall]=1
		s.map.sites[wall]=s.BUILD_TIME
		s.health[wall]=s.capacity(wall)
		s.bridges.clear()
		for y in [16,20]:
			var anchor:=Vector2i(21,y)
			s.bridges[anchor]=s.wall_cells(Vector2i(20,y),Vector2i(25,y))
			if y==20:
				s.map.sites[anchor]=s.BUILD_TIME*[.5,.1,.9][realm]
				s.structures[anchor]="Bridge"
				s.health[anchor]=180
		g.camera=g.project(Vector2(21,18))
		g.zoom=1.5
		g.update_view(0)
		await process_frame
		await RenderingServer.frame_post_draw
		for x in [21,24]:
			var hit:Variant=g.pick_at(g.project(Vector2(x,20)))
			assert(hit!=null and hit[1]==Vector2i(21,20))
		var deck:=g.actor_position(s.units[4].pos)
		assert(deck.y==g.project(s.units[4].pos).y-11)
		assert(g.actor_position(Vector2(20,16))==g.project(Vector2(20,16)))
		var worker:Variant=g.pick_at(deck-Vector2(0,12))
		assert(worker!=null and worker[2]==4)
		root.get_texture().get_image().save_png("res://build/Bridge%d.png"%realm)
	g.queue_free()
	await process_frame
	await process_frame
	quit()
