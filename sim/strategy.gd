extends RefCounted
const Frontiers=preload("res://sim/frontiers.gd")
const R=preload("res://sim/roster.gd")
const PAD=[Vector2i(-1,-3),Vector2i(2,-3),Vector2i(4,0),Vector2i(4,3),Vector2i(1,3),Vector2i(-3,-2),Vector2i(3,1),Vector2i(-3,3),Vector2i(4,-4),Vector2i(0,5),Vector2i(5,-4),Vector2i(-4,-3),Vector2i(-2,5),Vector2i(5,5),Vector2i(-4,5)]
const NONE:=Vector2i(-1,-1)

static func initialize(s:RefCounted)->void:
	var t:Dictionary=s.tactics
	var rng:=RandomNumberGenerator.new()
	rng.seed=s.map.seed_value*379+s.faction*51+s.seat*7
	t.plan=rng.randi_range(0,2) # pressure, bastion or siege
	t.wait=rng.randi_range(210,1300)
	t.offset=rng.randi_range(-375,570)
	t.next_wave=0
	t.waves=0
	t.squads={}
	t.scout_index=0
	t.calls=t.get("calls",{})
	t.route=[]
	var n:int=s.map.extent
	var center:=Vector2i(n/2,n/2)
	# Sample approaches to the public starting regions. A Hall only becomes
	# a target through observation. Alternate banks and flanks by seed.
	var regions:Array=s.map.seats.duplicate()
	regions.erase(s.home)
	if rng.randi()%2: regions.reverse()
	if t.plan!=0:
		t.route.append(center+Vector2i(rng.randi_range(-10,10),rng.randi_range(-10,10)))
	for seat in regions:
		var lateral:=Vector2i(7,0) if rng.randi()%2 else Vector2i(0,7)
		var flank:Vector2i=lateral*(1 if rng.randi()%2 else -1)
		t.route.append(seat+flank)
		if s.crown:
			# Try the opposite flank and the nearest reachable point of
			# the public start region if both lookouts are inaccessible.
			t.route.append(seat-flank)
			t.route.append(seat)
		else: t.route.append(seat-lateral)
	t.front=Vector2i(1 if s.home.x<n/2 else -1,1 if s.home.y<n/2 else -1)
	t.perimeter=[]
	# Interrupted stretches can be picked up one gap at a time. Preserve
	# one working gate on each approach before closing the flanks.
	for n_side in [0,1,2,3]:
		var across:=Vector2i.RIGHT if n_side%2==0 else Vector2i.DOWN
		var outward:=Vector2i(0,t.front.y) if n_side%2==0 else Vector2i(t.front.x,0)
		if n_side>=2: outward=-outward
		var middle:Vector2i=s.home+outward*6
		t.perimeter.append([middle,across])

static func scout(s:RefCounted)->void:
	var t:Dictionary=s.tactics
	if s.ticks<t.wait: return
	for id in s.units:
		var u:Dictionary=s.units[id]
		if u.role!="Explorer": continue
		if t.has("keep") and (s.opponents.size()==1 or t.scout_index>=t.route.size()):
			if not u.get("withdrawn",false):
				s.order([id],"Move",s.home+Vector2i(-2,0))
				u.withdrawn=true
			return
		if not u.route.is_empty(): return
		u.withdrawn=false
		var target:Vector2i=t.route[t.scout_index%t.route.size()]
		t.scout_index+=1
		if not s.crown: target=Frontiers.lookout(s,s.cell(u),target)
		# Try a walkable lookout even when a grove occupies the waypoint.
		var path:Array=s.map.route(s.cell(u),target,1 if s.crown else 3)
		if s.crown and path.is_empty(): path=s.map.partial(s.cell(u),target)
		if path.is_empty():
			t.missed=target
		else:
			t.erase("missed")
			s.order([id],"Move",path.back())
		return
	if not t.has("keep") and s.ticks>=t.get("replace",0) and not s.queues.has(s.home) and s.bank[3]>=45:
		s.train("Explorer")
		t.replace=s.ticks+1000

