extends RefCounted
const Valley=preload("res://sim/valley.gd")
const Night=preload("res://sim/night.gd")
const Crown=preload("res://sim/crown.gd")
var crown:Dictionary={}
var crown_notice:=""
var wolves:Array=[]
var darkness:int:
	get: return roundi(Night.amount(ticks)*4.)
const CAPACITY:=10
const Keystone=preload("res://sim/keystone.gd")
const Research=preload("res://sim/research.gd")
var studies:={"active":-1,"ticks":0,"done":[]}
const Roster=preload("res://sim/roster.gd")
const BUILDINGS=Roster.BUILDINGS
const ROLES=Roster.ROLES
const Tactic=preload("res://sim/tactic.gd")
const Formation=preload("res://sim/formation.gd")
const War=preload("res://sim/war.gd")
# Only the root owns the other realms. The duel and trio accessors
# remain for the scripted replay and legacy saves.
var rivals:Array[RefCounted]=[]
var rival:RefCounted:
	get: return rivals[0] if rivals else null
var third:RefCounted:
	get: return rivals[1] if rivals.size()>1 else null
var heraldry:=false
func banner()->String:
	return Roster.COLORS[seat]+" "+realm().name if heraldry else realm().name

var seat:=0
var opponents:Array[WeakRef]=[]
var memory_owner:={}
var eliminated:=false
var human_seats:=0
var last_hall:=Vector2i.ZERO

func sides()->Array:
	if seat and human_seats:
		var list:=[self]
		for ref in opponents: list.append(ref.get_ref())
		return list
	return [self]+rivals

func opponent(index:int)->RefCounted:
	for ref in opponents:
		var other:RefCounted=ref.get_ref()
		if other and other.seat==index: return other
	return null

func enemies_left()->int:
	var count:=0
	for ref in opponents:
		var other:RefCounted=ref.get_ref()
		if other and not other.eliminated: count+=1
	return count

var faction:=0
var home:=Valley.HOME
var next_id:=1
var structures:={}
var health:={}
# Only occupied queues are stored. Each cell has its own FIFO and clock.
var queues:Dictionary={}
var next_ticket:=1
var rallies:Dictionary={}
var queued:int:
	get:
		var total:=0
		for p in queues: total+=queues[p].roles.size()
		return total
var result:=""
var targets:={}
var garrison:={}
# Vector3 stores previous and current hinge travel, then close deadline.
# Traversal permission is independent from the door's visible angle.
var gate_motion:={}
func swing_gates()->void:
	for p in map.gates:
		var state:Vector3=gate_motion.get(p,Vector3.ZERO)
		for u in units.values():
			if u.job=="Garrison": continue
			var d:float=u.pos.distance_squared_to(p)
			if d<.83 or (d<6.25 and p in u.route):
				state.z=ticks+10
				break
		state.x=state.y
		state.y=move_toward(state.y,1.0 if state.z>ticks else 0.0,0.125)
		gate_motion[p]=state


var lines:={}
func station(p:Vector2i,ids:Array)->String:
	if not levels.has(p) or kind_at(p)!="Watchtower": return "Finish the tower first"
	if garrison.has(p):
		var u:Dictionary=units[garrison[p]]
		idle(u)
		u.pos=Vector2(spawn_cell(p))
		u.prev=u.pos
		garrison.erase(p)
		refresh()
		return "Archer released"
	for id in ids:
		if units.has(id) and units[id].role=="Archer" and not Crown.carrying(self,id) and order([id],"Station",p):
			return "Archer sent to tower"
	return "Select an archer and tap the tower"

const WALL_POINTS:=32
const WALL_LIMIT:=128

# Cross grid boundaries in order. Resolve exact corners consistently even
# when retracing a segment in reverse.
func wall_cells(start:Vector2i,end:Vector2i)->Array:
	var cells:=[start]
	var d:=(end-start).abs()
	var step:=(end-start).sign()
	var p:=start
	while p!=end:
		var moved:=(p-start).abs()
		var cross_x:=(2*moved.x+1)*d.y
		var cross_y:=(2*moved.y+1)*d.x
		if cross_x<cross_y or (cross_x==cross_y and step.x>0): p.x+=step.x
		else: p.y+=step.y
		cells.append(p)
	return cells

func wall_path(points:Array)->Array:
	var seen:={}
	for i in points.size():
		for p in wall_cells(points[maxi(0,i-1)],points[i]): seen[p]=true
	return seen.keys()

# The first water tile is a normal construction target. Completed spans
# become permanent shared terrain, with the builder retained for heraldry.
var bridges:={}

func bridge_error(path:Array)->String:
	if path.size()<3: return "Choose two banks"
	var a:Vector2i=path.front()
	var b:Vector2i=path.back()
	if a.x!=b.x and a.y!=b.y: return "Drag straight"
	for p in path:
		if not map.visible.has(p): return "Need full vision"
	if map.water(a) or map.water(b) or map.blocked(a) or map.blocked(b): return "Need open banks"
	for p in path.slice(1,-1):
		if not map.water(p): return "Water only between banks"
		if not map.blocked(p): return "Already bridged"
		for side in sides():
			for span in side.bridges.values():
				if p in span: return "Already bridged"
	return ""

