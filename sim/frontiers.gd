extends RefCounted
# Strategic scoring must not consult the shared collision grid or rival state.
# Movement still uses the regular pathfinder once an objective is chosen.
static func risk(s:RefCounted,p:Vector2i,ram:bool)->float:
	var total:=0.
	for q:Vector2i in s.memory:
		if q.distance_squared_to(p)>100: continue
		match s.memory[q]:
			"Watchtower": total+=6.
			"Wall","Gate": total+=.25 if ram else .75
	return total

static func lookout(s:RefCounted,origin:Vector2i,anchor:Vector2i)->Vector2i:
	var target:=anchor
	var best:=-INF
	for offset:Vector2i in [Vector2i.ZERO,Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]:
		var p:=anchor+offset*4
		if not s.map.bounds.has_point(p): continue
		var score:float=-risk(s,p,false)-.08*origin.distance_to(p)
		if offset==Vector2i.ZERO: score+=1.
		if p==s.tactics.get("missed",s.NONE): score-=50.
		for x in range(-6,7,3):
			for y in range(-6,7,3):
				var q:=p+Vector2i(x,y)
				if s.map.bounds.has_point(q) and not s.map.explored.has(q): score+=1.
		if score>best:
			target=p
			best=score
	return target

static func regroup(s:RefCounted)->void:
	var t:Dictionary=s.tactics
	if not t.has("sortie"): return
	for id in t.sortie:
		if s.units.has(id): return
	t.erase("sortie")
	if not s.memory.has(t.last_goal): return
	t.failed=t.last_goal
	t.losses_at_goal=t.get("losses_at_goal",0)+1
	t.retry_until=s.ticks+3000
	# Replace siege equipment sooner when a wave met known fortifications.
	if risk(s,t.failed,false)>0.: t.need_ram=true

static func objective(s:RefCounted,ram:bool)->Vector2i:
	var goal:Vector2i=s.NONE
	var best:=INF
	var t:Dictionary=s.tactics
	for p:Vector2i in s.memory:
		var flank:bool=not s.crown and t.get("failed",s.NONE)==t.get("last_goal",s.NONE) and t.has("failed") and s.ticks<t.retry_until and s.memory[p] in ["Farm","Range","Barracks","Watchtower"]
		if not flank and s.memory[p]!="Hall" and not (s.crown and s.memory[p] in ["Farm","Cottage","Barracks","Watchtower","Gate","Wall"]): continue
		var cost:float=s.home.distance_to(p)+risk(s,p,ram)
		if flank: cost+=16.
		if p==t.get("failed",s.NONE) and s.ticks<t.get("retry_until",0): cost+=35.
		if cost<best:
			goal=p
			best=cost
	return goal
