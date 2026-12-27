extends RefCounted
const SIZE := 60
const HOME := Vector2i(18,18)
const SIZES:=[60,80,100]
const LANDS:=["River Valley","Mirror Lakes","Wildwood","Frontier"]
var extent:int
var bounds:Rect2i
var layout:int
var seats:Array[Vector2i]=[HOME]
var lakes:Array[Vector3]=[]
var marsh:=FastNoiseLite.new()
var water_cells:={}
var handmade:=false
var roads:={}
var keep:=Vector2i(-1,-1)
var keep_radius:=6.5
var corridors:={}
# Shared geometry revision, private reachability (each realm has its own gates).
var changes:=[0]
var checked:=-1
var connected:={}


const SPAWN := [Vector2i(17,20),Vector2i(19,20),Vector2i(20,18),Vector2i(20,16)]
const START := [Vector2i(13,19),Vector2i(16,23),Vector2i(20,14)]
const NAMES := ["Timber","Stone","Gold","Food"]
var seed_value: int
var nodes := {}
# The common collision grid always has closed gates between route requests.
var gates:={}
var grid := AStarGrid2D.new()
var visible := {}
var explored := {}
var sites := {}
var farms := {} # Legacy save key for all producing sites, in ticks since harvest
var flowers := {}

func river(x: float) -> float:
	return 11.0 + sin(x*0.44 + seed_value%4)*1.25

func water(p:Vector2i)->bool:
	return water_cells.has(p)

# Signed shoreline distance in cells. The renderer samples the same field.
func shore(p:Vector2)->float:
	if handmade: return -1. if water(Vector2i(p.round())) else 2.
	var d:=9.
	if layout==0:
		var south:=p.y>extent*.47
		var bank:=river(p.x)+(extent*.55-11. if south else 0.)
		var ford:=minf(absf(p.x-(extent-17. if south else 13.)),absf(p.x-extent*.45))
		d=maxf(absf(p.y-bank)-1.34,1.41-ford)
	elif layout==3:
		d=(.25-marsh.get_noise_2d(p.x,p.y))*8.
	else:
		for lake in lakes:
			d=minf(d,p.distance_to(Vector2(lake.x,lake.y))-lake.z)
		d+=marsh.get_noise_2d(p.x,p.y)*1.7
	if d<2.:
		for seat in seats:
			d=maxf(d,(6.25 if seat==HOME else 8.4)-p.distance_to(seat))
		if layout or extent!=SIZE or seats.size()>=3:
			# A broad causeway links every start to the interior.
			for seat in seats:
				var a:=Vector2(seat)
				var b:=Vector2.ONE*extent*.5
				d=maxf(d,1.65-p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b)))
	if keep.x>=0: d=maxf(d,keep_radius-p.distance_to(keep))
	return d

func _init(value:int,side:int=SIZE,style:int=0,opponents:int=1,shared:RefCounted=null)->void:
	seed_value=value
	extent=side
	layout=style
	bounds=Rect2i(0,0,side,side)
	if opponents==4:
		# Spread starts around the outside of the central objective.
		var near_edge:=roundi(side*.60)
		seats.append_array([Vector2i(side-13,13),Vector2i(side-11,near_edge),Vector2i(near_edge,side-11),Vector2i(13,side-13)])
	elif opponents==3:
		seats.append_array([Vector2i(side-18,18),Vector2i(side-18,side-18),Vector2i(18,side-18)])
	elif opponents==2:
		seats.append(Vector2i(side-11,15))
		seats.append(Vector2i(roundi(side*.53),side-11))
	else:
		seats.append(Vector2i(side-11,side-11))
	marsh.seed=value
	marsh.frequency=.073
	if shared:
		grid=shared.grid
		changes=shared.changes
		nodes=shared.nodes
		water_cells=shared.water_cells
		lakes=shared.lakes
		return
	var features:=RandomNumberGenerator.new()
	features.seed=value+31
	if style==1 or style==2:
		for i in (5 if style==1 else 9):
			var center:=Vector2.ONE*side*.5+Vector2.from_angle(i*2.4+value%7)*side*features.randf_range(.18,.43)
			lakes.append(Vector3(center.x,center.y,side*features.randf_range(.07,.145)*(1. if style==1 else .48)))
	if style or side!=SIZE or opponents>=2:
		for seat in seats:
			var start:=Vector2(seat)
			var end:=Vector2.ONE*side*.5
			for i in side:
				var cell:=Vector2i(start.lerp(end,i/float(side)).round())
				for x in range(-1,2):
					for y in range(-1,2): corridors[cell+Vector2i(x,y)]=true
	grid.region=bounds
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	var rng:=RandomNumberGenerator.new()
	rng.seed=value
	var forest:=FastNoiseLite.new()
	forest.seed=value
	forest.frequency=0.105
	for x in extent:
		for y in extent:
			var p:=Vector2i(x,y)
			if shore(Vector2(p))<0.: water_cells[p]=true
			if water(p) or (abs(x-18)<=1 and abs(y-18)<=1):
				grid.set_point_solid(p)
				continue
			if rng.randf()<0.12:
				flowers[p]=rng.randf_range(10,20)
			# Keep the fords and a guaranteed ring around the starting economy clear.
			if p.distance_to(HOME)<6.3 or corridors.has(p): continue
			if corridors.is_empty():
				if abs(x-13)<=1 or abs(x-27)<=1 or y==18 or abs(y-44)<=1 or abs(x-43)<=1: continue
			elif layout==0:
				var south:=y>extent*.47
				if absf(y-river(x)-(extent*.55-11. if south else 0.))<4. and minf(absf(x-(extent-17. if south else 13.)),absf(x-extent*.45))<2.: continue
			if forest.get_noise_2d(x,y)>(.025 if layout==2 else (.26 if layout==1 else .14)) and rng.randf()<0.77:
				add_node(p,0,rng.randi_range(2,3))
			elif rng.randf()<0.052:
				var k:=rng.randi_range(1,2)
				add_node(p,k,k+3)
	for k in START.size():
		var p:Vector2i=START[k]
		add_node(p,k,[2,4,5][k])
		for offset in [Vector2i(-1,0),Vector2i(0,1),Vector2i(-1,1)]:
			var q:Vector2i=p+offset
			if not grid.is_point_solid(q) and q.distance_to(HOME)>4.8 and (k==0 or offset.x==-1 and offset.y==0):
				add_node(q,k,3 if k==0 else k+3)
	for p in [Vector2i(12,15),Vector2i(14,14),Vector2i(21,24),Vector2i(22,24),Vector2i(24,15),Vector2i(25,15)]:
		if not grid.is_point_solid(p):
			add_node(p,0,rng.randi_range(2,3))

	# Protect the silhouette of exposed seams in the opening clearing.
	for p in nodes.keys():
		if not nodes.has(p) or nodes[p].kind==0 or p.distance_to(HOME)>9: continue
		for delta in [Vector2i(1,0),Vector2i(0,1),Vector2i(1,1),Vector2i(2,1),Vector2i(1,2),Vector2i(2,2)]:
			var q:Vector2i=p+delta
			if nodes.has(q) and nodes[q].kind==0 and not q in START:
				nodes.erase(q)
				grid.set_point_solid(q,false)
	# Choose species after layout so art changes never shift the economy.
	for p in nodes:
		if nodes[p].kind!=0: continue
		# Large contiguous stands, with broadleaf trees along the river.
		var upland:bool=forest.get_noise_2d(p.x*.41+91,p.y*.41)<0 or p.y>21
		var conifer:bool=upland and absf(p.y-river(p.x))>4 and p.x>14
		nodes[p].sprite=(40 if conifer else 32)+rng.randi_range(0,7)

