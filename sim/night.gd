extends RefCounted
# 3 min daylight, 20 s dusk, 80 s night, 20 s dawn at 20 Hz.
const PERIOD:=6000
const DUSK:=3600
const DARK:=4000
const DAWN:=5600

static func amount(t:int)->float:
	var phase:=t%PERIOD
	return smoothstep(DUSK,DARK,phase)*(1.-smoothstep(DAWN,PERIOD,phase))

static func stage(t:int)->String:
	var phase:=t%PERIOD
	if phase>=DAWN: return "Dawn"
	if phase>=DARK: return "Night"
	if phase>=DUSK: return "Dusk"
	return "Day"

static func sight(day:int,dark:int,step:int)->int:
	return roundi(lerpf(day,dark,step*.25))

static func spawn(s:RefCounted)->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=s.map.seed_value*919+s.ticks
	var trees:Array=s.map.nodes.keys()
	if trees.is_empty(): return
	for i in 90:
		if s.wolves.size()>=s.map.extent/10: break
		var tree:Vector2i=trees[rng.randi()%trees.size()]
		if s.map.nodes[tree].kind!=0: continue
		var p:=tree+Vector2i.RIGHT
		if not s.map.bounds.has_point(p) or s.map.blocked(p): continue
		var safe:=true
		for home in s.map.seats:
			if home.distance_to(p)<13: safe=false
		for wolf in s.wolves:
			if wolf.pos.distance_to(p)<6: safe=false
		if safe: s.wolves.append({"pos":Vector2(p),"prev":Vector2(p),"anchor":Vector2(p),"hp":55,"cool":0,"path":[],"left":false})

# Forest spirits stay in their own grove. A small local scan every quarter
# second lets nearby soldiers fight back without a second pathfinding army.
static func advance(s:RefCounted,teams:Array)->void:
	if s.ticks%PERIOD==DARK: spawn(s)
	if s.ticks%PERIOD==DAWN: s.wolves.clear()
	if s.wolves.is_empty(): return
	for i in range(s.wolves.size()-1,-1,-1):
		var w:Dictionary=s.wolves[i]
		w.prev=w.pos
		w.cool=maxi(0,w.cool-1)
		if s.ticks%5==0:
			var distance:=4.5
			var prey:Dictionary={}
			var realm:RefCounted
			for side in teams:
				if side.eliminated: continue
				if s.ticks%20==0:
					for p in side.garrison:
						var archer:Dictionary=side.units[side.garrison[p]]
						if archer.cool>0 or w.pos.distance_to(p)>8.: continue
						w.hp-=19
						archer.cool=16
						side.impacts.append([side.ticks,Vector2(p),w.pos,"Archer"])
						if w.hp<=0: break
				if w.hp<=0: break
				for u in side.units.values():
					if u.job=="Garrison" or w.anchor.distance_to(u.pos)>6: continue
					var d:float=w.pos.distance_to(u.pos)
					if d<distance:
						distance=d
						realm=side
						prey=u
					if d>side.ROLES[u.role].reach or u.cool or u.role in ["Explorer","Ram"] or not side.map.visible.has(Vector2i(w.pos.round())): continue
					if u.role!="Archer" and not side.War.clear_line(side.map,side.cell(u),Vector2i(w.pos.round())): continue
					u.cool=side.ROLES[u.role].delay
					w.hp-=side.ROLES[u.role].damage
					side.impacts.append([side.ticks,u.pos,w.pos,u.role])
					if w.hp<=0: break
				if w.hp<=0: break
			if w.hp<=0:
				s.wolves.remove_at(i)
				continue
			if not prey.is_empty() and distance<=1.35 and s.War.clear_line(s.map,Vector2i(w.pos.round()),realm.cell(prey)):
				w.path=[]
				if not w.cool:
					w.cool=24
					s.War.neutral_hit(realm,prey,w.pos,7)
			elif s.ticks%20==0:
				var dest:Vector2i=realm.cell(prey) if realm else Vector2i(w.anchor)
				var from:=Vector2i(Vector2(w.pos).round())
				if dest!=from:
					var path:Array=s.map.grid.get_id_path(from,dest)
					if path.size()>1 and path.size()<=9:
						path.pop_front()
						w.path=path
		if w.path.size():
			var target:Vector2i=w.path[0]
			if s.map.grid.is_point_solid(target):
				w.path=[]
				continue
			w.left=target.x-w.pos.x<target.y-w.pos.y
			w.pos=w.pos.move_toward(Vector2(target),.135)
			if w.pos==Vector2(target): w.path.pop_front()
