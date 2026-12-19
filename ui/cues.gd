extends RefCounted
# Original mono synthesis, cached once per session. No simulation RNG.
const Mixer=preload("res://ui/mixer.gd")
const Sim=preload("res://sim/match.gd")
const RATE:=22050
const LENGTH:={"axe":.19,"hammer":.22,"delivery":.25,"bow":.23,"steel":.26,"ram":.42,"horn":.93,"order":.17}
const GAP:={"axe":.32,"hammer":.31,"delivery":.23,"bow":.14,"steel":.14,"ram":.32,"horn":.85,"order":.10}
var clips:Dictionary={}
var pool:Array[AudioStreamPlayer]=[]
var horn:AudioStreamPlayer
var next_play:Dictionary={}
var variation:=0
var last_tick:=-1
var clock:=0.
var danger_until:=0.

static func synthesize(kind:String)->AudioStreamWAV:
	var rng:=RandomNumberGenerator.new()
	rng.seed=532
	var count:=roundi(RATE*float(LENGTH[kind]))
	var bytes:=PackedByteArray()
	bytes.resize(2*count)
	var low:=0.
	for i in count:
		var t:=float(i)/RATE
		var w:=TAU*t
		var noise:=rng.randf_range(-1.,1.)
		low=lerpf(low,noise,.24)
		var sample:=0.
		match kind:
			"axe":
				sample=(.68*sin(320*w)+.32*sin(513*w))*exp(-27*t)+noise*exp(-90*t)
			"hammer":
				sample=.58*sin(185*w)*exp(-32*t)+.32*sin(1240*w)*exp(-15*t)+noise*exp(-70*t)
			"delivery","order":
				var second:=maxf(0.,t-(.094 if kind=="delivery" else .063))
				var base:=370. if kind=="delivery" else 640.
				sample=.6*sin(w*base)*exp(-37*t)+.59*sin(TAU*second*base*1.5)*exp(-34*second)
			"bow":
				sample=.55*sin(w*(655.-740.*t))*exp(-23*t)+1.7*low*exp(-13*t)
			"steel":
				sample=noise*exp(-64*t)+(.4*sin(1693*w)+.25*sin(2260*w))*exp(-16*t)
			"ram":
				sample=(.72*sin(w*(86.-40.*t))+low*1.5)*exp(-9*t)
			"horn":
				var phase:=w*196.+TAU*97.66*maxf(0.,t-.35)
				sample=(.54*sin(phase)+.28*sin(2*phase)+.16*sin(3*phase))*minf(1.,t*15.)*minf(1.,(.93-t)*4.)
		var gain:=.32 if kind=="horn" else .095
		var edge:=minf(1.,minf(i/32.,(count-1-i)/128.))
		bytes.encode_s16(2*i,roundi(clampf(sample,-1.,1.)*gain*edge*32767.))
	var stream:=AudioStreamWAV.new()
	stream.mix_rate=RATE
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.data=bytes
	return stream

func setup(mixer:Mixer)->void:
	horn=mixer.player("Effects")
	for i in 4: pool.append(mixer.player("Effects"))
	for kind:String in LENGTH: clips[kind]=synthesize(kind)

func reset()->void:
	last_tick=-1
	danger_until=0.
	next_play.clear()
	horn.stop()
	for p in pool: p.stop()

func play(kind:String,gain:=1.)->bool:
	if clock<next_play.get(kind,0.): return false
	var player:=horn
	if kind!="horn":
		if horn.playing: return false
		for p in pool:
			if not p.playing:
				player=p
				break
		if player==horn: return false
	else:
		for p in pool: p.stop()
	next_play[kind]=clock+float(GAP[kind])
	player.stream=clips[kind]
	player.volume_linear=gain
	player.pitch_scale=1. if kind=="horn" else [1.,.96,1.04][variation%3]
	variation+=1
	player.play()
	return true

static func distance_gain(pos:Vector2,center:Vector2)->float:
	return 1.-smoothstep(5.,19.,pos.distance_to(center))

func observe(s:Sim,center:Vector2)->void:
	if last_tick==s.ticks: return
	for side in s.sides():
		for impact in side.impacts:
			if impact[0]<last_tick: continue
			var start:Vector2=impact[1]
			var end:Vector2=impact[2]
			if not s.map.visible.has(Vector2i(start.round())) or not s.map.visible.has(Vector2i(end.round())): continue
			var gain:=distance_gain(end,center)
			if gain<=0.: continue
			danger_until=clock+6.
			var role:String=impact[3] if impact.size()>3 else ""
			play("bow" if role in ["Archer","Thornbow"] else "ram" if role=="Ram" else "steel",gain)
	for u in s.units.values():
		if u.role!="Steward" or u.returning or not u.route.is_empty(): continue
		if u.job not in ["Gather","Build"] or (last_tick+u.id*4)/16==(s.ticks+u.id*4)/16: continue
		var gain:=distance_gain(u.pos,center)
		if gain>0.: play("axe" if u.job=="Gather" and u.kind==0 else "hammer",gain)
	last_tick=s.ticks
