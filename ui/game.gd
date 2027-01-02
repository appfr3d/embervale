extends "res://ui/world.gd"
const Hud=preload("res://ui/hud.gd")
const Storage=preload("res://sim/storage.gd")
const Siege=preload("res://sim/siege.gd")
var demo:Siege
const Editor=preload("res://ui/cartographer.gd")
var editor:Editor
var testing:=false
const Online=preload("res://sim/online.gd")
var online:Online
var rooms:JavaScriptObject
var waiting:=false
var frames:Array=[]
var room_name:=""

const WebProfile=preload("res://ui/web_profile.gd")
var profiler:WebProfile
var hud:=Hud.new()
var held:Dictionary={}

var dragged:=false
var gathering:=false
var queue_orders:=false
var attack_move:=false
var tactic:=""
var patrol_start:=Sim.NONE
var fresh_seed:=73
var origin:=Vector2.ZERO
var last:=Vector2.ZERO
var zone:=""
var press_started:=0
var elapsed:=0.
var mixer:=preload("res://ui/mixer.gd").new()
var score:=preload("res://ui/score.gd").new()
var sounds:={}
var cues:=preload("res://ui/cues.gd").new()
var hall_alarm:=false
var theft_alarm:=false
var touch_screen:=false
var suspended:=false
var redraw_needed:=true
var view_clock:=0.
var frame_budget:=0.
var pending_delta:=0.
var backdrop_clock:=0.
var hud_clock:=0.
const TOUCH_FRAME:=1./20.
const TOUCH_AUTOSAVE:=300 # 15 game seconds
const DESKTOP_AUTOSAVE:=1200
var last_tap:=0
const Drill=preload("res://ui/first_siege.gd")
var drill:Drill
var drill_ready:=false
var restart_lesson:=false
var new_pending:=false
var rubble_focus:=false
var slot:=1
var last_worker:=0
var previous_army:Array=[]
var battle_view:=Vector2.ZERO
var boxing:=false
var settings:=ConfigFile.new()

func lobby()->void:
	if not rooms: return
	held.clear()
	zone=""
	waiting=true
	rooms.open(JSON.stringify({"seed":fresh_seed,"realm":hud.faction,"map":hud.map_choice,"size":V.SIZES[hud.size_choice],"difficulty":hud.difficulty}))

func leave_room(message:String)->void:
	rooms.stop()
	online=null
	frames.clear()
	reset(Sim.new(fresh_seed))
	hud.setup=true
	hud.home_page="main"
	preview_realm()
	hud.say(message)

func check_room()->void:
	if waiting:
		var payload:String=rooms.takeStart()
		if payload!="":
			var options:Dictionary=JSON.parse_string(payload)
			online=Online.new(options.config,int(options.seat))
			room_name=options.config.room
			online.local.match_id=Crypto.new().generate_random_bytes(16).hex_encode()
			reset(online.local)
			hud.speed=1
			hud.box_mode=false
			debug=false
			hud.say("You command "+sim.banner())
		waiting=rooms.visible()
		if not waiting: redraw_needed=true
	if online:
		var issue:String=rooms.problem()
		if issue!="": leave_room(issue)

func submit(kind:String,point:=Sim.NONE,arg:="",extra:Variant=0)->void:
	if sim.eliminated: return
	rooms.post(JSON.stringify([kind,selected,point.x,point.y,arg,extra]))

func autosave()->bool:
	return hud.campaign.save() if hud.in_campaign() else Storage.save(sim,"auto")

func record_result()->void:
	if hud.in_campaign():
		if hud.campaign.save(): print("Campaign result ",hud.campaign.entry.id," ",sim.result)
		return
	hud.ceremony=1.8
	hud.timeline_page=-1
	if not demo and not testing and not drill: hud.career.finish(sim)

func network_step(delta:float)->void:
	if sim.result!="": return
	var host:=sim.seat==0
	if not host:
		rooms.progress(online.clock)
		var batch:Array=JSON.parse_string(rooms.takeFrames())
		frames.append_array(batch)
	elapsed=minf(.5,elapsed+minf(delta,.25))
	if frames.size()>2: elapsed=maxf(elapsed,minf(.5,frames.size()*.08))
	while elapsed+1e-9>=.05:
		if online.clock%2==0:
			var check:=online.checksum() if online.clock%160==0 else 0
			var moves:Array
			if host:
				moves=JSON.parse_string(rooms.turn(online.clock,check))
			else:
				if frames.is_empty():
					elapsed=minf(.05,elapsed)
					break
				var frame:Array=frames.pop_front()
				if int(frame[0])!=online.clock or int(frame[2])!=check:
					leave_room("Out of sync • please start a new room")
					return
				moves=frame[1]
			for move in moves:
				var feedback:=online.execute(int(move[0]),move[1])
				if feedback!="" and (int(move[0])==sim.seat or move[1][0]=="resign"):
					hud.say(feedback)
					if move[1][0]=="demolish" and focus==Vector2i(int(move[1][2]),int(move[1][3])) and not sim.map.sites.has(focus):
						choose([])
					if feedback in ["Foundation placed","Wall started","Bridge started","Debris cleared"]:
						placing=false
						rubble_focus=false
						if feedback=="Debris cleared": choose([])
		online.tick()
		elapsed-=.05
		if sim.eliminated:
			choose([])
			hud.palette=false
			hud.box_mode=false
		if sim.result!="":
			choose([])
			hud.palette=false
			hud.menu=false
			hud.queue_redraw()
			record_result()
			rooms.finished()
			break
	blend=clampf(elapsed*20,0,1)

func online_command(key:String)->bool:
	if key=="again":
		leave_room("Left multiplayer")
		return true
	if key=="new":
		if new_pending: leave_room("Left multiplayer")
		else: new_pending=true
		return true
	if key in ["pause","speed","save","load","auto","slot","debug","watch","start","peace"]:
		hud.say("Live match • time keeps running")
		return true
	if key.begins_with("hire:"):
		submit("train",focus,key.substr(5))
		return true
	match key:
		"train": submit("train",sim.home,"Steward")
		"hold": submit("hold")
		"stop": submit("order",Sim.NONE,"Idle")
		"deliver": submit("order",sim.home,"Deliver")
		"release": submit("station",focus)
		"upgrade","repair","clear","mend": submit(key,focus)
		"confirm":
			if blueprint in ["Wall","Bridge"]:
				if blueprint=="Bridge" and wall_points.size()!=2: hud.say("Choose two banks")
				elif wall_points.is_empty(): hud.say("Choose a wall line")
				else:
					var bends:=[]
					for p:Vector2i in wall_points.slice(1 if wall_points.size()>1 else 0):
						bends.append(p.y*sim.map.extent+p.x)
					submit(("queue_" if queue_orders else "")+blueprint.to_lower(),wall_points.front(),"",bends)
			else: submit("queue_build" if queue_orders else "build",candidate,blueprint)
		_: return false
	return true


func _ready()->void:
	if OS.has_feature("web"):
		touch_screen=bool(JavaScriptBridge.eval("navigator.maxTouchPoints > 0"))
		var ratio:float=JavaScriptBridge.eval("document.querySelector('canvas').width / Math.max(1,document.querySelector('canvas').clientWidth)")
		get_window().content_scale_factor=maxf(1.,roundf(ratio*100.)/100.)
	else:
		touch_screen=OS.has_feature("mobile")
	if touch_screen:
		Engine.max_fps=60 # Allow responsive drags. Quiet frames are paced below.
		OS.low_processor_usage_mode=true
	super()
	settings.load("user://preferences.cfg")
	reduced_effects=settings.get_value("display","reduced",false)
	battery_saver=settings.get_value("display","battery",false)
	add_child(mixer)
	mixer.restore(settings)
	cues.setup(mixer)
	score.setup(mixer)
	if not OS.has_feature("web") and DisplayServer.get_name()!="headless": score.unlock()
	slot=settings.get_value("game","slot",1)
	var layer:=CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	hud.game=self
	hud.faction=settings.get_value("game","realm",0)
	hud.opponent=settings.get_value("game","foe",1)
	hud.difficulty=settings.get_value("game","difficulty",1)
	hud.map_choice=clampi(settings.get_value("game","map",0),0,4)
	hud.size_choice=clampi(settings.get_value("game","size",0),0,2)
	hud.foes=clampi(settings.get_value("game","foes",1),1,4)
	if hud.foes>2: hud.size_choice=maxi(1,hud.size_choice)
	fresh_seed=randi_range(1,99999)
	hud.setup=true
	hud.home_page="main"
	preview_realm()
	if OS.has_feature("web"):
		rooms=JavaScriptBridge.get_interface("EmberRooms")
		if rooms:
			var requested:=int(rooms.seed())
			if requested>0: fresh_seed=requested
		if rooms and rooms.invited(): lobby()
		elif JavaScriptBridge.eval("window.EmberSiegeReplay === true"): command("watch")
	hud.scale_index=clampi(settings.get_value("game","hud_scale",1),0,2)
	hud.layout()
	get_viewport().size_changed.connect(hud.layout)
	update_view(0)


