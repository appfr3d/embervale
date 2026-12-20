extends RefCounted
const HP:=2600
const RANGE_CELLS:=7.25
const CLEARING:=10.
# Leave enough margin for diagonal steps between cell centers.
const AVOID_COST:=32.
const DANGER:=RANGE_CELLS+.5
const HOLD:=6000
const THEFT:=160
const BEARERS:=["Guard","Windrider","Rider","Archer","Warden","Thornbow"]
const STRIKES:={"Windrider":15,"Thornbow":4,"Warden":12,"Guard":16,"Rider":19,"Archer":5,"Ram":120}

static func setup(root:RefCounted,saved:Dictionary={})->void:
	var m:RefCounted=root.map
	var center:Vector2i=Vector2i.ONE*(m.extent/2)
	var shift:=posmod(m.seed_value*7,5)-2
	var at:=center+Vector2i(shift,-shift)
	var c:Dictionary=saved if saved else {"fort":at,"clearing":CLEARING,"pos":at,"hp":HP,"owner":-1,"unit":0,"held":0,"quiet":0,"winner":-1,"shot":0}
	for s in root.sides():
		s.crown=c
		s.map.keep=c.fort
		# Earlier saves retain their original banks and resource patches.
		s.map.keep_radius=c.get("clearing",6.5)
	# The radial starting lanes meet a continuous band outside bow range.
	var edge:=ceili(m.keep_radius)
	for x in range(-edge,edge+1):
		for y in range(-edge,edge+1):
			var p:Vector2i=c.fort+Vector2i(x,y)
			if p.distance_to(c.fort)>m.keep_radius: continue
			m.water_cells.erase(p)
			m.nodes.erase(p)
			m.block(p,c.hp>0 and maxi(absi(x),absi(y))<=1)
	if c.hp>0: danger_cost(m,c.fort,AVOID_COST)
	for s in root.sides(): s.refresh()

# Both players and bots prefer a safe crossing, but can still enter the
# range on an explicit order. Update the shared grid only at setup/breach.
static func danger_cost(m:RefCounted,fort:Vector2i,cost:float)->void:
	var edge:=ceili(DANGER)
	for x in range(-edge,edge+1):
		for y in range(-edge,edge+1):
			var p:=Vector2i(x,y)
			if p.length_squared()<=DANGER*DANGER: m.grid.set_point_weight_scale(fort+p,cost)

static func seconds(c:Dictionary)->int:
	return ceili((HOLD-c.held)/20.)

static func urgent(c:Dictionary)->bool:
	return c.owner>=0 and not c.unit and c.winner<0 and seconds(c)<=60

static func status(s:RefCounted)->String:
	var c:Dictionary=s.crown
	if c.hp>0: return "Crown Bastion"
	if c.owner<0: return "Claim the Crown"
	if c.unit: return "Escort home" if c.owner==s.seat else "Intercept"
	var left:=seconds(c)
	return "Hold %d:%02d"%[left/60,left%60]

static func detail(s:RefCounted)->String:
	var c:Dictionary=s.crown
	if c.owner<0: return ""
	if s.theft_warning: return "Theft in %ds"%ceili((THEFT-c.raid)/20.)
	var side:RefCounted=s if c.owner==s.seat else s.opponent(c.owner)
	if c.owner==s.seat: return "Your bearer" if c.unit else "Your Hall"
	return s.Roster.COLORS[c.owner] if side.heraldry else side.banner()

static func carrying(s:RefCounted,id:int)->bool:
	return not s.crown.is_empty() and s.crown.owner==s.seat and s.crown.unit==id

# Reserve distinct approach cells for one realm, including earlier orders.
# Keep archers on the outer ring so rams can reach the walls.
static func siege_post(s:RefCounted,id:int,reserved:Dictionary)->Vector2i:
	var u:Dictionary=s.units[id]
	var radius:=4 if u.role in ["Archer","Thornbow"] else 2
	var best:=INF
	var post:Vector2i=s.crown.fort
	for x in range(-radius,radius+1):
		for y in range(-radius,radius+1):
			if maxi(absi(x),absi(y))!=radius: continue
			var p:Vector2i=s.crown.fort+Vector2i(x,y)
			if s.map.blocked(p): continue
			var score:float=u.pos.distance_to(p)+reserved.get(p,0)*20.
			if score<best:
				best=score
				post=p
	reserved[post]=reserved.get(post,0)+1
	return post

