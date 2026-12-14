extends "res://ui/world.gd"
const Hud=preload("res://ui/hud.gd")
const Storage=preload("res://sim/storage.gd")
var hud:=Hud.new()
var held:Dictionary={}

var dragged:=false
var origin:=Vector2.ZERO
var last:=Vector2.ZERO
var zone:=""
var elapsed:=0.
var audio:=AudioStreamPlayer.new()
var groups:Dictionary={}
var last_tap:=0
var new_pending:=false
var slot:=1
var idle_index:=0
var boxing:=false
var settings:=ConfigFile.new()

func _ready()->void:
	if OS.has_feature("web"):
		get_window().content_scale_factor=maxf(1.,float(JavaScriptBridge.eval("window.devicePixelRatio || 1")))
	super()
	settings.load("user://preferences.cfg")
	hud.muted=settings.get_value("game","muted",false)
	slot=settings.get_value("game","slot",1)
	var layer:=CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	hud.game=self
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(audio)
	update_view(0)


func persist()->void:
	settings.set_value("game","muted",hud.muted)
	settings.set_value("game","slot",slot)
	settings.save("user://preferences.cfg")

func chime(hz:int)->void:
	if hud.muted: return
	var stream:=AudioStreamWAV.new()
	stream.mix_rate=16000
	stream.format=AudioStreamWAV.FORMAT_8_BITS
	var data:=PackedByteArray()
	data.resize(2400)
	for n in data.size():
		var t:=n/16000.
		data[n]=int(32*sin(TAU*t*hz)*exp(-25*t)+16*sin(TAU*t*hz*1.5)*exp(-32*t))&255
	stream.data=data
	audio.stream=stream
	audio.play()

func _process(delta:float)->void:
	hud.timeout-=delta
	if not hud.menu:
		camera+=Input.get_vector("ui_left","ui_right","ui_up","ui_down")*delta*550/zoom
		if not hud.paused:
			elapsed+=minf(delta,.25)*hud.speed
			while elapsed>=.05:
				var previously_won:=sim.won
				sim.step()
				if sim.won and not previously_won: print("Valley settled!")
				elapsed-=.05
				if sim.ticks%1200==0: Storage.save(sim,"auto")
			blend=elapsed*20
		if sim.event:
			hud.say(sim.event)
			chime(880 if sim.won else 660)
			sim.event=""
	update_view(delta)
	hud.box=Rect2(origin,last-origin).abs() if boxing else Rect2()
	hud.queue_redraw()

func choose(ids:Array,point:=Sim.NONE)->void:
	selected=ids
	focus=point
	placing=false
	candidate=Sim.NONE

func navigate(p:Vector2)->void:
	camera=project(((p-hud.chart.position-Vector2(4,4))/(hud.chart.size.x-8)*36-Vector2(.5,.5)))

func reset(s:Sim)->void:
	new_pending=false
	sim=s
	choose([1])
	camera=project(V.HOME)
	revision=-1
	hud.menu=false
	hud.paused=false
	groups.clear()
	elapsed=0
	resize()

func command(key:String)->void:
	chime(493)
	match key:
		"menu","resume","cancelmenu":
			new_pending=false
			hud.menu=not hud.menu
		"pause": hud.paused=not hud.paused
		"speed": hud.speed=1 if hud.speed==4 else hud.speed*2
		"slot":
			slot=slot%3+1
			persist()
		"save":
			hud.say("Match saved" if Storage.save(sim,"manual"+str(slot)) else "Storage unavailable")
			hud.menu=false
		"load","auto":
			var state:=Storage.load_slot("manual"+str(slot) if key=="load" else "auto")
			if state: reset(state)
			else:
				hud.menu=false
				hud.say("No saved match in this slot")
		"new":
			if new_pending:
				reset(Sim.new(randi_range(1,99999)))
				new_pending=false
			else:
				new_pending=true

		"sound":
			hud.muted=not hud.muted
			persist()
		"debug":
			debug=not debug
			hud.menu=false
		"help":
			hud.menu=false
			hud.goal_open=true
			hud.say("Drag to pan • Pinch to zoom • Tap to order")
		"goal","goods": hud.goal_open=not hud.goal_open
		"farm","house":
			blueprint="Farm" if key=="farm" else "Cottage"
			placing=true
			candidate=Sim.NONE
		"confirm":
			var result:=sim.build(selected,candidate,blueprint)
			hud.say(result)
			if result=="Foundation placed": placing=false
		"cancel": placing=false
		"idle":
			for offset in sim.units.size():
				idle_index=idle_index%sim.units.size()+1
				var id:=idle_index
				if sim.units[id].job=="Idle":
					choose([id])
					camera=project(sim.units[id].pos)
					return
			hud.say("All stewards busy")
		"all": choose(sim.units.keys())
		"deliver": sim.order(selected,"Deliver",V.HOME)
		"box": hud.box_mode=not hud.box_mode
		"stop": sim.order(selected,"Idle",Sim.NONE)
		"upgrade": hud.say(sim.upgrade(focus))
		"train": hud.say(sim.train())
		"hall":
			choose([],V.HOME)
			camera=project(V.HOME)