func preview_realm()->void:
	sim.faction=hud.faction
	sim.side_color=Color(sim.realm().color)
	sim.health[sim.home]=sim.hall_hp()
	sim.refresh()

func persist()->void:
	mixer.store(settings)
	settings.set_value("display","reduced",reduced_effects)
	settings.set_value("display","battery",battery_saver)
	settings.set_value("game","hud_scale",hud.scale_index)
	settings.set_value("game","slot",slot)
	settings.set_value("game","realm",hud.faction)
	settings.set_value("game","foe",hud.opponent)
	settings.set_value("game","difficulty",hud.difficulty)
	settings.set_value("game","map",hud.map_choice)
	settings.set_value("game","size",hud.size_choice)
	settings.set_value("game","foes",hud.foes)
	settings.save("user://preferences.cfg")

func chime(hz:int)->void:
	if mixer.muted or (cues.horn and cues.horn.playing): return
	var audio:=mixer.effects
	if sounds.has(hz):
		audio.stream=sounds[hz]
		audio.play()
		return
	var stream:=AudioStreamWAV.new()
	stream.mix_rate=16000
	stream.format=AudioStreamWAV.FORMAT_8_BITS
	var data:=PackedByteArray()
	data.resize(2400)
	for n in data.size():
		var t:=n/16000.
		data[n]=int(32*sin(TAU*t*hz)*exp(-25*t)+16*sin(TAU*t*hz*1.5)*exp(-32*t))&255
	stream.data=data
	sounds[hz]=stream
	audio.stream=stream
	audio.play()

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		if touch_screen and is_node_ready() and not suspended:
			suspended=true
			pending_delta=0.
			held.clear()
			zone=""
			if placing and blueprint in ["Wall","Bridge"]: preview_wall(wall_points)
			if editing: editor.end_stroke()
			boxing=false
			if not editing and not drill and not testing and not online and not demo and not hud.setup and sim.result=="" and sim.ticks>0:
				if not autosave(): hud.say(SAVE_FAILED)
				hud.paused=true
	elif what==NOTIFICATION_APPLICATION_RESUMED or what==NOTIFICATION_APPLICATION_FOCUS_IN:
		suspended=false
		redraw_needed=true

const SAVE_FAILED:="Save failed. Free space and retry."

func _process(delta:float)->void:
	if suspended: return
	if hud.showing_match!=(not hud.setup and not editing): hud.layout()
	cues.clock+=delta
	score.advance(sim,hud.setup or editing or waiting,cues.danger_until>cues.clock,inverse(camera),delta)
	if editing:
		var showing:=hud.timeout>0
		hud.timeout=maxf(hud.timeout-delta,0.)
		if redraw_needed or screen!=get_viewport_rect().size or (showing and hud.timeout<=0):
			editor.flush()
			update_view(delta)
			hud.queue_redraw()
			redraw_needed=false
		return
	if waiting or online: check_room()
	if waiting: return
	if hud.setup and hud.home_page:
		backdrop_clock+=delta
		if not redraw_needed and screen==get_viewport_rect().size and backdrop_clock<(.25 if battery_saver else .083): return
		hud.timeout=maxf(0.,hud.timeout-backdrop_clock)
		backdrop_clock=0.
		redraw_needed=false
		var t:=Time.get_ticks_msec()*.001
		var portrait:=screen.y>screen.x
		var offset:=Vector2(0,screen.y*.24) if portrait else Vector2(screen.x*.22,0)
		camera=project(sim.home)+(offset+Vector2(12*sin(t*.22),5*cos(t*.29)))/zoom
		update_view(delta)
		if not simple_effects: material_ground.set_shader_parameter("water_time",t)
		hud.queue_redraw()
		return
	var refresh_hud:=true
	var moving:=not held.is_empty() or boxing or Input.get_vector("ui_left","ui_right","ui_up","ui_down")!=Vector2.ZERO
	var changed:=redraw_needed or screen!=get_viewport_rect().size
	if touch_screen:
		var stopped:=hud.ceremony<=0 and (hud.setup or (not online and (hud.palette or hud.menu or hud.mission_open or hud.paused)) or sim.result!="")
		if stopped and not changed and not moving and hud.timeout<=0 and marker<=0:
			pending_delta=0.
			frame_budget=0.
			return
		# Browser callbacks can run at the display refresh rate regardless of
		# Engine.max_fps. Keep accumulated game time when skipping a redraw.
		frame_budget+=delta
		pending_delta+=delta
		if not changed and not moving and frame_budget+.0001<TOUCH_FRAME: return
		frame_budget=maxf(0.,frame_budget-TOUCH_FRAME) if frame_budget<2.*TOUCH_FRAME else 0.
		delta=pending_delta
		pending_delta=0.
		hud_clock+=delta
		refresh_hud=changed or moving or hud_clock>=.20 or (hud.timeout>0. and hud.timeout<=delta)
	redraw_needed=false
	hud.timeout-=delta
	if hud.ceremony>0:
		hud.ceremony=maxf(0.,hud.ceremony-delta)
		refresh_hud=true
	if online: network_step(delta)
	if not hud.menu and not hud.mission_open and not hud.setup and not hud.palette:
		if not drill: camera+=Input.get_vector("ui_left","ui_right","ui_up","ui_down")*delta*550/zoom
		if not online and not hud.paused and sim.result=="":
			var lesson_active:=sim.guided and sim.river.is_empty() and not sim.scenario.is_empty()
			var previous_count:int=sim.scenario.done.size() if lesson_active else 0
			var previous_tick:=sim.ticks
			elapsed+=minf(delta,.25)*(Drill.SPEED if drill else 12 if demo else hud.speed)
			while elapsed+1e-9>=.05:
				var previously_won:=sim.won
				if drill:
					drill.advance()
				elif demo: demo.advance()
				else:
					var before:=Time.get_ticks_usec() if profiler else 0
					sim.step()
					if profiler and profiler.sample(sim,before): profiler=null
				if sim.won and not previously_won and not has_mission(): print("Victory by Crown" if sim.crown and sim.crown.winner>=0 else "Victory by conquest" if sim.conquest else "Valley settled!")
				if sim.result!="":
					record_result()
					refresh_hud=true
					choose([])
					hud.box_mode=false
					if sim.won and not hud.in_campaign(): camera=project(sim.last_hall)
					elapsed=0
					break
				elapsed=maxf(0.,elapsed-.05)
				if not drill and not testing and not demo and sim.ticks%(TOUCH_AUTOSAVE if touch_screen else DESKTOP_AUTOSAVE)==0:
					if not autosave(): hud.say(SAVE_FAILED)
			if lesson_active and sim.scenario.done.size()>previous_count:
				if sim.won:
					hud.mission_open=true
					refresh_hud=true
					if not autosave(): sim.event=SAVE_FAILED
				else:
					for rule in sim.scenario.definition.objectives:
						if sim.scenario.done.get(rule.id,-1)>previous_tick:
							sim.event="Complete • "+Hud.Lesson.task(rule)
							break
			if demo and demo.launched and sim.result=="":
				var army:=sim.troops(false)
				if army.size():
					var lead:Vector2=sim.units[army[0]].pos
					if sim.map.visible.has(sim.rival.home) and lead.distance_to(sim.rival.home)<7: lead=Vector2(sim.rival.home)
					camera=camera.lerp(project(lead),minf(delta*7,1.))
			blend=1. if drill and not drill.running else elapsed*20
		var new_alarm:=(sim.hall_warning and not hall_alarm) or (sim.theft_warning and not theft_alarm)
		if hall_alarm!=sim.hall_warning or theft_alarm!=sim.theft_warning:
			hall_alarm=sim.hall_warning
			theft_alarm=sim.theft_warning
			refresh_hud=true
			if new_alarm and not demo: cues.play("horn")
		cues.observe(sim,inverse(camera))
		if sim.crown_notice:
			if sim.result=="": sim.event=sim.crown_notice
			sim.crown_notice=""
		if sim.event:
			refresh_hud=true
			hud.say(sim.event)
			if not demo and not new_alarm:
				if sim.event.begins_with("+"): cues.play("delivery")
				else: chime(880 if sim.won else 660)
			sim.event=""
	if sim.result!="" or sim.eliminated:
		hud.choices=[]
		hud.group_mode=""
		clear_formation()
	if hud.demolition and sim.structures.get(focus)!=hud.demolition:
		hud.demolition=""
		refresh_hud=true
	var prior_size:=selected.size()
	for i in range(selected.size()-1,-1,-1):
		if not sim.units.has(selected[i]) or sim.units[selected[i]].job=="Garrison":
			selected.remove_at(i)
			refresh_hud=true
	if tactic!="" and selected.is_empty(): clear_formation()
	if formation!="" and prior_size!=selected.size():
		if selected.is_empty(): clear_formation()
		else: preview_slots()
	if drill:
		frame_drill(delta)
		refresh_hud=true
	# Throttle only quiet world redraws. Commands and simulation still run above.
	view_clock+=delta
	var urgent:=changed or moving or hall_alarm or theft_alarm or sim.result!="" or revision!=sim.sight_version
	if not battery_saver or urgent or view_clock+.0001>=.1:
		update_view(view_clock)
		view_clock=0.
	preview_selection()
	if refresh_hud:
		hud_clock=0.
		hud.queue_redraw()