static func builder(s:RefCounted,workers:Array)->int:
	var choice:=-1
	for id in workers:
		var u:Dictionary=s.units[id]
		if u.job=="Idle": return id
		if u.job=="Gather" and not u.returning and u.kind==0: choice=id
	return choice

static func fortify(s:RefCounted,workers:Array)->void:
	var t:Dictionary=s.tactics
	if s.ticks<1450 or s.bank[0]<21: return
	var hand:=builder(s,workers)
	if hand<0: return
	var limit:=2 if s.ticks<6200 and t.plan!=1 else 4
	for i in limit:
		var middle:Vector2i=t.perimeter[i][0]
		var axis:Vector2i=t.perimeter[i][1]
		if not s.structures.has(middle) and s.valid(middle,"Gate"):
			if s.build([hand],middle,"Gate")=="Foundation placed": return
			if s.bank[0]<28: return
		var line:=[]
		for k in range(-6,7):
			var q:Vector2i=middle+axis*k
			if k==0 or not s.valid(q,"Wall"):
				if not line.is_empty(): break
				continue
			line.append(q)
			if line.size()>=mini(6,s.bank[0]/R.BUILDINGS.Wall.timber): break
		if line.size() and s.fortify([hand],line)=="Wall started": return

static func economy(s:RefCounted,difficulty:int)->void:
	var t:Dictionary=s.tactics
	var workers:Array=s.workers()
	var count:={}
	var assigned:={}
	for id in workers:
		var u:Dictionary=s.units[id]
		if u.job=="Build": assigned[u.goal]=true
		if s.lines.has(id):
			for point in s.lines[id]: assigned[point]=true
	var unfinished:=NONE
	for p in s.structures:
		var kind:String=s.structures[p]
		count[kind]=count.get(kind,0)+1
		if not s.levels.has(p) and not assigned.has(p): unfinished=p
	var siege:bool=s.ticks>=[11900,9000,7000,5300,4250][difficulty]+t.offset and (t.has("keep") or not s.crown.is_empty())
	var rival_holds:bool=s.crown and s.crown.owner>=0 and s.crown.owner!=s.seat
	var crown_war:bool=s.crown and (s.crown.hp>0 or rival_holds)
	# Ring-fence stone for a Forge before the second watchtower can
	# spend the last of a starting seam. Both buildings still cost 25.
	if crown_war and s.levels[s.home]>1: siege=true
	var needed:=""
	if not count.has("Farm"): needed="Farm"
	elif t.get("need_ram",false) and s.levels[s.home]>=2 and s.bank[1]>=25 and not count.has("Forge"): needed="Forge"
	elif s.crown and siege and s.levels[s.home]>1 and s.bank[1]>=25 and not count.has("Forge"): needed="Forge"
	elif s.cap<=s.units.size()+s.queued+(4 if crown_war and s.cap<17 else 1) and not s.structures.keys().any(func(p:Vector2i)->bool:return s.kind_at(p)=="Cottage" and not s.levels.has(p)): needed="Cottage"
	elif not count.has("Barracks"): needed="Barracks"
	elif count.Farm<2: needed="Farm"
	elif crown_war and count.Farm<3 and s.ticks>2400: needed="Farm"
	elif not count.has("Watchtower") and s.bank[1]>=25: needed="Watchtower"
	elif not count.has("Range"): needed="Range"
	elif siege and s.levels[s.home]>1 and s.bank[1]>=25 and not count.has("Forge"): needed="Forge"
	elif s.faction==2 and s.levels[s.home]>1 and not count.has("Stable") and s.bank[1]>=10: needed="Stable"
	elif count.Farm<3 and s.ticks>3450: needed="Farm"
	elif count.get("Watchtower",0)<2 and s.bank[1]>=25 and s.levels[s.home]>1 and count.get("Wall",0)>=8: needed="Watchtower"
	elif s.unlocked("Stone Quarry") and not count.has("Stone Quarry"): needed="Stone Quarry"
	elif s.unlocked("Gold Mine") and not count.has("Gold Mine") and s.bank[1]>=R.BUILDINGS["Gold Mine"].stone: needed="Gold Mine"
	elif s.unlocked("Sawmill") and not count.has("Sawmill") and s.bank[1]>=R.BUILDINGS.Sawmill.stone: needed="Sawmill"
	var hand:=builder(s,workers)
	if hand>=0 and s.bank[0]>=5 and not workers.any(func(id:int)->bool: return s.units[id].job=="Mend"):
		for site in s.levels:
			if s.mend_cost(site)==0: continue
			s.mend(site)
			if s.mend_crew(site)>0:
				hand=builder(s,workers)
				break
	if unfinished!=NONE and hand>=0 and assigned.size()<2:
		s.order([hand],"Build",unfinished)
	elif needed!="" and hand>=0 and s.bank[0]>=R.BUILDINGS[needed].timber:
		var places:=PAD.duplicate()
		# A crowded settlement may have used every preferred pad.
		if needed=="Forge" and t.get("need_ram",false):
			for x in range(-5,6):
				for y in range(-5,6):
					if maxi(absi(x),absi(y))>=3: places.append(Vector2i(x,y))
		for offset in places:
			var p:Vector2i=s.home+offset
			if s.valid(p,needed) and s.build([hand],p,needed)=="Foundation placed": break
	elif needed=="" and assigned.is_empty() and s.ticks%100==0:
		fortify(s,workers)
	# Save for later Halls once the opening army is established.
	var expand:bool=s.ticks>7200 and s.levels[s.home] in [2,3]
	var price:Array=s.price(s.home)
	var stone_target:int=price[1]+25 if expand else 75
	var gold_target:int=price[2]+40 if expand else 60
	for index in workers.size():
		var id:int=workers[index]
		var u:Dictionary=s.units[id]
		if u.job!="Idle": continue
		var want:=0
		if index==1 and s.bank[1]<stone_target: want=1
		if index==2 and s.bank[2]<gold_target: want=2
		var best:=INF
		var source:=NONE
		for p in s.map.visible:
			if not s.map.nodes.has(p): continue
			var distance:float=s.home.distance_to(p)+(0 if s.map.nodes[p].kind==want else 27)
			if distance<best:
				best=distance
				source=p
		if source!=NONE: s.order([id],"Gather",source)
	if s.ticks>2400 and s.levels[s.home]<2: s.upgrade(s.home)
	elif expand and needed=="" and s.bank[0]>=price[0]+60 and s.bank[1]>=stone_target and s.bank[2]>=gold_target:
		s.upgrade(s.home)
	var delay:int=[460,320,210,150,100][difficulty]
	var rams:=0
	var archers:=0
	for u in s.units.values():
		if u.role=="Ram": rams+=1
		if u.role=="Archer": archers+=1
	s.Keystone.recruit(s)
	if s.thornbows() and s.bank[0]>=35 and s.bank[3]>=35:
		if not s.units.values().any(func(u:Dictionary)->bool: return u.role=="Thornbow") and not s.queues.values().any(func(q:Dictionary)->bool: return "Thornbow" in q.roles):
			for at in s.levels:
				if s.kind_at(at)=="Range" and not s.queues.has(at):
					s.train("Thornbow",at)
					break
	var order:=["Steward","Ram","Rider","Archer","Guard"]
	if archers>s.garrison.size()+2 and s.faction!=1: order=["Steward","Ram","Guard","Rider","Archer"]
	if s.faction==2 and s.levels[s.home]>=2 and not s.units.values().any(func(u:Dictionary)->bool: return u.role=="Windrider"):
		order.insert(order.find("Rider"),"Windrider")
	for type in order:
		if s.crown and s.crown.hp and type not in ["Steward","Ram"]:
			if s.troops(false).size()-rams>=8 or (s.cap-s.units.size()-s.queued<=3-rams and s.cap>=13): continue
		if crown_war and type in ["Windrider","Rider","Guard"] and s.bank[2]<(25 if s.levels[s.home]==1 else 0)+maxi(0,3-rams)*20+R.ROLES[type].cost[2]: continue
		if type=="Steward" and workers.size()>=(5 if t.waves>0 else 4): continue
		if type=="Ram" and rams>=(3 if crown_war else 4 if t.waves>=3 else 2): continue
		# Bank gold for siege after several failed sorties. Late raids
		# without a breach waste the last deposits on individual riders.
		if t.waves>=3 and count.has("Forge") and rams<3 and type in ["Windrider","Rider","Guard"] and s.bank[2]<(3-rams)*20: continue
		if type in ["Windrider","Rider"] and archers==0: continue
		if type=="Guard" and s.levels[s.home]==1 and s.bank[2]<30: continue
		for p in s.levels:
			if s.units.size()+s.queued>=s.cap: break
			if s.kind_at(p)!=R.ROLES[type].from or s.queues.has(p): continue
			if s.ticks<t.calls.get(p,0): continue
			if type=="Archer" and needed!="" and s.bank[0]<R.BUILDINGS[needed].timber+15: continue
			s.train(type,p)
			if s.queues.has(p): t.calls[p]=s.ticks+delay
	if s.ticks>=3000: s.Research.consider(s)
	for point in s.levels:
		if s.kind_at(point)!="Watchtower" or s.garrison.has(point): continue
		for id in s.troops(false):
			if s.units[id].role=="Archer" and s.units[id].job=="Idle" and not t.squads.has(id):
				s.station(point,[id])
				break

