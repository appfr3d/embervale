extends SceneTree
const Sim=preload("res://sim/match.gd")

func _init()->void:
	for count in [200,500,1000]:
		var s:=Sim.new()
		for i in count-4: s.spawn(Sim.Valley.SPAWN[i%4])
		var start:=Time.get_ticks_usec()
		for id in s.units:
			s.order([id],"Move",Vector2i(13 if id%2 else 27,5))
		var orders:=Time.get_ticks_usec()
		var samples:Array[float]=[]
		for i in 100:
			var t:=Time.get_ticks_usec()
			s.step()
			samples.append((Time.get_ticks_usec()-t)/1000.0)
		samples.sort()
		print("%d movers | %.1f ms ordering | %.1f ms/tick mean | %.1f ms p95"%[count,(orders-start)/1000.0,samples.reduce(func(a:float,b:float)->float:return a+b,0.)/100.,samples[94]])
	quit()