func clear_formation()->void:
	tactic=""
	patrol_start=Sim.NONE
	formation=""
	formation_goal=Sim.NONE
	places.clear()

func preview_slots()->void:
	if formation_goal!=Sim.NONE:
		places=Sim.Formation.slots(sim,selected,formation_goal,formation,facing,true)

func append_command(job:String,p:Vector2i,extra:Variant=0)->void:
	if online: submit("enqueue",p,job,extra)
	else: hud.say(sim.enqueue(selected,job,p,extra))
	if p!=Sim.NONE:
		cursor=p
		marker=1.

func choose(ids:Array,point:=Sim.NONE)->void:
	queue_orders=false
	gathering=false
	clear_formation()
	previous_army=[]
	selected=ids.filter(func(id:int)->bool:return sim.units.has(id) and sim.units[id].job!="Garrison")
	attack_move=false
	focus=point
	hud.demolition=""
	rubble_focus=false
	placing=false
	candidate=Sim.NONE

func navigate(p:Vector2)->void:
	p=hud.to_panel(p)
	camera=project(((p-hud.chart.position-Vector2(4,4))/(hud.chart.size.x-8)*sim.map.extent-Vector2(.5,.5)))

func reset(s:Sim)->void:
	queue_orders=false
	last_worker=0
	previous_army=[]
	hud.choices=[]
	if cues.horn: cues.reset()
	hall_alarm=false
	theft_alarm=false
	new_pending=false
	pending_delta=0.
	frame_budget=0.
	redraw_needed=true
	profiler=null
	sim=s
	drill=null
	restart_lesson=false
	hud.setup=false
	hud.home_page=""
	hud.atlas_open=false
	hud.crown_open=false
	hud.goal_open=s.guided
	hud.mission_open=s.guided and s.won and not s.scenario.is_empty()
	hud.palette=false
	hud.ceremony=0.
	hud.timeline_page=-1
	hud.inspect_result=false
	choose([sim.units.keys()[0]] if sim.units.size() else [])
	camera=project(sim.home)
	revision=-1
	hud.menu=false
	hud.mixing=false
	hud.paused=false
	hud.group_mode=""
	elapsed=0
	resize()

func use_group(n:int,mode:String)->void:
	if sim.eliminated or sim.result!="" or n<1 or n>9: return
	match mode:
		"Assign":
			if selected.is_empty():
				hud.say("Select units first")
				return
			sim.assign_group(n,selected)
			hud.say("Group %d saved"%n)
		"Clear":
			sim.groups.erase(n)
			hud.say("Group %d cleared"%n)
		"Recall","Center":
			if not sim.groups.has(n):
				hud.say("Group %d is empty"%n)
				return
			choose(sim.groups[n])
			if mode=="Center" and selected:
				var centre:=Vector2.ZERO
				for id in selected: centre+=project(sim.units[id].pos)
				camera=centre/selected.size()

func start_lesson()->void:
	var home:=Sim.new(73)
	var error:=Sim.Chronicles.begin(home,hud.faction)
	if error:
		hud.say(error)
		return
	reset(home)
	hud.speed=1
	hud.say("Tap Mission for objectives • Menu to skip or restart")

# Fit both ends of an order above the controls, including on portrait phones.
func frame_drill(delta:float)->void:
	var center:=project(sim.crown.pos)-Vector2(0,40)
	var fit:=1.15
	drill_ready=false
	if sim.crown.unit:
		center=project(sim.units[sim.crown.unit].pos)-Vector2(0,40)
	elif drill.interactive():
		var source:=project(drill.origin)-Vector2(0,drill.source_lift)
		var target:=project(drill.destination)-Vector2(0,drill.lift)
		var span:Vector2=(source-target).abs()
		center=(source+target)*.5
		fit=minf(fit,minf((hud.size.x-100.)/maxf(span.x,1.),(hud.size.y-218.)/maxf(span.y,1.))*hud.scale.x)
		if drill.stage in [Drill.EXPOSE,Drill.SCOUT] and hud.size.y>hud.size.x:
			# Show the source of the arrows as well as the marked road.
			center.x+=86
			fit=minf(fit,(hud.size.x-78.)*hud.scale.x/(span.x+172.))
		if drill.stage==Drill.DEFEND:
			center.y-=25
			fit=minf(fit,.9)
		# Keep the flanking Rider and the Bastion inside the portrait view.
		if drill.stage==Drill.ATTACK:
			center.y+=22
			if hud.size.y>hud.size.x: center.x-=32
			fit=minf(fit,minf((hud.size.x-80.)/400.,(hud.size.y-158.)/270.)*hud.scale.x)
	elif drill.stage==Drill.DUSK:
		center=project(sim.units[drill.scout].pos)
	var weight:=1.-exp(-5.*delta)
	zoom=lerpf(zoom,fit,weight)
	camera=camera.lerp(center,weight)
	drill_ready=camera.distance_to(center)<3. and absf(zoom-fit)<.02

func show_report()->void:
	var farms:=0
	for tile:Vector2i in sim.map.farms:
		if sim.kind_at(tile)=="Farm" and sim.map.sites.get(tile,0)>=Sim.BUILD_TIME: farms+=1
	var mode:="Crown" if sim.crown else "Conquest" if sim.conquest else "Settlement"
	if sim.guided: mode="Lesson / "+mode
	if online: mode="Online / "+mode
	# Only fixed labels and numeric state cross the report boundary.
	rooms.report(JSON.stringify({
		"Map": "Custom" if sim.map.handmade else V.LANDS[sim.map.layout],
		"Size":sim.map.extent,"Seed":sim.map.seed_value,"Mode":mode,
		"Seats":sim.map.seats.size(),"Realm":sim.faction,"Tick":sim.ticks,
		"Finished farms":farms,"Food":sim.bank[3]
	}))


func has_mission()->bool:
	return sim.guided or hud.in_campaign()