func bridge(ids:Array,points:Array,queued:=false)->String:
	if points.size()!=2: return "Choose two banks"
	if ids.is_empty() or ids.any(func(id:int)->bool:return not units.has(id) or units[id].role!="Steward"): return "Select stewards"
	if queued and ids.any(func(id:int)->bool:return units[id].get("pending",[]).size()>=ORDER_LIMIT): return "Order queue full"
	var path:=wall_cells(points[0],points[1])
	var error:=bridge_error(path)
	if error: return error
	var cost:int=(path.size()-2)*BUILDINGS.Bridge.timber
	if bank[0]<cost: return "Need %d timber"%cost
	var p:Vector2i=path[1]
	if map.route(cell(units[ids[0]]),p,1).is_empty(): return "Start on accessible bank"
	bank[0]-=cost
	bridges[p]=path
	structures[p]="Bridge"
	health[p]=capacity(p)
	map.sites[p]=0.
	if queued:
		for id in ids: append_task(units[id],["Build",p,0])
	else: order(ids,"Build",p)
	return "Bridge started"

func new_walls(path:Array)->Array:
	return path.filter(func(p:Vector2i)->bool:return structures.get(p) not in ["Gate","Wall"])

# Probe the final footprint synchronously. No sites, queues or navigation
# revisions are committed until every section has a reachable work square.
func wall_errors(start:Vector2i,cells:Array)->Dictionary:
	var errors:={}
	for p in cells:
		if not valid(p,"Wall"): errors[p]="Wall needs open ground"
	if not errors.is_empty() or cells.is_empty(): return errors
	var checked:=map.checked
	var connected:=map.connected
	map.connected={}
	map.checked=-1
	for p in cells: map.grid.set_point_solid(p)
	for p in cells:
		if map.route(start,p,1).is_empty(): errors[p]="No builder access"
	for p in cells: map.grid.set_point_solid(p,false)
	map.checked=checked
	map.connected=connected
	return errors

func fortify(ids:Array,path:Array,append_order:=false)->String:
	if path.is_empty() or ids.is_empty(): return "Choose a wall line"
	if path.size()>WALL_LIMIT: return "Limit %d wall tiles"%WALL_LIMIT
	if ids.any(func(id:int)->bool:return not units.has(id) or units[id].role!="Steward"): return "Select stewards"
	var cells:=new_walls(path)
	if cells.is_empty(): return "No new walls"
	if append_order and ids.any(func(id:int)->bool:return units[id].get("pending",[]).size()>=ORDER_LIMIT): return "Order queue full"
	var total:int=BUILDINGS.Wall.timber*cells.size()
	if bank[0]<total: return "Need %d timber"%total
	var errors:=wall_errors(cell(units[ids[0]]),cells)
	if not errors.is_empty(): return errors.values()[0]
	for p in cells:
		map.block(p)
		map.sites[p]=0.
		clear_debris(p)
		structures[p]="Wall"
		health[p]=capacity(p)
		bank[0]-=BUILDINGS.Wall.timber
	for i in ids.size():
		var sequence:=cells.duplicate()
		if i%2: sequence.reverse()
		if append_order:
			var u:Dictionary=units[ids[i]]
			append_task(u,["Wall",sequence.front(),sequence])
			continue
		order([ids[i]],"Build",sequence.pop_front())
		lines[ids[i]]=sequence
	return "Wall started"

var impacts:Array=[]
var casualties:Array=[] # Recent losses only. Like impacts, omitted from saves.
var memory:={}
var kills:=0
var losses:=0
var match_id:=""
# Shared public milestones, displayed only at match end.
var milestones:Array=[]

func note(action:String,actor:int=-1,held:int=0)->void:
	milestones.append([ticks,actor,action,held])

var trained:=0
const Chronicles=preload("res://sim/chronicles.gd")
const Scenario=preload("res://sim/scenario.gd")
var scenario:={}
var river:={}
var guided:=false
var lesson_seen:=-1
var razed:=0
var tactics:={}
var conquest:=false
var vision_nodes:={}
var fell:={}
var restoring:={}
var side_color:=Color("5daaff")

func realm()->Dictionary:
	return Roster.REALMS[faction]

func start_war(which:int,foe:int,choices:Array=[])->void:
	conquest=true
	faction=which
	side_color=Color(realm().color)
	var count:=map.seats.size()-1
	var cycle:=[which,foe,3-which-foe if foe!=which else (which+1)%3]
	for i in range(1,count+1):
		var enemy:RefCounted=load("res://sim/match.gd").new(map.seed_value,map.extent,map.layout,count,map)
		rivals.append(enemy)
		War.prepare(self,enemy,i,int(choices[i]) if choices else cycle[i%3])
	var teams:=sides()
	for side in teams:
		side.heraldry=count>2 or not choices.is_empty()
		if side.heraldry: side.side_color=Color(Roster.LIVERY[side.seat])
		side.wolves=wolves
		side.milestones=milestones
		side.cap=5
		side.bank=[70,0,0,0]
		side.health={side.home:side.hall_hp()}
		side.spawn(side.home+Vector2i(-2,0),"Explorer")
		for other in teams:
			if other!=side: side.opponents.append(weakref(other))
		side.refresh()

func troops(include_scouts:bool=true)->Array:
	var ids:=[]
	for id in units:
		if units[id].job!="Garrison" and units[id].role!="Steward" and (include_scouts or units[id].role!="Explorer"): ids.append(id)
	return ids

# Index current assignments, including delivery trips and temporary self-defense.
func resource_workers()->Array:
	var groups:=[[],[],[]]
	if eliminated: return groups
	for u:Dictionary in units.values():
		if u.role!="Steward": continue
		var task:Dictionary=u.get("defense",u)
		if task.job!="Gather": continue
		var kind:int=u.get("auto_kind",map.nodes.get(task.goal,{}).get("kind",u.kind))
		if kind>=0 and kind<groups.size(): groups[kind].append(u.id)
	return groups

