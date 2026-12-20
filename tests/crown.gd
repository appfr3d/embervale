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
	var total:=0
	for style in 4:
		for size in Sim.Valley.SIZES:
			for count in [1,2]:
				# Exercise all five seed-dependent offsets of the fortress.
				for seed_id in [73,42,110,109,116]:
					var s:=Sim.new(seed_id,size,style,count)
					s.start_war(0,1)
					C.setup(s)
					var fort:Vector2i=s.crown.fort
					for side in s.sides():
						var start:Vector2i=side.home+Vector2i(1,2)
						var road:Array=side.map.route(start,fort,2)
						check(road.size()>0 and not side.map.water(fort),"dry reachable Bastion")
						check(side.map.blocked(fort),"vault locked")
						for other in s.sides():
							if side==other: continue
							total+=1
							var path:Array=side.map.route(start,other.home,2)
							var safe:=not path.is_empty()
							var prev:=start
							for p in path:
								var nearest:=Geometry2D.get_closest_point_to_segment(Vector2(fort),Vector2(prev),Vector2(p))
								if nearest.distance_to(fort)<=C.RANGE_CELLS or side.map.blocked(p): safe=false
								prev=p
							check(safe,"bypass "+str([seed_id,style,size,side.seat,other.seat]))
	print("Safe Crown routes checked ",total)

func diagonal_orders()->void:
	var s:=duel()
	var fort:Vector2i=s.crown.fort
	for direction in [Vector2i(1,1),Vector2i(-1,1),Vector2i(1,-1),Vector2i(-1,-1)]:
		var start:Vector2i=fort+direction*7
		s.spawn(start,"Guard")
		var id:=s.next_id-1
		Sim.War.march(s,[id],fort+direction*2)
		check(s.units[id].route.size()==6,"diagonal march includes start")
		for job in ["Move","Assault"]:
			check(s.order([id],job,fort+direction*2),"order into danger")
			var path:Array=s.units[id].route
			check(path.size()==5,"straight diagonal approach")
			for i in path.size(): check(path[i]==start-direction*(i+1),"no avoidance detour")
			check(s.map.grid.get_point_weight_scale(fort+direction*3)==C.AVOID_COST,"restore danger")

func explorers()->void:
	var s:=duel()
	var fort:Vector2i=s.crown.fort
	s.spawn(fort+Vector2i(2,0),"Explorer")
	var scout:Dictionary=s.units[s.next_id-1]
	s.rival.spawn(fort+Vector2i(-2,0),"Explorer")
	var rival:Dictionary=s.rival.units[s.rival.next_id-1]
	for i in 100: s.step()
	check(s.crown.shot==0 and scout.hp==scout.max_hp and rival.hp==rival.max_hp,"Bastion ignores both scouts")
	s.spawn(fort+Vector2i(4,0),"Guard")
	var guard:Dictionary=s.units[s.next_id-1]
	for i in 18: s.step()
	check(guard.hp<guard.max_hp and scout.hp==scout.max_hp,"scouts cannot shield fighters")
	C.breach(s,s.sides(),s.crown)
	scout.pos=Vector2(fort)
	C.advance(s,s.sides())
	check(s.crown.owner==-1,"scout cannot claim exposed Crown")
	check(s.map.grid.get_point_weight_scale(fort+Vector2i(2,0))==1.,"short crossings restored")

func counterattack()->void:
	for difficulty in 5:
		var s:=duel()
		var bot:Sim=s.rival
		bot.tactics.difficulty=difficulty
		C.breach(s,s.sides(),s.crown)
		s.crown.owner=0
		s.crown.pos=s.home
		army_at_home(bot,2,0)
		Sim.War.think(bot,s)
		check(not bot.tactics.has("muster") and bot.tactics.squads.is_empty(),"wait for a party")
		army_at_home(bot,6,2)
		for i in 300:
			Sim.War.think(bot,s)
			s.step()
			if bot.tactics.waves: break
		check(bot.tactics.squads.size()>=6 and bot.tactics.waves==1,"respond in force")
		check(bot.tactics.squads.values().all(func(p:Vector2i)->bool:return p==s.home),"public Crown target")
		# Reinforcements must not hitch a ride on the previous wave count.
		army_at_home(bot,1,0)
		var fresh:int=bot.next_id-1
		bot.tactics.next_wave=0
		for i in 50:
			Sim.War.think(bot,s)
			s.step()
		check(not bot.tactics.squads.has(fresh) and not bot.tactics.has("muster"),"no solo reinforcement")

