extends RefCounted
const R=preload("res://sim/roster.gd")
const KEEP:=Vector2i(49,49)
const FORD:=Vector2i(43,33)

static func prepare(a:RefCounted,b:RefCounted,first:int,second:int)->void:
	b.home=KEEP
	b.units.clear()
	b.next_id=1
	b.map.explored.clear()
	b.vision_nodes.clear()
	b.levels={KEEP:1}
	b.conquest=true
	a.faction=first
	b.faction=second
	a.side_color=Color(a.realm().color)
	b.side_color=Color("ff5147")
	for side in [a,b]:
		side.bank=[70,0,0,0]
		side.health={side.home:side.hall_hp()}
	var m:RefCounted=a.map
	# Reserve a large second clearing connected to both southern crossings.
	for x in range(42,58):
		for y in range(42,57):
			var p:=Vector2i(x,y)
			m.nodes.erase(p)
			m.grid.set_point_solid(p,abs(x-49)<=1 and abs(y-49)<=1)
	for x in [44,45]:
		for y in range(48,52): m.add_node(Vector2i(x,y),0,32+y%8)
	m.add_node(Vector2i(52,45),1,4)
	m.add_node(Vector2i(53,45),2,5)
	b.map.nodes=m.nodes
	b.map.grid=m.grid
	for offset in [Vector2i(-1,2),Vector2i(1,2),Vector2i(2,0),Vector2i(2,-2)]:
		b.spawn(KEEP+offset)
	for side in [a,b]:
		side.cap=5
		side.spawn(side.home+Vector2i(-2,0),"Explorer")
		side.refresh()

static func observe(s:RefCounted,other:RefCounted)->void:
	for p in s.memory.keys():
		if s.map.visible.has(p) and not other.health.has(p): s.memory.erase(p)
	for p in other.health:
		if s.map.visible.has(p):
			s.memory[p]=other.kind_at(p)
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
	for id in ids:
		if not s.units.has(id) or s.units[id].job=="Garrison": continue
		if s.units[id].role=="Explorer": continue
		s.units[id].erase("defense")
		s.idle(s.units[id])
		s.targets[id]=key

static func march(s:RefCounted,ids:Array,goal:Vector2i)->void:
	var n:=0
	for id in ids:
		if not s.units.has(id) or s.units[id].job=="Garrison": continue
		var u:Dictionary=s.units[id]
		u.erase("defense")
		s.targets.erase(id)
		var end:=goal+Vector2i(n%3-1,n/3) if ids.size()>1 else goal
		var path:Array=s.map.route(s.cell(u),end,0)
		if path.is_empty(): path=s.map.route(s.cell(u),goal,2)
		if path.is_empty(): continue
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

static func hit(s:RefCounted,e:RefCounted,from:Vector2,key:Variant,dmg:int)->void:
	var to:Vector2
	if key is int:
		var v:Dictionary=e.units[key]
		if v.role=="Ram" and from.distance_to(v.pos)>2.: dmg=maxi(1,dmg/5)
		to=v.pos
		v.hp-=dmg
		v.hit=e.ticks
		if v.hp<=0:
			s.kills+=1
			e.losses+=1
			e.units.erase(key)
			e.targets.erase(key)
			e.lines.erase(key)
			e.refresh()
	else:
		to=Vector2(key)
		e.health[key]=maxi(0,e.health[key]-dmg)
		if e.health[key]==0:
			s.razed+=1
			e.fell[key]={"kind":e.kind_at(key),"level":e.restoring.get(key,e.levels.get(key,1)),"tick":e.ticks,"flip":e.gate_flipped(key)}
			e.restoring.erase(key)
			e.queues.erase(key)
			e.rallies.erase(key)
			if e.tactics.has("calls"): e.tactics.calls.erase(key)
			if key!=e.home: destroy(e,key)
			else: e.upgrades.erase(key)
		elif key==e.home and e.ticks%3==0: e.event="Your hall is under attack!"
	s.impacts.append([s.ticks,from,to])

