extends RefCounted

# Strict JSON vocabulary. No caller-supplied paths, callbacks or recursive rules.
const Roster=preload("res://sim/roster.gd")
const FORD="res://scenarios/ford.json"
const HOLD="res://scenarios/hold.json"

static func number(v:Variant,low:int,high:int)->bool:
	return (v is int or v is float) and v>=low and v<=high and v==int(v)

static func identifier(v:Variant)->bool:
	return v is String and v.length()<=48 and v.is_valid_ascii_identifier()

static func shape(v:Variant,keys:Array,path:String)->String:
	if not v is Dictionary: return path+" expected object"
	for key in keys:
		if not v.has(key): return path+"."+key+" missing"
	for key in v:
		if key not in keys: return path+"."+str(key)+" unsupported"
	return ""

static func validate(d:Variant)->String:
	var error:=shape(d,["version","id","revision","map","map_revision","seats","regions","deadline","objectives","waves"],"scenario")
	if error: return error
	if not number(d.version,1,1): return "version must be 1"
	if not identifier(d.id): return "id expected ASCII identifier"
	if not number(d.revision,1,1000000): return "revision expected positive integer"
	if d.map not in ["river-73","valley-73"]: return "map unknown"
	if not number(d.map_revision,1,1): return "map_revision must be 1"
	if not number(d.deadline,1,144000): return "deadline expected 1..144000 ticks"
	if not d.seats is Array or d.seats.size() not in [1,2]: return "seats expected 1 or 2"
	for i in d.seats.size():
		var seat:Variant=d.seats[i]
		var path:="seats[%d]."%i
		error=shape(seat,["realm","bank","units"],path.trim_suffix("."))
		if error: return error
		if not number(seat.realm,0,Roster.REALMS.size()-1): return path+"realm unknown"
		if not seat.bank is Array or seat.bank.size()!=4: return path+"bank expected four resources"
		for amount in seat.bank:
			if not number(amount,0,10000): return path+"bank expected 0..10000"
		if seat.bank[3]!=0: return path+"bank starting food must be zero"
		if not seat.units is Array or seat.units.size()>4: return path+"units maximum four"
		for role in seat.units:
			if not role is String or not Roster.ROLES.has(role): return path+"units unknown role"
	if not d.regions is Dictionary or d.regions.size()>64: return "regions expected up to 64 cells"
	for key in d.regions:
		if not identifier(key): return "regions invalid name"
		var p:Variant=d.regions[key]
		if not p is Array or p.size()!=2 or not number(p[0],0,59) or not number(p[1],0,59):
			return "regions."+key+" expected [x,y] within map"
	if not d.objectives is Array or d.objectives.is_empty() or d.objectives.size()>32:
		return "objectives expected 1..32 victory requirements"
	if not d.waves is Array or d.waves.size()>64: return "waves expected at most 64"
	var ids:={}
	for i in d.objectives.size():
		var path:="objectives[%d]"%i
		var rule:Variant=d.objectives[i]
		if not rule is Dictionary or rule.get("when") not in ["tick","enter","deliver"]: return path+".when unknown"
		var keys:=["id","when","after"]
		keys.append("tick" if rule.when=="tick" else "region")
		if rule.when=="deliver": keys.append("amount")
		error=shape(rule,keys,path)
		if error: return error
		if not identifier(rule.id) or ids.has(rule.id): return path+".id invalid or repeated"
		if not rule.after is String or (rule.after!="" and not ids.has(rule.after)): return path+".after expected earlier objective"
		ids[rule.id]=true
		if rule.when=="tick":
			if not number(rule.tick,1,d.deadline): return path+".tick outside deadline"
		elif not rule.region is String or not d.regions.has(rule.region): return path+".region unknown"
		if rule.when=="deliver" and not number(rule.amount,1,10000): return path+".amount expected 1..10000"
	for i in d.waves.size():
		var path:="waves[%d]"%i
		var wave:Variant=d.waves[i]
		error=shape(wave,["id","tick","seat","role","region","target"],path)
		if error: return error
		if not identifier(wave.id) or ids.has(wave.id): return path+".id invalid or repeated"
		ids[wave.id]=true
		if not number(wave.seat,1,d.seats.size()-1): return path+".seat unknown rival"
		if not number(wave.tick,1,d.deadline): return path+".tick outside deadline"
		if not wave.role is String or not Roster.ROLES.has(wave.role): return path+".role unknown"
		for key in ["region","target"]:
			if not wave[key] is String or not d.regions.has(wave[key]): return path+"."+key+" unknown"
	return ""