func campaign_command(key:String)->bool:
	if hud.setup and key=="campaigns":
		hud.campaign=Hud.Campaign.new()
		hud.home_page="campaigns"
		hud.timeout=0.
		hud.queue_redraw()
		return true
	if not hud.setup and has_mission():
		if hud.mission_open:
			if sim.guided and sim.won and sim.scenario:
				if key not in ["lesson_free","lesson_home"]: return true
				hud.mission_open=false
				command("skip_lesson")
				var saved:=autosave()
				if key=="lesson_home":
					command("again")
					hud.timeout=0.
				if not saved: hud.say(SAVE_FAILED)
				hud.queue_redraw()
				return true
			if key.begins_with("locate:"):
				var region:=key.get_slice(":",1)
				var rows:=Hud.Lesson.checklist(sim) if sim.guided else hud.campaign.checklist()
				if not region or not rows.any(func(row:Dictionary)->bool: return row.region==region): return true
				camera=project(sim.scenario.cells[region])
			elif key not in ["mission_close","mission"]: return true
			hud.mission_open=false
			redraw_needed=true
			hud.queue_redraw()
			return true
		if key=="raid_notice": return true
		if key in ["mission","goods"] and not sim.result:
			hud.read_mission()
			hud.mission_open=true
			hud.queue_redraw()
			return true
		if sim.guided and key=="detail":
			hud.goal_open=false
			hud.queue_redraw()
			return true
	if not hud.campaign: return false
	var c:=hud.campaign
	var state:Sim
	if hud.setup and hud.home_page=="campaigns":
		match key:
			"mission_prev": c.selected=maxi(0,c.selected-1)
			"mission_next": c.selected=mini(c.book.missions.size()-1,c.selected+1)
			"mission_mode": c.difficulty=1-c.difficulty
			"mission_begin","mission_continue": state=c.launch(key=="mission_continue")
			_: return false
	elif hud.in_campaign():
		match key:
			"mission_retry": state=c.retry()
			"mission_exit","mission_next":
				if not c.discard_pending and not c.save():
					c.discard_pending=true
					hud.say("Save failed. Exit again to discard.")
					hud.queue_redraw()
					return true
				c.active=null
				if key=="mission_next": c.selected+=1
				reset(Sim.new(fresh_seed))
				hud.setup=true
				hud.home_page="campaigns"
				hud.timeout=0.
				preview_realm()
			"save","load","auto","new","again","watch","slot": return true
			_:
				if key in ["resume","menu"]: c.discard_pending=false
				return sim.result!=""
	else: return false
	if state:
		reset(state)
		hud.speed=1
		hud.timeout=0.
		if not c.save(): hud.say(SAVE_FAILED)
		else: print("Campaign launch ",c.entry.id," ",c.MODES[c.entry.mode])
	hud.queue_redraw()
	return true