static func campaign(s:RefCounted,e:RefCounted,difficulty:int)->void:
	var t:Dictionary=s.tactics
	Frontiers.regroup(s)
	var raid:bool=s.crown and t.has("royal_target")
	var troops:Array=s.troops(false)
	var ready:=[]
	var rams:=[]
	var threat_side:RefCounted=s.War.closest_side(s,e,s.home,10.,false)
	var threat:Variant=s.War.nearest(s,threat_side,s.home,10.,false)
	if s.crown and threat is int and threat_side.units[threat].role=="Explorer": threat=null
	for id in t.squads.keys():
		if not s.units.has(id) or not s.memory.has(t.squads[id]): t.squads.erase(id)
	for id in troops:
		var u:Dictionary=s.units[id]
		if u.job in ["Station","Assault","Return"]: continue
		if u.role=="Warden" and s.Keystone.defend(s,u): continue
		if threat!=null and u.role!="Ram" and u.pos.distance_to(s.home)<12:
			t.squads.erase(id)
			if not is_same(s.targets.get(id),threat): s.War.attack(s,threat_side,[id],threat)
			continue
		if t.squads.has(id):
			var goal:Vector2i=t.squads[id]
			var foe:RefCounted=s.opponent(s.memory_owner.get(goal,e.seat))
			if not foe or foe.eliminated: continue
			if u.role=="Ram":
				var target:=goal
				var best:=8.
				for p in s.memory:
					if s.memory[p] not in ["Gate","Wall","Watchtower"] or not s.map.visible.has(p) or s.memory_owner.get(p)!=foe.seat: continue
					var distance:float=u.pos.distance_to(p)
					if distance<best and u.pos.distance_to(goal)>4.:
						best=distance
						target=p
				# Veterans push through the first breach. Recheck only when the
				# terrain changes or when first reaching the perimeter.
				if (raid or t.waves>=3) and target!=goal and u.pos.distance_to(goal)<11.:
					if u.get("breach_revision",-1)!=s.map.changes[0] or u.get("breach_goal")!=goal:
						u.breach_revision=s.map.changes[0]
						u.breach_goal=goal
						var path:Array=s.map.route(s.cell(u),goal,2)
						u.breach_open=not path.is_empty() and path.size()<=14
					if u.breach_open: target=goal
				if not is_same(s.targets.get(id),target): s.War.attack(s,foe,[id],target)
			elif u.route.is_empty() and not s.targets.has(id):
				if s.map.visible.has(goal): s.War.attack(s,foe,[id],goal)
				else: s.War.march(s,[id],goal)
		elif u.job=="Idle" and not s.targets.has(id):
			if u.role=="Ram": rams.append(id)
			else: ready.append(id)
	if raid:
		counterattack(s,ready,rams,difficulty,threat!=null)
		return
	if threat!=null or s.ticks<t.next_wave: return
	var launch:int=[9600,7500,5400,4200,3300][difficulty]+t.offset+(t.plan-1)*300
	if s.crown:
		launch=[5200,3800,3300,2900,2600][difficulty]+t.offset+(t.plan-1)*300
		# Keep siege equipment and an escort at home for the Bastion.
		if ready.size()<5 or t.waves>=(2 if t.plan==0 else 1): return
		rams.clear()
	if s.ticks<launch: return
	var goal:=Frontiers.objective(s,not rams.is_empty())
	if goal==NONE: return
	var reserve:=2 if t.plan==1 or s.faction==0 else 1
	var minimum:=3 if rams.size() else (4 if t.plan!=1 else 5)
	if s.crown:
		reserve=1
		minimum=4
	# After repeated sorties, save up for a decisive push. A realm short
	# of housing or gold can still raid once the regrouping window expires.
	if t.waves>=3 and s.ticks<t.next_wave+1800:
		if ready.size()+rams.size()<reserve+10: return
		if s.bank[2]>=20 and rams.size()<3 and s.structures.values().has("Forge"): return
	if ready.size()<reserve+minimum: return
	ready.resize(mini(5,ready.size()-reserve) if s.crown else ready.size()-reserve)
	var party:=ready+rams
	if not s.crown:
		if t.has("last_goal") and goal!=t.last_goal: t.switches=t.get("switches",0)+1
		t.last_goal=goal
		t.sortie=party.duplicate()
		if rams.size(): t.erase("need_ram")
	for id in party:
		t.squads[id]=goal
		s.units[id].escort=rams.size()>0
	s.War.march(s,party,goal)
	t.waves+=1
	t.offensive=true
	t.next_wave=s.ticks+1050+posmod(t.offset+t.waves*311,750)

