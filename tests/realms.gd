extends SceneTree
const Game=preload("res://ui/game.gd")
const Sim=Game.Sim
const Save=preload("res://sim/storage.gd")
const War=Sim.War
const SITE:=Vector2i(22,18)
const WALL:=Vector2i(18,22)
var failed:=0

func check(value:bool,message:String)->void:
	if not value:
		printerr("FAILED ",message)
		failed+=1

func place(s:Sim,p:Vector2i,kind:String,level:int=1)->void:
	s.map.sites[p]=s.BUILD_TIME
	s.structures[p]=kind
	s.levels[p]=level
	s.health[p]=s.capacity(p)
	s.map.grid.set_point_solid(p)
	if kind=="Cottage": s.cap+=4+(level-1)*2
	if kind=="Gate": s.map.gates[p]=true
	if Sim.BUILDINGS[kind].has("output"): s.map.farms[p]=0

func wreck(s:Sim,p:Vector2i)->void:
	War.hit(s.rival,s,Vector2(p),p,s.capacity(p))

func fixture(s:Sim,name:String)->void:
	check(Save.save(s,"realms_test"),"write save")
	var path:=ProjectSettings.globalize_path("user://realms_test")
	check(DirAccess.copy_absolute(path,ProjectSettings.globalize_path("res://build/"+name+".save"))==OK,"browser fixture")

func rebuild()->void:
	var s:=Sim.new()
	s.start_war(1,2)
	s.levels[s.home]=3
	s.health[s.home]=s.hall_hp()
	place(s,SITE,"Cottage",3)
	place(s,WALL,"Wall")
	place(s,WALL+Vector2i.RIGHT,"Wall")
	place(s,WALL+Vector2i.LEFT,"Wall")
	wreck(s,SITE)
	wreck(s,WALL)
	check(s.cap==5 and s.fell[SITE].level==3 and s.fell[WALL].kind=="Wall","record type and lost beds")
	check(s.repair_price(SITE)==[63,23,15] and s.repair_price(WALL)==[4,0,0],"half price rounded up")
	check(s.repair(SITE)=="Need 23 stone" and s.fell.has(SITE) and s.bank==[70,0,0,0],"atomic rejection")
	s.bank=[200,100,50,0]
	# Isolate the build timer from the scout that triggers steward defense.
	s.rival.units.erase(5)
	s.rival.refresh()
	fixture(s,"ruins")
	s=Save.load_slot("realms_test")
	check(s.repair(SITE)=="Foundation placed" and s.bank==[137,77,35,0],"pay to restore")
	check(s.repair(WALL)=="Foundation placed" and s.bank[0]==133 and s.map.grid.is_point_solid(WALL),"rebuild solid wall")
	check(s.repair(SITE)=="Cannot repair" and s.cap==5,"no duplicate charge or early beds")
	for tick in 40: s.economy()
	Save.save(s,"realms_test")
	s=Save.load_slot("realms_test")
	for tick in 260: s.economy()
	check(s.levels.get(SITE)==3 and s.health[SITE]==s.capacity(SITE) and s.cap==13,"level and beds restored after reload")
	check(s.levels.get(WALL)==1 and s.restoring.is_empty(),"wall finished")
	for kind in Sim.BUILDINGS:
		if kind=="Bridge": continue # Permanent terrain. Construction and demolition are covered in bridges.gd.
		var t:=Sim.new()
		t.start_war(0,2)
		t.levels[t.home]=3
		t.bank=[500,500,500,0]
		place(t,SITE,kind,2)
		wreck(t,SITE)
		check(t.fell[SITE].kind==kind and t.repair(SITE)=="Foundation placed","restore "+kind)
		for tick in 280: t.economy()
		check(t.levels.get(SITE)==2 and t.kind_at(SITE)==kind and t.health.get(SITE)==t.capacity(SITE),"finish "+kind)
		if kind=="Gate": check(t.map.gates.has(SITE),"repaired gate opens")
		if kind=="Farm":
			check(t.bank[3]==0,"no instant harvest")
			for tick in 160: t.economy()
			check(t.bank[3]==15,"farm level yield")
	var previous:=Sim.new()
	previous.spawn(Vector2i(20,21),"Archer")
	previous.units[5].max_hp=65
	previous.units[5].hp=40
	place(previous,WALL,"Wall")
	previous.health[WALL]=110
	var legacy:=Save.pack(previous)
	legacy.fell={SITE:51}
	legacy.erase("restoring")
	var old:=Sim.new()
	Save.restore(old,legacy)
	check(old.units[5].max_hp==58 and old.units[5].hp==36 and old.health[WALL]==132,"migrate damaged archer and wall")
	check(old.fell[SITE].kind=="Rubble" and old.repair(SITE)=="Cannot repair","legacy debris")
	var g:=Game.new()
	g.sim=old
	g.focus=SITE
	g.rubble_focus=true
	g.mixer.muted=true
	g.command("clear")
	check(old.fell.is_empty() and old.bank[0]==70,"free clearance")
	g.hud.free()
	g.mixer.free()
	g.free()

