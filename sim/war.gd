extends RefCounted
const R=preload("res://sim/roster.gd")
const KEEP:=Vector2i(49,49)
const FORD:=Vector2i(43,33)

static func prepare(a:RefCounted,b:RefCounted,index:int,realm:int)->void:
	b.seat=index
	b.home=a.map.seats[index]
	b.units.clear()
	# Keep old duel IDs for existing save games. FFA IDs distinguish all opponents.
	b.next_id=1 if a.map.seats.size()==2 else 1+index*100000
	b.map.explored.clear()
	b.vision_nodes.clear()
	b.levels={b.home:1}
	b.conquest=true
	b.faction=realm
	b.side_color=Color("ff5147" if index==1 else "d38bff")
	var m:RefCounted=a.map
	for x in range(-7,9):
		for y in range(-7,8):
			var p:Vector2i=b.home+Vector2i(x,y)
			if m.water(p): continue
			m.nodes.erase(p)
			m.grid.set_point_solid(p,absi(x)<=1 and absi(y)<=1)
	for x in [-5,-4]:
		for y in range(-1,3): m.add_node(b.home+Vector2i(x,y),0,32+posmod(b.home.y+y,8))
	m.add_node(b.home+Vector2i(3,-4),1,4)
	m.add_node(b.home+Vector2i(4,-4),2,5)
	for offset in [Vector2i(-1,2),Vector2i(1,2),Vector2i(2,0),Vector2i(2,-2)]:
		b.spawn(b.home+offset)

static func observe(s:RefCounted,other:RefCounted)->void:
	for p in s.memory.keys():
		if s.memory_owner.get(p,other.seat)==other.seat and s.map.visible.has(p) and not other.health.has(p):
			s.memory.erase(p)
			s.memory_owner.erase(p)
	for p in other.health:
		if s.map.visible.has(p):
			s.memory[p]=other.kind_at(p)
			s.memory_owner[p]=other.seat
			if p==other.home and not s.tactics.has("keep"):
				s.tactics.keep=p
				s.event="Rival hall discovered"

static func attack(s:RefCounted,enemy:RefCounted,ids:Array,key:Variant)->void:
	var cell:Vector2i
	if key is int:
		if not enemy.units.has(key): return
		cell=enemy.cell(enemy.units[key])
	else: cell=key
	if not s.map.visible.has(cell) and (key is int or not s.memory.has(cell)): return
	if key is Vector2i: s.memory_owner[key]=enemy.seat
	for id in ids:
		if not s.units.has(id) or s.units[id].job=="Garrison": continue
		if s.units[id].role=="Explorer": continue
		s.units[id].erase("pending")
		s.units[id].erase("tactic")
		s.units[id].erase("defense")
		s.idle(s.units[id])
		s.targets[id]=key
	s.Formation.arrange(s,ids,cell,[])

# Expand from the clicked ground cell through legal steps. A nearby tile
# across a wall must not send a squad on a separate route around it.
static func arrivals(s:RefCounted,ids:Array,goal:Vector2i)->Array[Vector2i]:
	var spots:Array[Vector2i]=[]
	if ids.size()<2 or not s.map.bounds.has_point(goal) or s.map.blocked(goal): return spots
	var count:=0
	for id in ids:
		if s.units.has(id) and s.units[id].role!="Steward" and s.units[id].job!="Garrison": count+=1
	if count<2: return spots
	spots.append(goal)
	var seen:={goal:true}
	var i:=0
	while i<spots.size() and spots.size()<count:
		var p:=spots[i]
		i+=1
		for d:Vector2i in [Vector2i.UP,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN,Vector2i(-1,-1),Vector2i(1,-1),Vector2i(-1,1),Vector2i.ONE]:
			var q:=p+d
			if seen.has(q) or not s.map.bounds.has_point(q) or not s.map.can_step(p,q): continue
			seen[q]=true
			spots.append(q)
			if spots.size()==count: break
	return spots

# Queue only while sharing a route. Yield to the closest traveller at a
# merge, then break exact ties by stable ID. Never push a unit off its path.
static func pace(u:Dictionary,dest:Vector2,others:Array)->float:
	var distance:float=u.pos.distance_to(dest)
	var factor:=1.
	for v in others:
		if v.id==u.id: continue
		var gap:float=u.pos.distance_squared_to(v.pos)
		if gap>.64: continue
		var ahead:float=v.pos.distance_to(dest)
		if ahead>distance or (ahead==distance and v.id>u.id): continue
		factor=minf(factor,clampf((sqrt(gap)-.46)*3.,.12,1.))
	return factor

