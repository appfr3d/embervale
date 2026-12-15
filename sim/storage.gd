extends RefCounted
const Sim=preload("res://sim/match.gd")
const FIELDS=["levels","upgrades","units","bank","earned","ticks","cap","won","faction","next_id","structures","garrison","lines","health","result","targets","memory","kills","losses","trained","razed","tactics","vision_nodes","fell"]
const MAP_FIELDS=["sites","farms","explored"]

static func pack(s:RefCounted)->Dictionary:
	var data:={"gate_motion":s.gate_motion,"queues":s.queues,"rallies":s.rallies}
	for key in FIELDS: data[key]=s.get(key)
	for key in MAP_FIELDS: data[key]=s.map.get(key)
	return data

static func save(s:Sim,slot:String)->bool:
	var f:=FileAccess.open("user://"+slot,FileAccess.WRITE)
	if not f: return false
	var data:={"version":6,"seed":s.map.seed_value,"nodes":s.map.nodes,"player":pack(s)}
	if s.rival: data.enemy=pack(s.rival)
	f.store_var(data)
	f.flush()
	return f.get_error()==OK

static func restore(s:RefCounted,data:Dictionary)->void:
	s.gate_motion=data.get("gate_motion",{})
	for key in FIELDS: s.set(key,data[key])
	for key in MAP_FIELDS: s.map.set(key,data[key])
	s.queues=data.get("queues",{})
	s.rallies=data.get("rallies",{})
	# Schema 5 paid for every order, but only the first had started.
	if data.has("muster"):
		for entry in data.muster: s.enqueue_paid(entry[1],entry[0])
		if not data.muster.is_empty(): s.queues[data.muster[0][1]].elapsed=data.training
		if data.rally!=Sim.NONE:
			for p in s.levels:
				if s.producer(p): s.rallies[p]=data.rally
	for p in s.map.sites:
		s.map.grid.set_point_solid(p)
		if s.levels.has(p) and s.kind_at(p)=="Gate": s.map.gates[p]=true
	s.refresh()

static func load_slot(slot:String)->Sim:
	var f:=FileAccess.open("user://"+slot,FileAccess.READ)
	if not f: return null
	var data:Variant=f.get_var()
	if not data is Dictionary or data.get("version") not in [5,6]: return null
	var s:=Sim.new(data.seed)
	if data.has("enemy"): s.start_war(data.player.faction,data.enemy.faction)
	for p in s.map.nodes: s.map.grid.set_point_solid(p,false)
	s.map.nodes=data.nodes
	for p in s.map.nodes: s.map.grid.set_point_solid(p)
	if s.rival:
		s.rival.map.nodes=data.nodes
		restore(s.rival,data.enemy)
	restore(s,data.player)
	return s