func army_at_home(s:Sim,guards:int,rams:int)->void:
	for i in guards+rams: s.spawn(s.home+Vector2i(1,2),"Guard" if i<guards else "Ram")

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
	check(s.crown.captures=={1:1},"capture belongs to delivering seat")
	s.spawn(s.rival.home+Vector2i(0,2),"Guard")
	for i in 200: C.advance(s,s.sides())
	check(s.crown.owner==1 and s.crown.raid==0,"defenders interrupt theft")
	u.pos=Vector2(s.crown.fort)
	C.advance(s,s.sides())
	s.event="+10 Timber"
	check(s.theft_warning and s.rival.theft_warning,"public theft survives delivery")
	u.pos=Vector2(s.rival.home+Vector2i(2,0))
	C.advance(s,s.sides())
	check(not s.theft_warning,"interruption clears theft alert")
	u.pos=Vector2(s.crown.fort)
	for i in 159: C.advance(s,s.sides())
	check(s.crown.owner==1,"eight seconds required")
	C.advance(s,s.sides())
	check(not s.theft_warning and s.crown.owner==0 and not s.crown.held and s.crown.unit!=0,"theft resets hold")
	Save.save(s,"crown_test")
	var restored:=Save.load_slot("crown_test")
	check(restored.crown==s.crown and not restored.map.blocked(s.crown.fort),"restore stolen Crown and open vault")

func pressure()->void:
	var opts:={"humans":2,"bots":0,"realm":0,"realms":[1,1],"map":0,"seed":73,"difficulty":2,"size":60,"names":["Oak","Ash"],"crown":true}
	var host:=Online.new(opts,0)
	var guest:=Online.new(opts,1)
	for game in [host,guest]:
		var a:Sim=game.root
		var b:Sim=a.rival
		var c:=a.crown
		var teams:Array=game.teams
		C.breach(a,teams,c)
		var fort:Vector2i=c.pos
		var fog:=b.map.visible.duplicate()
		a.spawn(fort,"Guard")
		C.advance(a,teams)
		check(c.owner==0 and c.unit and "took" in game.local.event,"public pickup")
		game.local.event="+10 Timber"
		check("took" in game.local.crown_notice,"delivery preserves announcement")
		check(C.detail(b)=="Blue" and C.status(b)=="Intercept" and b.map.visible==fog,"public banner without sight")
		Sim.War.hit(b,a,Vector2(fort),c.unit,999)
		C.advance(a,teams)
		check(c.owner==-1 and C.detail(b)=="" and "dropped" in b.event,"drop clears owner")
		b.spawn(c.pos,"Archer")
		C.advance(a,teams)
		var defender:Dictionary=b.units[c.unit]
		defender.pos=Vector2(b.home)+Vector2.RIGHT
		C.advance(a,teams)
		check(C.status(a)=="Hold 5:00" and not C.urgent(c),"five minute hold")
		c.held=C.HOLD-1201
		check(not C.urgent(c),"before final minute")
		var raider:=a.next_id
		a.spawn(b.home+Vector2i.DOWN,"Guard")
		C.advance(a,teams)
		check(C.urgent(c) and C.status(a)=="Hold 1:00","last minute")
		defender.job="Garrison"
		C.advance(a,teams)
		check(C.detail(a)=="Theft in 8s" and C.status(b)=="Hold 1:00","simultaneous timers")
		defender.job="Idle"
		C.advance(a,teams)
		check(not b.theft_warning and C.detail(b)=="Your Hall","interruption")
		defender.pos=Vector2(fort)
		for i in C.THEFT-1: C.advance(a,teams)
		check(C.detail(b)=="Theft in 1s","last second")
		C.advance(a,teams)
		check(c.unit==raider and not C.urgent(c) and C.detail(a)=="Your bearer" and not b.theft_warning,"theft clears both clocks")
		var career:=preload("res://ui/career.gd")
		check((career.medals(a)&2)==2 and (career.medals(b)&2)==0,"only thief earns medal")
		check(a.milestones[-2][3]>4800 and a.milestones[-1][2]=="Stole Crown","hold before theft")
		check("stole" in game.local.event,"theft announcement")
	check(host.checksum()==guest.checksum(),"two room perspectives agree")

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
	diagonal_orders()
	explorers()
	counterattack()
	moon()
	siege()
	pressure()
	network()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://crown_test"))
	if not errors: print("ALL PASSED")
	quit(errors)