static func destroy(e:RefCounted,p:Vector2i)->void:
	if e.garrison.has(p): e.station(p,[])
	if e.kind_at(p)=="Cottage" and e.levels.has(p): e.cap-=4+2*(e.levels[p]-1)
	for table in [e.levels,e.upgrades,e.health,e.structures,e.map.farms,e.map.sites]: table.erase(p)
	e.map.gates.erase(p)
	e.gate_motion.erase(p)
	e.map.grid.set_point_solid(p,false)
	e.refresh()

# Reserve melee positions on the accessible rim of a hall. Each participant
# pays for one route when assigned, then follows it until arrival or blockage.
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

static func advance(s:RefCounted,e:RefCounted)->void:
	while s.impacts.size() and s.impacts.front()[0]+8<s.ticks: s.impacts.pop_front()
	for p in s.levels:
		if not s.garrison.has(p) or s.ticks%16!=0: continue
		var intruder:Variant=nearest(s,e,Vector2(p),8.,false)
		if intruder!=null:
			var sentry:Dictionary=s.units[s.garrison[p]]
			sentry.cool=R.ROLES.Archer.delay
			var aim:Vector2=e.units[intruder].pos-Vector2(p)
			sentry.left=aim.x<aim.y
			hit(s,e,Vector2(p),intruder,16+s.levels[p]*3)
	for id in s.units:
		if e.health[e.home]<=0: return
		var u:Dictionary=s.units[id]
		u.cool=maxi(0,u.cool-1)
		var stats:Dictionary=R.ROLES[u.role]
		if u.role=="Explorer": continue
		if u.role=="Steward" and (u.has("defense") or not s.targets.has(id)):
			self_defense(s,e,u)
			continue
		if not s.targets.has(id):
			if u.job not in ["Idle","March","Hold"] or (id+s.ticks)%5!=0: continue
			var radius:float=stats.reach if u.job=="Hold" else stats.sight
			var enemy:Variant=nearest(s,e,u.pos,radius,u.role!="Steward")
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
				elif u.route.is_empty():
					u.route=s.map.route(s.cell(u),target,2)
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
					if u.pos.distance_to(pos)>reach and approach(s,u,target): continue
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
		if u.role=="Archer": damage*=s.realm().bow
		if u.role=="Rider": damage*=s.realm().strike
		if target is Vector2i:
			if u.role=="Ram": damage*=20.
			elif u.role=="Archer": damage*=.32
			elif target==e.home: damage*=.60
		else:
			var role:String=e.units[target].role
			if u.role=="Rider":
				sweep(s,e,u.pos,pos,target,roundi(damage*.5))
				if role=="Archer": damage*=1.4
			elif u.role=="Guard" and role=="Rider": damage*=2.
			elif u.role=="Archer":
				if role=="Guard": damage*=1.5
				if u.pos.distance_to(pos)<2.: damage*=.75
		u.cool=stats.delay
		hit(s,e,u.pos,target,roundi(damage))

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

