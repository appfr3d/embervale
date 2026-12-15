extends SceneTree
# Open, level ground on the east road. Use the ordinary auto-acquisition loop.
const Sim=preload("res://sim/match.gd")

func _init()->void:
	for role in ["Guard","Rider","Archer"]:
		var rival_role:="Rider" if role=="Guard" else ("Guard" if role=="Archer" else "Archer")
		for group in [[1,1],[4,4],[4,6],[6,4]]:
			var s:=Sim.new()
			s.start_war(1 if role=="Archer" else 0,2 if role=="Guard" else 1)
			var e:RefCounted=s.rival
			s.units.clear()
			e.units.clear()
			for x in range(17,29):
				for y in range(21,29): s.map.grid.set_point_solid(Vector2i(x,y),false)
			for side in [s,e]:
				var count:int=group[0] if side==s else group[1]
				for i in count: side.spawn(Vector2i(19 if side==s else 24,22+i),role if side==s else rival_role)
				side.refresh()
			for tick in 400:
				s.War.advance(s,e)
				s.War.advance(e,s)
				s.economy()
				e.economy()
				if s.units.is_empty() or e.units.is_empty(): break
			print(role," v ",rival_role," ",group," survivors ",s.units.size(),"/",e.units.size()," ticks ",s.ticks)
	quit()
