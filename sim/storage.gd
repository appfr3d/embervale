extends RefCounted
const Sim=preload("res://sim/match.gd")
const FIELDS=["levels","upgrades","units","bank","earned","ticks","cap","won","faction","next_id","structures","garrison","lines","health","result","targets","memory","kills","losses","trained","razed","tactics","vision_nodes","fell"]
const MAP_FIELDS=["sites","farms","explored"]

static func pack(s:RefCounted)->Dictionary:
	var data:={"bridges":s.bridges,"hall_warning_until":s.hall_warning_until,"eliminated":s.eliminated,"owners":s.memory_owner,"restoring":s.restoring,"gate_motion":s.gate_motion,"scenario":s.scenario,"river":s.river,"guided":s.guided,"stone_walls":true,"studies":s.studies,"next_ticket":s.next_ticket,"queues":s.queues,"rallies":s.rallies}
	if s.guided: data.lesson_seen=s.lesson_seen
	for key in FIELDS: data[key]=s.get(key)
	for key in MAP_FIELDS: data[key]=s.map.get(key)
	return data

static func save(s:Sim,slot:String)->bool:
	return commit("user://"+slot,snapshot(s))

static func snapshot(s:Sim)->Dictionary:
	var data:={"milestones":s.milestones,"match_id":s.match_id,"version":9,"groups":s.groups,"crown":s.crown,"wolves":s.wolves,"geometry":s.map.changes[0],"extent":s.map.extent,"layout":s.map.layout,"seed":s.map.seed_value,"nodes":s.map.nodes,"player":pack(s)}
	if s.rival: data.enemy=pack(s.rival)
	if s.heraldry: data.realms=s.sides().map(func(side:RefCounted)->int: return side.faction)
	if s.third: data.third=pack(s.third)
	if s.rivals.size()>2:
		data.version=10
		data.extra=s.rivals.slice(2).map(pack)
	return data

const MAGIC:=0x45565331

static func digest(bytes:PackedByteArray)->PackedByteArray:
	var hash:=HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(bytes)
	return hash.finish()

static func commit(path:String,data:Dictionary,validate:Callable=valid_match)->bool:
	if OS.has_feature("web") and not OS.is_userfs_persistent(): return false
	var temp:=path+".tmp"
	var f:=FileAccess.open(temp,FileAccess.WRITE)
	if not f: return false
	var bytes:=var_to_bytes(data)
	f.store_32(MAGIC)
	f.store_buffer(digest(bytes))
	f.store_buffer(bytes)
	f.flush()
	var ok:=f.get_error()==OK
	f.close()
	if not ok or read_record(temp,validate).is_empty(): return false
	# Never rotate a broken primary over the last usable generation.
	if not read_record(path,validate).is_empty():
		if DirAccess.rename_absolute(path,path+".bak")!=OK: return false
	return DirAccess.rename_absolute(temp,path)==OK

static func read_record(path:String,validate:Callable=valid_match)->Dictionary:
	var f:=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()<8: return {}
	var header:=f.get_32()
	if header==MAGIC:
		if f.get_length()<=36: return {}
		var expected:=f.get_buffer(32)
		if digest(f.get_buffer(f.get_length()-36))!=expected: return {}
		f.seek(36)
	elif header!=f.get_length()-4:
		return {} # Legacy store_var length prefix.
	var data:Variant=bytes_to_var(f.get_buffer(f.get_length()-f.get_position()))
	return data if data is Dictionary and validate.call(data) else {}

static func valid_match(data:Dictionary)->bool:
	if not data.get("milestones",[]) is Array: return false
	for entry in data.get("milestones",[]):
		if not entry is Array or entry.size()!=4 or not entry[2] is String: return false
		for i in [0,1,3]:
			if not entry[i] is int: return false
	if not data.get("match_id","") is String: return false
	if data.get("version") not in [5,6,7,8,9,10]: return false
	if not data.get("seed") is int or not data.get("nodes") is Dictionary: return false
	if data.get("layout",0) not in range(Sim.Valley.LANDS.size()): return false
	if data.get("extent",60) not in Sim.Valley.SIZES: return false
	var more:Variant=data.get("extra",[])
	if not more is Array or more.size()>2: return false
	if data.has("third") and not data.has("enemy"): return false
	if more and not data.has("third"): return false
	var records:Array=[data.get("player")]+more
	for key in ["enemy","third"]:
		if data.has(key): records.append(data[key])
	for record in records:
		if not record is Dictionary or not record.has_all(FIELDS) or not record.has_all(MAP_FIELDS): return false
		if not record.units is Dictionary or not record.levels is Dictionary or not record.bank is Array: return false
		if record.faction not in [0,1,2]: return false
	return true

static func exists(slot:String)->bool:
	return FileAccess.file_exists("user://"+slot) or FileAccess.file_exists("user://"+slot+".bak")

