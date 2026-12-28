extends RefCounted

# Strict JSON vocabulary. No caller-supplied paths, callbacks or recursive rules.
const Roster=preload("res://sim/roster.gd")
const FORD="res://scenarios/ford.json"
const HOLD="res://scenarios/hold.json"

static func number(v:Variant,low:int,high:int)->bool:
	return (v is int or v is float) and v>=low and v<=high and v==int(v)

static func identifier(v:Variant)->bool:
	return v is String and v.length()<=48 and v.is_valid_ascii_identifier()

static func shape(v:Variant,keys:Array,path:String,optional:Array=[])->String:
	if not v is Dictionary: return path+" expected object"
	for key in keys:
		if not v.has(key): return path+"."+key+" missing"
	for key in v:
		if key not in keys and key not in optional: return path+"."+str(key)+" unsupported"
	return ""

static func party(roles:Variant)->bool:
	if not roles is Array or roles.is_empty() or roles.size()>12: return false
	for role in roles:
		if not role is String or not Roster.ROLES.has(role): return false
	return true

static func validate(d:Variant)->String:
	var error:=shape(d,["version","id","revision","map","map_revision","seats","regions","deadline","objectives","waves"],"scenario")
	if error: return error
	if not number(d.version,1,1): return "version must be 1"
	if not identifier(d.id): return "id expected ASCII identifier"
	if not number(d.revision,1,1000000): return "revision expected positive integer"
	if d.map not in ["river-73","valley-73"]: return "map unknown"
	if not number(d.map_revision,1,1): return "map_revision must be 1"
	if d.deadline!=null and not number(d.deadline,1,144000): return "deadline expected 1..144000 ticks or null"
	var horizon:int=144000 if d.deadline==null else int(d.deadline)
	if not d.seats is Array or d.seats.size() not in [1,2]: return "seats expected 1 or 2"
	if not d.regions is Dictionary or d.regions.size()>64: return "regions expected up to 64 cells"
	for key in d.regions:
		if not identifier(key): return "regions invalid name"
		var p:Variant=d.regions[key]
		if not p is Array or p.size()!=2 or not number(p[0],0,59) or not number(p[1],0,59):
			return "regions."+key+" expected [x,y] within map"
	for i in d.seats.size():
		var seat:Variant=d.seats[i]
		var path:="seats[%d]."%i
		error=shape(seat,["realm","bank","units"],path.trim_suffix("."),["sites","groups","ruins","sentries"])
		if error: return error
		if not number(seat.realm,0,Roster.REALMS.size()-1): return path+"realm unknown"
		if not seat.bank is Array or seat.bank.size()!=4: return path+"bank expected four resources"
		for amount in seat.bank:
			if not number(amount,0,10000): return path+"bank expected 0..10000"
		if seat.bank[3]!=0: return path+"bank starting food must be zero"
		if not seat.units is Array or seat.units.size()>4: return path+"units maximum four"
		for role in seat.units:
			if not role is String or not Roster.ROLES.has(role): return path+"units unknown role"
		for field in ["sites","groups","ruins"]:
			var items:Variant=seat.get(field,{})
			if not items is Dictionary or items.size()>24: return path+field+" expected up to 24 regions"
			for name in items:
				if not d.regions.has(name): return path+field+"."+str(name)+" unknown region"
				if field=="groups":
					if not party(items[name]): return path+field+"."+name+" expected 1..12 roster roles"
				elif not items[name] is String or not Roster.BUILDINGS.has(items[name]) or items[name] in ["Gate","Bridge"]:
					return path+field+"."+name+" unsupported building"
		if not seat.get("sentries",[]) is Array or seat.get("sentries",[]).size()>24: return path+"sentries expected up to 24 towers"
		var staffed:={}
		for name in seat.get("sentries",[]):
			if not name is String or seat.get("sites",{}).get(name)!="Watchtower" or staffed.has(name): return path+"sentries expected unique watchtowers"
			staffed[name]=true
	if not d.objectives is Array or d.objectives.is_empty() or d.objectives.size()>32:
		return "objectives expected 1..32 victory requirements"
	if not d.waves is Array or d.waves.size()>64: return "waves expected at most 64"
	var ids:={}
	var required:=0
	for i in d.objectives.size():
		var path:="objectives[%d]"%i
		var rule:Variant=d.objectives[i]
		if not rule is Dictionary or rule.get("when") not in ["tick","enter","deliver","population","army","raze","preserve","earn","build","muster"]: return path+".when unknown"
		var keys:=["id","when","after"]
		match rule.when:
			"tick": keys.append("tick")
			"population","army": keys.append("amount")
			"preserve": keys.append("units")
			"muster": keys.append("party")
			"raze": keys.append_array(["seat","region"])
			"deliver": keys.append_array(["region","amount"])
			"enter": keys.append("region")
			"earn": keys.append_array(["resource","amount"])
			"build": keys.append("building")
		error=shape(rule,keys,path,["optional","clear"] if rule.when=="raze" else ["optional"])
		if error: return error
		if not identifier(rule.id) or ids.has(rule.id): return path+".id invalid or repeated"
		if not rule.after is String or (rule.after!="" and not ids.has(rule.after)): return path+".after expected earlier objective"
		if not rule.get("optional",false) is bool: return path+".optional expected boolean"
		if not rule.get("optional",false): required+=1
		if rule.after!="" and ids[rule.after]: return path+".after cannot depend on optional goals"
		ids[rule.id]=rule.get("optional",false)
		if rule.when=="preserve":
			if rule.after!="" or not rule.get("optional",false) or not rule.units is Array or rule.units.is_empty() or rule.units.size()>12:
				return path+".units expected optional group of original IDs"
			for id in rule.units:
				if not number(id,1,d.seats[0].units.size()): return path+".units unknown starting unit"
		elif rule.when in ["population","army"]:
			if not number(rule.amount,1,100): return path+".amount expected 1..100"
		elif rule.when=="muster":
			if not party(rule.party): return path+".party expected 1..12 roster roles"
		elif rule.when=="earn":
			if not number(rule.resource,0,3): return path+".resource unknown"
			if not number(rule.amount,1,10000): return path+".amount expected 1..10000"
		elif rule.when=="build":
			if not rule.building is String or not Roster.BUILDINGS.has(rule.building): return path+".building unknown"
		elif rule.when=="tick":
			if not number(rule.tick,1,horizon): return path+".tick outside deadline"
		elif not rule.region is String or not d.regions.has(rule.region): return path+".region unknown"
		if rule.when=="deliver" and not number(rule.amount,1,10000): return path+".amount expected 1..10000"
		if rule.when=="raze":
			if not rule.get("clear",false) is bool: return path+".clear expected boolean"
			if not number(rule.seat,1,d.seats.size()-1): return path+".seat unknown rival"
			if not d.seats[int(rule.seat)].get("sites",{}).has(rule.region): return path+".region missing rival site"
	if required==0: return "objectives need a required goal"
	for i in d.waves.size():
		var path:="waves[%d]"%i
		var wave:Variant=d.waves[i]
		error=shape(wave,["id","tick","seat","region","target"],path,["role","party","source"])
		if error: return error
		if not identifier(wave.id) or ids.has(wave.id): return path+".id invalid or repeated"
		ids[wave.id]=true
		if not number(wave.seat,1,d.seats.size()-1): return path+".seat unknown rival"
		if not number(wave.tick,1,horizon): return path+".tick outside deadline"
		if wave.has("party"):
			if wave.has("role") or not party(wave.party): return path+".party expected 1..12 roster roles instead of role"
		elif not wave.get("role") is String or not Roster.ROLES.has(wave.role): return path+".role unknown"
		if wave.has("source") and (not wave.source is String or not d.seats[int(wave.seat)].get("sites",{}).has(wave.source)):
			return path+".source missing rival site"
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
	var occupied:={}
	for side in s.sides():
		var seat:Dictionary=d.seats[side.seat]
		for field in ["sites","ruins"]:
			for name in seat.get(field,{}):
				var point:Vector2i=cells[name]
				if s.map.blocked(point) or occupied.has(point): return "regions."+name+" occupied building cell"
				occupied[point]=true
				var kind:String=seat[field][name]
				if field=="ruins":
					side.fell[point]={"kind":kind,"level":1,"tick":0,"flip":false}
					continue
				side.structures[point]=kind
				side.levels[point]=1
				side.map.sites[point]=side.BUILD_TIME
				side.map.block(point)
				if side.BUILDINGS[kind].has("output"): side.map.farms[point]=0
				side.cap+=Roster.BUILDINGS[kind].beds
	for wave in d.waves:
		if s.map.blocked(cells[wave.region]): return "regions."+wave.region+" blocked spawn"
	for side in s.sides():
		var seat:Dictionary=d.seats[side.seat]
		side.faction=int(seat.realm)
		if not side.heraldry: side.side_color=Color(side.realm().color)
		for point in side.levels: side.health[point]=side.capacity(point)
		side.bank=seat.bank.map(func(n:Variant)->int: return int(n))
		side.units.clear()
		side.next_id=1
		for i in seat.units.size():
			var at:Vector2i=side.home+s.Valley.SPAWN[i]-s.Valley.HOME
			if side.map.blocked(at): return "seats[%d].units[%d] blocked spawn"%[side.seat,i]
			side.spawn(at,seat.units[i])
		for name in seat.get("groups",{}):
			for role in seat.groups[name]:
				var at:Vector2i=side.spawn_cell(cells[name],false)
				if at==side.NONE: return "regions."+name+" no free spawn"
				side.spawn(at,role)
		for name in seat.get("sentries",[]):
			var point:Vector2i=cells[name]
			side.garrison[point]=side.next_id
			side.spawn(point,"Archer")
			side.units[side.garrison[point]].job="Garrison"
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