static func think(s:RefCounted,e:RefCounted)->void:
	if s.ticks%25: return
	var workers:Array=s.workers()
	var count:={}
	for p in s.structures: count[s.kind_at(p)]=count.get(s.kind_at(p),0)+1
	var needed:=""
	if not count.has("Farm"): needed="Farm"
	elif s.cap<=s.units.size()+s.queued+1 and not s.structures.keys().any(func(p:Vector2i)->bool:return s.kind_at(p)=="Cottage" and not s.levels.has(p)): needed="Cottage"
	elif not count.has("Barracks"): needed="Barracks"
	elif count.Farm<2: needed="Farm"
	elif not count.has("Watchtower") and s.bank[1]>=R.BUILDINGS.Watchtower.stone: needed="Watchtower"
	elif not count.has("Range"): needed="Range"
	elif s.ticks>=[13200,10800,8400,6000,4800][s.tactics.get("difficulty",2)] and s.tactics.has("keep") and s.levels[s.home]>1 and s.bank[1]>=R.BUILDINGS.Forge.stone and not count.has("Forge"): needed="Forge"
	elif not count.has("Stable") and s.faction==2 and s.levels[s.home]>1: needed="Stable"
	var builder:int=-1
	if needed!="" and s.bank[0]>=R.BUILDINGS[needed].timber:
		for id in workers:
			if s.units[id].job=="Idle" or (builder<0 and s.units[id].job=="Gather"): builder=id
		if builder>=0:
			for offset in [Vector2i(-1,-3),Vector2i(2,-3),Vector2i(4,0),Vector2i(4,3),Vector2i(1,3),Vector2i(-3,-2),Vector2i(6,1),Vector2i(6,-2),Vector2i(-3,3),Vector2i(4,-4),Vector2i(0,5),Vector2i(5,-4),Vector2i(-4,-3),Vector2i(0,6)]:
				var p:Vector2i=s.home+offset
				if s.valid(p) and s.build([builder],p,needed)=="Foundation placed": break
	for id in workers:
		var u:Dictionary=s.units[id]
		if u.job!="Idle": continue
		var want:=0
		if id==2 and s.bank[1]<70: want=1
		if id==3 and s.bank[2]<40: want=2
		var best:=9999.
		var source:=Vector2i(-1,-1)
		for p in s.map.visible:
			if not s.map.nodes.has(p): continue
			var distance:float=s.home.distance_to(p)+(0 if s.map.nodes[p].kind==want else 30)
			if distance<best:
				best=distance
				source=p
		if source.x>=0: s.order([id],"Gather",source)
	# Independent cooldowns let a replacement steward train during a raid.
	if not s.tactics.has("calls"): s.tactics.calls={}
	var delay:int=[460,320,210,150,100][s.tactics.get("difficulty",2)]
	for type in ["Steward","Ram","Rider","Archer","Guard"]:
		if type=="Steward" and workers.size()>=4: continue
		for p in s.levels:
			if s.units.size()+s.queued>=s.cap: break
			if s.kind_at(p)!=R.ROLES[type].from or s.queues.has(p): continue
			if s.ticks<s.tactics.calls.get(p,0): continue
			if type=="Archer" and needed!="" and s.bank[0]<R.BUILDINGS[needed].timber+R.ROLES.Archer.cost[0]: continue
			s.train(type,p)
			if s.queues.has(p): s.tactics.calls[p]=s.ticks+delay
	if s.ticks>2600 and s.levels[s.home]<2: s.upgrade(s.home)
	if s.ticks>1700 and not count.has("Wall") and s.bank[0]>=7*R.BUILDINGS.Wall.timber and workers.size():
		s.fortify([workers[0]],s.wall_cells(s.home+Vector2i(-3,-5),s.home+Vector2i(3,-5)))
	for point in s.levels:
		if s.kind_at(point)=="Watchtower" and not s.garrison.has(point):
			for id in s.troops(false):
				if s.units[id].role=="Archer":
					if s.units[id].job!="Station": s.station(point,[id])
					break
	var army:Array=s.troops(false)
	var threat:Variant=nearest(s,e,s.home,8,false)
	if threat!=null:
		attack(s,e,army,threat)
		return
	for id in s.troops():
		if s.units[id].role=="Explorer" and s.units[id].job=="Idle" and not s.tactics.has("keep"):
			var waypoint:Vector2i=Vector2i(43,30) if s.home==KEEP else Vector2i(43,39)
			if s.map.explored.has(waypoint): waypoint=Vector2i(20,18) if s.home==KEEP else Vector2i(47,47)
			s.order([id],"Move",waypoint)
	if army.size()>=4 and s.ticks>=[9600,7500,5400,4200,3300][s.tactics.get("difficulty",2)]:
		s.tactics.offensive=true
	if s.tactics.get("offensive",false):
		for id in army:
			if s.units[id].job=="Idle" and not s.targets.has(id):
				var goal:Vector2i=s.tactics.get("keep",Vector2i(43,30) if s.home==KEEP else Vector2i(43,39))
				if (s.units[id].role=="Ram" or s.map.visible.has(goal)) and s.memory.has(goal): attack(s,e,[id],goal)
				else: march(s,[id],goal)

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
			var path:Array=s.map.find_route(s.cell(u),u.goal,0)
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
