extends "res://ui/game.gd"
# Film one uninterrupted simulation. Only the camera and playback rate change.
var room:Online
var edit:Dictionary
var shot_index:=0
var frame:=0
var fps:=24
var stills:=false

func _ready()->void:
	# Audio is mixed offline. Skip autoplay and its looping decoder instances.
	score.unlocked=true
	super()
	set_process_input(false)
	var args:=OS.get_cmdline_user_args()
	edit=JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	if args.size()>1: fps=int(args[1])
	stills="stills" in args
	room=Online.new(edit.match,0)
	reset(room.root)
	choose([])
	hud.timeout=0
	hud.scale_index=1
	hud.layout()
	reduced_effects=false
	battery_saver=false

func _process(_delta:float)->void:
	if shot_index==edit.shots.size():
		if room.checksum()!=int(edit.checksum) or sim.crown.winner!=0:
			push_error("Crown replay diverged")
			get_tree().quit(1)
		else:
			print("Coronation verified ",room.checksum())
			get_tree().quit()
		return
	var shot:Dictionary=edit.shots[shot_index]
	var frames:=int(shot.seconds)*fps
	var target:=roundi(lerpf(shot.from,shot.to,float(frame)/maxi(1,frames-1)))
	if room.clock>target or frames<=0:
		push_error("Invalid cut "+str(shot.name))
		get_tree().quit(1)
		return
	while room.clock<target and sim.result=="":
		Sim.War.think(sim,sim.rival)
		room.tick()
	if room.clock!=target:
		push_error("Shot after match end")
		get_tree().quit(1)
		return
	var center:Vector2
	if shot.get("follow",false):
		center=Vector2(sim.crown.pos)
		if sim.crown.unit: center=sim.units[sim.crown.unit].pos
	else: center=Vector2(shot.center[0],shot.center[1])
	camera=project(center)-Vector2(0,26)
	zoom=shot.zoom*clampf(screen.x/1280.,.64,1.5)
	if sim.result!="": hud.ceremony=maxf(.01,1.8-frame/float(fps))
	update_view(1./fps)
	if edit.get("hide_controls",false): hud.visible=sim.result!=""
	hud.queue_redraw()
	if stills:
		var path:="res://build/stills/%02d-%03d.png"%[shot_index,frame]
		RenderingServer.frame_post_draw.connect(capture.bind(path),CONNECT_ONE_SHOT)
	frame+=1
	if frame==frames:
		frame=0
		shot_index+=1

func capture(path:String)->void:
	if get_viewport().get_texture().get_image().save_png(path)!=OK:
		push_error("Still capture failed")
		get_tree().quit(1)
