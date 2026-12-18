extends RefCounted
const Sim=preload("res://sim/match.gd")
const Mixer=preload("res://ui/mixer.gd")
const TRACKS={
	"menu":preload("res://audio/menu.ogg"),
	"day":preload("res://audio/day.ogg"),
	"night":preload("res://audio/night.ogg"),
	"battle":preload("res://audio/battle.ogg"),
	"crown":preload("res://audio/crown.ogg"),
	"final":preload("res://audio/final.ogg"),
	"victory":preload("res://audio/victory.ogg"),
	"defeat":preload("res://audio/defeat.ogg")
}
const BIRDS=preload("res://audio/birds.ogg")
const CRICKETS=preload("res://audio/crickets.ogg")
const RIVER=preload("res://audio/river.ogg")
var mixer:Mixer
var insects:AudioStreamPlayer
var river:AudioStreamPlayer
var active:=""
var unlocked:=false
var water_gain:=0.
var scan_in:=0.

func setup(bus:Mixer)->void:
	mixer=bus
	for key:String in TRACKS:
		TRACKS[key].loop=key not in ["victory","defeat"]
	for bed in [BIRDS,CRICKETS,RIVER]: bed.loop=true
	insects=mixer.player("Ambience")
	river=mixer.player("Ambience")

func unlock()->void:
	if unlocked: return
	unlocked=true
	mixer.ambience.volume_linear=0.
	mixer.set_ambience(BIRDS)
	insects.stream=CRICKETS
	insects.volume_linear=0.
	insects.play()
	river.stream=RIVER
	river.volume_linear=0.
	river.play()

static func theme(s:Sim,menu:bool,danger:bool)->String:
	if menu: return "menu"
	if s.result!="": return "victory" if s.won else "defeat"
	if s.theft_warning: return "battle"
	if s.crown and s.crown.owner>=0:
		if s.crown.unit==0 and Sim.Crown.seconds(s.crown)<=60: return "final"
		return "crown"
	if danger or s.hall_warning: return "battle"
	return "night" if Sim.Night.amount(s.ticks)>=.5 else "day"

static func water_near(s:Sim,center:Vector2i)->float:
	# Never use an undiscovered river to guide exploration.
	var nearest:=36
	for y in range(-5,6):
		for x in range(-5,6):
			var d:=x*x+y*y
			if d>=nearest: continue
			var p:=center+Vector2i(x,y)
			if s.map.explored.has(p) and s.map.water(p): nearest=d
	return 1.-smoothstep(0.,36.,nearest)

static func approach(player:AudioStreamPlayer,target:float,step:float)->void:
	# Don't queue unchanged gains on the audio thread every frame.
	var current:=player.volume_linear
	if not is_equal_approx(current,target):
		player.volume_linear=move_toward(current,target,step)

func advance(s:Sim,menu:bool,danger:bool,center:Vector2,delta:float)->void:
	if not unlocked: return
	var choice:=theme(s,menu,danger)
	if choice!=active:
		var ending:=choice in ["victory","defeat"]
		# All six looping arrangements share the same 16-bar timeline.
		var old:=mixer.music[mixer.current]
		var offset:=0.
		if old.playing and not ending and active not in ["victory","defeat"]:
			offset=old.get_playback_position()
		mixer.score(TRACKS[choice],.55 if ending or active=="final" else 1.6,offset)
		active=choice
	var darkness:=0. if menu else Sim.Night.amount(s.ticks)
	approach(mixer.ambience,1.-darkness,delta)
	approach(insects,darkness,delta)
	scan_in-=delta
	if scan_in<=0.:
		scan_in=.25
		water_gain=0. if menu else water_near(s,Vector2i(center.round()))
	approach(river,water_gain,delta*.6)