func workers()->Array:
	return units.keys().filter(func(id:int)->bool:return units[id].role=="Steward")

# Local selection metadata. Kept outside lockstep checksums and orders.
var groups:Dictionary={}

func forget_member(id:int)->void:
	for n in groups.keys():
		groups[n].erase(id)
		if groups[n].is_empty(): groups.erase(n)

func assign_group(n:int,ids:Array)->void:
	if n<1 or n>9: return
	var members:Array[int]=[]
	for id in ids:
		if id is int and units.has(id) and units[id].job!="Garrison" and id not in members: members.append(id)
	if members.is_empty(): groups.erase(n)
	else: groups[n]=members

func free_workers()->Array[int]:
	var ids:Array[int]=[]
	if eliminated or result!="": return ids
	for u in units.values():
		if u.role!="Steward" or u.job!="Idle" or u.returning or u.load>0: continue
		if u.has("defense") or targets.has(u.id) or not u.route.is_empty(): continue
		if u.has("pending") or (lines.has(u.id) and not lines[u.id].is_empty()): continue
		ids.append(u.id)
	return ids

func hall_hp()->int:
	return roundi((950+160*(levels.get(home,1)-1))*realm().armor)

func capacity(p:Vector2i)->int:
	if p==home: return hall_hp()
	var kind:=kind_at(p)
	var multiplier:float=realm().fort if kind in ["Wall","Gate","Watchtower"] else 1.
	var masonry:=100 if kind=="Wall" and levels.get(p,1)>=3 else 0
	return roundi((BUILDINGS[kind].hp+40*(levels.get(p,1)-1)+masonry)*multiplier)

func inspect_fog()->void:
	# Remember only resources that were actually observed.
	for p in map.visible:
		if map.nodes.has(p): vision_nodes[p]=map.nodes[p].sprite
		else: vision_nodes.erase(p)

const HARVEST_TICKS:=100
func harvest_ticks()->int:
	return HARVEST_TICKS*(2 if conquest else 1)

func harvest_amount(kind:String,level:int)->int:
	var def:Dictionary=BUILDINGS[kind]
	var amount:int=def.base+def.gain*(level-1)
	match kind:
		"Farm":
			if Research.CROPS in studies.done: amount+=3
		"Gold Mine":
			if Research.SHAFTS in studies.done: amount+=2
		"Sawmill":
			if Research.SAWS in studies.done: amount+=4
	return amount*3/2 if Research.GUILD in studies.done else amount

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
var won:=false
var sight_version:=0
var event: String=""
# Keep only a deadline on the victim. An alarm never needs attacker data.
const HALL_WARNING_TICKS:=80
var hall_warning_until:=0
var hall_warning:bool:
	get: return ticks<hall_warning_until and not eliminated and result==""
var theft_warning:bool:
	get: return crown.get("raid",0)>0 and result==""
const STAGES={"Hall":[22,23,24,0],"Cottage":[25,1,26,27],"Farm":[28,6,29,30]}
const UPGRADE_TIME:=160
var levels:={Valley.HOME:1}
var upgrades:={}

func kind_at(p:Vector2i)->String:
	if p==home: return "Hall"
	return structures.get(p,"Cottage")

func art_at(p:Vector2i)->int:
	if not STAGES.has(kind_at(p)): return BUILDINGS[kind_at(p)].sprite
	return STAGES[kind_at(p)][levels.get(p,1)-1]

func price(p:Vector2i)->Array:
	var n:int=levels.get(p,1)
	var base:=Roster.HALL_UPGRADE if p==home else (Roster.WALL_UPGRADE if kind_at(p)=="Wall" else Roster.SITE_UPGRADE)
	return [base[0]*n,base[1]*n,base[2]*n]

func upgrade(p:Vector2i)->String:
	if not levels.has(p) or upgrades.has(p): return "Work in progress"
	if levels[p]>=4: return "Maximum level"
	if p!=home and levels[p]>=levels[home]: return "Upgrade the hall first"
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
			var old_max:=capacity(p)
			levels[p]+=1
			health[p]=mini(capacity(p),health.get(p,0)+capacity(p)-old_max)
			if kind_at(p)=="Cottage": cap+=2
			if p==home: refresh()
			event="%s reached level %d"%[kind_at(p),levels[p]]


func _init(value:int=73,side:int=60,style:int=0,opponents:int=1,shared:Valley=null)->void:
	map=Valley.new(value,side,style,opponents,shared)
	health[home]=hall_hp()
	for p in Valley.SPAWN:
		spawn(p)
	refresh()

func spawn(p:Vector2i,role:String="Steward")->void:
	var id:=next_id
	next_id+=1
	var hp:=roundi(ROLES[role].hp*(float(realm().armor) if role=="Guard" else 1.0))
	units[id]={"role":role,"hp":hp,"max_hp":hp,"cool":0,"hit":-100,"id":id,"pos":Vector2(p),"prev":Vector2(p),"job":"Idle","goal":NONE,"route":[],"load":0,"kind":-1,"clock":0,"left":false,"returning":false}

func refresh()->void:
	var shade:=darkness
	var bonus:=2 if crown and crown.owner==seat and not crown.unit else 0
	var sources:=[[home,Night.sight(9+levels[home],5+levels[home],shade)+bonus]]
	for u in units.values():
		var radius:int=ROLES[u.role].sight
		var night:=ceili(radius*.5)+int(u.role=="Explorer")
		if u.role=="Steward" and Research.PATHFINDERS in studies.done:
			radius+=2
			night+=2
		sources.append([cell(u),Night.sight(radius,night,shade)+realm().sight])
	for p in map.sites:
		if map.sites[p]>=BUILD_TIME:
			sources.append([p,Night.sight(12,9,shade) if kind_at(p)=="Watchtower" else Night.sight(5,3,shade)])
	map.reveal(sources)
	inspect_fog()
	sight_version+=1

