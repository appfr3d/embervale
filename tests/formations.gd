extends SceneTree
const Sim=preload("res://sim/match.gd")
const Form=Sim.Formation

func _init()->void:
	for lead in ["Free","Guard","Ram"]:
		var s:=Sim.new(73,60,0,1)
		s.start_war(0,1)
		s.human_seats=2
		var foe:Sim=s.rivals[0]
		var roles:=["Rider","Archer","Guard","Ram"]
		var ids:Array[int]=[]
		for i in 20:
			s.spawn(s.home+Vector2i(4+i%5,4+i/5),roles[i%4])
			ids.append(s.next_id-1)
		var three:=Form.options(s,ids.slice(0,3))
		assert(three.size()==7 and three.keys()[0]=="Free" and not three.has("Ram"))
		Form.select(s,ids,"Guard")
		Form.select(s,ids,lead)
		assert(Form.current(s,ids,Form.options(s,ids))==lead)
		s.memory[foe.home]="Hall"
		Sim.War.attack(s,foe,ids,foe.home)
		var hit:=false
		for tick in 1400:
			s.step()
			if tick==119:
				var distance:={}
				for id in ids:
					var u:Dictionary=s.units[id]
					distance[u.role]=distance.get(u.role,0.)+u.pos.distance_to(Vector2(foe.home))/5.
				print(lead," mean distance at 6s ",distance)
				assert(distance["Rider" if lead=="Free" else lead]==distance.values().min())
			for id in ids:
				if s.units.has(id) and s.units[id].role=="Ram" and s.units[id].cool>0: hit=true
			if foe.health[foe.home]<=0: break
		assert(foe.health[foe.home]<=0)
		if lead!="Free": assert(hit)
	print("Marching orders ALL PASSED")
	quit()