func add_node(p: Vector2i,k: int,sprite: int) -> void:
	nodes[p]={"kind":k,"sprite":sprite,"amount":[70,100,90][k]}
	grid.set_point_solid(p)

# Cache only the disks used on the last refresh. Shared occupied cells
# contribute one disk, and abandoned scouting positions leave the cache.
var disks:={}
func reveal(sources:Array)->void:
	var next:={}
	visible.clear()
	for source in sources:
		var center:Vector2i=source[0]
		var radius:int=source[1]
		var key:=Vector3i(center.x,center.y,radius)
		if next.has(key): continue
		var area:Dictionary
		if disks.has(key):
			area=disks[key]
		else:
			area={}
			for x in range(-radius,radius+1):
				var half:=floori(sqrt(radius*radius-x*x))
				for y in range(-half,half+1):
					var p:=center+Vector2i(x,y)
					if bounds.has_point(p): area[p]=true
		next[key]=area
		visible.merge(area)
	explored.merge(visible)
	disks=next

func blocked(p:Vector2i)->bool:
	return grid.is_point_solid(p) and not gates.has(p)

func can_step(a:Vector2i,b:Vector2i)->bool:
	if blocked(b): return false
	if a.x==b.x or a.y==b.y: return true
	return not blocked(Vector2i(a.x,b.y)) and not blocked(Vector2i(b.x,a.y))

func block(p:Vector2i,solid:=true)->void:
	grid.set_point_solid(p,solid)
	changes[0]+=1

func open_gate(p:Vector2i)->void:
	gates[p]=true
	checked=-1

# A closed curtain can strand an entire attacking army. Cache the reachable
# side after the first failed search instead of running A* to every Hall edge.
func remember_area(from:Vector2i)->void:
	connected.clear()
	checked=changes[0]
	var todo:Array[Vector2i]=[from]
	connected[from]=true
	var i:=0
	while i<todo.size():
		var p:=todo[i]
		i+=1
		for dir in [Vector2i.LEFT,Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN]:
			var q:Vector2i=p+dir
			if bounds.has_point(q) and not connected.has(q) and not grid.is_point_solid(q):
				connected[q]=true
				todo.append(q)

func partial(a:Vector2i,b:Vector2i)->Array:
	for gate in gates: grid.set_point_solid(gate,false)
	var path:=grid.get_id_path(a,b,true)
	for gate in gates: grid.set_point_solid(gate,true)
	if path.size()<2: return []
	return path

func route(a:Vector2i,b:Vector2i,radius:int)->Array:
	# Synchronous, no yields. Only the querying realm's completed gates open.
	if gates.is_empty(): return find_route(a,b,radius)
	for gate in gates: grid.set_point_solid(gate,false)
	var path:=find_route(a,b,radius)
	for gate in gates: grid.set_point_solid(gate,true)
	return path

func find_route(a: Vector2i,b: Vector2i,radius: int) -> Array:
	if not bounds.has_point(b):
		return []
	var choices:Array[Vector2i]=[]
	for x in range(-radius,radius+1):
		for y in range(-radius,radius+1):
			var p:=b+Vector2i(x,y)
			if bounds.has_point(p) and not grid.is_point_solid(p):
				choices.append(p)
	choices.sort_custom(func(l:Vector2i,r:Vector2i)->bool: return a.distance_squared_to(l)<a.distance_squared_to(r))
	for p in choices:
		if checked==changes[0] and connected.has(a)!=connected.has(p): continue
		var path:=grid.get_id_path(a,p)
		if path.size(): return path
		if not grid.is_point_solid(a) and (checked!=changes[0] or not connected.has(a)):
			remember_area(a)
	return []
