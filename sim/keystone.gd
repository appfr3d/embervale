extends RefCounted
# Keystone is derived from present positions. No timer survives a casualty,
# wall collapse or a change of orders.
static func unlocked(s:RefCounted)->bool:
	return s.faction==0 and s.levels[s.home]>=2 and s.Research.HINGES in s.studies.done

static func post(s:RefCounted,u:Dictionary)->Vector2i:
	if u.role!="Warden" or u.job!="Hold" or u.route.size(): return s.NONE
	for dir:Vector2i in s.Formation.AXES:
		var q:Vector2i=s.cell(u)+dir
		if s.structures.get(q)=="Wall" and s.levels.has(q): return q
	return s.NONE

static func braced(s:RefCounted,p:Vector2i,observer:RefCounted=null)->bool:
	if s.faction!=0 or not s.levels.has(p) or s.structures.get(p)!="Wall": return false
	for u in s.units.values():
		if u.role=="Warden" and post(s,u)==p and (not observer or observer.map.visible.has(s.cell(u))): return true
	return false

static func recruit(s:RefCounted)->void:
	if not unlocked(s) or s.bank[3]<100 or s.bank[2]<30: return
	for u in s.units.values():
		if u.role=="Warden": return
	for q in s.queues.values():
		if "Warden" in q.roles: return
	for p in s.structures:
		if s.structures[p]!="Wall" or not s.levels.has(p): continue
		for at in s.levels:
			if s.kind_at(at)=="Barracks" and not s.queues.has(at):
				s.train("Warden",at)
				return

static func defend(s:RefCounted,u:Dictionary)->bool:
	if u.job=="Move" or post(s,u)!=s.NONE: return true
	var best:=INF
	var goal:Vector2i=s.NONE
	for p in s.structures:
		if s.structures[p]!="Wall" or not s.levels.has(p): continue
		for dir:Vector2i in s.Formation.AXES:
			var q:Vector2i=p+dir
			if not s.map.bounds.has_point(q) or s.map.blocked(q) or s.map.gates.has(q): continue
			var score:float=q.distance_to(s.home)+u.pos.distance_to(q)
			if score>=best or s.map.route(s.cell(u),q,0).is_empty(): continue
			goal=q
			best=score
	if goal==s.NONE: return false
	if goal==s.cell(u):
		s.order([u.id],"Idle",s.NONE)
		u.job="Hold"
	else: s.order([u.id],"Move",goal)
	return true