static func march(s:RefCounted,ids:Array,goal:Vector2i)->void:
	var n:=0
	var spots:=arrivals(s,ids,goal)
	s.Formation.arrange(s,ids,goal,spots)
	for id in ids:
		if not s.units.has(id) or s.units[id].job=="Garrison": continue
		var u:Dictionary=s.units[id]
		u.erase("defense")
		u.erase("tactic")
		s.targets.erase(id)
		var end:=goal+Vector2i(n%3-1,n/3) if ids.size()>1 else goal
		if not spots.is_empty() and u.role!="Steward": end=spots.pop_front()
		var path:Array=s.order_route(s.cell(u),end)
		if path.is_empty(): path=s.map.route(s.cell(u),goal,2)
		if path.is_empty(): path=s.map.partial(s.cell(u),goal)
		if path.is_empty(): continue
		u.erase("pending")
		u.job="March"
		u.goal=goal
		u.route=path
		u.returning=false
		n+=1

static func nearest(s:RefCounted,enemy:RefCounted,pos:Vector2,radius:float,buildings:bool)->Variant:
	var found:Variant=null
	for id in enemy.units:
		var v:Dictionary=enemy.units[id]
		if v.job=="Garrison" or not s.map.visible.has(enemy.cell(v)): continue
		var d:=pos.distance_to(v.pos)
		if d<=radius:
			radius=d
			found=id
	if found==null and buildings:
		for p in enemy.health:
			if s.map.visible.has(p) and pos.distance_to(p)<=radius:
				radius=pos.distance_to(p)
				found=p
	return found

static func wound(side:RefCounted,u:Dictionary,damage:int)->bool:
	u.hp-=damage
	u.hit=side.ticks
	if u.hp>0: return false
	side.casualties.append([side.ticks,u.pos,u.role,u.left])
	side.losses+=1
	side.units.erase(u.id)
	side.forget_member(u.id)
	side.targets.erase(u.id)
	side.lines.erase(u.id)
	side.refresh()
	return true

static func neutral_hit(side:RefCounted,u:Dictionary,origin:Vector2,damage:int)->void:
	side.impacts.append([side.ticks,origin,u.pos])
	wound(side,u,damage)

static func hit(s:RefCounted,e:RefCounted,from:Vector2,key:Variant,dmg:int,role:String="")->void:
	var to:Vector2
	if key is int:
		var v:Dictionary=e.units[key]
		if v.role=="Ram" and from.distance_to(v.pos)>2.: dmg=maxi(1,dmg/5)
		to=v.pos
		if wound(e,v,dmg): s.kills+=1
	else:
		to=Vector2(key)
		if e.Keystone.braced(e,key): dmg=maxi(1,roundi(dmg*.7))
		if e.Research.HINGES in e.studies.done and e.kind_at(key)=="Gate": dmg=maxi(1,dmg-2)
		e.health[key]=maxi(0,e.health[key]-dmg)
		if e.health[key]==0:
			s.razed+=1
			bring_down(e,key)
		elif key==e.home: e.hall_warning_until=e.ticks+e.HALL_WARNING_TICKS
	s.impacts.append([s.ticks,from,to,role])

static func bring_down(e:RefCounted,key:Vector2i,leave_ruin:=true)->void:
	e.end_mending(key)
	if leave_ruin and not e.bridges.has(key):
		e.fell[key]={"kind":e.kind_at(key),"level":e.restoring.get(key,e.levels.get(key,1)),"tick":e.ticks,"flip":e.gate_flipped(key)}
		if not e.levels.has(key): e.fell[key].site=true
	e.restoring.erase(key)
	e.queues.erase(key)
	e.rallies.erase(key)
	if e.tactics.has("calls"): e.tactics.calls.erase(key)
	if key!=e.home: destroy(e,key)
	else: e.upgrades.erase(key)

static func destroy(e:RefCounted,p:Vector2i)->void:
	if e.garrison.has(p): e.station(p,[])
	if e.kind_at(p)=="Cottage" and e.levels.has(p): e.cap-=4+2*(e.levels[p]-1)
	for table in [e.levels,e.upgrades,e.health,e.structures,e.map.farms,e.map.sites]: table.erase(p)
	e.map.gates.erase(p)
	e.gate_motion.erase(p)
	if not e.bridges.erase(p): e.map.block(p,false)
	e.refresh()