func command(key:String)->void:
	if campaign_command(key): return
	if key=="report" and rooms:
		show_report()
		return
	if drill:
		if key=="practice_select" and drill_ready and not drill.running:
			drill.select_group()
			choose(drill.party,drill.barracks if drill.stage==Drill.TRAIN else Sim.NONE)
			return
		if key=="practice_target" and drill_ready:
			drill.commit_order()
			choose([])
			return
		if key=="practice_finish" and drill.stage==Drill.DONE:
			print("First Siege complete")
			key="again"
		if key not in ["again","siege_lesson"]: return
	if key=="siege_lesson" and (drill or hud.setup):
		var session:=Drill.new()
		reset(session.s)
		drill=session
		choose([])
		drill_ready=false
		camera=project(drill.tower)
		return
	if sim.guided and key=="skip_lesson":
		sim.scenario={}
		sim.river={}
		sim.guided=false
		sim.won=false
		hud.goal_open=false
		hud.menu=false
		restart_lesson=false
		new_pending=false
		hud.say("Free play • keep building")
		return
	if sim.guided and key=="restart_lesson":
		if restart_lesson: start_lesson()
		else: restart_lesson=true
		return
	restart_lesson=false
	if key=="research":
		hud.study_tier=Sim.Research.level(sim.studies.active) if sim.studies.active>=0 else sim.levels[sim.home]
		hud.group_mode="Research"
		hud.queue_redraw()
		return
	if hud.group_mode=="Research":
		if key.begins_with("tier:"):
			hud.study_tier=int(key.get_slice(":",1))
		elif key.begins_with("study:"):
			var i:=int(key.get_slice(":",1))
			if online: submit("study",sim.home,"",i)
			else: hud.say(Sim.Research.start(sim,i))
		else: hud.group_mode=""
		hud.queue_redraw()
		return
	if key=="recruits":
		hud.group_mode="Queue"
		hud.recruit_page=0
		return
	if hud.group_mode=="Queue":
		if key.begins_with("refund:"):
			var ticket:=int(key.get_slice(":",1))
			if online: submit("cancel_recruit",focus,"",ticket)
			else: hud.say(sim.cancel_recruit(focus,ticket))
		elif key=="more_recruits" and sim.queues.has(focus):
			hud.recruit_page=(hud.recruit_page+1)%ceili(sim.queues[focus].roles.size()/3.)
		else: hud.group_mode=""
		hud.queue_redraw()
		return
	if key=="formations":
		hud.group_mode="Formations"
		return
	if hud.group_mode=="Formations":
		if key.begins_with("priority:"):
			var priority:=key.substr(9)
			if online: submit("priority",Sim.NONE,priority)
			else: Sim.Formation.select(sim,selected,priority)
		hud.group_mode=""
		hud.queue_redraw()
		return
	if key=="orders":
		hud.group_mode="Orders"
		return
	if key.begins_with("tactic:"):
		hud.group_mode=""
		if Sim.Formation.soldiers(sim,selected).is_empty():
			hud.say("Select soldiers first")
			return
		clear_formation()
		placing=false
		attack_move=false
		tactic=key.substr(7)
		return
	if key=="form":
		hud.group_mode=""
		if Sim.Formation.soldiers(sim,selected).is_empty():
			hud.say("Select soldiers first")
			return
		clear_formation()
		placing=false
		attack_move=false
		formation="Line"
		return
	if key=="shape":
		formation=Sim.Formation.STYLES[(Sim.Formation.STYLES.find(formation)+1)%3]
		preview_slots()
		return
	if key=="rotate":
		facing=(facing+1)%4
		preview_slots()
		return
	if key=="deploy":
		if places.is_empty():
			hud.say("Tap the ground to preview")
			return
		if online: submit("formation",formation_goal,formation,facing)
		else: hud.say(Sim.Formation.issue(sim,selected,formation_goal,formation,facing))
		clear_formation()
		return
	if key=="cancel_form":
		clear_formation()
		return
	if key=="groups":
		hud.group_mode="Recall"
		hud.queue_redraw()
		return
	if hud.group_mode:
		if key.begins_with("mode:"): hud.group_mode=key.substr(5)
		else:
			if key.begins_with("group:"): use_group(int(key.substr(6)),hud.group_mode)
			hud.group_mode=""
		hud.queue_redraw()
		return
	if key=="hud_scale":
		hud.scale_index=(hud.scale_index+1)%3
		hud.layout()
		persist()
		return
	if hud.choices:
		if key=="more_picks":
			hud.choice_page+=4
			if hud.choice_page>=hud.choices.size(): hud.choice_page=0
		else: resolve_pick(int(key.substr(5)) if key.begins_with("pick:") else -1)
		hud.queue_redraw()
		return
	chime(493)
	if hud.setup and hud.career_command(key): return
	if hud.setup and key in ["learn","settings","home_page","skirmish","practice"]:
		hud.timeout=0.
		hud.mixing=false
		match key:
			"practice":
				start_lesson()
			"skirmish":
				hud.home_page=""
				camera=project(sim.home)
			"home_page": hud.home_page="main"
			_: hud.home_page=key
		hud.queue_redraw()
		return
	if key=="editor" and hud.setup:
		editor=Editor.new(self)
		return
	if editing:
		editor.command(key)
		return
	if testing:
		if key=="return_editor" or (key in ["again","menu"] and sim.result!=""):
			editor.show_map(true)
			return
		if key in ["auto","save","load","new","slot"]: return
	if key=="online" and hud.setup:
		if rooms: lobby()
		else: hud.say("Multiplayer is available on the web")
		return
	if hud.demolition:
		var kind:=hud.demolition
		if key=="keep_building": hud.demolition=""
		elif key=="confirm_demolition":
			hud.demolition=""
			if online: submit("demolish",focus,kind)
			else:
				hud.say(sim.demolish(focus,kind))
				if not sim.map.sites.has(focus): choose([])
		return
	gathering=key=="gather_menu"
	if gathering: return
	if key=="queue_orders":
		queue_orders=not queue_orders
		hud.say("Queue on • append orders" if queue_orders else "Queue off • replace orders")
		return
	if key.begins_with("workers:"):
		if demo or sim.eliminated or sim.result!="": return
		var kind:=int(key.get_slice(":",1))
		var ids:Array=sim.resource_workers()[kind]
		if ids.is_empty():
			hud.say("No stewards assigned to "+Sim.Valley.NAMES[kind])
			return
		var index:=ids.find(selected[0]) if selected.size()==1 else -1
		choose(ids if key.ends_with(":all") else [ids[(index+1)%ids.size()]])
		hud.box_mode=false
		hud.queue_redraw()
		return
	if key.begins_with("gather:"):
		var kind:=int(key.substr(7))
		if queue_orders: append_command("Auto",Sim.NONE,kind)
		elif online: submit("auto_gather",Sim.NONE,"",kind)
		else:
			var notice:=sim.auto_gather(selected,kind)
			if notice!="": hud.say(notice)
		return
	if online and online_command(key): return
	if sim.result!="" and not hud.setup:
		hud.ceremony=0.
		if key=="skip": return
		if key=="timeline":
			hud.timeline_page+=1
			if hud.timeline_page*5>=sim.milestones.size(): hud.timeline_page=-1
			return
		if key=="menu": key="again"
		if key=="review":
			hud.inspect_result=true
			fit_map()
			return
		if key=="goal":
			hud.inspect_result=false
			return
		if key=="fit":
			fit_map()
			return
		if key not in ["again","menu"]: return
	if key=="watch":
		demo=Siege.new()
		reset(demo.s)
		choose([])
		return
	if demo:
		if key in ["again","menu"]:
			demo=null
			reset(Sim.new(fresh_seed))
			hud.setup=true
			hud.home_page="main"
			preview_realm()
		elif key=="pause": hud.paused=not hud.paused
		return
	if key.begins_with("land"):
		hud.map_choice=int(key[-1])
		hud.atlas_open=false
		return
	if key.begins_with("realm"):
		hud.faction=int(key[-1])
		preview_realm()
		if hud.opponent==hud.faction: hud.opponent=(hud.faction+1)%3
		return
	if key.begins_with("category:"):
		hud.category=key.trim_prefix("category:")
		hud.lock_notice=""
		return
	if key.begins_with("locked:"):
		hud.lock_notice=key.substr(7)+" needs Hall level "+str(Sim.BUILDINGS[key.substr(7)].hall)
		return
	if key.begins_with("plan:"):
		if not sim.unlocked(key.substr(5)): return
		blueprint=key.substr(5)
		hud.palette=false
		candidate=Sim.NONE
		wall_points=[]
		wall_line=[]
		wall_errors.clear()
		if blueprint in ["Wall","Bridge"]:
			hud.box_mode=false
			hud.say("Drag straight from bank to bank" if blueprint=="Bridge" else "Tap corners or drag • Blue joins • Red blocked")
		placing=true
		return
	if key.begins_with("hire:"):
		hud.say(sim.train(key.substr(5),focus))
		return
	match key:
		"again":
			fresh_seed=randi_range(1,99999)
			reset(Sim.new(fresh_seed))
			hud.setup=true
			hud.home_page="main"
			preview_realm()
		"difficulty": hud.difficulty=(hud.difficulty+1)%5
		"opponent":
			if hud.foes==4:
				hud.foes=1
				hud.opponent=(hud.faction+1)%3
			elif hud.foes>=2:
				hud.foes+=1
				hud.size_choice=maxi(1,hud.size_choice)
			elif hud.opponent==(hud.faction+1)%3: hud.opponent=(hud.faction+2)%3
			else: hud.foes=2
		"map_options": hud.atlas_open=true
		"size":
			hud.size_choice=(hud.size_choice+1)%3
			if hud.foes>2: hud.size_choice=maxi(1,hud.size_choice)
		"reroll": fresh_seed=randi_range(1,99999)
		"map_back": hud.atlas_open=false
		"random_map":
			hud.map_choice=4
			hud.atlas_open=false
		"time": hud.say("Night sight • towers 9, Halls 6+, troops 3–6")
		"show_crown": hud.crown_open=true
		"back_crown": hud.crown_open=false
		"hall_alarm":
			camera=project(sim.home)-Vector2(0,43)
		"beacon":
			camera=project(sim.crown.pos)-Vector2(0,43)
			if sim.theft_warning:
				hud.say("Ground fighters stop theft • tower archers only shoot")
			elif sim.crown.hp:
				if selected.size() and selected.all(func(id:int)->bool:return sim.units[id].role=="Explorer"):
					hud.say("Bastion ignores scouts • only fighters can claim the Crown")
				else: hud.say("Follow the outer road to pass • tap the Bastion to attack")
			elif sim.crown.owner==-1: hud.say("Bring a fighter to the Crown")
			elif sim.crown.unit and sim.crown.owner==sim.seat: hud.say("Escort your bearer back to the Hall")
			elif sim.crown.unit: hud.say("Defeat the bearer to drop the Crown")
			else: hud.say("The Crown is inside this Hall")
		"crown_order":
			if online: submit("crown")
			else: hud.say(Sim.Crown.send(sim,selected))
		"start","peace","royal":
			persist()
			var style:=hud.map_choice if hud.map_choice<4 else fresh_seed%4
			var match_state:=Sim.new(fresh_seed,V.SIZES[hud.size_choice],style,hud.foes if key!="peace" else 1)
			if key!="peace":
				match_state.match_id=Crypto.new().generate_random_bytes(16).hex_encode()
				match_state.start_war(hud.faction,hud.opponent)
				if key=="royal": Sim.Crown.setup(match_state)
				for team in match_state.sides(): team.tactics.difficulty=hud.difficulty
			else:
				match_state.faction=hud.faction
				match_state.side_color=Color(match_state.realm().color)
				match_state.health[match_state.home]=match_state.hall_hp()
				match_state.refresh()
			reset(match_state)
		"march":
			attack_move=true
			hud.say("Tap a destination to attack on the way")
		"hold":
			sim.order(selected,"Idle",Sim.NONE)
			for id in selected: sim.units[id].job="Hold"
		"release": hud.say(sim.station(focus,[]))
		"build":
			var crew:=selected.filter(func(id:int)->bool:return sim.units[id].role=="Steward")
			if crew.is_empty(): hud.say("Select a steward to build")
			else:
				var keep_queue:=queue_orders
				choose(crew)
				queue_orders=keep_queue
				hud.lock_notice=""
				hud.category="Settlement"
				hud.palette=true
		"army":
			if sim.troops(false).is_empty(): hud.say("Train soldiers at a barracks or range")
			else: choose(sim.troops(false))
		"scout":
			for id in sim.troops():
				if sim.units[id].role=="Explorer":
					choose([id])
					camera=project(sim.units[id].pos)
					return
			hud.say("Train an explorer at your hall")
		"menu","resume","cancelmenu":
			new_pending=false
			hud.mixing=false
			hud.menu=not hud.menu
		"pause": hud.paused=not hud.paused
		"speed": hud.speed=1 if hud.speed==4 else hud.speed*2
		"slot":
			slot=slot%3+1
			persist()
		"save":
			hud.say("Saved locally" if Storage.save(sim,"manual"+str(slot)) else SAVE_FAILED)
			hud.menu=false
		"load","auto":
			var source:="manual"+str(slot) if key=="load" else "auto"
			var status:={}
			var state:=Storage.load_slot(source,status)
			if state:
				reset(state)
				if key=="auto" and OS.has_feature("web") and JavaScriptBridge.eval("!!window.EmberProfiler"):
					var sink:=JavaScriptBridge.get_interface("EmberProfiler")
					if sink: profiler=WebProfile.new(sink,reduced_effects,battery_saver)
				if status.recovered: hud.say("Backup loaded. Recent progress lost.")
			else:
				hud.menu=false
				hud.say("Damaged save. Try another slot." if Storage.exists(source) else "Empty slot. Try another slot.")
		"new":
			if new_pending:
				hud.menu=false
				command("again")
				new_pending=false
			else:
				new_pending=true

		"credits":
			if OS.has_feature("web"): JavaScriptBridge.eval("document.getElementById('credits').showModal()")
		"effects":
			reduced_effects=not simple_effects
			battery_saver=false
			persist()
		"battery":
			battery_saver=not battery_saver
			persist()
		"sound":
			hud.mixing=true
		"mix_done":
			hud.mixing=false
		"mute":
			mixer.muted=not mixer.muted
			mixer.apply_mute()
			persist()
		"debug":
			debug=not debug
			hud.menu=false
		"help":
			hud.menu=false
			hud.goal_open=true
			hud.say("Drag to pan • Pinch to zoom • Tap to order")
		"goal","goods":
			if sim.result!="": hud.inspect_result=false
			else: hud.goal_open=not hud.goal_open
		"farm","house":
			blueprint="Farm" if key=="farm" else "Cottage"
			placing=true
			candidate=Sim.NONE
		"confirm":
			var result:String
			if blueprint=="Bridge": result=sim.bridge(selected,wall_points,queue_orders)
			elif blueprint=="Wall": result=sim.fortify(selected,wall_line,queue_orders)
			else: result=sim.build(selected,candidate,blueprint,false,queue_orders)
			hud.say(result)
			if result in ["Foundation placed","Wall started","Bridge started"]: placing=false
			elif blueprint in ["Wall","Bridge"]: preview_wall(wall_points)
		"undo_wall":
			wall_points.pop_back()
			preview_wall(wall_points)
		"cancel":
			wall_points.clear()
			wall_line.clear()
			hud.palette=false
			placing=false
		"idle","idle_cycle":
			if sim.eliminated: return
			var available:=sim.free_workers()
			if available.is_empty():
				hud.say("All stewards busy")
				return
			var army:=previous_army
			if selected.any(func(k:int)->bool:return sim.units.has(k) and sim.units[k].role!="Steward"):
				army=selected.duplicate()
				battle_view=camera
			var next:=available[0]
			for id in available:
				if id>last_worker:
					next=id
					break
			last_worker=next
			choose([next])
			previous_army=army
			camera=project(sim.units[next].pos)
		"back_army":
			if previous_army.is_empty(): return
			choose(previous_army)
			camera=battle_view
		"all": choose(sim.workers())
		"deliver": sim.order(selected,"Deliver",sim.home)
		"box": hud.box_mode=not hud.box_mode
		"stop": sim.order(selected,"Idle",Sim.NONE)
		"mend": hud.say(sim.mend(focus))
		"repair":
			if rubble_focus and sim.fell.has(focus):
				var message:=sim.repair(focus)
				if message=="Foundation placed":
					rubble_focus=false
					message="Rebuilding "+sim.kind_at(focus)
				hud.say(message)
		"demolish":
			if selected.is_empty() and sim.structures.has(focus) and focus!=sim.home and not sim.eliminated:
				hud.demolition=sim.kind_at(focus)
		"clear":
			if rubble_focus and sim.fell.erase(focus):
				choose([])
				hud.say("Debris cleared")
		"upgrade": hud.say(sim.upgrade(focus))
		"train": hud.say(sim.train())
		"hall":
			choose([],sim.home)
			camera=project(sim.home)