func overview()->void:
	for won in [false,true]:
		var g:=Game.new()
		g.mixer.muted=true
		var s:=g.sim
		s.start_war(0,2)
		g.refresh_fog()
		check(not g.visible_at(s.rival.home),"no early reveal")
		if won: War.hit(s,s.rival,Vector2.ZERO,s.rival.home,9999)
		else: wreck(s,s.home)
		s.step()
		var explored:=s.map.explored.size()
		var observed:=s.map.visible.size()
		g.refresh_fog()
		check(s.won==won and g.overview and g.final_cells.size()==Sim.Valley.SIZE**2,"reveal all on "+s.result)
		check(g.mask.get_pixel(0,0).r==1. and g.visible_at(s.rival.home) and g.final_nodes.size()==s.map.nodes.size(),"actual final terrain")
		check(s.map.explored.size()==explored and s.map.visible.size()==observed,"player vision preserved")
		g.command("review")
		check(g.hud.inspect_result,"review active")
		g.sim=Sim.new()
		g.refresh_fog()
		check(not g.overview and not g.visible_at(War.KEEP),"fog reset")
		g.hud.free()
		g.mixer.free()
		g.free()

func combat()->void:
	var s:=Sim.new()
	s.start_war(2,0)
	var e:RefCounted=s.rival
	s.units.clear()
	e.units.clear()
	s.spawn(Vector2i(20,21),"Rider")
	for y in [20,21,22]: e.spawn(Vector2i(21,y),"Archer")
	e.spawn(Vector2i(19,21),"Archer")
	e.spawn(Vector2i(21,21),"Guard")
	s.refresh()
	e.refresh()
	var ids:Array=e.units.keys()
	War.attack(s,e,s.troops(),ids[1])
	War.advance(s,e)
	check(e.units[ids[1]].hp==24 and e.units[ids[0]].hp==46 and e.units[ids[2]].hp==46,"rider primary plus two half strikes")
	check(e.units[ids[3]].hp==58 and e.units[ids[4]].hp==150,"rear and shield safe")
	s.map.grid.set_point_solid(Vector2i(20,20))
	s.units[s.troops()[0]].cool=0
	War.advance(s,e)
	check(e.units[ids[0]].hp==46,"no splash through a corner")

func casualties()->void:
	var view:=preload("res://ui/world.gd").new()
	var s:=view.sim
	s.start_war(1,2)
	var e:Sim=s.rival
	var id:=e.next_id
	e.spawn(SITE,"Guard")
	War.hit(s,e,Vector2(SITE),id,999,"Ram")
	check(not e.units.has(id) and id not in e.troops(),"fallen guard removed from orders")
	var loss:Array=e.casualties[0]
	check(view.loss_visible(loss,s.ticks+4),"visible fall")
	s.map.visible.erase(SITE)
	check(not view.loss_visible(loss,s.ticks+4),"fog hides a fall")
	s.refresh()
	check(not view.loss_visible(loss,s.ticks+16),"fall expires")
	check(not Save.pack(e).has("casualties"),"no bodies in saves")
	War.neutral_hit(e,e.units.values()[0],Vector2(SITE),999)
	check(e.casualties.size()==2,"wildlife attack")
	e.ticks+=16
	War.advance(e,s)
	check(e.casualties.is_empty(),"old casualty records removed")
	view.free()

func _init()->void:
	for realm in [1,2]:
		for i in [0,1,6,8,22,23,24,25,26,27,28,29,30,87,88,89,90,91]+range(48,80)+range(80,87)+range(92,108):
			if i==78: continue
			var frame:=Game.frame_id(i,realm)
			var box:=Game.region(frame)
			check(frame>=1000 and box.has_area() and Rect2i(Vector2i.ZERO,Game.REALMS.get_size()).encloses(box),"sprite %d / %d"%[realm,i])
	casualties()
	rebuild()
	overview()
	combat()
	if not failed: print("ALL PASSED")
	quit(failed)