static func restore(s:RefCounted,data:Dictionary)->void:
	s.memory_owner=data.get("owners",{})
	s.hall_warning_until=data.get("hall_warning_until",0)
	s.eliminated=data.get("eliminated",false)
	s.bridges=data.get("bridges",{})
	for anchor in s.bridges:
		if not data.sites.has(anchor):
			for tile in s.bridges[anchor].slice(1,-1): s.map.block(tile,false)
	s.gate_motion=data.get("gate_motion",{})
	for key in FIELDS: s.set(key,data[key])
	for key in MAP_FIELDS: s.map.set(key,data[key])
	# Direct field orders in older saves stopped at depletion.
	for u in s.units.values():
		if u.erase("single_field"):
			u.auto_kind=s.map.nodes[u.goal].kind if s.map.nodes.has(u.goal) else u.kind
	if s.home==Sim.Valley.HOME and not s.heraldry: s.side_color=Color(s.realm().color)
	# Older saves used 65 HP archers and unmodified Slate defenses.
	# Preserve the fraction of health remaining on both sides.
	if not data.has("restoring"):
		for u in s.units.values():
			if u.role!="Archer": continue
			u.hp=maxi(1,roundi(float(u.hp)*Sim.ROLES.Archer.hp/u.max_hp))
			u.max_hp=Sim.ROLES.Archer.hp
		for p in s.structures:
			if s.kind_at(p) in ["Wall","Gate","Watchtower"]:
				s.health[p]=mini(s.capacity(p),roundi(s.health[p]*s.realm().fort))
	if not data.has("stone_walls"):
		for p in s.levels:
			if s.kind_at(p)=="Wall" and s.levels[p]>=3 and s.health.get(p,0)>0:
				# Preserve absolute damage when an existing tier becomes stone.
				s.health[p]=mini(s.capacity(p),s.health[p]+roundi(100*s.realm().fort))
	s.restoring=data.get("restoring",{})
	for p in s.fell:
		if s.fell[p] is int: s.fell[p]={"kind":"Rubble","tick":s.fell[p],"flip":false,"level":1}
	s.river=data.get("river",{})
	s.guided=data.get("guided",false)
	s.lesson_seen=data.get("lesson_seen",-1)
	s.scenario=data.get("scenario",{})
	if s.guided and s.river and not s.scenario: Sim.Chronicles.migrate(s)
	s.studies=data.get("studies",{"active":-1,"ticks":0,"done":[]})
	s.queues=data.get("queues",{})
	s.next_ticket=data.get("next_ticket",1)
	for p in s.queues:
		var q:Dictionary=s.queues[p]
		if q.has("tickets"): continue
		q.tickets=[]
		for role in q.roles:
			q.tickets.append(s.next_ticket)
			s.next_ticket+=1
	s.rallies=data.get("rallies",{})
	# Schema 5 paid for every order, but only the first had started.
	if data.has("muster"):
		for entry in data.muster: s.enqueue_paid(entry[1],entry[0])
		if not data.muster.is_empty(): s.queues[data.muster[0][1]].elapsed=data.training
		if data.rally!=Sim.NONE:
			for p in s.levels:
				if s.producer(p): s.rallies[p]=data.rally
	for p in s.map.sites:
		s.map.block(p)
		if s.levels.has(p) and s.kind_at(p)=="Gate": s.map.open_gate(p)
	s.refresh()

static func slot_record(slot:String,status:Dictionary)->Dictionary:
	var path:="user://"+slot
	var data:=read_record(path)
	status.recovered=data.is_empty()
	if status.recovered: data=read_record(path+".bak")
	return data

static func record_id(data:Dictionary)->String:
	var id:String=data.get("match_id","")
	return id if id else "legacy-"+digest(var_to_bytes(data)).hex_encode()

static func resumable(slot:String,finished:Dictionary)->bool:
	var data:=slot_record(slot,{})
	return not data.is_empty() and data.player.result=="" and not finished.has(record_id(data))

static func load_slot(slot:String,status:Dictionary={})->Sim:
	return from_snapshot(slot_record(slot,status))

static func from_snapshot(data:Dictionary)->Sim:
	if data.is_empty(): return null
	var more:Array=data.get("extra",[])
	var s:=Sim.new(data.seed,data.get("extent",60),data.get("layout",0),2+more.size() if data.has("third") else 1)
	s.milestones=data.get("milestones",[])
	s.match_id=record_id(data)
	if data.has("enemy"): s.start_war(data.player.faction,data.enemy.faction,data.get("realms",[]))
	if data.get("crown",{}): s.Crown.setup(s,data.crown)
	for p in s.map.nodes: s.map.block(p,false)
	s.map.nodes=data.nodes
	for p in s.map.nodes: s.map.block(p)
	# A survivor may have built over the footprint of a fallen Hall.
	# Release all old footprints before applying any surviving sites.
	var records:=[data.player,data.get("enemy",{}),data.get("third",{})]+more
	for side in s.sides():
		if records[side.seat].get("eliminated",false):
			for x in range(-1,2):
				for y in range(-1,2): s.map.block(side.home+Vector2i(x,y),false)
	for side in s.sides():
		side.wolves=data.get("wolves",[])
		side.map.nodes=data.nodes
		restore(side,records[side.seat])
	var saved:Variant=data.get("groups",{})
	if saved is Dictionary:
		for n in range(1,10):
			if saved.get(n) is Array: s.assign_group(n,saved[n])
	# Match the revision used by saved siege routes, including both rivals.
	if data.has("geometry"): s.map.changes[0]=data.geometry
	return s