# Units keep their generous touch targets. A Hall only claims its lower
# facade, and yields to buildings behind it where the roof overlaps them.
# A deliberate hold offers explicit friendly picks without dispatching orders.
func options_at(local:Vector2)->Array:
	var choices:Array=[]
	var seen:={}
	for i in range(picks.size()-1,-1,-1):
		var item:Array=picks[i]
		if item[3] or not item[0].has_point(local): continue
		var p:Vector2i=item[1]
		var id:int=item[2]
		if id:
			if seen.has(id) or not sim.units.has(id): continue
			var u:Dictionary=sim.units[id]
			if u.job=="Garrison": continue
			seen[id]=true
			choices.append([u.role+" #"+str(id),p,id,"unit"])
		elif not seen.has(p):
			seen[p]=true
			if sim.health.has(p) and sim.health[p]>0:
				var title:=sim.kind_at(p)
				if sim.garrison.has(p): title+=" + Archer"
				elif not sim.levels.has(p): title+=" site"
				choices.append([title,p,0,"building"])
			elif sim.fell.has(p): choices.append(["Ruins",p,0,"ruin"])
			elif sim.map.visible.has(p) and sim.map.nodes.has(p):
				choices.append([Sim.Valley.NAMES[sim.map.nodes[p].kind],p,0,"resource"])
	return choices

func resolve_pick(index:int)->void:
	var list:=hud.choices
	hud.choices=[]
	if index<0 or index>=list.size(): return
	var item:Array=list[index]
	var p:Vector2i=item[1]
	var id:int=item[2]
	match item[3]:
		"unit":
			if sim.units.has(id) and sim.units[id].job!="Garrison":
				choose([id])
				return
		"building":
			if sim.health.get(p,0)>0:
				choose([],p)
				return
		"ruin":
			if sim.fell.has(p):
				choose([],p)
				rubble_focus=true
				return
		"resource":
			if sim.map.visible.has(p) and sim.map.nodes.has(p):
				choose([],p)
				return
	hud.say("Target no longer available")

func pick_at(local:Vector2,right:=false)->Variant:
	var hit:Variant=null
	var hall:Variant=null
	var tree:Variant=null
	var site:Variant=null
	var nearest:=INF
	var closest:Variant=null
	var unit_dist:=INF
	for i in range(picks.size()-1,-1,-1):
		var item:Array=picks[i]
		if not item[0].has_point(local): continue
		if item[2]!=0:
			if right and item[2]>0: continue
			var area:Rect2=item[0]
			var dist:=local.distance_squared_to(area.get_center())
			if dist<unit_dist:
				unit_dist=dist
				closest=item
			continue
		var side:RefCounted=item[4] if item.size()>4 else (sim.rival if item[3] else sim)
		if not item[3] and sim.map.nodes.has(item[1]) and sim.map.nodes[item[1]].kind==0:
			if tree==null: tree=item
			continue
		if not item[3] and sim.map.sites.get(item[1],Sim.BUILD_TIME)<Sim.BUILD_TIME:
			var d:=local.distance_squared_to(project(item[1])-Vector2(0,10))
			if d<nearest:
				site=item
				nearest=d
			continue
		if side!=null and item[1]==side.home:
			var box:Rect2=item[0]
			var uv:Vector2=(local-box.position)/box.size
			if uv.y>=.38 and absf(uv.x-.5)<=minf(.40,.13+.35*uv.y):
				hall=item
			continue
		if hit==null: hit=item
	if closest!=null: return closest
	if site!=null: return site
	if hit!=null: return hit
	return hall if hall!=null else tree

func preview_wall(points:Array)->void:
	wall_line=sim.wall_path(points)
	wall_errors.clear()
	if blueprint=="Bridge":
		var error:=sim.bridge_error(wall_line)
		if error: wall_errors[0]=error
		return
	if wall_line.size()<=Sim.WALL_LIMIT and selected and sim.units.has(selected[0]):
		wall_errors=sim.wall_errors(sim.cell(sim.units[selected[0]]),sim.new_walls(wall_line))

func extend_wall(p:Vector2i,commit:bool)->void:
	if not commit and tile(last)==p and last!=origin: return
	var points:=wall_points.duplicate()
	if blueprint=="Bridge" and (dragged or points.size()==2): points.clear()
	if points.is_empty() and dragged: points.append(tile(origin))
	if points.is_empty() or points.back()!=p: points.append(p)
	if points.size()>Sim.WALL_POINTS:
		hud.say("Limit %d points • Undo a bend"%Sim.WALL_POINTS)
		return
	if commit: wall_points=points
	preview_wall(points)

