extends RefCounted
# One independent copy of the same simulation per browser. Only the seat
# assigned by the host's channel may issue orders for its realm.
const Sim=preload("res://sim/match.gd")
var root:Sim
var teams:Array
var local:Sim
var humans:int
var clock:=0
var names:Array

func _init(config:Dictionary,index:int)->void:
	humans=int(config.humans)
	names=config.names
	var count:=humans+int(config.bots)
	root=Sim.new(int(config.seed),int(config.size),int(config.map),count-1)
	var choices:Array=config.get("realms",[])
	if choices.is_empty():
		for i in count: choices.append((int(config.realm)+i)%3)
	root.start_war(int(choices[0]),int(choices[1]),choices)
	teams=root.sides()
	local=teams[index]
	for team in teams:
		team.human_seats=humans
		team.tactics.difficulty=int(config.difficulty)
		team.map.flowers=root.map.flowers
		if team.seat:
			# The old AI starts with one exposed seam per mineral. Match
			# the two deposits of each material available beside seat zero.
			for i in 2:
				var old:Vector2i=team.home+Vector2i(3+i,-4)
				root.map.nodes.erase(old)
				root.map.block(old,false)
				root.map.add_node(team.home+Vector2i(-2-i,5),1,4)
				root.map.add_node(team.home+Vector2i(2-i,-4),2,5)
			team.vision_nodes.clear()
	if config.get("crown",false): root.Crown.setup(root)
	for team in teams:
		team.refresh()

func tick()->void:
	if local.result!="": return
	root.step()
	clock+=1

func checksum()->int:
	var values:Array=[clock,root.map.nodes,root.crown,root.wolves]
	for t in teams:
		values.append([t.units,t.bridges,t.lines,t.health,t.levels,t.map.sites,t.bank,t.queues,t.next_ticket,t.studies,t.targets,t.garrison,t.upgrades,t.map.farms,t.tactics])
	return hash(values)

static func number(value:Variant,low:int,high:int)->bool:
	return (value is int or value is float) and value>=low and value<=high and int(value)==value

func execute(seat:int,packet:Variant)->String:
	if seat<0 or seat>=humans or local.result!="" or not packet is Array or packet.size()!=6: return ""
	var s:Sim=teams[seat]
	if s.eliminated or not packet[0] is String or not packet[1] is Array or not packet[4] is String: return ""
	if not number(packet[2],-1,s.map.extent-1) or not number(packet[3],-1,s.map.extent-1): return ""
	var p:=Vector2i(int(packet[2]),int(packet[3]))
	if p!=Sim.NONE and not s.map.bounds.has_point(p): return ""
	var ids:Array=[]
	if packet[1].size()>256: return ""
	for raw in packet[1]:
		if not number(raw,1,999999): return ""
		var id:=int(raw)
		if s.units.has(id) and s.units[id].job!="Garrison" and id not in ids: ids.append(id)
	var arg:String=packet[4]
	var aux:Variant=packet[5]
	match packet[0]:
		"crown": return s.Crown.send(s,ids)
		"resign":
			Sim.War.bring_down(s,s.home)
			s.health[s.home]=0
			return s.banner()+" conceded"
		"study":
			if number(aux,0,Sim.Research.OPTIONS.size()-1): return Sim.Research.start(s,int(aux))
		"cancel_recruit":
			if number(aux,1,2147483647): return s.cancel_recruit(p,int(aux))
		"train":
			if Sim.ROLES.has(arg) and p!=Sim.NONE: return s.train(arg,p)
		"station":
			if ids.size() or s.garrison.has(p): return s.station(p,ids)
		"rally":
			if pair(aux,s.map.extent) and s.producer(Vector2i(int(aux[0]),int(aux[1]))):
				if p!=Sim.NONE and not s.map.grid.is_point_solid(p):
					s.rallies[Vector2i(int(aux[0]),int(aux[1]))]=p
					return "Rally point set"
		"demolish": return s.demolish(p,arg)
		"mend": return s.mend(p)
		"repair":
			if s.fell.has(p): return s.repair(p)
		"clear":
			if s.fell.erase(p): return "Debris cleared"
		"upgrade": return s.upgrade(p)
		"wall","queue_wall","bridge","queue_bridge":
			if p==Sim.NONE or not aux is Array or aux.is_empty() or aux.size()>=Sim.WALL_POINTS: return ""
			var points:=[p]
			var width:=s.map.extent
			for index in aux:
				if not number(index,0,width*width-1): return ""
				points.append(Vector2i(int(index)%width,int(index)/width))
			if packet[0].ends_with("bridge"): return s.bridge(ids,points,packet[0]=="queue_bridge")
			return s.fortify(ids,s.wall_path(points),packet[0]=="queue_wall")
		"enqueue":
			if arg=="Auto" and number(aux,0,2): return s.enqueue(ids,arg,p,int(aux))
			if p==Sim.NONE: return ""
			if arg in ["Field","Build","Move","March"]: return s.enqueue(ids,arg,p)
			if arg=="Attack" and aux is Array and aux.size()==2 and number(aux[0],0,teams.size()-1) and number(aux[1],0,999999):
				return s.enqueue(ids,arg,p,[int(aux[0]),int(aux[1])])
		"queue_build":
			if p!=Sim.NONE and Sim.BUILDINGS.has(arg) and arg!="Wall": return s.build(ids,p,arg,false,true)
		"build":
			if p!=Sim.NONE and Sim.BUILDINGS.has(arg) and arg!="Wall": return s.build(ids,p,arg)
		"attack":
			if number(aux,0,teams.size()-1) and int(aux)!=seat and p!=Sim.NONE:
				var other:Sim=teams[int(aux)]
				if other.eliminated: return ""
				if arg=="" and other.health.has(p): Sim.War.attack(s,other,ids,p)
				elif arg.is_valid_int() and other.units.has(int(arg)): Sim.War.attack(s,other,ids,int(arg))
		"tactic":
			if arg not in Sim.Tactic.MODES or p==Sim.NONE: return ""
			if arg=="Patrol" and not pair(aux,s.map.extent): return ""
			if arg=="Escort":
				if not number(aux,1,999999): return ""
				aux=int(aux)
			return Sim.Tactic.issue(s,ids,p,arg,aux)
		"priority": Sim.Formation.select(s,ids,arg)
		"formation":
			if number(aux,0,3) and arg in Sim.Formation.STYLES and p!=Sim.NONE:
				return Sim.Formation.issue(s,ids,p,arg,int(aux))
		"march":
			if p!=Sim.NONE: Sim.War.march(s,ids,p)
		"hold":
			s.order(ids,"Idle",Sim.NONE)
			for id in ids: s.units[id].job="Hold"
		"auto_gather":
			if number(aux,0,2): return s.auto_gather(ids,int(aux))
		"order":
			if arg not in ["Deliver","Idle","Move","Gather","Field","Build"]: return ""
			if arg!="Idle" and p==Sim.NONE: return ""
			if arg=="Build" and not s.map.sites.has(p): return ""
			if not s.order(ids,arg,p): return "No clear route"
	return ""

static func pair(value:Variant,n:int)->bool:
	return value is Array and value.size()==2 and number(value[0],0,n-1) and number(value[1],0,n-1)