func cell(u:Dictionary)->Vector2i:
	return Vector2i(u.pos.round())

func thornbows()->bool:
	return faction==1 and levels[home]>=2 and Research.PACKS in studies.done

func canopy(p:Vector2i)->bool:
	for dir:Vector2i in Formation.AXES:
		var tree:=p+dir
		if map.nodes.has(tree) and map.nodes[tree].kind==0 and map.nodes[tree].amount>0: return true
	return false

func train(role:String="Steward",at:Vector2i=NONE)->String:
	if at==NONE: at=home
	if not levels.has(at) or kind_at(at)!=ROLES[role].from: return "Requires "+ROLES[role].from
	if role=="Windrider" and (faction!=2 or levels[home]<2): return "Saffron • Hall 2 required"
	if role=="Thornbow" and not thornbows(): return "Rowan • Hall 2 and Pack frames required"
	if role=="Warden" and not Keystone.unlocked(self): return "Slate • Hall 2 and Iron hinges required"
	if units.size()+queued>=cap: return "Build a cottage for more beds"
	var cost:Array=ROLES[role].cost
	for k in 4:
		if bank[k]<cost[k]: return "Need %d %s"%[cost[k],Valley.NAMES[k].to_lower()]
	for k in 4: bank[k]-=cost[k]
	enqueue_paid(at,role)
	return role+" queued"

func enqueue_paid(at:Vector2i,role:String)->void:
	if not queues.has(at): queues[at]={"roles":[],"tickets":[],"elapsed":0}
	queues[at].roles.append(role)
	queues[at].tickets.append(next_ticket)
	next_ticket+=1

# A delayed duplicate must never cancel the next recruit in the same slot.
func cancel_recruit(at:Vector2i,ticket:int)->String:
	if not queues.has(at): return "Recruit unavailable"
	var q:Dictionary=queues[at]
	var index:int=q.tickets.find(ticket)
	if index<0: return "Recruit unavailable"
	var role:String=q.roles[index]
	var refund:Array=ROLES[role].cost
	for k in 4: bank[k]+=refund[k]
	q.tickets.remove_at(index)
	q.roles.remove_at(index)
	if q.roles.is_empty(): queues.erase(at)
	elif index==0: q.elapsed=0
	return role+" canceled • cost refunded"

func queue_ticks(at:Vector2i)->int:
	if not queues.has(at): return 0
	var ticks_left:int=-queues[at].elapsed
	for role in queues[at].roles: ticks_left+=role_ticks(at,role)
	return ticks_left

func producer(at:Vector2i)->bool:
	return levels.has(at) and (at==home or BUILDINGS[kind_at(at)].has("train"))

func train_ticks(at:Vector2i=NONE)->int:
	if at==NONE: at=home
	var role:String=queues[at].roles[0] if queues.has(at) else ("Steward" if at==home else BUILDINGS[kind_at(at)].train)
	return role_ticks(at,role)

func role_ticks(at:Vector2i,role:String)->int:
	if role=="Steward":
		var ticks_needed:int=TRAIN_TIME-(levels[home]-1)*20
		return ticks_needed*3/4 if Research.APPRENTICES in studies.done else ticks_needed
	var duration:int=ROLES[role].time*(2 if conquest else 1)-8*(levels[at]-1)
	if role=="Windrider" and Research.REMOUNTS in studies.done: return duration*3/4
	return duration

func training_fraction(at:Vector2i)->float:
	return float(queues[at].elapsed)/train_ticks(at) if queues.has(at) else 0.

func produce()->bool:
	if queues.is_empty(): return false
	var added:=false
	for at in queues.keys():
		var queue:Dictionary=queues[at]
		queue.elapsed+=1
		if queue.elapsed<train_ticks(at): continue
		var role:String=queue.roles.pop_front()
		queue.tickets.pop_front()
		if queue.roles.is_empty(): queues.erase(at)
		else: queue.elapsed=0
		spawn(spawn_cell(at),role)
		trained+=1
		if rallies.has(at): order([next_id-1],"Move",rallies[at])
		event=role+" ready"
		added=true
	return added

func unlocked(kind:String)->bool:
	return levels[home]>=BUILDINGS[kind].get("hall",1)

func gate_flipped(p:Vector2i)->bool:
	var weight:=0
	for d in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
		if structures.get(p+d) in ["Wall","Gate"]: weight+=1 if d.x==0 else -1
	return weight>0

func valid(p:Vector2i,kind:String="Cottage")->bool:
	if kind=="Bridge" or map.water(p): return false
	if crown and ((crown.hp and p.distance_to(crown.fort)<4) or (crown.owner==-1 and p==crown.pos)): return false
	if not map.visible.has(p) or p.distance_to(home)<3 or not unlocked(kind): return false
	if kind=="Gate" and structures.get(p)=="Wall" and not upgrades.has(p): return true
	if map.grid.is_point_solid(p): return false
	for q in map.sites:
		if p.distance_to(q)<2 and kind not in ["Wall","Gate"] and kind_at(q) not in ["Wall","Gate"]: return false
	for u in units.values():
		if cell(u)==p: return false
	for ref in opponents:
		var enemy:RefCounted=ref.get_ref()
		if enemy:
			for u in enemy.units.values():
				if enemy.cell(u)==p: return false
	return true

