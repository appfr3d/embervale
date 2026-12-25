extends SceneTree
const Game=preload("res://ui/game.gd")
const Sim=Game.Sim
const Online=Game.Online
const Save=Game.Storage
const SITE:=Vector2i(18,22)
var failures:=0

func check(ok:bool,reason:String)->void:
	if not ok:
		failures+=1
		printerr("FAILED ",reason)

func town()->Sim:
	var s:=Sim.new()
	s.start_war(0,1)
	s.bank=[600,600,600,600]
	s.levels[s.home]=2
	return s

func build(s:Sim,kind:String)->void:
	check(s.build(s.workers(),SITE,kind)=="Foundation placed","start "+kind)
	for i in 250: s.economy()
	check(s.levels.has(SITE),"finish "+kind)

func buildings()->void:
	for kind in Sim.BUILDINGS:
		if kind=="Bridge": continue # Permanent terrain. Construction and demolition are covered in bridges.gd.
		var s:=town()
		build(s,kind)
		if kind=="Watchtower":
			s.spawn(Vector2i(19,22),"Archer")
			s.station(SITE,[s.next_id-1])
			for i in 40: s.economy()
			check(s.garrison.has(SITE),"staff tower")
		if kind=="Cottage":
			s.upgrade(SITE)
			for i in Sim.UPGRADE_TIME: s.economy()
			check(s.cap==11,"six extra beds")
			for i in 3: s.spawn(Vector2i(19,22),"Guard")
		if kind=="Gate": check(s.map.gates.has(SITE),"gate open")
		if s.producer(SITE):
			s.cap+=4
			s.train(Sim.BUILDINGS[kind].train,SITE)
			s.train("Steward")
			s.rallies[SITE]=s.home
			check(s.queued==2,"two producers")
		if kind!="Cottage": s.upgrade(SITE)
		var count:=s.units.size()
		var bank:=s.bank.duplicate()
		check(s.demolish(SITE,kind)==kind+" demolished","demolish "+kind)
		for table in [s.health,s.map.sites,s.structures,s.levels,s.upgrades,s.restoring,s.fell,s.queues,s.rallies,s.garrison,s.map.gates,s.gate_motion,s.map.farms]:
			check(not table.has(SITE),"cleanup "+kind)
		check(not s.map.grid.is_point_solid(SITE) and not s.razed and s.bank==bank,"land and accounting")
		check(s.units.size()==count,"occupants survive")
		if kind=="Cottage": check(s.cap==5 and s.train()=="Build a cottage for more beds","housing limit")
		if kind=="Watchtower":
			var archer:Dictionary=s.units[s.next_id-1]
			check(archer.job=="Idle" and not s.map.blocked(s.cell(archer)),"archer evacuated")
		if Sim.BUILDINGS[kind].has("train"): check(s.queued==1 and s.queues.has(s.home),"other training continues")
		if kind=="Farm":
			for tick in 240: s.economy()
			check(s.bank==bank,"no ghost harvest")
			check(s.build(s.workers(),SITE,"Cottage")=="Foundation placed","immediate reuse")

func construction()->void:
	var s:=town()
	var next:=SITE+Vector2i.RIGHT
	check(s.fortify([1],[SITE,next])=="Wall started","wall line")
	s.demolish(SITE,"Wall")
	check(s.units[1].job=="Idle" and not s.map.blocked(SITE),"cancel worker job")
	for i in 230: s.economy()
	check(s.levels.has(next) and not s.map.sites.has(SITE),"finish remaining wall")
	s.demolish(next,"Wall")
	check(s.build([1],SITE,"Watchtower")=="Foundation placed","tower site")
	s.restoring[SITE]=2
	s.demolish(SITE,"Watchtower")
	check(not s.restoring.has(SITE) and s.units[1].job=="Idle","stop rebuilding")
	check(Save.save(s,"demolition_test"),"save cleared ground")
	var restored:=Save.load_slot("demolition_test")
	check(not restored.map.blocked(next) and not restored.map.blocked(SITE) and restored.fell.is_empty(),"clear after reload")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://demolition_test"))

func controls()->void:
	var g:=Game.new()
	g.mixer.muted=true
	var s:=g.sim
	build(s,"Farm")
	g.choose([],s.home)
	g.command("demolish")
	check(g.hud.demolition=="","Hall has no demolition prompt")
	g.screen=Vector2(844,390)
	g.zoom=.82
	g.camera=g.project(s.home)
	var point:=Vector2(317,241)
	s.units[1].pos=Vector2(17,21)
	g.picks.append([Rect2(g.project(SITE)-Vector2(27,45),Vector2(54,48)),Vector2i(17,21),1,false,s])
	g.choose([1])
	g.tap(point)
	check(g.focus==SITE and g.selected.is_empty(),"tap below steward selects farm")
	g.command("demolish")
	check(g.hud.demolition=="Farm" and s.levels.has(SITE),"confirmation required")
	g.command("keep_building")
	g.command("confirm_demolition")
	check(s.levels.has(SITE),"cancel prevents accidental removal")
	g.command("demolish")
	g.command("confirm_demolition")
	check(g.focus==Sim.NONE and not s.map.sites.has(SITE),"settlement removal and deselect")
	g.hud.free()
	g.mixer.free()
	g.free()

func multiplayer()->void:
	var opts:={"humans":2,"bots":0,"realm":0,"map":0,"seed":73,"difficulty":2,"size":60,"names":["Oak","Ash"],"crown":true}
	var host:=Online.new(opts,0)
	var guest:=Online.new(opts,1)
	for game in [host,guest]:
		var s:Sim=game.root
		build(s,"Farm")
		var order:=["demolish",[],SITE.x,SITE.y,"Farm",0]
		for p in [s.home,s.crown.fort]:
			check(game.execute(0,["demolish",[],p.x,p.y,"Hall",0])=="Building unavailable","protected objective")
		check(game.execute(1,order)=="Building unavailable","ownership")
		check(game.execute(0,["demolish",[],SITE.x,SITE.y,"Wall",0])=="Building unavailable","stale building type")
		check(game.execute(0,order)=="Farm demolished","owner removal")
		check(game.execute(0,order)=="Building unavailable","duplicate")
		game.tick()
	check(host.checksum()==guest.checksum(),"synchronized removal")

func _init()->void:
	buildings()
	construction()
	controls()
	multiplayer()
	if not failures: print("ALL PASSED")
	quit(failures)