# Count only uncommitted recruits. Muster near the exit before sending
# everyone at the slowest unit's pace. An active wave never counts twice.
static func counterattack(s:RefCounted,ready:Array,rams:Array,difficulty:int,threat:bool)->void:
	var t:Dictionary=s.tactics
	var goal:Vector2i=s.crown.pos
	if t.has("muster"):
		var party:=[]
		var together:=0
		var siege:=false
		for id in t.muster.ids:
			if not s.units.has(id): continue
			var u:Dictionary=s.units[id]
			if u.job in ["Station","Garrison"]: continue
			party.append(id)
			if u.pos.distance_to(t.muster.at)<4: together+=1
			if u.role=="Ram": siege=true
		if together<party.size() and s.ticks<t.muster.deadline: return
		t.erase("muster")
		if party.size()<4 or threat: return
		for id in party:
			t.squads[id]=goal
			s.units[id].escort=siege
		s.War.march(s,party,goal)
		t.waves+=1
		t.next_wave=s.ticks+[1100,940,800,700,600][difficulty]
		return
	if threat or s.ticks<t.next_wave: return
	var group:=[]
	var engines:=0
	for id in ready+rams:
		if s.units[id].pos.distance_to(s.home)>11:
			s.War.march(s,[id],s.home)
			continue
		if s.units[id].role=="Ram": engines+=1
		group.append(id)
	var urgent:bool=s.crown.held>=4800
	# A damaged economy can still field a smaller complete group.
	var delayed:bool=s.ticks>=t.next_wave+1200
	var target:int=4 if urgent else 6 if delayed else [6,7,8,9,10][difficulty]
	if group.size()<target or group.size()-engines<3: return
	if not urgent and not delayed and engines<2 and s.bank[2]>=20 and s.structures.values().has("Forge") and group.size()<target+2: return
	var origin:Vector2i=s.cell(s.units[group[0]])
	var path:Array=s.map.route(origin,goal,2)
	if path.is_empty(): path=s.map.partial(origin,goal)
	if path.is_empty(): return
	var at:Vector2i=path.back()
	for p in path:
		at=p
		if p.distance_to(s.home)>=8: break
	t.muster={"ids":group,"at":at,"deadline":s.ticks+240}
	s.War.march(s,group,at)

static func update(s:RefCounted,e:RefCounted)->void:
	if s.ticks%25: return
	if not s.tactics.has("plan"): initialize(s)
	var difficulty:int=s.tactics.get("difficulty",2)
	economy(s,difficulty)
	scout(s)
	if s.crown and s.Crown.campaign(s,difficulty): return
	campaign(s,e,difficulty)
