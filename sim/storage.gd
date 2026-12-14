extends RefCounted
const Sim=preload("res://sim/match.gd")
const FIELDS=["levels","upgrades","units","bank","earned","ticks","training","queued","cap","won","rally"]
const MAP_FIELDS=["nodes","sites","farms","explored"]

static func save(s:Sim,slot:String)->bool:
	var f:=FileAccess.open("user://"+slot,FileAccess.WRITE)
	if not f: return false
	var data:={"version":4,"seed":s.map.seed_value}
	for key in FIELDS: data[key]=s.get(key)
	for key in MAP_FIELDS: data[key]=s.map.get(key)
	f.store_var(data)
	f.flush()
	return f.get_error()==OK

static func load_slot(slot:String)->Sim:
	var f:=FileAccess.open("user://"+slot,FileAccess.READ)
	if not f: return null
	var data:Variant=f.get_var()
	if not data is Dictionary or data.get("version")!=4: return null
	var s:=Sim.new(data.seed)
	for p in s.map.nodes: s.map.grid.set_point_solid(p,false)
	for key in FIELDS: s.set(key,data[key])
	for key in MAP_FIELDS: s.map.set(key,data[key])
	for p in s.map.nodes.keys()+s.map.sites.keys(): s.map.grid.set_point_solid(p)
	s.refresh()
	return s