func tap(point:Vector2,right:=false)->void:
	var p:=tile(point)
	if placing:
		candidate=p
		return
	var local:=(point-screen/2)/zoom+camera
	var hit:Variant=null
	for i in range(picks.size()-1,-1,-1):
		var item:Array=picks[i]
		if item[0].has_point(local):
			if item[2]!=0 and right: continue
			if hit==null or item[2]!=0: hit=item
			if item[2]!=0: break
	if hit!=null:
		p=hit[1]
		if hit[2]:
			var id:int=hit[2]
			if Time.get_ticks_msec()-last_tap<350 and id in selected:
				choose(sim.units.keys().filter(func(k:int)->bool:return sim.units[k].pos.distance_to(sim.units[id].pos)<7))
			elif Input.is_key_pressed(KEY_SHIFT):
				if id in selected: selected.erase(id)
				else: selected.append(id)
			else: choose([id])
			last_tap=Time.get_ticks_msec()
			chime(520)
			return
	if not V.BOUNDS.has_point(p): return
	var job:="Move"
	if p==V.HOME:
		if not right:
			command("hall")
			return
		job="Deliver"
	elif sim.map.visible.has(p) and sim.map.nodes.has(p): job="Gather"
	elif sim.map.sites.has(p):
		if sim.map.sites[p]>=Sim.BUILD_TIME:
			choose([],p)
			return
		job="Build"
	if selected.is_empty():
		if focus==V.HOME and job=="Move" and not sim.map.grid.is_point_solid(p):
			sim.rally=p
			hud.say("Rally point set")
			marker=1
			cursor=p
		else: choose([],p)
		return
	if sim.order(selected,job,p):
		cursor=p
		marker=1.
		chime(392)
	else: hud.say("No clear route")

func begin(point:Vector2)->void:
	origin=point
	last=point
	dragged=false
	zone=hud.action(point)
	boxing=zone=="" and (hud.box_mode or Input.is_key_pressed(KEY_SHIFT))
	if zone=="map": navigate(point)

func drag(point:Vector2)->void:
	if point.distance_to(origin)>7: dragged=true
	if dragged and not boxing:
		if zone=="": camera-=(point-last)/zoom
		elif zone=="map": navigate(point)
	last=point

func finish(point:Vector2,right:=false)->void:
	if boxing and dragged:
		var area:=Rect2(origin,point-origin).abs()
		var ids:Array=[]
		for id in sim.units:
			var at:Vector2=(project(sim.units[id].pos)-camera-Vector2(0,18))*zoom+screen/2
			if area.has_point(at): ids.append(id)
		if ids.size(): choose(ids)
		hud.box_mode=false
		boxing=false
		return
	boxing=false
	if not dragged:
		if zone=="": tap(point,right)
		elif hud.action(point)==zone: command(zone)

func _input(e:InputEvent)->void:
	if e is InputEventScreenTouch:

		if e.pressed:
			held[e.index]=e.position
			if held.size()==1: begin(e.position)
			else:
				dragged=true
				boxing=false
		else:
			held.erase(e.index)
			if held.is_empty() and not e.canceled: finish(e.position)
	elif e is InputEventScreenDrag and held.has(e.index):
		if held.size()==2 and not hud.menu:
			var other:Vector2=held.values()[1 if held.keys()[0]==e.index else 0]
			zoom_at((e.position+other)/2,e.position.distance_to(other)/maxf(1.,held[e.index].distance_to(other)))
		elif held.size()==1: drag(e.position)
		held[e.index]=e.position
	elif e is InputEventMouse and e.device!=InputEvent.DEVICE_ID_EMULATION and held.is_empty():
		if e is InputEventMouseButton:
			if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
				if e.pressed: zoom_at(e.position,1.14 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1/1.14)
			elif e.pressed: begin(e.position)
			else: finish(e.position,e.button_index==MOUSE_BUTTON_RIGHT)
		elif e is InputEventMouseMotion:
			hud.hover=hud.action(e.position)
			if e.button_mask: drag(e.position)
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE:
			if placing: placing=false
			else: command("menu")
		elif not hud.menu:
			match e.keycode:
				KEY_SPACE: command("pause")
				KEY_H: command("hall")
				KEY_I: command("idle")
				KEY_F:
					if selected.size(): command("farm")
				KEY_B:
					if selected.size(): command("house")
				KEY_F3: command("debug")
				KEY_D: command("deliver")
				KEY_L: command("auto")
				_:
					if e.keycode in range(KEY_1,KEY_9+1):
						if e.ctrl_pressed: groups[e.keycode]=selected.duplicate()
						elif groups.has(e.keycode): choose(groups[e.keycode].duplicate())