# Install only on a fresh, disposable seed 73 match. Discard it on error.
static func prepare(s:RefCounted,input:Variant)->String:
	var error:=validate(input)
	if error: return error
	if s.ticks or s.scenario or s.rival or s.map.seed_value!=73 or s.map.extent!=60 or s.map.layout!=0 or s.map.seats.size()!=2:
		return "map requires fresh default match"
	var d:Dictionary=input.duplicate(true)
	if d.seats.size()==2:
		var realms:=[int(d.seats[0].realm),int(d.seats[1].realm)]
		s.start_war(realms[0],realms[1],realms)
	if d.map=="river-73":
		for p:Vector2i in s.map.nodes.keys():
			if s.map.nodes[p].kind==2 or (abs(p.x-13)<=1 and p.y>=7 and p.y<=18):
				s.map.nodes.erase(p)
				s.map.block(p,false)
		s.map.add_node(Vector2i(13,7),2,5)
	var state:=initial_state(d)
	var cells:Dictionary=state.cells
	for rule in d.objectives:
		if rule.when!="deliver": continue
		var source:Vector2i=cells[rule.region]
		if not s.map.nodes.has(source): return "regions."+rule.region+" missing deposit"
		if rule.amount>s.map.nodes[source].amount: return "objectives."+rule.id+".amount exceeds deposit"
	for wave in d.waves:
		if s.map.blocked(cells[wave.region]): return "regions."+wave.region+" blocked spawn"
	for side in s.sides():
		var seat:Dictionary=d.seats[side.seat]
		side.faction=int(seat.realm)
		if not side.heraldry: side.side_color=Color(side.realm().color)
		side.health[side.home]=side.hall_hp()
		side.bank=seat.bank.map(func(n:Variant)->int: return int(n))
		side.units.clear()
		side.next_id=1
		for i in seat.units.size():
			side.spawn(side.home+s.Valley.SPAWN[i]-s.Valley.HOME,seat.units[i])
		side.vision_nodes.clear()
		side.map.explored.clear()
		side.refresh()
	s.scenario=state
	return ""

static func initial_state(d:Dictionary)->Dictionary:
	var cells:={}
	for key in d.regions:
		cells[key]=Vector2i(d.regions[key][0],d.regions[key][1])
	return {"definition":d,"cells":cells,"done":{},"fired":{},"delivered":{},"outcome":""}

static func entered(s:RefCounted,p:Vector2i)->bool:
	for u in s.units.values():
		if s.cell(u).distance_to(p)<=1.5: return true
	return false

static func advance(s:RefCounted)->void:
	var state:Dictionary=s.scenario
	if state.outcome!="": return
	var d:Dictionary=state.definition
	if s.health[s.home]<=0:
		state.outcome="failed"
		return
	for wave in d.waves:
		if s.ticks<wave.tick or state.fired.has(wave.id): continue
		state.fired[wave.id]=s.ticks
		var side:RefCounted=s.sides()[int(wave.seat)]
		if side.eliminated: continue
		var p:Vector2i=state.cells[wave.region]
		if side.map.blocked(p): continue
		side.spawn(p,wave.role)
		side.refresh()
		s.War.march(side,[side.next_id-1],state.cells[wave.target])
	for rule in d.objectives:
		if state.done.has(rule.id) or (rule.after!="" and not state.done.has(rule.after)): continue
		match rule.when:
			"tick":
				if s.ticks<rule.tick: continue
			"enter":
				if not entered(s,state.cells[rule.region]): continue
			"deliver":
				if state.delivered.get(state.cells[rule.region],0)<rule.amount: continue
		state.done[rule.id]=s.ticks
	if state.done.size()==d.objectives.size(): state.outcome="complete"
	elif s.ticks>=d.deadline: state.outcome="failed"