# Reserve melee positions on the accessible rim of a hall. Each participant
# pays for one route when assigned, then follows it until arrival or blockage.
static func closest_defense(s:RefCounted,e:RefCounted,pos:Vector2)->Vector2i:
	var best:=INF
	var target:=Vector2i(-1,-1)
	for p in s.memory:
		if s.memory[p] not in ["Wall","Gate"] or s.memory_owner.get(p)!=e.seat: continue
		var d:=pos.distance_squared_to(p)
		if d<best and s.map.visible.has(p):
			target=p
			best=d
	return target

static func approach(s:RefCounted,u:Dictionary,p:Vector2i)->bool:
	var taken:={}
	for other in s.units.values():
		if other.id==u.id: continue
		if other.job=="Approach": taken[other.goal]=true
		elif other.route.is_empty(): taken[s.cell(other)]=true
	var options:Array[Vector2i]=[]
	for x in range(-2,3):
		for y in range(-2,3):
			if maxi(absi(x),absi(y))!=2: continue
			var q:=p+Vector2i(x,y)
			if not taken.has(q) and not s.map.grid.is_point_solid(q): options.append(q)
	options.sort_custom(func(a:Vector2i,b:Vector2i)->bool:return u.pos.distance_squared_to(a)<u.pos.distance_squared_to(b))
	for q in options:
		var path:Array=s.map.route(s.cell(u),q,0)
		if path.is_empty(): continue
		u.goal=q
		u.job="Approach"
		u.route=path
		return true
	return false

# Keep a single combat clock per actor. In a free-for-all, choose a
# visible enemy before acquiring a target and retain the owner while chasing.
static func closest_side(s:RefCounted,fallback:RefCounted,pos:Vector2,radius:float,buildings:bool)->RefCounted:
	if s.opponents.size()<2: return fallback
	var chosen:=fallback
	for ref in s.opponents:
		var other:RefCounted=ref.get_ref()
		if not other or other.eliminated or other.health[other.home]<=0: continue
		var key:Variant=nearest(s,other,pos,radius,buildings)
		if key==null: continue
		radius=pos.distance_to(other.units[key].pos if key is int else Vector2(key))
		chosen=other
	return chosen

static func target_side(s:RefCounted,fallback:RefCounted,key:Variant)->RefCounted:
	if s.opponents.size()<2: return fallback
	if key is Vector2i: return s.opponent(s.memory_owner.get(key,fallback.seat))
	for ref in s.opponents:
		var other:RefCounted=ref.get_ref()
		if other and other.units.has(key): return other
	return fallback