func tap(point:Vector2,right:=false)->void:
	var p:=tile(point)
	if drill or sim.result!="" or demo or sim.eliminated: return
	if tactic!="":
		if not sim.map.bounds.has_point(p): return
		var aux:Variant=0
		if tactic=="Patrol":
			if patrol_start==Sim.NONE:
				patrol_start=p
				hud.say("Tap the other end of the patrol")
				return
			aux=[patrol_start.x,patrol_start.y]
		elif tactic=="Escort":
			var charge:Variant=pick_at((point-screen/2)/zoom+camera)
			if charge!=null and not charge[3] and charge[2]>0: aux=charge[2]
			elif sim.crown and sim.crown.owner==sim.seat and sim.crown.unit and (p==sim.crown.pos or crown_hit.has_point((point-screen/2)/zoom+camera)): aux=sim.crown.unit
			else:
				hud.say("Tap a friendly unit to escort")
				return
		if online: submit("tactic",p,tactic,aux)
		else: hud.say(Sim.Tactic.issue(sim,selected,p,tactic,aux))
		cursor=p
		marker=1.
		clear_formation()
		return
	if formation!="":
		if sim.map.bounds.has_point(p):
			if formation_goal==Sim.NONE: facing=Sim.Formation.heading(sim,selected,p)
			formation_goal=p
			preview_slots()
		return
	if placing:
		if blueprint in ["Wall","Bridge"]: extend_wall(p,true)
		elif blueprint=="Gate" and sim.structures.get(p)!="Wall":
			var at:=(point-screen/2)/zoom+camera
			var best:=25.
			for q in sim.structures:
				if sim.kind_at(q)!="Wall": continue
				var d:=at.distance_to(project(q)-Vector2(0,16))
				if d<best:
					p=q
					best=d
		candidate=p
		return
	var local:=(point-screen/2)/zoom+camera
	var hit:Variant=pick_at(local,right)
	# Do not let a worker's padded touch area swallow the building
	# directly below their feet. Keep taps on the unit itself intact.
	if hit!=null and hit[2]>0 and sim.map.sites.has(p) and sim.units.has(hit[2]):
		if local.y>project(sim.units[hit[2]].pos).y+3: hit=null
	if sim.crown and (hit==null or hit[2]==0):
		if crown_hit.grow(6).has_point(local) and crown_hit.has_area() or keep_hit.has_point(local) or (p==sim.crown.pos and sim.crown.owner<0):
			if selected.any(func(k:int)->bool:return Sim.Crown.STRIKES.has(sim.units[k].role)):
				command("crown_order")
			else: command("beacon")
			return
	# A tree canopy or adjacent post often overlaps a breach. Give an
	# intentional tap on its ground tile priority over other scenery.
	if sim.map.sites.get(p,Sim.BUILD_TIME)<Sim.BUILD_TIME and (hit==null or hit[2]==0):
		hit=null
	if sim.fell.has(p) and (hit==null or hit[2]==0):
		choose([],p)
		rubble_focus=true
		return
	if hit!=null:
		p=hit[1]
		if not hit[3] and sim.fell.has(p) and hit[2]==0:
			choose([],p)
			rubble_focus=true
			return
		if hit[3]:
			var enemy:RefCounted=hit[4]
			if not selected.is_empty():
				if selected.all(func(id:int)->bool:return sim.units[id].role=="Explorer"):
					hud.say("Explorers scout. Send your army to attack.")
					return
				if queue_orders:
					append_command("Attack",p,[enemy.seat,-hit[2]])
					return
				if online: submit("attack",p,str(-hit[2]) if hit[2] else "",enemy.seat)
				else: Sim.War.attack(sim,enemy,selected,-hit[2] if hit[2] else p)
				hud.say("Attacking "+(enemy.kind_at(p) if not hit[2] else "enemy"))
			elif enemy.health.has(p): hud.say("%s  •  %d HP"%[enemy.kind_at(p),enemy.health[p]])
			return
		if hit[2]:
			if not sim.units.has(hit[2]): return
			var id:int=hit[2]
			if Time.get_ticks_msec()-last_tap<350 and id in selected:
				choose(sim.units.keys().filter(func(k:int)->bool:return sim.units[k].role==sim.units[id].role and sim.units[k].pos.distance_to(sim.units[id].pos)<7))
			elif Input.is_key_pressed(KEY_SHIFT):
				if id in selected: selected.erase(id)
				else: selected.append(id)
			else: choose([id])
			last_tap=Time.get_ticks_msec()
			chime(520)
			return
	if not sim.map.bounds.has_point(p): return
	var job:="Move"
	if attack_move and selected.size():
		if queue_orders: append_command("March",p)
		elif online: submit("march",p)
		else: Sim.War.march(sim,selected,p)
		attack_move=false
		cursor=p
		marker=1.
		return
	if p==sim.home:
		if not right:
			choose([],sim.home)
			return
		job="Deliver"
	elif sim.map.visible.has(p) and sim.map.nodes.has(p): job="Field"
	elif sim.map.sites.has(p):
		if sim.kind_at(p)=="Watchtower" and sim.levels.has(p) and not sim.garrison.has(p) and selected.any(func(id:int)->bool:return sim.units[id].role=="Archer"):
			if online: submit("station",p)
			else: hud.say(sim.station(p,selected))
			return
		# A steward's first tap resumes construction. A second tap on
		# the same work opens the site controls without interrupting it.
		if sim.map.sites[p]>=Sim.BUILD_TIME or not selected.any(func(id:int)->bool:
			var u:Dictionary=sim.units[id]
			return u.role=="Steward" and (u.job!="Build" or u.goal!=p)):
			choose([],p)
			return
		job="Build"
	if selected.is_empty():
		if sim.producer(focus) and job=="Move" and not sim.map.grid.is_point_solid(p):
			if online: submit("rally",p,"",[focus.x,focus.y])
			else: sim.rallies[focus]=p
			hud.say(sim.kind_at(focus)+" rally point set")
			marker=1
			cursor=p
		else: choose([],p)
		return
	gathering=false
	if queue_orders and job!="Deliver":
		append_command(job,p)
		return
	if online: submit("order",p,job)
	if online or sim.order(selected,job,p):
		cursor=p
		marker=1.
		if not mixer.muted: cues.play("order")
	else: hud.say("No clear route")

func adjust_mix(point:Vector2)->void:
	point=hud.to_panel(point)
	var track:Rect2=hud.zones[zone]
	mixer.set_level(int(zone[-1]),roundi(100.*(point.x-track.position.x)/track.size.x))
	hud.queue_redraw()

func begin(point:Vector2)->void:
	press_started=Time.get_ticks_msec()
	origin=point
	last=point
	dragged=false
	zone=hud.action(point)
	boxing=not drill and not editing and zone=="" and (hud.box_mode or Input.is_key_pressed(KEY_SHIFT))
	if zone.begins_with("level:"): adjust_mix(point)
	elif zone=="map": navigate(point)

func drag(point:Vector2)->void:
	if zone.begins_with("level:") and hud.zones.has(zone):
		adjust_mix(point)
		return
	if point.distance_to(origin)>7: dragged=true
	if dragged and not boxing and not drill:
		if editing and zone=="" and editor.tool:
			if editor.anchor==Sim.NONE: editor.paint(origin)
			editor.paint(point)
		elif zone=="" and placing and blueprint in ["Wall","Bridge"]:
			extend_wall(tile(point),false)
		elif zone=="": camera-=(point-last)/zoom
		elif zone=="map": navigate(point)
	last=point

func finish(point:Vector2,right:=false)->void:
	if zone.begins_with("level:"):
		persist()
		chime(493)
		return
	if editing:
		if zone=="" and editor.tool: editor.paint(point)
		editor.end_stroke()
		if not dragged and zone and hud.action(point)==zone: command(zone)
		return
	if zone=="" and dragged and not boxing and placing and blueprint in ["Wall","Bridge"]:
		extend_wall(tile(point),true)
		return
	if boxing and dragged:
		var ids:=area_members(point,0.)
		if ids.size(): choose(ids)
		hud.box_mode=false
		boxing=false
		return
	boxing=false
	if not dragged:
		if zone=="":
			if not drill and not right and not placing and tactic=="" and formation=="" and not demo and not sim.eliminated and sim.result=="" and Time.get_ticks_msec()-press_started>=420:
				var options:=options_at((point-screen/2)/zoom+camera)
				if not options.is_empty():
					hud.choices=options
					hud.choice_page=0
					hud.queue_redraw()
					return
			tap(point,right)
		elif hud.action(point)==zone:
			var all_workers:=zone.begins_with("workers:") and (right or Time.get_ticks_msec()-press_started>=420)
			command(zone+":all" if all_workers else zone)

func can_zoom()->bool:
	return not drill and not hud.setup and not hud.menu and not hud.mission_open and not hud.palette and not hud.demolition and not (editing and editor.panel)

# Wait for both drag events before interpreting a parallel swipe as a box.
# A single moving finger with a stationary anchor still zooms.
const HOLD_MS:=450
var pair_start:Dictionary={}
var pair_motion:=-1
var pair_updates:Dictionary={}

func can_select_area()->bool:
	return can_zoom() and not editing and not demo and not placing and not sim.eliminated and sim.result=="" and tactic=="" and formation=="" and not hud.group_mode and not hud.choices

func resolve_pair()->void:
	var keys:=held.keys()
	var a:Vector2=held[keys[0]]
	var b:Vector2=held[keys[1]]
	var start_a:Vector2=pair_start[keys[0]]
	var start_b:Vector2=pair_start[keys[1]]
	var da:=a-start_a
	var db:=b-start_b
	if maxf(da.length(),db.length())<9.:
		if pair_updates.size()==2: pair_updates.clear()
		return
	var now:=Time.get_ticks_msec()
	if pair_motion<0: pair_motion=now
	if now-pair_motion<70 and (pair_updates.size()<2 or minf(da.length(),db.length())<5.): return
	var mid:=(a+b)*.5
	var start_mid:=(start_a+start_b)*.5
	var span:=maxf(1.,start_a.distance_to(start_b))
	if da.dot(db)>0. and (da-db).length()<.58*mid.distance_to(start_mid):
		zone="squad"
		origin=start_mid
		last=mid
		boxing=true
	else:
		zone="pinch"
		zoom_at(mid,maxf(1.,a.distance_to(b))/span,start_mid)