static func send(s:RefCounted,ids:Array)->String:
	var c:Dictionary=s.crown
	if not c or s.eliminated: return ""
	var group:=[]
	for id in ids:
		if not s.units.has(id): continue
		var u:Dictionary=s.units[id]
		if not STRIKES.has(u.role) or u.job=="Garrison" or carrying(s,id): continue
		group.append(id)
	if group.is_empty():
		if c.owner==s.seat and c.unit and c.unit in ids:
			s.order([c.unit],"Return",s.home)
			return "Returning to your Hall"
		return "Select fighters or rams"
	if c.hp>0:
		var count:=0
		var reserved:={}
		for u in s.units.values():
			if u.job=="Assault" and u.id not in group: reserved[u.goal]=1
		for id in group:
			if s.order([id],"Assault",siege_post(s,id,reserved)): count+=1
		return "Sieging the Bastion" if count else "No route to the Bastion"
	if c.owner==-1:
		s.order(group,"Recover",c.pos)
		return "Recovering the Crown"
	if c.owner==s.seat:
		if c.unit: s.order([c.unit],"Return",s.home)
		s.War.march(s,group,s.home)
		return "Defend your Hall"
	var enemy:RefCounted=s.opponent(c.owner)
	if not c.unit:
		s.memory[c.pos]="Hall"
		s.memory_owner[c.pos]=c.owner
		s.War.attack(s,enemy,group,c.pos)
	elif s.map.visible.has(c.pos): s.War.attack(s,enemy,group,c.unit)
	else: s.War.march(s,group,c.pos)
	return "Hunting the Crown"

static func announce(teams:Array,text:String)->void:
	for s in teams:
		s.event=text
		s.crown_notice=text

static func breach(root:RefCounted,teams:Array,c:Dictionary)->void:
	root.note("Bastion breached")
	c.hp=0
	danger_cost(root.map,c.fort,1.)
	for x in range(-1,2):
		for y in range(-1,2):
			root.map.block(c.fort+Vector2i(x,y),false)
	for side in teams:
		for u in side.units.values():
			if u.job!="Assault": continue
			if u.role=="Ram": side.idle(u)
			else: side.order([u.id],"Recover",c.pos)
	announce(teams,"The Bastion fell! Claim the Crown")

static func defend(root:RefCounted,teams:Array,c:Dictionary)->void:
	var fire:bool=root.ticks%18==0
	var sentries:=[]
	var d1:=RANGE_CELLS
	var d2:=d1
	for side in teams:
		if side.eliminated: continue
		for u in side.units.values():
			if u.job=="Garrison" or u.role=="Explorer": continue
			var dist:float=u.pos.distance_to(c.fort)
			if dist>RANGE_CELLS: continue
			if fire:
				if dist<=d1:
					d2=d1
					d1=dist
					sentries.push_front([side,u])
				elif dist<=d2:
					d2=dist
					sentries.insert(1,[side,u])
			if u.job!="Assault" or u.cool or dist>(6.5 if u.role in ["Archer","Thornbow"] else 2.9): continue
			u.left=c.fort.x-u.pos.x<c.fort.y-u.pos.y
			u.cool=side.ROLES[u.role].delay
			c.hp-=STRIKES[u.role]
			c.quiet=0
			side.impacts.append([side.ticks,u.pos,Vector2(c.fort),u.role])
			if c.hp<=0:
				breach(root,teams,c)
				return
	if fire:
		for i in mini(2,sentries.size()):
			var side:RefCounted=sentries[i][0]
			var victim:Dictionary=sentries[i][1]
			side.War.neutral_hit(side,victim,Vector2(c.fort),32)
			c.shot=root.ticks
	c.quiet+=1
	if c.hp<HP and c.quiet>240: c.hp=mini(HP,c.hp+2)

static func drop(c:Dictionary,teams:Array)->void:
	teams[0].note("Crown dropped",c.owner,c.held)
	# A gate can close over a fallen bearer. Place the drop on open ground.
	var map:RefCounted=teams[0].map
	if map.grid.is_point_solid(c.pos):
		var nearest:Vector2i=c.fort
		var distance:int=map.extent*map.extent*2
		for x in map.extent:
			for y in map.extent:
				var p:=Vector2i(x,y)
				var d:int=p.distance_squared_to(c.pos)
				if d<distance and not map.grid.is_point_solid(p):
					nearest=p
					distance=d
		c.pos=nearest
	c.raid=0
	c.owner=-1
	c.unit=0
	c.held=0
	announce(teams,"Crown dropped • send a fighter")

# Holding the doorstep without opposition lets a small raid steal a
# stored Crown. A defender or a second raiding faction interrupts the theft.
static func steal(teams:Array,c:Dictionary)->bool:
	var thief:RefCounted
	var choice:=0
	for side in teams:
		if side.eliminated: continue
		for u in side.units.values():
			if u.role not in BEARERS or u.job in ["Garrison","Station"]: continue
			if u.pos.distance_squared_to(c.pos)>8.41: continue
			if side.seat==c.owner or (thief and side!=thief):
				c.raid=0
				return false
			if not choice:
				thief=side
				choice=u.id
	if not thief:
		c.raid=0
		return false
	if c.get("thief",-1)!=thief.seat: c.raid=0
	c.thief=thief.seat
	c.raid=c.get("raid",0)+1
	if c.raid<THEFT: return false
	teams[0].note("Hold ended",c.owner,c.held)
	teams[0].note("Stole Crown",thief.seat)
	var former:RefCounted=teams[c.owner]
	c.raid=0
	c.held=0
	c.owner=thief.seat
	c.unit=choice
	c.pos=thief.cell(thief.units[choice])
	former.refresh()
	thief.order([choice],"Return",thief.home)
	announce(teams,thief.banner()+" stole the Crown!")
	return true