func demolish(p:Vector2i,expected:String)->String:
	# Only player-owned sites are eligible. A delayed order for a wall
	# must never remove its replacement gate or a rival's new foundation.
	if eliminated or result!="" or p==home or not map.sites.has(p) or structures.get(p)!=expected:
		return "Building unavailable"
	for line in lines.values(): line.erase(p)
	for u in units.values():
		if u.job in ["Build","Station"] and u.goal==p: idle(u)
		if u.has("defense") and u.defense.job=="Build" and u.defense.goal==p:
			u.defense.job="Idle"
	War.bring_down(self,p,false)
	return expected+" demolished"

func clear_debris(p:Vector2i)->void:
	fell.erase(p)
	for ref in opponents:
		var enemy:RefCounted=ref.get_ref()
		if enemy: enemy.fell.erase(p)

const MEND_HP:=20
const MEND_TICKS:=20

func mend_cost(p:Vector2i)->int:
	if eliminated or not levels.has(p) or health.get(p,0)<=0: return 0
	return maxi(0,ceili(float(capacity(p)-health[p])/MEND_HP))

func mend_crew(p:Vector2i)->int:
	var count:=0
	for u in units.values():
		if u.job=="Mend" and u.goal==p: count+=1
	return count

func mend(p:Vector2i)->String:
	if mend_cost(p)==0: return "No damage to repair"
	if bank[0]<1: return "Need 1 timber per 20 HP"
	var best:=INF
	var hand:=-1
	for id in workers():
		var u:Dictionary=units[id]
		if u.job not in ["Idle","Gather"] or u.load or not lines.get(id,[]).is_empty(): continue
		var score:float=u.pos.distance_to(p)+(0. if u.job=="Idle" else 100.)
		if score<best and not map.route(cell(u),p,2 if p==home else 1).is_empty():
			hand=id
			best=score
	if hand<0: return "Need a free steward"
	order([hand],"Mend",p)
	return "Repair • 1 timber per 20 HP • Stop cancels"

func mend_step(u:Dictionary)->void:
	var p:Vector2i=u.goal
	if mend_cost(p)==0 or bank[0]<1:
		idle(u)
		return
	u.clock+=1
	if u.clock<MEND_TICKS: return
	# Commit each batch in unit order so the last point is paid for once.
	u.clock=0
	bank[0]-=1
	health[p]=mini(capacity(p),health[p]+MEND_HP)
	if health[p]==capacity(p) or bank[0]==0:
		end_mending(p)
		event="Repairs complete" if health[p]==capacity(p) else "Repair stopped • need timber"

func end_mending(p:Vector2i)->void:
	for u in units.values():
		if u.job=="Mend" and u.goal==p: idle(u)

func repair_price(p:Vector2i)->Array:
	var record:Dictionary=fell[p]
	var def:Dictionary=BUILDINGS[record.kind]
	var base:=Roster.WALL_UPGRADE if record.kind=="Wall" else Roster.SITE_UPGRADE
	var scale:int=record.level*(record.level-1)/2
	return [ceili((def.timber+base[0]*scale)*.5),ceili((def.get("stone",0)+base[1]*scale)*.5),ceili(base[2]*scale*.5)]

func repair(p:Vector2i)->String:
	if not fell.has(p) or not BUILDINGS.has(fell[p].kind): return "Cannot repair"
	var builder:=-1
	var best:=INF
	for id in workers():
		var u:Dictionary=units[id]
		if u.job in ["Defending","Garrison","Build","Mend"]: continue
		var score:float=u.pos.distance_to(p)+(0. if u.job=="Idle" else 100.)
		if score<best and not map.route(cell(u),p,1).is_empty():
			builder=id
			best=score
	if builder<0: return "Need an available steward"
	return build([builder],p,fell[p].kind,true)

func build(ids:Array,p:Vector2i,kind:String="Cottage",repairing:=false,append_order:=false)->String:
	if repairing and (not fell.has(p) or fell[p].kind!=kind): return "Cannot repair"
	var cost:=repair_price(p) if repairing else [BUILDINGS[kind].timber,BUILDINGS[kind].get("stone",0),0]
	var price:int=cost[0]
	if ids.any(func(id:int)->bool:return not units.has(id) or units[id].role!="Steward"): return "Select stewards"
	if append_order and ids.any(func(id:int)->bool:return units[id].get("pending",[]).size()>=ORDER_LIMIT): return "Order queue full"
	if not unlocked(kind): return "Upgrade the hall to level %d"%BUILDINGS[kind].hall
	if not valid(p,kind) or ids.is_empty(): return "Choose open, visible ground"
	if bank[0]<price: return "Need %d timber"%price
	var stone:int=cost[1]
	if bank[1]<stone: return "Need %d stone"%stone
	if bank[2]<cost[2]: return "Need %d gold"%cost[2]
	var replacing:bool=structures.get(p)=="Wall"
	map.block(p)
	var accessible:=false
	for id in ids:
		if map.route(cell(units[id]),p,1).size(): accessible=true
	if not accessible:
		map.block(p,replacing)
		return "Site out of reach"
	bank[1]-=stone
	bank[2]-=cost[2]
	if repairing: restoring[p]=fell[p].level
	if replacing:
		levels.erase(p)
		restoring.erase(p)
	clear_debris(p)
	structures[p]=kind
	health[p]=capacity(p)
	bank[0]-=price
	if BUILDINGS[kind].has("output"): map.farms[p]=0
	map.sites[p]=0.0
	for u in units.values():
		if p in u.route:
			if targets.has(u.id): u.route=[]
			else: plan(u)
	if append_order: enqueue(ids,"Build",p)
	else: order(ids,"Build",p)
	return "Foundation placed"

const ORDER_LIMIT:=16

