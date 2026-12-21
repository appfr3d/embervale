extends SceneTree
const Online=preload("res://sim/online.gd")
const Sim=Online.Sim
var errors:=0

func check(test:bool,reason:String)->void:
	if not test:
		errors+=1
		printerr("FAILED ",reason)

func options(humans:int,bots:int)->Dictionary:
	return {"humans":humans,"bots":bots,"realm":2,"map":2,"seed":117,"difficulty":2,"size":60,"names":["Oak","Pine","Ash"].slice(0,humans)}

func duel()->void:
	var host:=Online.new(options(2,0),0)
	var guest:=Online.new(options(2,0),1)
	check(host.local.faction==2 and guest.local.faction==0,"distinct realms")
	check(not guest.local.map.visible.has(host.local.home),"private sight")
	check(guest.local.sides().size()==2 and guest.local.enemies_left()==1,"guest perspective")
	for game in [host,guest]:
		for seat in 2:
			var side:Sim=game.teams[seat]
			var worker:int=side.workers()[0]
			game.execute(seat,["auto_gather",[worker],-1,-1,"",0])
			check(side.units[worker].get("auto_kind")==0,"auto timber")
			game.execute(seat,["auto_gather",[worker],-1,-1,"",3])
			check(side.units[worker].get("auto_kind")==0,"no auto food")
			var farm:Vector2i=side.home+Vector2i(0,3)
			var packet:Array=["build",side.workers(),farm.x,farm.y,"Farm",0]
			check(game.execute(seat,JSON.parse_string(JSON.stringify(packet)))=="Foundation placed","farm order")
		for i in 500: game.tick()
		check(game.local.bank[3]>0 and game.teams[1].bank[3]>0,"independent farms")
		check(game.teams[1].tactics.get("plan")==null,"no AI on human realms")
		check(game.execute(1,["build",[1],50,52,"Guess",0])=="","invalid building")
		check(game.execute(1,["train",[],49,49,"Unknown",0])=="","invalid unit")
		for bad in [null,[],["build",["x"],1,2,"Farm",0],["wall",[1],1,2,"",[]],["attack",[],1,1,"",3]]:
			check(game.execute(0,bad)=="","malformed order")
		game.execute(0,["resign",[],-1,-1,"",0])
		game.tick()
	check(host.checksum()==guest.checksum(),"duel synchronization")
	check(guest.local.result=="Victory" and host.local.result=="Defeat","guest victory")

func trio()->void:
	var a:=Online.new(options(3,0),0)
	var b:=Online.new(options(3,0),2)
	for game in [a,b]:
		game.execute(0,["resign",[],-1,-1,"",0])
		for i in 75: game.tick()
		check(game.teams[1].enemies_left()==1 and game.teams[2].result=="","eliminated host still runs game")
		var defender:Sim=game.teams[1]
		var attacker:Sim=game.teams[2]
		var scout_id:int=attacker.workers()[0]
		game.execute(1,["order",[scout_id],25,25,"Move",0])
		check(attacker.units[scout_id].job=="Idle","cannot command another seat")
		attacker.spawn(defender.home+Vector2i(2,0),"Ram")
		attacker.refresh()
		game.execute(2,["attack",[attacker.next_id-1],defender.home.x,defender.home.y,"",1])
		for i in 300: game.tick()
	check(a.checksum()==b.checksum(),"three-way synchronization")
	check(b.local.won and a.local.result=="Defeat","third seat destroyed remaining Hall")
	check(a.local.milestones==b.local.milestones and a.local.milestones.size()==2,"spectator sees both falls")
	check(a.local.milestones[0][1]==0 and a.local.milestones[1][1]==1,"Hall order by seat")
	check(a.local.battle_ticks()==b.local.battle_ticks(),"same result time")
	var mixed:=Online.new(options(2,1),1)
	for i in 750: mixed.tick()
	check(mixed.teams[2].tactics.has("plan") and mixed.teams[2].earned[0]>0 and not mixed.local.tactics.has("plan"),"only NPC plans")

func recovery()->void:
	var config:=options(2,0)
	config.realms=[2,2]
	var host:=Online.new(config,0)
	var returned:=Online.new(config,1)
	var site:Vector2i=host.teams[1].home+Vector2i(0,3)
	var order:Array=["build",host.teams[1].workers(),site.x,site.y,"Farm",0]
	for game in [host,returned]:
		for tick in 480:
			if tick==100:
				check(game.execute(1,order)=="Foundation placed","replay guest farm")
			game.tick()
	check(host.checksum()==returned.checksum(),"return to duplicate realm")
	check(returned.local.bank[3]>0 and host.local.bank[3]==0,"seat income")
	check(not returned.local.map.visible.has(host.local.home),"return keeps private sight")
	check(returned.local.home!=host.local.home and returned.local.faction==host.local.faction,"same realm rivals")

func walls()->void:
	var host:=Online.new(options(2,0),0)
	var guest:=Online.new(options(2,0),1)
	for game in [host,guest]:
		var s:Sim=game.teams[1]
		var a:=s.home+Vector2i(-1,3)
		var b:=a+Vector2i(2,0)
		var c:=b+Vector2i(0,1)
		var d:=c+Vector2i(1,0)
		var bends:=[]
		for p:Vector2i in [b,c,d]: bends.append(p.y*s.map.extent+p.x)
		var ids:=[s.workers()[0]]
		var excess:=[]
		excess.resize(32)
		excess.fill(1)
		for bad in [[],[1.5],[-1],[3600],["1"],excess]:
			check(game.execute(1,["wall",ids,a.x,a.y,"",bad])=="","reject malformed bend")
		var blocked:=bends+[s.home.y*s.map.extent+s.home.x]
		check(game.execute(1,["wall",ids,a.x,a.y,"",blocked])!="Wall started" and s.bank[0]==70 and not s.structures.has(a),"no partial host order")
		var packet:=JSON.stringify(["wall",ids,a.x,a.y,"",bends])
		check(game.execute(1,JSON.parse_string(packet))=="Wall started" and s.bank[0]==35,"guest zigzag price")
		for i in 600: game.tick()
		for p in s.wall_path([a,b,c,d]): check(s.levels.has(p),"room completed "+str(p))
	check(host.checksum()==guest.checksum(),"wall synchronization")

func _init()->void:
	walls()
	recovery()
	duel()
	trio()
	if not errors: print("ALL PASSED")
	quit(errors)