func grow_selection()->void:
	if held.size()!=1 or zone!="" or dragged or boxing or not can_select_area(): return
	if Time.get_ticks_msec()-press_started<HOLD_MS: return
	# Keep the precise picker for workers, structures and resources.
	var options:=options_at((origin-screen/2)/zoom+camera)
	if options and not options.any(func(item:Array)->bool:
		return item[2]!=0 and sim.units[item[2]].role!="Steward"):
		return
	zone="circle"

func selection_radius()->float:
	var seconds:=maxi(0,Time.get_ticks_msec()-press_started-HOLD_MS)*.001
	return minf(screen.length(),(28.+seconds*90.)*hud.scale.x)

func unit_center(id:int)->Vector2:
	return (project(sim.units[id].pos)-camera-Vector2(0,18))*zoom+screen/2

func area_members(end:Vector2,radius:float)->Array:
	var rect:=Rect2(origin,end-origin).abs()
	var troops:Array=[]
	var workers:Array=[]
	var scouts:Array=[]
	for id in sim.units:
		var u:Dictionary=sim.units[id]
		if u.job=="Garrison": continue
		var at:=unit_center(id)
		if radius>0.:
			if origin.distance_squared_to(at)>radius*radius: continue
		elif not rect.has_point(at): continue
		# Match Army when a drag also covers the workers and scout at home.
		if zone in ["circle","squad"]:
			if u.role=="Steward":
				workers.append(id)
				continue
			if u.role=="Explorer":
				scouts.append(id)
				continue
		troops.append(id)
	if troops: return troops
	return scouts if scouts else workers

func preview_selection()->void:
	if zone=="pair" and held.size()==2: resolve_pair()
	grow_selection()
	hud.box=Rect2(hud.to_panel(origin),(last-origin)/hud.scale).abs() if boxing else Rect2()
	hud.select_radius=0.
	hud.select_marks.clear()
	if zone!="circle" and not boxing: return
	var radius:=selection_radius() if zone=="circle" else 0.
	hud.select_center=hud.to_panel(origin)
	hud.select_radius=radius/hud.scale.x
	for id in area_members(last,radius):
		hud.select_marks.append(hud.to_panel(unit_center(id)))

func release_touch(e:InputEventScreenTouch)->void:
	if not held.has(e.index): return
	if not e.canceled: grow_selection()
	held.erase(e.index)
	if e.canceled:
		if placing and blueprint in ["Wall","Bridge"]: preview_wall(wall_points)
		if editing: editor.end_stroke()
		boxing=false
		zone="consumed"
	elif zone in ["circle","squad"]:
		if can_select_area():
			var ids:=area_members(last,selection_radius() if zone=="circle" else 0.)
			if ids: choose(ids)
		boxing=false
		hud.box_mode=false
		zone="consumed"
	elif zone=="pair": zone="consumed"
	elif held.is_empty() and zone not in ["pinch","consumed"]: finish(e.position)

func _input(e:InputEvent)->void:
	if not score.unlocked and (e is InputEventScreenTouch or e is InputEventMouseButton or e is InputEventKey) and e.is_pressed():
		score.unlock()
	if waiting: return
	if hud.commander.visible and e is InputEventKey: return
	redraw_needed=true
	if e is InputEventScreenTouch:

		if e.pressed:
			held[e.index]=e.position
			if held.size()==1: begin(e.position)
			else:
				if editing:
					editor.end_stroke()
				if placing and blueprint in ["Wall","Bridge"]: preview_wall(wall_points)
				if held.size()==2 and zone=="" and hud.action(e.position)=="" and can_select_area():
					pair_start=held.duplicate()
					pair_motion=-1
					pair_updates.clear()
					zone="pair"
				else: zone="pinch"
				dragged=true
				boxing=false
		else: release_touch(e)
	elif e is InputEventScreenDrag and held.has(e.index):
		if zone=="pair":
			pair_updates[e.index]=true
			held[e.index]=e.position
			resolve_pair()
		elif zone=="squad":
			held[e.index]=e.position
			last=(Vector2(held.values()[0])+Vector2(held.values()[1]))*.5
		elif zone=="pinch":
			if can_zoom():
				var previous:Vector2=held[e.index]
				if held.size()==2:
					var other:Vector2=held.values()[1 if held.keys()[0]==e.index else 0]
					var ratio:=maxf(1.,e.position.distance_to(other))/maxf(1.,previous.distance_to(other))
					zoom_at((e.position+other)/2,ratio,(previous+other)/2)
				elif held.size()==1:
					# Continue panning without restarting a wall, paint stroke or tap.
					camera-=(e.position-previous)/zoom
		elif held.size()==1 and zone!="consumed":
			grow_selection()
			if zone!="circle": drag(e.position)
		held[e.index]=e.position
	elif e is InputEventMouse and e.device!=InputEvent.DEVICE_ID_EMULATION and held.is_empty():
		if e is InputEventMouseButton:
			if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
				if e.pressed and can_zoom(): zoom_at(e.position,1.14 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1/1.14)
			elif e.pressed: begin(e.position)
			else: finish(e.position,e.button_index==MOUSE_BUTTON_RIGHT)
		elif e is InputEventMouseMotion:
			hud.hover=hud.action(e.position)
			if e.button_mask: drag(e.position)
	elif e is InputEventKey and e.pressed and not e.echo:
		if hud.mission_open:
			if e.keycode in [KEY_ESCAPE,KEY_M]: command("mission_close")
			return
		if drill:
			if e.keycode==KEY_ESCAPE: command("again")
			return
		if hud.group_mode:
			if e.keycode==KEY_ESCAPE: command("close_groups")
			elif e.keycode in range(KEY_1,KEY_9+1): command("group:"+str(e.keycode-KEY_0))
			return
		if hud.choices:
			if e.keycode==KEY_ESCAPE: command("dismiss_pick")
			return
		if editing:
			if e.keycode==KEY_ESCAPE: command("back")
			elif e.ctrl_pressed and not editor.panel:
				if e.keycode==KEY_Z: command("undo")
				if e.keycode==KEY_Y: command("redo")
			return
		if hud.demolition:
			if e.keycode==KEY_ESCAPE: command("keep_building")
			return
		if sim.result!="" and not hud.setup:
			if e.keycode==KEY_ESCAPE: command("goal" if hud.inspect_result else "review")
			return
		if demo:
			if e.keycode==KEY_ESCAPE: command("menu")
			if e.keycode==KEY_SPACE: command("pause")
			return
		if hud.setup:
			if hud.home_page:
				if e.keycode==KEY_ESCAPE: command("mix_done" if hud.mixing else "home_page")
				elif e.keycode==KEY_ENTER and hud.home_page=="main": command("skirmish")
				return
			if e.keycode==KEY_ESCAPE:
				if not hud.atlas_open and not hud.crown_open: command("home_page")
				hud.atlas_open=false
				hud.crown_open=false
			if e.keycode==KEY_ENTER: command("royal" if hud.crown_open else "start")
			return
		if e.keycode==KEY_ESCAPE:
			if hud.mixing: command("mix_done")
			elif hud.palette:
				hud.palette=false
				return
			if formation!="" or tactic!="": clear_formation()
			elif placing: placing=false
			else: command("menu")
		elif not hud.menu and not hud.mission_open and not hud.setup and not hud.palette:
			match e.keycode:
				KEY_M:
					if has_mission(): command("mission")
				KEY_SPACE: command("pause")
				KEY_H: command("hall")
				KEY_I: command("idle")
				KEY_F:
					if selected.size(): command("farm")
				KEY_B:
					if selected.size(): command("build" if sim.conquest or (sim.levels[sim.home]>=2 and not sim.guided) else "house")
				KEY_F3: command("debug")
				KEY_D: command("deliver")
				KEY_L: command("auto")
				_:
					if e.keycode in range(KEY_1,KEY_9+1):
						var mode:="Center" if e.shift_pressed else "Recall"
						if e.ctrl_pressed: mode="Clear" if e.shift_pressed else "Assign"
						use_group(e.keycode-KEY_0,mode)
