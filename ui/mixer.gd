extends Node

const CHANNELS:=["Music","Ambience","Effects","Voices"]
var levels:=[70,65,90,85]
var muted:=false
var background:=false
var music:Array[AudioStreamPlayer]=[]
var ambience:AudioStreamPlayer
var effects:AudioStreamPlayer
var voice:AudioStreamPlayer
var current:=0
var fade:Tween

func player(channel:String)->AudioStreamPlayer:
	var p:=AudioStreamPlayer.new()
	p.bus=channel
	# Use the same bus routing on Web and native, including for short WAVs.
	p.playback_type=AudioServer.PLAYBACK_TYPE_STREAM
	add_child(p)
	return p

func _ready()->void:
	for channel:String in CHANNELS:
		if AudioServer.get_bus_index(channel)<0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count-1,channel)
	for i in 2: music.append(player("Music"))
	ambience=player("Ambience")
	effects=player("Effects")
	voice=player("Voices")

func restore(config:ConfigFile)->void:
	muted=config.get_value("game","muted",false)
	for i in CHANNELS.size():
		set_level(i,config.get_value("audio",CHANNELS[i],levels[i]))
	apply_mute()

func store(config:ConfigFile)->void:
	config.set_value("game","muted",muted)
	for i in CHANNELS.size(): config.set_value("audio",CHANNELS[i],levels[i])

func set_level(index:int,value:int)->void:
	levels[index]=clampi(value,0,100)
	var bus:=AudioServer.get_bus_index(CHANNELS[index])
	AudioServer.set_bus_mute(bus,levels[index]==0)
	AudioServer.set_bus_volume_db(bus,linear_to_db(maxf(.01,levels[index]*.01)))

func apply_mute()->void:
	AudioServer.set_bus_mute(0,muted or background)

func _notification(what:int)->void:
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT]:
		background=true
		apply_mute()
	elif what in [NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_APPLICATION_FOCUS_IN]:
		background=false
		apply_mute()

func set_ambience(stream:AudioStream)->void:
	if ambience.stream==stream: return
	ambience.stream=stream
	if stream: ambience.play()

func score(stream:AudioStream,seconds:=1.5,offset:=0.)->void:
	if music[current].stream==stream: return
	if fade: fade.kill()
	var old:=music[current]
	current=1-current
	var next:=music[current]
	if next.stream!=stream:
		next.stream=stream
		next.volume_linear=0.
		if stream: next.play(offset)
	fade=create_tween().set_parallel()
	fade.tween_property(old,"volume_linear",0.,seconds)
	fade.tween_property(next,"volume_linear",1.,seconds)
	fade.chain().tween_callback(old.stop)
	fade.chain().tween_callback(func()->void: old.stream=null)