static func advance(root:RefCounted,teams:Array)->void:
	var c:Dictionary=root.crown
	if c.hp>0:
		defend(root,teams,c)
		return
	if c.owner>=0:
		var holder:RefCounted=teams[c.owner]
		if holder.eliminated or (c.unit and not holder.units.has(c.unit)):
			drop(c,teams)
			return
		if c.unit:
			var u:Dictionary=holder.units[c.unit]
			c.pos=holder.cell(u)
			if u.pos.distance_to(holder.home)<2.9:
				c.pos=holder.home
				root.note("Hold began",holder.seat)
				c.captures=c.get("captures",{})
				c.captures[holder.seat]=c.captures.get(holder.seat,0)+1
				c.unit=0
				holder.idle(u)
				holder.refresh()
				announce(teams,holder.banner()+" holds the Crown • 5:00")
			elif u.job=="Idle" and root.ticks%30==0:
				holder.order([u.id],"Return",holder.home)
			return
		if steal(teams,c): return
		c.held+=1
		if c.held>=HOLD:
			c.winner=c.owner
			root.note("Coronation",c.owner,c.held)
			for s in teams:
				s.won=s.seat==c.owner
				s.result="Victory" if s.won else "Defeat"
				s.event=s.result
				s.last_hall=c.pos
		return
	var best:=1.46
	var bearer:RefCounted
	var choice:=0
	for s in teams:
		if s.eliminated: continue
		for u in s.units.values():
			if u.job in ["Garrison","Station"] or not u.role in BEARERS: continue
			var d:float=u.pos.distance_to(c.pos)
			if d<best and s.War.clear_line(s.map,s.cell(u),c.pos):
				best=d
				bearer=s
				choice=u.id
	if bearer:
		root.note("Took Crown",bearer.seat)
		c.owner=bearer.seat
		c.unit=choice
		c.pos=bearer.cell(bearer.units[choice])
		bearer.order([choice],"Return",bearer.home)
		announce(teams,bearer.banner()+" took the Crown!")

# The marker is public. NPCs still need live sight to target a moving bearer.
static func campaign(s:RefCounted,difficulty:int)->bool:
	var c:Dictionary=s.crown
	var t:Dictionary=s.tactics
	if not c: return false
	if c.hp>0:
		if s.ticks<([11900,9000,7000,5300,4250][difficulty]+t.offset) or s.ticks<t.get("objective_call",0): return false
		var group:=[]
		var rams:=0
		for id in s.troops(false):
			var u:Dictionary=s.units[id]
			if t.squads.has(id) or u.job!="Idle" or s.targets.has(id): continue
			if u.role=="Ram": rams+=1
			group.append(id)
		if group.size()<8 or rams<3: return false
		send(s,group)
		t.waves+=1
		t.next_wave=s.ticks+600
		t.objective_call=s.ticks+300
		return true
	if not c.unit and c.owner>=0 and c.owner!=s.seat:
		# A secured Crown needs a coordinated siege. The normal campaign
		# keeps those squads together and attacks visible defensive works.
		if t.get("royal_target",-1)!=c.owner:
			t.royal_target=c.owner
			t.erase("muster")
			t.next_wave=s.ticks
			t.squads.clear()
			s.memory[c.pos]="Hall"
			s.memory_owner[c.pos]=c.owner
			for id in s.troops(false):
				var u:Dictionary=s.units[id]
				if u.job=="Station": continue
				if u.pos.distance_to(c.pos)<=12:
					t.squads[id]=c.pos
				elif u.pos.distance_to(s.home)>10 and not s.targets.has(id):
					s.War.march(s,[id],s.home)
		return false
	if t.erase("royal_target"):
		t.squads.clear()
		t.erase("muster")
		t.objective_call=0
	if c.owner==s.seat:
		if c.get("raid",0) and s.ticks>=t.get("protect",0):
			s.War.march(s,s.troops(false),s.home)
			t.protect=s.ticks+80
		if not t.get("recalled",false):
			t.squads.clear()
			send(s,s.troops(false))
			t.recalled=true
		return true
	t.recalled=false
	if s.ticks<t.get("objective_call",0): return true
	# Pursue with nearby mobile troops. Rams cannot recover a loose Crown.
	var pursuit:=[]
	for id in s.troops(false):
		var u:Dictionary=s.units[id]
		if u.job in ["Station","Return"] or u.role=="Ram": continue
		if c.unit and u.pos.distance_to(c.pos)>18: continue
		if not c.unit and u.job=="Recover" and u.goal==c.pos: continue
		pursuit.append(id)
	if pursuit: send(s,pursuit)
	t.objective_call=s.ticks+75
	return true