static func advance(s:RefCounted,primary:RefCounted)->void:
	while s.casualties.size() and s.casualties.front()[0]+16<=s.ticks: s.casualties.pop_front()
	while s.impacts.size() and s.impacts.front()[0]+8<s.ticks: s.impacts.pop_front()
	for p in s.levels:
		if not s.garrison.has(p) or s.ticks%16!=0: continue
		var e:=closest_side(s,primary,Vector2(p),8.,false)
		var intruder:Variant=nearest(s,e,Vector2(p),8.,false)
		if intruder!=null:
			var sentry:Dictionary=s.units[s.garrison[p]]
			sentry.cool=R.ROLES.Archer.delay
			var aim:Vector2=e.units[intruder].pos-Vector2(p)
			sentry.left=aim.x<aim.y
			hit(s,e,Vector2(p),intruder,16+s.levels[p]*3,"Archer")
	for id in s.units:
		if primary.health[primary.home]<=0 and s.opponents.size()==1: return
		var e:RefCounted=primary
		var u:Dictionary=s.units[id]
		if u.has("tactic"):
			u.cool=maxi(0,u.cool-1)
			if s.Tactic.advance(s,u,primary): continue
		if s.targets.has(id): e=target_side(s,primary,s.targets[id])
		if e==null or e.eliminated or e.health[e.home]<=0:
			s.targets.erase(id)
			if u.has("defense"): resume_work(s,u)
			continue
		if not u.has("tactic"): u.cool=maxi(0,u.cool-1)
		var stats:Dictionary=R.ROLES[u.role]
		if u.role=="Explorer": continue
		if u.job in ["Chasing","Approach"] and not s.targets.has(id) and u.route.is_empty(): s.idle(u)
		if u.role=="Steward" and (u.has("defense") or not s.targets.has(id)):
			if not u.has("defense") and (u.id+s.ticks)%5==0:
				e=closest_side(s,primary,u.pos,3.,false)
			self_defense(s,e,u)
			continue
		if not s.targets.has(id):
			if u.job not in ["Idle","March","Hold"] or (id+s.ticks)%5!=0: continue
			var radius:float=stats.reach if u.job=="Hold" else stats.sight
			e=closest_side(s,primary,u.pos,radius,true)
			var enemy:Variant=nearest(s,e,u.pos,radius,true)
			if enemy==null: continue
			s.targets[id]=enemy
		var target:Variant=s.targets[id]
		var pos:Vector2
		var reach:float=stats.reach
		if target is int:
			if not e.units.has(target) or e.units[target].job=="Garrison" or not s.map.visible.has(e.cell(e.units[target])):
				s.targets.erase(id)
				continue
			pos=e.units[target].pos
		else:
			if not s.map.visible.has(target):
				if not s.memory.has(target):
					s.targets.erase(id)
				elif u.route.is_empty() and s.ticks>=u.get("retry",0):
					u.route=s.map.route(s.cell(u),target,2)
					if u.route.is_empty(): u.route=s.map.partial(s.cell(u),target)
					if u.route.is_empty():
						u.retry=s.ticks+30
						s.targets.erase(id)
					u.job="Chasing"
				continue
			if not e.health.has(target):
				s.targets.erase(id)
				continue
			pos=Vector2(target)
			if target==e.home:
				reach+=1.4
				if stats.reach<2.:
					if u.job=="Approach" and not u.route.is_empty(): continue
					if u.pos.distance_to(pos)>reach:
						if approach(s,u,target): continue
						var breach:=closest_defense(s,e,u.pos)
						if breach.x>=0:
							s.targets[id]=breach
							u.route=[]
							continue
		if target is int and reach<2. and u.pos.distance_to(pos)<=reach and not clear_line(s.map,s.cell(u),e.cell(e.units[target])):
			s.targets.erase(id)
			continue
		if u.pos.distance_to(pos)>reach:
			if u.job=="Hold":
				s.targets.erase(id)
				continue
			if u.route.is_empty() or (target is int and (s.ticks+id)%20==0):
				var path:Array=s.map.route(s.cell(u),Vector2i(pos.round()),2 if target is Vector2i and target==e.home else 1)
				if path.is_empty():
					s.targets.erase(id)
					continue
				if u.pos==Vector2(path[0]): path.pop_front()
				u.route=path
				u.job="Chasing"
			continue
		u.route=[]
		if u.job!="Hold": u.job="Idle"
		u.left=pos.x-u.pos.x<pos.y-u.pos.y
		if u.cool: continue
		var damage:float=stats.damage
		if u.role in ["Archer","Thornbow"]: damage*=s.realm().bow
		if u.role in ["Rider","Windrider"]: damage*=s.realm().strike
		if target is Vector2i:
			if u.role=="Ram":
				damage*=20.
				if s.Research.SIEGE in s.studies.done: damage+=20.
			elif u.role in ["Archer","Thornbow"]: damage*=.32
			elif target==e.home: damage*=.60
		else:
			var role:String=e.units[target].role
			if u.role in ["Rider","Windrider"]:
				sweep(s,e,u.pos,pos,target,roundi(damage*.5))
				if role in ["Archer","Thornbow"]: damage*=1.4
			elif u.role=="Guard" and role in ["Rider","Windrider"]: damage*=2.
			elif u.role in ["Archer","Thornbow"]:
				if role=="Guard": damage*=1.5
				if u.pos.distance_to(pos)<2.: damage*=.75
				if s.Research.FLETCHING in s.studies.done: damage+=3.
			if u.role=="Guard" and s.Research.BLADES in s.studies.done: damage+=2.
		u.cool=stats.delay
		hit(s,e,u.pos,target,roundi(damage),u.role)

