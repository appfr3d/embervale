extends RefCounted
const Valley=preload("res://sim/valley.gd")
const CAPACITY:=10
const BUILDINGS:={
	"Cottage":{"timber":40,"sprite":25,"beds":4},
	"Farm":{"timber":30,"sprite":6,"beds":0}
}
const HARVEST_TICKS:=100
const YIELD_FOOD:=10
const TRAIN_COST:=30
const BUILD_TIME:=160.0
const TRAIN_TIME:=140
const NONE:=Vector2i(-1,-1)
const SPEED:=2.35
var map: Valley
var units: Dictionary={}
var bank: Array=[70,0,0,0]
var earned: Array=[0,0,0,0]
var cap:=4
var ticks:=0
var queued:=0
var training:=0
var won:=false
var sight_version:=0
var rally:=NONE
var event: String=""
const STAGES={"Hall":[22,23,24,0],"Cottage":[25,1,26,27],"Farm":[28,6,29,30]}
const UPGRADE_TIME:=160
var levels:={Valley.HOME:1}
var upgrades:={}

func kind_at(p:Vector2i)->String:
	if p==Valley.HOME: return "Hall"
	return "Farm" if map.farms.has(p) else "Cottage"

func art_at(p:Vector2i)->int:
	return STAGES[kind_at(p)][levels.get(p,1)-1]

func price(p:Vector2i)->Array:
	var n:int=levels.get(p,1)
	return [20*n,15*n,10*n] if p==Valley.HOME else [10*n,5*n,5*n]

func upgrade(p:Vector2i)->String:
	if not levels.has(p) or upgrades.has(p): return "Work in progress"
	if levels[p]>=4: return "Maximum level"
	if p!=Valley.HOME and levels[p]>=levels[Valley.HOME]: return "Upgrade the hall first"
	var cost:=price(p)
	for i in 3:
		if cost[i]>bank[i]: return "Need %d timber, %d stone, %d gold"%cost
	for i in 3: bank[i]-=cost[i]
	upgrades[p]=UPGRADE_TIME
	return "Upgrading "+kind_at(p)

func progress_upgrades()->void:
	if upgrades.is_empty(): return
	for p in upgrades.keys():
		upgrades[p]-=1
		if upgrades[p]==0:
			upgrades.erase(p)
			levels[p]+=1
			if kind_at(p)=="Cottage": cap+=2
			if p==Valley.HOME: refresh()
			event="%s reached level %d"%[kind_at(p),levels[p]]


func _init(value:int=73)->void:
	map=Valley.new(value)
	for p in Valley.SPAWN:
		spawn(p)
	refresh()

func spawn(p:Vector2i)->void:
	var id:=units.size()+1
	units[id]={"id":id,"pos":Vector2(p),"prev":Vector2(p),"job":"Idle","goal":NONE,"route":[],"load":0,"kind":-1,"clock":0,"left":false,"returning":false}

func refresh()->void:
	var sources:=[[Valley.HOME,9+levels[Valley.HOME]]]
	for u in units.values():
		sources.append([cell(u),5])
	for p in map.sites:
		if map.sites[p]>=BUILD_TIME:
			sources.append([p,5])
	map.reveal(sources)
	sight_version+=1

func cell(u:Dictionary)->Vector2i:
	return Vector2i(u.pos.round())

func train()->String:
	if units.size()+queued>=cap: return "Build a cottage for more beds"
	if bank[3]<TRAIN_COST: return "Need 30 food from farms"
	bank[3]-=TRAIN_COST
	queued+=1
	return "Steward queued"

func valid(p:Vector2i)->bool:
	if not map.visible.has(p) or map.grid.is_point_solid(p) or p.distance_to(Valley.HOME)<3: return false
	for q in map.sites:
		if p.distance_to(q)<2: return false
	for u in units.values():
		if cell(u)==p: return false
	return true

func build(ids:Array,p:Vector2i,kind:String="Cottage")->String:
	var price:int=BUILDINGS[kind].timber
	if not valid(p) or ids.is_empty(): return "Choose open, visible ground"
	if bank[0]<price: return "Need %d timber"%price
	map.grid.set_point_solid(p)
	var accessible:=false
	for id in ids:
		if map.route(cell(units[id]),p,1).size(): accessible=true
	if not accessible:
		map.grid.set_point_solid(p,false)
		return "Site out of reach"
	bank[0]-=price
	if kind=="Farm": map.farms[p]=0
	map.sites[p]=0.0
	for u in units.values():
		if p in u.route: plan(u)
	order(ids,"Build",p)
	return "Foundation placed"