# Stored on units so save games, replay checksums and casualties share one lifecycle.
func enqueue(ids:Array,job:String,p:Vector2i,extra:Variant=0)->String:
	if job not in ["Move","March","Build","Field","Auto","Attack"]: return "Unsupported order"
	if job!="Auto" and not map.bounds.has_point(p): return "Outside map"
	if job=="Auto" and (not extra is int or extra<0 or extra>2): return "Unknown resource"
	if job=="Field" and (not map.visible.has(p) or not map.nodes.has(p)): return "Choose a visible field"
	if job=="Build" and map.sites.get(p,BUILD_TIME)>=BUILD_TIME: return "Choose an unfinished site"
	if job=="Attack":
		var enemy:=opponent(extra[0])
		if not enemy or enemy.eliminated: return "No target"
		if extra[1]:
			if not enemy.units.has(extra[1]) or not map.visible.has(enemy.cell(enemy.units[extra[1]])): return "No visible target"
		elif not enemy.health.has(p) or (not map.visible.has(p) and not memory.has(p)): return "No target"
	var eligible:Array=[]
	for id in ids:
		if not units.has(id) or units[id].job=="Garrison" or id in eligible: continue
		if job in ["Field","Auto","Build"] and units[id].role!="Steward": continue
		if job=="Attack" and units[id].role=="Explorer": continue
		if units[id].get("pending",[]).size()>=ORDER_LIMIT: return "Order queue full"
		eligible.append(id)
	if not eligible: return "No eligible units"
	var spots:Array=War.arrivals(self,eligible,p) if job in ["Move","March"] else []
	for id in eligible:
		var u:Dictionary=units[id]
		var dest:Vector2i=spots.pop_front() if u.role!="Steward" and spots else p
		append_task(u,[job,dest,extra])
	return "Order queued"

func append_task(u:Dictionary,item:Array)->void:
	if not u.has("pending"): u.pending=[]
	u.pending.append(item)
	if u.job=="Hold" or u.has("tactic"):
		u.erase("tactic")
		targets.erase(u.id)
		idle(u)

func next_order(u:Dictionary)->void:
	var item:Array=u.pending.pop_front()
	var rest:Array=u.pending
	u.erase("pending")
	var job:String=item[0]
	var p:Vector2i=item[1]
	var ids:=[u.id]
	match job:
		"Wall": lines[u.id]=item[2]
		"March": War.march(self,ids,p)
		"Attack":
			var enemy:=opponent(item[2][0])
			var target:int=item[2][1]
			if enemy and not enemy.eliminated and (enemy.units.has(target) if target else enemy.health.has(p)):
				War.attack(self,enemy,ids,target if target else p)
		"Auto": auto_gather(ids,item[2])
		"Build":
			if map.sites.get(p,BUILD_TIME)<BUILD_TIME: order(ids,job,p)
		_: order(ids,job,p)
	if rest: u.pending=rest

func auto_gather(ids:Array,kind:int)->String:
	if kind<0 or kind>2: return ""
	var assigned:=false
	for id in ids:
		if not units.has(id): continue
		var u:Dictionary=units[id]
		if u.role!="Steward" or u.job=="Garrison": continue
		var target:=nearest_resource(cell(u),kind)
		if target!=NONE and order([id],"Field",target):
			assigned=true
	return "" if assigned else "No visible "+Valley.NAMES[kind]+" within reach"

func nearest_resource(origin:Vector2i,kind:int,from_hall:=false)->Vector2i:
	var reference:=home if from_hall else origin
	var options:Array[Vector2i]=[]
	for p in map.nodes:
		if map.visible.has(p) and map.nodes[p].kind==kind: options.append(p)
	options.sort_custom(func(a:Vector2i,b:Vector2i)->bool:
		var da:=reference.distance_squared_to(a)
		var db:=reference.distance_squared_to(b)
		return a<b if da==db else da<db)
	for p in options:
		if not map.route(origin,p,1).is_empty(): return p
	return NONE

func order(ids:Array,job:String,p:Vector2i)->bool:
	var chosen_field:=job=="Field"
	if chosen_field: job="Gather"
	var success:=false
	var spots:Array=War.arrivals(self,ids,p) if job=="Move" else []
	if job=="Move": Formation.arrange(self,ids,p,spots)
	for id in ids:
		if not units.has(id): continue
		var u:Dictionary=units[id]
		if u.role!="Steward" and job in ["Gather","Build","Deliver","Mend"]: continue
		if u.job=="Garrison": continue
		lines.erase(id)
		u.erase("defense")
		targets.erase(id)
		if job=="Deliver" and u.load==0: continue
		if job=="Gather" and (not map.nodes.has(p) or not map.visible.has(p)): continue
		if job=="Build" and not map.sites.has(p): continue
		u.erase("pending")
		u.erase("tactic")
		u.erase("auto_kind")
		if chosen_field: u.auto_kind=map.nodes[p].kind
		u.goal=spots.pop_front() if not spots.is_empty() and u.role!="Steward" else p
		u.job=job
		u.clock=0
		u.returning=u.load>0 and (job=="Deliver" or (job=="Gather" and u.kind!=map.nodes[p].kind))
		if job=="Gather" and not u.returning: u.kind=map.nodes[p].kind
		if plan(u): success=true
	return success

func idle(u:Dictionary)->void:
	u.erase("column")
	u.erase("auto_kind")
	u.job="Idle"
	u.route=[]
	u.returning=false