# One frontal 120-degree arc. Shields stop collateral damage. Resolve
# the two closest eligible units in stable order, without a second proc.
static func sweep(s:RefCounted,e:RefCounted,origin:Vector2,aim:Vector2,primary:int,damage:int)->void:
	var forward:=origin.direction_to(aim)
	if forward==Vector2.ZERO: return
	var first:=-1
	var second:=-1
	var near:=INF
	var far:=INF
	for id in e.units:
		if id==primary: continue
		var v:Dictionary=e.units[id]
		if v.job=="Garrison" or v.role in ["Guard","Ram"]: continue
		var offset:Vector2=v.pos-origin
		var dist:=offset.length_squared()
		if dist>3.24 or dist>=far or offset.normalized().dot(forward)<.5: continue
		if not s.map.visible.has(e.cell(v)) or not clear_line(s.map,Vector2i(origin.round()),e.cell(v)): continue
		if dist<near:
			second=first
			far=near
			first=id
			near=dist
		else:
			second=id
			far=dist
	for id in [first,second]:
		if id!=-1: hit(s,e,origin,id,damage)

const Strategy=preload("res://sim/strategy.gd")
static func think(s:RefCounted,e:RefCounted)->void:
	Strategy.update(s,e)

# Supercover the short path, including both cells at a diagonal corner.
# Even a friendly gate counts as the boundary of a steward's defensive area.
static func clear_line(m:RefCounted,a:Vector2i,b:Vector2i)->bool:
	if m.grid.is_point_solid(a): return false
	var d:Vector2i=(b-a).abs()
	var step:Vector2i=(b-a).sign()
	var x:=0
	var y:=0
	while x<d.x or y<d.y:
		var delta:=(2*x+1)*d.y-(2*y+1)*d.x
		if delta==0 and (m.grid.is_point_solid(a+Vector2i(step.x,0)) or m.grid.is_point_solid(a+Vector2i(0,step.y))): return false
		if delta<=0:
			a.x+=step.x
			x+=1
		if delta>=0:
			a.y+=step.y
			y+=1
		if m.grid.is_point_solid(a): return false
	return true

static func resume_work(s:RefCounted,u:Dictionary)->void:
	var task:Dictionary=u.defense
	s.targets.erase(u.id)
	u.erase("defense")
	u.job=task.job
	u.goal=task.goal
	u.returning=task.returning
	if u.job=="Hold": u.route=[]
	else: s.plan(u)

static func self_defense(s:RefCounted,e:RefCounted,u:Dictionary)->void:
	if not u.has("defense"):
		if (u.id+s.ticks)%5 or u.job not in ["Idle","Hold","Gather","Build","Deliver"]: return
		var distance:float=R.ROLES.Steward.reach if u.job=="Hold" else 3.0
		var best:=-1
		for v in e.units.values():
			var d:float=u.pos.distance_to(v.pos)
			if d>distance or v.job=="Garrison" or not s.map.visible.has(e.cell(v)): continue
			if not clear_line(s.map,s.cell(u),e.cell(v)): continue
			distance=d
			best=v.id
		if best<0: return
		u.defense={"job":u.job,"goal":u.goal,"returning":u.returning,"anchor":u.pos}
		u.job="Defending"
		u.returning=false
		u.route=[]
		s.targets[u.id]=best
	var id:int=s.targets.get(u.id,-1)
	var enemy:Dictionary=e.units.get(id,{})
	if enemy.is_empty() or enemy.job=="Garrison" or not s.map.visible.has(e.cell(enemy)) or u.defense.anchor.distance_to(enemy.pos)>3.25 or not clear_line(s.map,s.cell(u),e.cell(enemy)):
		resume_work(s,u)
		return
	if u.pos.distance_to(enemy.pos)>R.ROLES.Steward.reach:
		if u.defense.job=="Hold":
			resume_work(s,u)
			return
		if u.route.is_empty() or u.goal!=e.cell(enemy):
			u.goal=e.cell(enemy)
			# Use the closed grid and never take a detour through a gate.
			var path:Array=s.map.grid.get_id_path(s.cell(u),u.goal)
			if path.is_empty() or path.size()>5:
				resume_work(s,u)
				return
			if u.pos==Vector2(path[0]): path.pop_front()
			u.route=path
		return
	u.route=[]
	u.left=enemy.pos.x-u.pos.x<enemy.pos.y-u.pos.y
	if not u.cool:
		u.cool=R.ROLES.Steward.delay
		hit(s,e,u.pos,id,R.ROLES.Steward.damage)
