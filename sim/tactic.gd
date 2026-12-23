extends RefCounted
const MODES:=["Patrol","Guard","Escort","Retreat"]

static func valid_charge(s:RefCounted,id:int)->bool:
	return s.units.has(id) and s.units[id].job!="Garrison" and s.map.visible.has(s.cell(s.units[id]))

static func issue(s:RefCounted,ids:Array,p:Vector2i,mode:String,aux:Variant=0)->String:
	if mode not in MODES or not s.map.bounds.has_point(p): return ""
	if mode=="Escort" and not valid_charge(s,aux): return "Choose a visible friendly unit"
	var count:=0
	var posts:={}
	for id in s.Formation.soldiers(s,ids):
		if mode=="Escort" and id==aux: continue
		var u:Dictionary=s.units[id]
		var point:=p
		var guarding_gate:bool=mode=="Guard" and s.map.gates.has(p)
		if guarding_gate:
			# A closed gate blocks melee even for its owner. Leave the lane clear.
			var best:=INF
			for dir:Vector2i in s.Formation.AXES:
				var q:=p+dir
				if not s.map.bounds.has_point(q) or s.map.blocked(q) or s.map.gates.has(q): continue
				var score:float=u.pos.distance_squared_to(Vector2(q))+10000*posts.get(q,0)
				if score<best:
					point=q
					best=score
			if point==p: continue
			posts[point]=posts.get(point,0)+1
		s.targets.erase(id)
		u.erase("pending")
		s.idle(u)
		u.tactic={"mode":mode,"point":point,"post":guarding_gate,"next":0}
		if mode=="Patrol":
			u.tactic.other=Vector2i(int(aux[0]),int(aux[1]))
		if mode=="Escort":
			u.tactic.charge=aux
			u.tactic.royal=s.Crown.carrying(s,aux)
		count+=1
	return "%s • %d troops"%[mode,count] if count else "Select soldiers first"

static func finish(s:RefCounted,u:Dictionary)->void:
	u.erase("tactic")
	s.targets.erase(u.id)
	s.idle(u)

# Travel by the normal grid. Fight only within weapon reach, never chase.
# Return false to let the existing hit and cooldown code resolve a strike.
static func advance(s:RefCounted,u:Dictionary,primary:RefCounted)->bool:
	var task:Dictionary=u.tactic
	var p:Vector2i=task.point
	if task.mode=="Escort":
		if not valid_charge(s,task.charge) or (task.royal and not s.Crown.carrying(s,task.charge)):
			finish(s,u)
			return true
		p=s.cell(s.units[task.charge])
		task.point=p
	s.targets.erase(u.id)
	if task.mode!="Retreat" and u.role!="Explorer":
		var reach:float=s.ROLES[u.role].reach
		var foe:RefCounted=s.War.closest_side(s,primary,u.pos,reach,false)
		var enemy:Variant=s.War.nearest(s,foe,u.pos,reach,false)
		if enemy!=null and (reach>=2. or s.War.clear_line(s.map,s.cell(u),foe.cell(foe.units[enemy]))):
			s.targets[u.id]=enemy
			u.job="Hold"
			u.route=[]
			return false
	var radius:=1 if task.mode in ["Escort","Guard"] and not task.post else 0
	if u.pos.distance_to(Vector2(p))<= (1.45 if radius else .01):
		u.route=[]
		u.job="Hold"
		if task.mode=="Retreat": finish(s,u)
		elif task.mode=="Patrol":
			task.point=task.other
			task.other=p
			task.next=0
		return true
	if u.route.is_empty() or (task.mode=="Escort" and u.goal!=p and s.ticks>=task.next):
		if u.job=="Hold" and s.ticks<task.next: return true
		u.goal=p
		u.route=s.map.route(s.cell(u),p,radius)
		if u.route.size() and u.pos==Vector2(u.route[0]): u.route.pop_front()
		task.next=s.ticks+8
		u.job="Move" if u.route.size() else "Hold"
		if u.route.is_empty() and task.mode=="Retreat":
			finish(s,u)
			s.event="Retreat route blocked"
	return true
