extends RefCounted
const SIZE := 60
const HOME := Vector2i(18,18)
const BOUNDS := Rect2i(0,0,SIZE,SIZE)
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
var farms := {} # Site cell to ticks since last harvest
var flowers := {}

func river(x: float) -> float:
	return 11.0 + sin(x*0.44 + seed_value%4)*1.25

func water(p: Vector2i) -> bool:
	if p.y>28: return absf(p.y-river(p.x)-22.)<1.34 and abs(p.x-27)>1 and abs(p.x-43)>1
	if p in START: return false
	return absf(p.y-river(p.x)) < 1.34 and abs(p.x-13)>1 and abs(p.x-27)>1

func _init(value: int) -> void:
	seed_value=value
	grid.region=BOUNDS
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	var rng:=RandomNumberGenerator.new()
	rng.seed=value
	var forest:=FastNoiseLite.new()
	forest.seed=value
	forest.frequency=0.105
	for x in SIZE:
		for y in SIZE:
			var p:=Vector2i(x,y)
			if water(p) or (abs(x-18)<=1 and abs(y-18)<=1):
				grid.set_point_solid(p)
				continue
			if rng.randf()<0.12:
				flowers[p]=rng.randf_range(10,20)
			# Keep the fords and a guaranteed ring around the starting economy clear.
			if p.distance_to(HOME)<6.3 or abs(x-13)<=1 or abs(x-27)<=1 or y==18 or abs(y-44)<=1 or abs(x-43)<=1:
				continue
			if forest.get_noise_2d(x,y)>0.14 and rng.randf()<0.77:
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
					if BOUNDS.has_point(p): area[p]=true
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

func route(a:Vector2i,b:Vector2i,radius:int)->Array:
	# Synchronous, no yields. Only the querying realm's completed gates open.
	if gates.is_empty(): return find_route(a,b,radius)
	for gate in gates: grid.set_point_solid(gate,false)
	var path:=find_route(a,b,radius)
	for gate in gates: grid.set_point_solid(gate,true)
	return path

func find_route(a: Vector2i,b: Vector2i,radius: int) -> Array:
	if not BOUNDS.has_point(b):
		return []
	var choices:Array[Vector2i]=[]
	for x in range(-radius,radius+1):
		for y in range(-radius,radius+1):
			var p:=b+Vector2i(x,y)
			if BOUNDS.has_point(p) and not grid.is_point_solid(p):
				choices.append(p)
	choices.sort_custom(func(l:Vector2i,r:Vector2i)->bool: return a.distance_squared_to(l)<a.distance_squared_to(r))
	for p in choices:
		var path:=grid.get_id_path(a,p)
		if path.size():
			return path
	return []
