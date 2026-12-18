extends SceneTree
const Sim=preload("res://sim/match.gd")
const Save=preload("res://sim/storage.gd")
const Online=preload("res://sim/online.gd")

# Strip props for repeatable comparisons, retaining seed 73's actual river.
func trial(kind:String)->void:
	var s:=Sim.new(73)
	s.start_war(0,1)
	s.units.clear()
	s.rival.units.clear()
	var gap:=Vector2i(13,11) if kind=="Ford" else Vector2i(20,22)
	for x in range(-7,8):
		for y in range(-7,9):
			var p:=gap+Vector2i(x,y)
			var solid:=s.map.water(p) if kind=="Ford" else (y==0 and kind=="Gate")
			if kind=="Hall" and p.distance_squared_to(s.home)<=2: solid=true
			s.map.block(p,solid)
	if kind=="Gate":
		s.map.open_gate(gap)
		assert(s.rival.map.blocked(gap))
	for i in 9:
		s.spawn(gap+Vector2i(i%3-1,4+i/3),["Ram","Archer","Guard"][i%3])
	var goal:=gap+Vector2i(0,-4)
	s.order(s.troops(),"Move",goal)
	var clear:=0
	var collisions:=0
	var elapsed:=0
	for tick in range(1,251):
		var start:=Time.get_ticks_usec()
		s.economy()
		elapsed+=Time.get_ticks_usec()-start
		var cross:=true
		var used:={}
		for u in s.units.values():
			if u.pos.y>=gap.y: cross=false
			if used.has(s.cell(u)): collisions+=1
			used[s.cell(u)]=true
			assert(not s.map.blocked(s.cell(u)))
		if cross and not clear: clear=tick
	var cells:={}
	var stuck:=0
	for u in s.units.values():
		cells[s.cell(u)]=true
		if u.pos.distance_to(goal)>3.: stuck+=1
	print(kind," clear ",clear," overlaps ",collisions," arrivals ",cells.size()," stuck ",stuck," usec/tick ",elapsed/250.)
	if not OS.get_cmdline_user_args().has("baseline"):
		assert(stuck==0 and cells.size()==9 and clear>0 and clear<115)
		assert(collisions<300)

func crossing()->void:
	var opts:={"humans":2,"bots":0,"realm":0,"map":0,"seed":73,"difficulty":2,"size":60,"names":["A","B"]}
	var host:=Online.new(opts,0)
	var guest:=Online.new(opts,1)
	var gate:=Vector2i(20,22)
	for game:Online in [host,guest]:
		var s:=game.root
		s.units.clear()
		s.rival.units.clear()
		for x in range(16,25):
			var p:=Vector2i(x,22)
			s.structures[p]="Gate" if p==gate else "Wall"
			s.levels[p]=1
			s.map.sites[p]=s.BUILD_TIME
			s.health[p]=s.capacity(p)
			s.map.block(p)
		s.map.open_gate(gate)
		assert(not s.rival.map.can_step(gate+Vector2i.UP,gate))
		for i in 6: s.spawn(Vector2i(19+i%3,23+i/3),["Ram","Guard","Archer"][i%3])
		game.execute(0,["march",s.troops(),21,19,"",0])
		var worker:=s.next_id
		s.spawn(Vector2i(20,23))
		s.units[worker].load=10
		s.units[worker].kind=0
		s.order([worker],"Deliver",s.home)
		for i in 15: game.tick()
		assert(s.bank[0]==70)
		if game==host:
			assert(Save.save(s,"spacing_test"))
			var restored:=Save.load_slot("spacing_test")
			assert(not restored.map.blocked(gate) and restored.rival.map.blocked(gate))
			for i in 150:
				game.tick()
				restored.step()
			assert(s.units==restored.units and s.bank==restored.bank)
		else:
			for i in 150: game.tick()
		var unique:={}
		for id in s.troops(): unique[s.cell(s.units[id])]=true
		assert(unique.size()==6 and s.bank[0]==80 and s.units[worker].load==0)
	assert(host.checksum()==guest.checksum())

func _init()->void:
	for kind in ["Gate","Ford","Hall"]: trial(kind)
	if not OS.get_cmdline_user_args().has("baseline"):
		crossing()
		print("Spacing ALL PASSED")
	quit()
