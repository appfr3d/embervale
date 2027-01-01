extends RefCounted
const STYLES:=["Line","Square","Spread"]
const AXES:=[Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const RANKS:=["Warden","Guard","Ram","Rider","Windrider","Explorer","Archer","Thornbow"]

static func soldiers(s:RefCounted,ids:Array)->Array[int]:
	var ordered:Array[int]=[]
	for id in ids:
		if not s.units.has(id): continue
		var u:Dictionary=s.units[id]
		if u.job!="Garrison" and u.role in RANKS and not s.Crown.carrying(s,id): ordered.append(id)
	ordered.sort_custom(func(a:int,b:int)->bool:
		var first:=RANKS.find(s.units[a].role)
		var second:=RANKS.find(s.units[b].role)
		return a<b if first==second else first<second)
	return ordered

static func heading(s:RefCounted,ids:Array,goal:Vector2i)->int:
	var center:=Vector2.ZERO
	var group:=soldiers(s,ids)
	for id in group: center+=s.units[id].pos
	var delta:=Vector2(goal)-center/maxi(1,group.size())
	if absf(delta.x)>absf(delta.y): return 1 if delta.x>0 else 3
	return 2 if delta.y>0 else 0

static func ideal(s:RefCounted,group:Array[int],goal:Vector2i,style:String,facing:int)->Dictionary:
	var result:={}
	var width:=ceili(sqrt(group.size()))
	var spacing:=2 if style=="Spread" else 1
	var forward:Vector2i=AXES[facing]
	var across:Vector2i=AXES[(facing+1)%4]
	var front:=group.size()
	if style=="Line":
		while front and s.units[group[front-1]].role in ["Archer","Thornbow"]: front-=1
		if front==0: front=group.size()
	for i in group.size():
		var row:=i/width
		var count:=mini(width,group.size()-row*width)
		var col:=i%width
		if style=="Line":
			row=0 if i<front else 1
			count=front if row==0 else group.size()-front
			col=i if row==0 else i-front
		else: row-=(ceili(float(group.size())/width)-1)/2
		result[group[i]]=goal+across*(col*spacing-(count-1)*spacing/2)-forward*row*spacing
	return result

# Reserve exact matches first so a blocked slot never pushes the whole line.
# Hidden ground stays provisional in the preview, without querying its obstacles.
static func slots(s:RefCounted,ids:Array,goal:Vector2i,style:String,facing:int,preview:=false)->Dictionary:
	var group:=soldiers(s,ids)
	if group.is_empty() or style not in STYLES or facing<0 or facing>=4 or not s.map.bounds.has_point(goal): return {}
	var wanted:=ideal(s,group,goal,style,facing)
	var result:={}
	var taken:={}
	for id in group:
		var p:Vector2i=wanted[id]
		if not s.map.bounds.has_point(p): continue
		if preview and not s.map.visible.has(p) or not s.map.blocked(p):
			result[id]=p
			taken[p]=true
	for id in group:
		if result.has(id): continue
		var p:Vector2i=wanted[id]
		var best:=INF
		var nearest:=Vector2i(-1,-1)
		for radius in range(1,mini(14,group.size()+4)):
			for x in range(-radius,radius+1):
				for y in range(-radius,radius+1):
					if maxi(absi(x),absi(y))!=radius: continue
					var q:=p+Vector2i(x,y)
					if not s.map.bounds.has_point(q) or taken.has(q): continue
					if preview and not s.map.visible.has(q): continue
					if s.map.blocked(q): continue
					var cost:=float(x*x+y*y)+q.distance_squared_to(goal)*.001
					if cost<best:
						best=cost
						nearest=q
			if best<(radius+1)*(radius+1): break
		if nearest.x>=0:
			result[id]=nearest
			taken[nearest]=true
	return result

static func issue(s:RefCounted,ids:Array,goal:Vector2i,style:String,facing:int)->String:
	var targets:=slots(s,ids,goal,style,facing)
	var moved:=0
	for id in targets:
		if s.order([id],"Move",targets[id]): moved+=1
	return "No clear route" if moved==0 else "%s • %d moving"%[style,moved]

# A doctrine belongs to the soldiers so that separate selections, saves and
# network commands all use the same marching order.
const PRIORITY:=["Warden","Guard","Rider","Windrider","Archer","Thornbow","Ram"]

static func options(s:RefCounted,ids:Array)->Dictionary:
	var roles:Array[String]=[]
	for id in ids:
		if not s.units.has(id): continue
		var u:Dictionary=s.units[id]
		if u.role in PRIORITY and u.job!="Garrison" and not s.Crown.carrying(s,id) and u.role not in roles:
			roles.append(u.role)
	roles.sort_custom(func(a:String,b:String)->bool: return PRIORITY.find(a)<PRIORITY.find(b))
	var choices:={"Free":[]}
	for role in roles:
		var rest:=roles.duplicate()
		rest.erase(role)
		choices[role]=[role]+rest
		if roles.size()==3:
			rest.reverse()
			choices[role+" reverse"]=[role]+rest
	return choices

static func current(s:RefCounted,ids:Array,choices:Dictionary)->String:
	var votes:={}
	var best:="Free"
	for id in ids:
		if not s.units.has(id): continue
		var key:String=s.units[id].get("priority","Free")
		if not choices.has(key): key=key.get_slice(" ",0)
		if key=="Free" or not choices.has(key): continue
		votes[key]=votes.get(key,0)+1
		if votes[key]>votes.get(best,0): best=key
	return best

static func select(s:RefCounted,ids:Array,key:String)->void:
	if not options(s,ids).has(key): return
	for id in soldiers(s,ids):
		var u:Dictionary=s.units[id]
		if u.role not in PRIORITY: continue
		u.erase("column")
		if key=="Free": u.erase("priority")
		else: u.priority=key

# Keep the usual connected arrival cells, assigning the forward edge first.
static func arrange(s:RefCounted,ids:Array,goal:Vector2i,spots:Array)->void:
	var active:=false
	for id in ids:
		if not s.units.has(id): continue
		s.units[id].erase("column")
		if s.units[id].has("priority"): active=true
	if not active or ids.size()<2: return
	var choices:=options(s,ids)
	var roles:Array=choices[current(s,ids,choices)]
	if roles.is_empty(): return
	var group:=soldiers(s,ids).filter(func(id:int)->bool: return s.units[id].role in roles)
	if group.size()<2: return
	group.sort_custom(func(a:int,b:int)->bool: return roles.find(s.units[a].role)<roles.find(s.units[b].role))
	var token:=Vector2i(s.ticks,group[0])
	var speed:=INF
	for id in group: speed=minf(speed,s.ROLES[s.units[id].role].speed)
	var forward:=Vector2(AXES[heading(s,group,goal)])
	spots.sort_custom(func(a:Vector2i,b:Vector2i)->bool: return Vector2(a).dot(forward)>Vector2(b).dot(forward))
	var assigned:={}
	for id in group:
		var u:Dictionary=s.units[id]
		u.column={"token":token,"goal":goal,"rank":roles.find(u.role),"speed":speed}
		if assigned.size()<spots.size(): assigned[id]=spots[assigned.size()]
	if assigned.size()==spots.size():
		spots.clear()
		for id in ids:
			if assigned.has(id): spots.append(assigned[id])

# Measure progress once per tick before anyone moves. Let stragglers catch
# up, and release the formation at contact for individual weapon ranges.
static func progress(s:RefCounted)->Dictionary:
	var bands:={}
	for u in s.units.values():
		if not u.has("column"): continue
		if u.route.is_empty() or u.job not in ["Move","March","Approach","Chasing"]:
			u.erase("column")
			continue
		var c:Dictionary=u.column
		var d:float=u.pos.distance_to(Vector2(c.goal))
		if not bands.has(c.token): bands[c.token]=Vector2(INF,-INF)
		var span:Vector2=bands[c.token]
		bands[c.token]=Vector2(minf(span.x,d),maxf(span.y,d-c.rank*1.25))
	return bands

static func pace(u:Dictionary,bands:Dictionary,speed:float)->float:
	var c:Dictionary=u.column
	var span:Vector2=bands[c.token]
	if span.x<=3.: return speed
	var gap:float=span.y+c.rank*1.25-u.pos.distance_to(Vector2(c.goal))
	return minf(speed,c.speed*clampf(1.-gap,.18,1.))
