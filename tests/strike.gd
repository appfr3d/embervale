extends SceneTree
const Strike=preload("res://ui/strike.gd")
const Online=preload("res://sim/online.gd")

func _init()->void:
	var options:={"humans":2,"bots":0,"realm":2,"map":2,"seed":117,"difficulty":2,"size":60,"names":["Oak","Ash"]}
	var on:=Online.new(options,0)
	var off:=Online.new(options,0)
	for game:Online in [on,off]:
		var s:=game.root
		var e:RefCounted=s.rival
		s.ticks=s.Night.DARK
		e.ticks=s.ticks
		assert(s.darkness==4)
		var id:int=e.next_id
		e.spawn(s.home+Vector2i(4,0),"Rider")
		var rider:Dictionary=e.units[id]
		var point:Vector2=rider.pos
		s.War.hit(s,e,Vector2(s.home),id,10,"Archer")
		assert(rider.hp==rider.max_hp-10)
		rider.pos+=Vector2.RIGHT
		s.War.hit(s,e,Vector2(s.home),id,999,"Archer")
		assert(not e.units.has(id))
		if game==on:
			var event:Array=s.impacts[0]
			assert(event[2]==point and s.impacts[1][2]==point+Vector2.RIGHT)
			s.refresh()
			assert(Strike.revealed(event,s.map.visible))
			var fog:=s.map.visible.duplicate()
			for i in [0,2,4]:
				fog.erase(s.home+Vector2i(i,0))
				assert(not Strike.revealed(event,fog))
				fog=s.map.visible.duplicate()
		else: s.impacts.clear()
		s.refresh()
		for i in 20: game.tick()
	assert(on.checksum()==off.checksum())
	print("Strike snapshots, night fog and outcome parity ALL PASSED")
	quit()
