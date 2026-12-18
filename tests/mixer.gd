extends SceneTree
const Mixer=preload("res://ui/mixer.gd")
var failures:=0

func check(ok:bool,why:String)->void:
	if not ok:
		printerr(why)
		failures+=1

func loop()->AudioStreamWAV:
	var stream:=AudioStreamWAV.new()
	stream.mix_rate=16000
	stream.format=AudioStreamWAV.FORMAT_8_BITS
	var samples:=PackedByteArray()
	samples.resize(16000)
	stream.loop_end=samples.size()
	stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	stream.data=samples
	return stream

func _init()->void:
	run.call_deferred()

func run()->void:
	var mix:=Mixer.new()
	root.add_child(mix)
	var settings:=ConfigFile.new()
	settings.set_value("game","muted",true)
	mix.restore(settings)
	check(AudioServer.is_bus_mute(0),"legacy mute")
	mix.muted=false
	mix.apply_mute()
	for i in Mixer.CHANNELS.size():
		mix.set_level(i,0)
		for j in Mixer.CHANNELS.size():
			check(AudioServer.is_bus_mute(AudioServer.get_bus_index(Mixer.CHANNELS[j]))==(i==j),"independent mute")
		mix.set_level(i,50+i)
	mix.store(settings)
	mix.set_level(0,10)
	mix.restore(settings)
	check(mix.levels==[50,51,52,53],"persisted controls")
	var a:=loop()
	var b:=loop()
	var bed:=loop()
	mix.set_ambience(bed)
	mix.score(a,.1)
	await create_timer(.25).timeout
	mix.score(b,.5)
	await create_timer(.12).timeout
	check(mix.music[0].playing and mix.music[1].playing,"overlapping cues")
	var pos:=mix.ambience.get_playback_position()
	mix.set_ambience(bed)
	check(mix.ambience.get_playback_position()>=pos,"ambience continued")
	mix.score(a,.1)
	mix.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(AudioServer.is_bus_mute(0),"background")
	mix.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await create_timer(.3).timeout
	check(not AudioServer.is_bus_mute(0) and mix.music[1].playing and not mix.music[0].playing and mix.ambience.playing,"single mix after interrupted fade")
	mix.queue_free()
	await create_timer(.2).timeout
	if not failures: print("ALL PASSED")
	quit(failures)
