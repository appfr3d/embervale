extends SceneTree
const Sim=preload("res://sim/match.gd")
const Storage=preload("res://sim/storage.gd")
const Game=preload("res://ui/game.gd")
const A:=Vector2i(15,16)
const B:=Vector2i(22,17)
const RANGE:=Vector2i(17,22)
const STABLE:=Vector2i(22,21)
const FORGE:=Vector2i(19,14)
var failures:=0

func check(ok:bool,msg:String)->void:
	if not ok:
		printerr("FAILED ",msg)
		failures+=1

func advance(s:Sim,n:int)->void:
	for i in n: s.economy()

func _init()->void:
	var s:=Sim.new()
	s.start_war(0,1)
	check(s.build([1],Vector2i(15,20),"Farm")=="Foundation placed","opening farm")
	check(s.build([2],STABLE,"Cottage")=="Need 50 timber","20 more timber needed")
	check(s.bank==[30,0,0,0],"no charge on failure")
	s=Sim.new()
	s.start_war(0,1)
	s.bank=[600,150,100,400]
	s.cap=14
	s.levels[s.home]=2
	check(s.build([1],A,"Barracks")=="Foundation placed","rear barracks")
	check(s.build([2],B,"Barracks")=="Foundation placed","second barracks")
	check(s.build([3],RANGE,"Range")=="Foundation placed","range")
	check(s.build([4],STABLE,"Stable")=="Foundation placed","stable")
	advance(s,300)
	check(s.build([1],FORGE,"Forge")=="Foundation placed","forge")
	advance(s,320)
	check(s.bank==[250,115,100,400],"building prices")
	check(s.price(A)==[25,15,10] and s.price(s.home)==[120,80,50],"upgrade prices")
	check(s.train()=="Steward queued" and s.train("Explorer")=="Explorer queued","hall FIFO")
	for p in [A,A,B,RANGE,STABLE,FORGE]:
		var role:String=Sim.BUILDINGS[s.kind_at(p)].train
		check(s.train(role,p)==role+" queued","recruit "+role)
	check(s.queues.size()==6 and s.queued==8,"per building reservations")
	check(s.bank==[200,115,45,135],"immediate recruitment charges")
	s.rallies[A]=Vector2i(12,18)
	s.rallies[B]=Vector2i(25,18)
	advance(s,70)
	for at in s.queues: check(s.queues[at].elapsed==70,"parallel progress")
	check(Storage.save(s,"production_test"),"save simultaneous queues")
	var path:=ProjectSettings.globalize_path("user://production_test")
	check(DirAccess.copy_absolute(path,ProjectSettings.globalize_path("res://build/workshops.save"))==OK,"browser fixture")
	var loaded:=Storage.load_slot("production_test")
	check(loaded.queues==s.queues and loaded.rallies==s.rallies and loaded.queued==8,"restore queues")
	check(loaded.train("Guard",B)=="Guard queued","last free bed")
	var paid:=loaded.bank.duplicate()
	check(loaded.train()=="Build a cottage for more beds" and loaded.bank==paid,"no double booking")
	Sim.War.hit(loaded.rival,loaded,Vector2(B),B,5000)
	check(loaded.queued==7 and not loaded.rallies.has(B) and not loaded.queues.has(B),"only destroyed orders released")
	check(loaded.queues[A].elapsed==70 and loaded.train()=="Steward queued","survivor clock and released bed")
	advance(s,50)
	check(s.trained==1 and s.units[6].role=="Steward" and s.queues[s.home].roles==["Explorer"],"first Hall order")
	advance(s,90)
	check(s.trained==3 and s.queues[A].elapsed==0 and not s.queues.has(B),"twin barracks finish at same tick")
	check(s.units[7].goal==s.rallies[A] and s.units[8].goal==s.rallies[B],"source rallies")
	check(s.units[7].pos.distance_to(Vector2(A))<2 and s.units[8].pos.distance_to(Vector2(B))<2,"source spawning")
	advance(s,210)
	check(s.trained==8 and s.queued==0 and s.queues.is_empty(),"queues finish in parallel")
	legacy_save(s)
	picking()
	if failures==0: print("ALL PASSED")
	quit(failures)

func legacy_save(s:Sim)->void:
	var data:=Storage.pack(s)
	data.erase("queues")
	data.erase("rallies")
	data.muster=[["Guard",B],["Steward",s.home],["Guard",B],["Guard",A]]
	data.queued=4
	data.training=87
	data.rally=Vector2i(24,18)
	var f:=FileAccess.open("user://legacy_test",FileAccess.WRITE)
	f.store_var({"version":5,"seed":73,"nodes":s.map.nodes,"player":data})
	f.close()
	var loaded:=Storage.load_slot("legacy_test")
	check(loaded.queued==4 and loaded.bank==s.bank,"migration preserves paid orders")
	check(loaded.queues[B].elapsed==87 and loaded.queues[A].elapsed==0 and loaded.queues[B].roles.size()==2,"only active order had progress")
	check(loaded.rallies[B]==data.rally and loaded.rallies[s.home]==data.rally,"migration preserves rally")

func picking()->void:
	var g:=Game.new()
	for art in Sim.STAGES.Hall:
		var w:float=Game.WIDTHS[art]
		var h:float=g.height(art)
		var pos:=g.project(g.sim.home)
		var hall:=[Rect2(pos-Vector2(w*.5,h-18),Vector2(w,h)).grow(4),g.sim.home,0,false]
		var rear:=[Rect2(g.project(A)-Vector2(62,95),Vector2(124,113)),A,0,false]
		g.picks=[rear,hall]
		check(g.pick_at(pos-Vector2(30,85))[1]==A,"reach behind tier "+str(art))
		check(g.pick_at(pos-Vector2(0,20))[1]==g.sim.home,"tap facade")
		g.picks=[hall]
		check(g.pick_at(hall[0].position+Vector2(8,8))==null,"ignore corner")
	g.hud.free()
	g.audio.free()
	g.free()
