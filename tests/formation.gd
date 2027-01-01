extends SceneTree
const Online=preload("res://sim/online.gd")
const Sim=Online.Sim
const Form=Sim.Formation
const Save=preload("res://sim/storage.gd")

func cross(gate:bool)->void:
	var config:={"humans":2,"bots":0,"realm":0,"map":0,"seed":73,"difficulty":2,"size":60,"names":["A","B"]}
	var host:=Online.new(config,0)
	var guest:=Online.new(config,1)
	for game:Online in [host,guest]:
		var s:=game.root
		s.units.clear()
		var gap:=Vector2i(20,22) if gate else Vector2i(13,11)
		for x in range(-8,9):
			for y in range(-7,8):
				var p:=gap+Vector2i(x,y)
				s.map.block(p,y==0 if gate else s.map.water(p))
		if gate: s.map.open_gate(gap)
		for i in 6:
			s.spawn(gap+Vector2i(i%3-1,4+i/3),["Archer","Rider","Ram","Guard","Guard","Guard"][i])
		var ids:=s.troops()
		var goal:=gap-Vector2i(0,4)
		var line:=Form.slots(s,ids,goal,"Line",0)
		assert(line[ids[0]].y>line[ids[3]].y)
		var square:=Form.slots(s,ids,goal,"Square",0)
		assert(square!=line)
		var target:Vector2i=square[ids[0]]
		s.map.visible.erase(target)
		s.map.block(target)
		assert(Form.slots(s,ids,goal,"Square",0,true)[ids[0]]==target)
		s.map.visible[target]=true
		var adjusted:=Form.slots(s,ids,goal,"Square",0,true)
		assert(adjusted[ids[0]]!=target and adjusted[ids[1]]==square[ids[1]])
		var slots:=Form.slots(s,ids,goal,"Spread",0)
		var moved:=game.execute(0,["formation",ids,goal.x,goal.y,"Spread",0])
		assert(moved=="Spread • 6 moving")
		var reverse:=ids.duplicate()
		reverse.reverse()
		assert(Form.slots(s,reverse,goal,"Spread",0)==slots)
		var crossed:=false
		for tick in 250:
			if tick==18: game.execute(0,["formation",reverse,goal.x,goal.y,"Spread",0])
			game.tick()
			for id in ids:
				var p:=s.cell(s.units[id])
				assert(not s.map.blocked(p))
				if p==gap: crossed=true
		if gate: assert(crossed)
		for id in ids: assert(s.cell(s.units[id])==slots[id])
		assert(game.execute(0,["formation",ids,goal.x,goal.y,"Spread",8])=="")
		game.execute(0,["priority",ids,-1,-1,"Ram",0])
		game.execute(0,["priority",ids,-1,-1,"invalid",0])
		assert(Form.current(s,ids,Form.options(s,ids))=="Ram")
		game.execute(0,["march",ids,gap.x,gap.y+4,"",0])
		assert(s.units[ids[2]].column.rank==0)
		for tick in 12: game.tick()
		game.execute(0,["order",ids,goal.x,goal.y,"Move",0])
		assert(s.units[ids[2]].column.rank==0)
	assert(host.checksum()==guest.checksum())

func _init()->void:
	cross(true)
	cross(false)
	var s:=Sim.new()
	s.start_war(0,1)
	for i in 6: s.spawn(Vector2i(19+i%3,21+i/3),["Guard","Archer","Ram"][i%3])
	s.refresh()
	assert(Save.save(s,"formation_test"))
	Form.select(s,s.troops(false),"Ram")
	var restored:=Save.from_snapshot(Save.snapshot(s).duplicate(true))
	var saved_ids:=restored.troops(false)
	assert(Form.current(restored,saved_ids,Form.options(restored,saved_ids))=="Ram")
	assert(DirAccess.copy_absolute(ProjectSettings.globalize_path("user://formation_test"),ProjectSettings.globalize_path("res://build/formation.save"))==OK)
	print("Formations ALL PASSED")
	quit()