# Explicit moves, marches and assaults inside the danger zone commit to
# the approach. Restore avoidance before any other synchronous path query.
func order_route(start:Vector2i,target:Vector2i)->Array:
	if not crown or not crown.hp or target.distance_to(crown.fort)>Crown.DANGER:
		return map.route(start,target,0)
	Crown.danger_cost(map,crown.fort,1.)
	var path:=map.route(start,target,0)
	Crown.danger_cost(map,crown.fort,Crown.AVOID_COST)
	return path

func plan(u:Dictionary)->bool:
	if u.job=="Idle":
		idle(u)
		return true
	var target:Vector2i=home if u.returning else u.goal
	var radius:=2 if u.returning or u.job=="Return" or (u.job=="Mend" and target==home) else (0 if u.job in ["Move","Assault"] else 1)
	u.route=order_route(cell(u),target) if radius==0 else map.route(cell(u),target,radius)
	if u.route.is_empty():
		idle(u)
		return false
	if u.pos==Vector2(u.route[0]): u.route.pop_front()
	return true

func retarget(u:Dictionary)->void:
	if u.has("auto_kind"):
		u.goal=nearest_resource(cell(u),u.auto_kind)
		if u.goal==NONE: idle(u)
		else:
			u.kind=u.auto_kind
			u.clock=0
			plan(u)
		return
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

func carry_limit()->int:
	return CAPACITY+(2 if Research.PACKS in studies.done else 0)

func return_cargo(u:Dictionary)->void:
	# Use current sight and rank the next trip by distance from the Hall.
	if not map.nodes.has(u.goal) and u.has("auto_kind"):
		u.goal=nearest_resource(cell(u),u.auto_kind,true)
	u.returning=true
	plan(u)

func gather(u:Dictionary)->void:
	if not map.nodes.has(u.goal):
		if u.load>0: return_cargo(u)
		else: retarget(u)
		return
	u.clock+=1
	var interval:int=9 if conquest else 6
	if u.kind==0: interval=roundi(interval*realm().timber/9.)
	if u.kind in [1,2] and Research.PICKS in studies.done: interval-=2
	if u.clock<interval: return
	u.clock=0
	var node:Dictionary=map.nodes[u.goal]
	u.kind=node.kind
	node.amount-=1
	u.load+=1
	if scenario:
		if not u.has("sources"): u.sources={}
		u.sources[u.goal]=u.sources.get(u.goal,0)+1
	if node.amount==0:
		map.nodes.erase(u.goal)
		vision_nodes.erase(u.goal)
		sight_version+=1
		map.block(u.goal,false)
	if u.load>=carry_limit() or node.amount==0:
		return_cargo(u)

func battle_ticks()->int:
	# An eliminated guest stops running its economy while watching.
	return opponent(0).ticks if human_seats and seat else ticks

func advance_scenario()->void:
	Scenario.advance(self)
	if guided:
		if river: Chronicles.advance(self)
		elif scenario.outcome=="complete" and not won:
			won=true
			event="The crossing is safe • Lesson complete"
	elif scenario.outcome!="":
		won=scenario.outcome=="complete"
		result="Victory" if won else "Defeat"
		event=result

func step()->void:
	if result!="": return
	if not rival:
		economy()
		if scenario: advance_scenario()
		return
	var teams:=sides()
	Night.advance(self,teams)
	for side in teams:
		if side.eliminated or side.health[side.home]<=0: continue
		var foe:RefCounted
		for other in teams:
			if other!=side and not other.eliminated and other.health[other.home]>0:
				foe=other
				break
		if not foe: continue
		if not scenario and side!=self and side.seat>=human_seats: War.think(side,foe)
		War.advance(side,foe)
	for side in teams:
		if side.eliminated: continue
		if side.health[side.home]<=0:
			last_hall=side.home
			side.eliminated=true
			note("Hall fell",side.seat)
			if (side!=self or human_seats) and (teams.size()>2 or not scenario.is_empty()):
				event=side.banner()+" has fallen"
				for p in side.structures.keys():
					War.bring_down(side,p)
				side.units.clear()
				side.targets.clear()
				for x in range(-1,2):
					for y in range(-1,2): map.block(side.home+Vector2i(x,y),false)
				for observer in teams:
					if observer.tactics.get("keep",NONE)==side.home: observer.tactics.erase("keep")
					for p in observer.memory_owner.keys():
						if observer.memory_owner[p]==side.seat:
							observer.memory.erase(p)
							observer.memory_owner.erase(p)
		else: side.economy()
	if crown:
		Crown.advance(self,teams)
		if result!="": return
	for side in teams:
		if side.eliminated: continue
		for other in teams:
			if other!=side and not other.eliminated: War.observe(side,other)
	if human_seats:
		var alive:=0
		for side in teams:
			if not side.eliminated: alive+=1
		if alive<=1:
			for side in teams:
				side.won=not side.eliminated
				side.result="Victory" if side.won else "Defeat"
				side.last_hall=last_hall
				side.event=side.result
		elif eliminated:
			ticks+=1
		return
	if scenario:
		advance_scenario()
		return
	if eliminated or enemies_left()==0:
		won=not eliminated
		result="Victory" if won else "Defeat"
		event=result