func order(ids:Array,job:String,p:Vector2i)->bool:
	var success:=false
	for id in ids:
		var u:Dictionary=units[id]
		if job=="Deliver" and u.load==0: continue
		if job=="Gather" and (not map.nodes.has(p) or not map.visible.has(p)): continue
		if job=="Build" and not map.sites.has(p): continue
		u.goal=p
		u.job=job
		u.clock=0
		u.returning=u.load>0 and (job=="Deliver" or (job=="Gather" and u.kind!=map.nodes[p].kind))
		if job=="Gather" and not u.returning: u.kind=map.nodes[p].kind
		if plan(u): success=true
	return success

func idle(u:Dictionary)->void:
	u.job="Idle"
	u.route=[]
	u.returning=false

func plan(u:Dictionary)->bool:
	if u.job=="Idle":
		idle(u)
		return true
	var target:Vector2i=Valley.HOME if u.returning else u.goal
	var radius:=2 if u.returning else (0 if u.job=="Move" else 1)
	u.route=map.route(cell(u),target,radius)
	if u.route.is_empty():
		idle(u)
		return false
	if u.pos==Vector2(u.route[0]): u.route.pop_front()
	return true

func retarget(u:Dictionary)->void:
	var options:Array=[]
	for p in map.nodes:
		if map.visible.has(p) and map.nodes[p].kind==u.kind and p.distance_to(u.goal)<7:
			options.append(p)
	options.sort_custom(func(a:Vector2i,b:Vector2i)->bool:return a.distance_to(u.goal)<b.distance_to(u.goal))
	for p in options:
		u.goal=p
		u.job="Gather"
		if plan(u): return
	idle(u)

func gather(u:Dictionary)->void:
	if not map.nodes.has(u.goal):
		if u.load>0:
			u.returning=true
			plan(u)
		else: retarget(u)
		return
	u.clock+=1
	if u.clock<6: return
	u.clock=0
	var node:Dictionary=map.nodes[u.goal]
	u.kind=node.kind
	node.amount-=1
	u.load+=1
	if node.amount==0:
		map.nodes.erase(u.goal)
		map.grid.set_point_solid(u.goal,false)
	if u.load>=CAPACITY or node.amount==0:
		u.returning=true
		plan(u)

func step()->void:
	ticks+=1
	progress_upgrades()
	for p in map.farms:
		if map.sites[p]<BUILD_TIME: continue
		map.farms[p]+=1
		if map.farms[p]>=HARVEST_TICKS:
			map.farms[p]=0
			var amount:int=YIELD_FOOD+5*(levels[p]-1)
			bank[3]+=amount
			earned[3]+=amount
			event="+%d food from farm"%amount
	var dirty:=false
	if queued>0:
		training+=1
		if training>=train_ticks():
			queued-=1
			training=0
			var pos:Vector2i=Valley.SPAWN[units.size()%4]
			var busy:={}
			for other in units.values(): busy[cell(other)]=true
			for p in Valley.SPAWN:
				if not busy.has(p):
					pos=p
					break
			spawn(pos)
			if rally!=NONE: order([units.size()],"Move",rally)
			dirty=true
			event="Steward ready"
	var crews:={}
	for u in units.values():
		u.prev=u.pos
		if u.job=="Idle": continue
		if not u.route.is_empty():
			var before:=cell(u)
			var dest:=Vector2(u.route[0])
			if dest.x!=u.pos.x or dest.y!=u.pos.y: u.left=dest.x-u.pos.x<dest.y-u.pos.y
			u.pos=u.pos.move_toward(dest,SPEED/20.0)
			if u.pos==dest: u.route.pop_front()
			if cell(u)!=before: dirty=true
			continue
		if u.returning:
			bank[u.kind]+=u.load
			earned[u.kind]+=u.load
			event="+%d %s" % [u.load,Valley.NAMES[u.kind]]
			u.load=0
			u.returning=false
			if u.job!="Gather": idle(u)
			elif map.nodes.has(u.goal): plan(u)
			else: retarget(u)
		elif u.job=="Gather":
			gather(u)
		elif u.job=="Build" and map.sites[u.goal]<BUILD_TIME:
			crews[u.goal]=crews.get(u.goal,0)+1
			map.sites[u.goal]+=1.0/sqrt(crews[u.goal])
			if map.sites[u.goal]>=BUILD_TIME:
				var kind:="Farm" if map.farms.has(u.goal) else "Cottage"
				levels[u.goal]=1
				cap+=BUILDINGS[kind].beds
				event=kind+" complete"
				dirty=true
		else: idle(u)
	if dirty: refresh()
	if not won and units.size()>=6 and earned.min()>=20:
		won=true
		event="Valley settled!"

func train_ticks()->int:
	return TRAIN_TIME-(levels[Valley.HOME]-1)*20