static func locked(done:Dictionary,rule:Dictionary)->bool:
	return rule.after!="" and not done.has(rule.after)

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
		if side.eliminated or not supplied(state,side,wave): continue
		var p:Vector2i=state.cells[wave.region]
		if side.map.blocked(p): continue
		var ids:=[]
		for role in wave.get("party",[wave.get("role")]):
			var at:Vector2i=p if ids.is_empty() else side.spawn_cell(p,false)
			if at==side.NONE: break
			ids.append(side.next_id)
			side.spawn(at,role)
		side.refresh()
		s.War.march(side,ids,state.cells[wave.target])
	var remaining:=0
	for rule in d.objectives:
		if rule.when=="preserve": continue
		if not rule.get("optional",false) and not state.done.has(rule.id): remaining+=1
		if state.done.has(rule.id) or locked(state.done,rule): continue
		match rule.when:
			"earn":
				if s.earned[int(rule.resource)]<rule.amount: continue
			"build":
				if not s.levels.keys().any(func(p:Vector2i)->bool: return s.kind_at(p)==rule.building): continue
			"population":
				if s.units.size()<rule.amount: continue
			"muster":
				if needed(s,rule.party): continue
			"army":
				if soldiers(s)<rule.amount: continue
			"raze":
				var owner:RefCounted=s.sides()[int(rule.seat)]
				if owner.structures.has(state.cells[rule.region]): continue
				if rule.get("clear",false) and owner.units: continue
			"tick":
				if s.ticks<rule.tick: continue
			"enter":
				if not entered(s,state.cells[rule.region]): continue
			"deliver":
				if state.delivered.get(state.cells[rule.region],0)<rule.amount: continue
		state.done[rule.id]=s.ticks
		if not rule.get("optional",false): remaining-=1
	if remaining==0:
		for rule in d.objectives:
			if rule.when=="preserve" and preserved(s,rule): state.done[rule.id]=s.ticks
		state.outcome="complete"
	elif d.deadline!=null and s.ticks>=d.deadline: state.outcome="failed"

static func supplied(state:Dictionary,side:RefCounted,wave:Dictionary)->bool:
	return not wave.has("source") or side.structures.has(state.cells[wave.source])

# Consume each requested role once per living unit. Queued recruits do not count.
static func needed(s:RefCounted,party_roles:Array)->Array:
	var missing:=party_roles.duplicate()
	for u in s.units.values(): missing.erase(u.role)
	return missing

static func soldiers(s:RefCounted)->int:
	var count:=0
	for u in s.units.values():
		if u.role not in ["Steward","Explorer"]: count+=1
	return count

static func preserved(s:RefCounted,rule:Dictionary)->bool:
	for id in rule.units:
		if not s.units.has(int(id)): return false
	return true