func economy()->void:
	var shade:=darkness
	ticks+=1
	progress_upgrades()
	Research.step(self)
	for p in map.farms:
		if map.sites[p]<BUILD_TIME: continue
		map.farms[p]+=1
		if map.farms[p]>=harvest_ticks():
			map.farms[p]=0
			var kind:=kind_at(p)
			var resource:int=BUILDINGS[kind].output
			var amount:=harvest_amount(kind,levels[p])
			bank[resource]+=amount
			earned[resource]+=amount
			event="+%d %s from %s"%[amount,Valley.NAMES[resource].to_lower(),kind.to_lower()]
	var dirty:=produce() or darkness!=shade
	var crews:={}
	var bands:=Formation.progress(self)
	var traffic:={}
	for u in units.values():
		if u.job not in ["Move","March"] or u.role=="Steward" or u.route.is_empty(): continue
		var next:Vector2i=u.route[0]
		# Preserve long-distance march cadence. Queue at gates and on final approach.
		if u.route.size()>4 and not map.gates.has(next) and not map.gates.has(u.route[1]): continue
		if not traffic.has(next): traffic[next]=[]
		traffic[next].append(u)
	for u in units.values():
		u.prev=u.pos
		if u.job=="Idle" and lines.has(u.id):
			while lines[u.id].size():
				var next:Vector2i=lines[u.id].pop_front()
				if map.sites.get(next,BUILD_TIME)<BUILD_TIME:
					u.job="Build"
					u.goal=next
					plan(u)
					break
		if u.has("pending") and u.job=="Idle" and not targets.has(u.id) and not u.has("defense") and not lines.get(u.id,[]):
			next_order(u)
		if u.job in ["Idle","Hold","Garrison"] or (u.has("defense") and u.route.is_empty()): continue
		if not u.route.is_empty():
			var before:=cell(u)
			var dest:=Vector2(u.route[0])
			if dest.x!=u.pos.x or dest.y!=u.pos.y: u.left=dest.x-u.pos.x<dest.y-u.pos.y
			if not map.can_step(before,Vector2i(dest)):
				if targets.has(u.id): u.route=[]
				else: plan(u)
				continue
			var speed:float=ROLES[u.role].speed
			if u.role=="Thornbow" and canopy(before): speed*=1.3
			if u.role in ["Rider","Windrider","Explorer"]: speed*=realm().horse
			if Crown.carrying(self,u.id): speed*=.7
			if u.job=="March" and u.get("escort",false): speed=ROLES.Ram.speed
			if u.job in ["Move","March"] and u.role!="Steward" and traffic.has(u.route[0]) and traffic[u.route[0]].size()>1:
				speed*=War.pace(u,dest,traffic[u.route[0]])
			if u.has("column"): speed=Formation.pace(u,bands,speed)
			u.pos=u.pos.move_toward(dest,speed/20.0)
			if u.pos==dest: u.route.pop_front()
			if cell(u)!=before: dirty=true
			continue
		if u.job=="Assault": continue
		if u.returning:
			bank[u.kind]+=u.load
			earned[u.kind]+=u.load
			if scenario:
				for source in u.get("sources",{}):
					scenario.delivered[source]=scenario.delivered.get(source,0)+u.sources[source]
				u.erase("sources")
			event="+%d %s" % [u.load,Valley.NAMES[u.kind]]
			u.load=0
			u.returning=false
			if u.job!="Gather" or (u.has("pending") and u.kind==u.get("auto_kind",u.kind)): idle(u)
			elif map.nodes.has(u.goal):
				u.kind=map.nodes[u.goal].kind
				plan(u)
			else: retarget(u)
		elif u.job=="Station" and levels.has(u.goal) and not garrison.has(u.goal):
			u.job="Garrison"
			forget_member(u.id)
			garrison[u.goal]=u.id
			u.pos=Vector2(u.goal)
			u.prev=u.pos
			dirty=true
		elif u.job=="Gather":
			gather(u)
		elif u.job=="Mend":
			mend_step(u)
		elif u.job=="Build" and map.sites.has(u.goal) and map.sites[u.goal]<BUILD_TIME:
			crews[u.goal]=crews.get(u.goal,0)+1
			var rate:=3.0 if kind_at(u.goal)=="Wall" else 1.0
			if bridges.has(u.goal): rate=2.0/(bridges[u.goal].size()-2)
			map.sites[u.goal]+=rate/sqrt(crews[u.goal])
			if map.sites[u.goal]>=BUILD_TIME:
				var kind:=kind_at(u.goal)
				if kind=="Bridge":
					for tile in bridges[u.goal].slice(1,-1): map.block(tile,false)
					for table in [map.sites,health,structures]: table.erase(u.goal)
					event="Bridge complete"
					dirty=true
					idle(u)
					continue
				levels[u.goal]=restoring.get(u.goal,1)
				if restoring.erase(u.goal): health[u.goal]=capacity(u.goal)
				if kind=="Gate": map.open_gate(u.goal)
				cap+=BUILDINGS[kind].beds+(2*(levels[u.goal]-1) if kind=="Cottage" else 0)
				event=kind+" complete"
				dirty=true
		else: idle(u)
	if not map.gates.is_empty(): swing_gates()
	if dirty: refresh()
	if ticks%Night.PERIOD==Night.DUSK: event="Dusk • watchtowers keep 9 cells of sight"
	if ticks%Night.PERIOD==Night.DARK and conquest: event="Moonwolves prowl the forests"
	if ticks%Night.PERIOD==Night.DAWN: event="Dawn • sight returning"
	if not scenario and not conquest and not won and units.size()>=6 and earned.min()>=20:
		won=true
		event="Valley settled!"

func spawn_cell(at:Vector2i,allow_fallback:=true)->Vector2i:
	var busy:={}
	for u in units.values(): busy[cell(u)]=true
	for radius in [1,2,3,4]:
		for y in range(radius,-radius-1,-1):
			for x in range(-radius,radius+1):
				var p:=at+Vector2i(x,y)
				if map.bounds.has_point(p) and not map.grid.is_point_solid(p) and not busy.has(p): return p
	return home+Vector2i(2,0) if allow_fallback else NONE
