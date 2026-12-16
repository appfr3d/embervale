extends SceneTree
# Stage a human defense. The NPC starts with its ordinary stock and troops.
const Sim=preload("res://sim/match.gd")

func run(seed_id:int,size:int,layout:int,difficulty:int)->bool:
	var s:=Sim.new(seed_id,size,layout)
	s.start_war(0,1)
	s.Crown.setup(s)
	var e:Sim=s.rival
	e.tactics.difficulty=difficulty
	# Stage a contested Hall to measure arrivals throughout the hold.
	for i in 10: s.spawn(s.home+Vector2i(i%3-1,2+i/3),"Archer" if i%2==1 else "Guard")
	for x in range(-6,7):
		for y in range(-6,7):
			if maxi(abs(x),abs(y))!=6: continue
			var p:=s.home+Vector2i(x,y)
			if s.map.blocked(p): continue
			s.map.block(p)
			s.map.sites[p]=s.BUILD_TIME
			s.levels[p]=1
			s.structures[p]="Wall"
			s.health[p]=s.capacity(p)
	for p in [Vector2i(22,21),Vector2i(15,21)]:
		s.map.block(p)
		s.structures[p]="Watchtower"
		s.map.sites[p]=s.BUILD_TIME
		s.levels[p]=1
		s.health[p]=s.capacity(p)
		s.spawn(p,"Archer")
		s.garrison[p]=s.next_id-1
		s.units[s.next_id-1].job="Garrison"
	s.refresh()
	const TAKE:=350*20
	var first:=-1
	var scout:=-1
	var peak:=0
	var departures:=[]
	var previous:=0
	for tick in TAKE+Sim.Crown.HOLD:
		if tick==TAKE:
			if s.crown.hp: Sim.Crown.breach(s,s.sides(),s.crown)
			s.crown.owner=0
			s.crown.unit=0
			s.crown.pos=s.home
			s.crown.held=0
		s.step()
		if tick>=TAKE and e.tactics.waves!=previous:
			departures.append(e.tactics.squads.size())
		previous=e.tactics.waves
		if tick%10==0:
			var count:=0
			for u in e.units.values():
				if u.pos.distance_to(s.home)>12: continue
				if u.role=="Explorer" and scout<0: scout=tick/20
				if u.role not in Sim.Crown.STRIKES: continue
				count+=1
				if first<0: first=tick/20
			if tick>=TAKE: peak=maxi(peak,count)
		if s.result: break
	print("Seed ",seed_id," scout ",scout,"s, first raid ",first,"s, squads ",departures,", peak within 12 cells ",peak,", ",s.result," at ",s.ticks/20,"s")
	return scout>=0 and first>0 and first<350 and departures.size()>=2 and peak>=5 and departures.min()>=4

func _init()->void:
	var river:=run(73,60,0,1)
	var woods:=run(117,80,2,2)
	if river and woods: print("ALL PASSED")
	quit(int(not (river and woods)))
