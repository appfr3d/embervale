extends "res://ui/game.gd"
# Offline only. Camera and action clocks are indexed by output frame.
var timeline:Dictionary
var frame:=0
var next_action:=0
var clock:=0.0

func _ready()->void:
	super()
	set_process_input(false)
	var args:=OS.get_cmdline_user_args()
	var source:=args[0] if args.size() else "res://cinema/valley.json"
	timeline=JSON.parse_string(FileAccess.get_file_as_string(source))
	if timeline.get("replay","")=="siege":
		demo=Siege.new()
		reset(demo.s)
	else: reset(Sim.new(int(timeline.seed)))
	# Offline rally shot. Each file marches toward its own waypoint.
	for row:Array in timeline.get("formation",[]):
		var origin:=Vector2i(row[0],row[1])
		for offset in row[2].size():
			var cell:=origin+Vector2i(offset,0)
			if sim.map.blocked(cell):
				push_error("Blocked formation cell "+str(cell))
				get_tree().quit(1)
				return
			var id:int=sim.next_id
			sim.spawn(cell,row[2][offset])
			sim.order([id],"Move",Vector2i(cell.x,30))
	hud.setup=false
	if timeline.has("stock"): sim.bank=timeline.stock.map(func(n:float)->int:return int(n))
	choose([])
	hud.visible=false
	hud.timeout=0

func cue(a:Array)->void:
	# Stage the offline assault after the seek, then let normal combat take over.
	if a[1]=="assault":
		for id in sim.troops():
			if sim.units[id].role=="Ram":
				sim.targets.erase(id)
				sim.units.erase(id)
		var squad:Array=[]
		for entry:Array in a[2]:
			var origin:=Vector2i(entry[0],entry[1])
			if sim.map.blocked(origin):
				push_error("Blocked assault cell "+str(origin))
				get_tree().quit(1)
				return
			squad.append(sim.next_id)
			sim.spawn(origin,entry[2])
		sim.refresh()
		Sim.War.march(sim,squad,Vector2i(a[3],a[4]))
		return
	if a[1]=="seek":
		var target:=roundi(a[2]*20.)
		if not demo or target<sim.ticks:
			push_error("Seek requires forward replay time")
			get_tree().quit(1)
			return
		while sim.ticks<target and sim.result=="": demo.advance()
		clock=0.
		return
	var p:=Vector2i(a[2],a[3]) if a.size()>=4 else Sim.NONE
	var ids:Array=a[4].map(func(n:float)->int:return int(n)) if a.size()>4 else []
	var response:=""
	match a[1]:
		"Farm","Cottage": response=sim.build(ids,p,a[1])
		"Gather","Move","Build","Idle":
			if not sim.order(ids,a[1],p): response="Order failed"
		"upgrade": response=sim.upgrade(p)
		"train": response=sim.train()
		"select": choose(ids,p)
		"hud": hud.visible=a[2]
		"speed": timeline.speed=a[2]
		_: response="Unknown cue"
	if response!="" and response not in ["Foundation placed","Steward queued"] and not response.begins_with("Upgrading"):
		push_error("Cue %s failed • %s"%[a,response])
		get_tree().quit(1)

func _process(_delta:float)->void:
	var fps:float=timeline.fps
	var t:=frame/fps
	if frame>=roundi(timeline.seconds*fps):
		get_tree().quit()
		return
	while next_action<timeline.actions.size() and timeline.actions[next_action][0]<=t:
		cue(timeline.actions[next_action])
		next_action+=1
	clock+=timeline.speed*20./fps
	while clock>=1:
		if demo and sim.result=="": demo.advance()
		elif not demo: sim.step()
		clock-=1
	blend=clock if sim.result=="" else 0.
	var keys:Array=timeline.camera
	var i:=0
	while i+1<keys.size() and keys[i+1][0]<=t: i+=1
	var a:Array=keys[i]
	var b:Array=keys[mini(i+1,keys.size()-1)]
	var k:=0. if a==b or b.size()>4 else smoothstep(a[0],b[0],t)
	camera=project(Vector2(a[1],a[2]).lerp(Vector2(b[1],b[2]),k))
	zoom=lerpf(a[3],b[3],k)*screen.x/1280.
	update_view(1./fps)
	hud.queue_redraw()
	frame+=1
