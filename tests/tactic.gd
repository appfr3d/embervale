extends SceneTree
const Online=preload("res://sim/online.gd")
const Sim=Online.Sim
const A:=Vector2i(20,20)
const B:=Vector2i(24,20)

func exercise(game:Online)->void:
	var s:=game.root
	var e:Sim=s.rival
	s.units.clear()
	e.units.clear()
	for x in range(19,27):
		for y in range(19,24): s.map.block(Vector2i(x,y),false)
	var guard:=s.next_id
	s.spawn(A,"Guard")
	var charge:=s.next_id
	s.spawn(B,"Archer")
	s.refresh()
	var u:Dictionary=s.units[guard]
	for mode in Sim.Tactic.MODES:
		var aux:Variant=[A.x,A.y] if mode=="Patrol" else charge
		game.execute(0,["tactic",[guard],B.x,B.y,mode,aux])
		assert(u.has("tactic"))
		game.execute(0,["order",[guard],-1,-1,"Idle",0])
		assert(not u.has("tactic") and u.route.is_empty() and u.job=="Idle")
	assert(game.execute(0,["tactic",[guard],B.x,B.y,"Patrol",[99,20]])=="")
	game.execute(0,["tactic",[guard],B.x,B.y,"Patrol",[A.x,A.y]])
	var visited:=false
	var returned:=false
	for i in 130:
		game.tick()
		if u.pos==Vector2(B): visited=true
		if visited and u.pos==Vector2(A): returned=true
	assert(visited and returned)
	s.structures[A]="Gate"
	s.levels[A]=1
	s.map.sites[A]=Sim.BUILD_TIME
	s.health[A]=s.capacity(A)
	s.map.block(A)
	s.map.open_gate(A)
	u.pos=Vector2(A)
	game.execute(0,["tactic",[guard],A.x,A.y,"Guard",0])
	for i in 60: game.tick()
	assert(u.pos.distance_to(Vector2(A))==1.)
	var at:Vector2=u.pos
	var foe:=e.next_id
	e.spawn(s.cell(u)+Vector2i.RIGHT,"Guard")
	e.units[foe].job="Hold"
	s.refresh()
	e.refresh()
	game.tick()
	assert(e.units[foe].hp<e.units[foe].max_hp)
	e.units[foe].pos=Vector2(B)
	for i in 10: game.tick()
	assert(u.pos==at and not s.targets.has(guard))
	e.units[foe].pos=u.pos+Vector2.RIGHT
	e.units[foe].cool=0
	e.targets[foe]=guard
	u.cool=0
	var hp:int=e.units[foe].hp
	var before:int=u.hp
	game.execute(0,["tactic",[guard],B.x,B.y,"Retreat",0])
	game.tick()
	assert(e.units[foe].hp==hp and u.hp<before and not s.targets.has(guard))
	e.units.clear()
	for i in 70: game.tick()
	assert(u.pos==Vector2(B) and not u.has("tactic"))
	s.crown.hp=0
	s.crown.owner=0
	s.crown.unit=charge
	s.crown.pos=B
	s.order([charge],"Move",Vector2i(25,23))
	game.execute(0,["tactic",[guard],B.x,B.y,"Escort",charge])
	for i in 60: game.tick()
	assert(u.pos.distance_to(s.units[charge].pos)<1.5)
	s.crown.owner=1
	Sim.Tactic.advance(s,u,e)
	assert(not u.has("tactic"))
	s.crown.owner=-1
	s.crown.unit=0
	for reason in ["fog","garrison","death"]:
		s.units[charge].job="Idle"
		s.refresh()
		game.execute(0,["tactic",[guard],B.x,B.y,"Escort",charge])
		assert(u.has("tactic"))
		match reason:
			"fog": s.map.visible.erase(s.cell(s.units[charge]))
			"garrison": s.units[charge].job="Garrison"
			"death": Sim.War.hit(e,s,Vector2(A),charge,999)
		Sim.Tactic.advance(s,u,e)
		assert(not u.has("tactic") and u.route.is_empty())

func _init()->void:
	var opts:={"humans":2,"bots":0,"realm":0,"map":0,"seed":73,"difficulty":2,"size":60,"names":["A","B"],"crown":true}
	var host:=Online.new(opts,0)
	var guest:=Online.new(opts,1)
	exercise(host)
	exercise(guest)
	assert(host.checksum()==guest.checksum())
	print("Tactical orders ALL PASSED")
	quit()
