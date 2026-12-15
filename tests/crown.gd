extends SceneTree
const Sim=preload("res://sim/match.gd")
const Online=preload("res://sim/online.gd")
const Save=preload("res://sim/storage.gd")
const C=Sim.Crown
var errors:=0

func check(ok:bool,why:String)->void:
	if not ok:
		printerr("FAILED ",why)
		errors+=1

func duel()->Sim:
	var s:=Sim.new()
	s.start_war(0,1)
	C.setup(s)
	s.human_seats=2
	return s

func approaches()->void:
	for style in 4:
		for size in Sim.Valley.SIZES:
			for count in [1,2]:
				var s:=Sim.new(73,size,style,count)
				s.start_war(0,1)
				C.setup(s)
				for side in s.sides():
					var road:Array=s.map.route(side.home+Vector2i(1,2),s.crown.fort,2)
					check(road.size()>0 and not s.map.water(s.crown.fort),"dry reachable Bastion")
					check(side.map.blocked(s.crown.fort),"vault locked")

func moon()->void:
	var s:=duel()
	var tower:=Vector2i(33,18)
	s.map.block(tower)
	s.structures[tower]="Watchtower"
	s.levels[tower]=1
	s.map.sites[tower]=s.BUILD_TIME
	s.health[tower]=s.capacity(tower)
	s.refresh()
	var edge:=tower+Vector2i(12,0)
	check(s.map.visible.has(edge),"daylight sight")
	for side in s.sides(): side.ticks=3599
	for i in 402: s.step()
	check(s.map.explored.has(edge) and not s.map.visible.has(edge),"dusk returns fog")
	check(s.map.visible.has(tower+Vector2i(9,0)) and not s.map.visible.has(tower+Vector2i(10,0)),"night beacon sight")
	check(s.wolves.size()>0 and s.rival.wolves==s.wolves,"moonwolves")
	check(Save.save(s,"crown_test"),"night save")
	var loaded:=Save.load_slot("crown_test")
	check(loaded.wolves==s.wolves and loaded.crown==s.crown and loaded.map.blocked(loaded.crown.fort),"restore moonwolves and fort")
	var w:Dictionary=s.wolves[0]
	s.spawn(Vector2i(w.pos),"Explorer")
	var scout:Dictionary=s.units[s.next_id-1]
	for i in 6: s.step()
	check(scout.hp<scout.max_hp,"isolated scout vulnerable at night")
	s.spawn(Vector2i(w.pos),"Guard")
	s.refresh()
	for i in 90: s.step()
	check(w not in s.wolves,"a guard can drive off the wolf")
	for side in s.sides(): side.ticks=5600
	for i in 400: s.step()
	check(s.wolves.is_empty() and s.map.visible.has(edge),"dawn")
	loaded.cap=17
	for i in 9: loaded.spawn(Vector2i(23,25),"Guard" if i<6 else "Ram")
	loaded.refresh()
	Save.save(loaded,"crown_test")
	DirAccess.copy_absolute(ProjectSettings.globalize_path("user://crown_test"),ProjectSettings.globalize_path("res://build/crown.save"))

func army(s:Sim,guards:int,rams:int)->void:
	for i in guards+rams: s.spawn(Vector2i(21,21),"Guard" if i<guards else "Ram")

func siege()->void:
	var s:=duel()
	s.spawn(Vector2i(21,21),"Explorer")
	C.send(s,s.units.keys())
	check(s.units[s.next_id-1].job=="Idle","no scouting shortcut")
	army(s,3,2)
	C.send(s,s.troops(false))
	for i in 2100: s.step()
	check(s.crown.hp==C.HP and s.troops(false).is_empty(),"small assault repelled and Bastion repaired")
	s=duel()
	army(s,6,3)
	C.send(s,s.troops(false))
	var posts:={}
	for soldier in s.troops(false): posts[s.units[soldier].goal]=true
	check(posts.size()==9,"separate siege positions")
	for i in 800:
		s.step()
		if s.crown.unit: break
	check(s.crown.unit>0 and s.losses>0 and not s.map.blocked(s.crown.fort),"costly breach and pickup")
	var id:int=s.crown.unit
	var gate:Vector2i=s.crown.pos
	s.map.block(gate)
	s.map.open_gate(gate)
	Sim.War.hit(s.rival,s,Vector2(s.crown.pos),id,999)
	C.advance(s,s.sides())
	check(s.crown.owner<0 and not s.crown.held,"death drops Crown")
	check(s.crown.pos!=gate and not s.map.grid.is_point_solid(s.crown.pos),"gate cannot trap drop")
	for soldier in s.troops(false): s.units[soldier].pos=Vector2(s.home+Vector2i(2,0))
	s.rival.spawn(s.crown.pos,"Rider")
	C.advance(s,s.sides())
	check(s.crown.owner==1,"enemy recovery")
	var u:Dictionary=s.rival.units[s.crown.unit]
	u.pos=Vector2(s.rival.home+Vector2i(2,0))
	C.advance(s,s.sides())
	check(not s.crown.unit and s.crown.pos==s.rival.home,"secured in Hall")
	s.spawn(s.rival.home+Vector2i(0,2),"Guard")
	for i in 200: C.advance(s,s.sides())
	check(s.crown.owner==1 and s.crown.raid==0,"defenders interrupt theft")
	u.pos=Vector2(s.crown.fort)
	for i in 159: C.advance(s,s.sides())
	check(s.crown.owner==1,"eight seconds required")
	C.advance(s,s.sides())
	check(s.crown.owner==0 and not s.crown.held and s.crown.unit!=0,"theft resets hold")
	Save.save(s,"crown_test")
	var restored:=Save.load_slot("crown_test")
	check(restored.crown==s.crown and not restored.map.blocked(s.crown.fort),"restore stolen Crown and open vault")

func network()->void:
	var opts:={"humans":2,"bots":0,"realm":0,"map":0,"seed":73,"difficulty":2,"size":60,"names":["Oak","Ash"],"crown":true}
	var host:=Online.new(opts,0)
	var guest:=Online.new(opts,1)
	for game in [host,guest]:
		army(game.root,6,3)
		game.execute(0,["crown",game.root.troops(false),-1,-1,"",0])
		for i in 900:
			game.tick()
			if game.root.crown.held: break
		check(game.root.crown.held==1,"online return")
		for i in C.HOLD-2: game.tick()
		check(game.local.result=="","no premature victory")
		game.tick()
	check(host.local.won and guest.local.result=="Defeat" and guest.local.crown.winner==0,"five minute hold")
	check(host.checksum()==guest.checksum(),"identical night and Crown simulation")

func _init()->void:
	approaches()
	moon()
	siege()
	network()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://crown_test"))
	if not errors: print("ALL PASSED")
	quit(errors)
