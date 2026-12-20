extends RefCounted
# Optional, local measurement after Continue. Never feed timings back into play.
const Storage=preload("res://sim/storage.gd")
const Sim=preload("res://sim/match.gd")
var sink:JavaScriptObject
var start:int
var samples:=PackedInt64Array()
var warnings:=0

func _init(receiver:JavaScriptObject,reduced:bool,battery:bool)->void:
	sink=receiver
	start=Time.get_ticks_usec()
	sink.begin(reduced,battery)

func sample(s:Sim,before:int)->bool:
	var now:=Time.get_ticks_usec()
	samples.append(now-before)
	if s.hall_warning: warnings+=1
	if samples.size()<100: return false
	sink.end()
	var state:=[s.map.nodes,s.wolves,s.crown,s.milestones]
	for team:Sim in s.sides():
		state.append([Storage.pack(team),team.map.visible,team.result])
	var fingerprint:=Storage.digest(var_to_bytes(state)).hex_encode()
	# Separate fixed route workload after the timing window.
	var paths:=0
	var stamp:=Time.get_ticks_usec()
	for i in 100:
		var goal:=Vector2i(13 if i%2 else 27,5)
		if s.map.route(Sim.Valley.SPAWN[i%4],goal,1).size(): paths+=1
	var route_us:=Time.get_ticks_usec()-stamp
	sink.finish(JSON.stringify({"elapsed":now-start,"steps":Array(samples),"paths":paths,
		"route_us":route_us,"state":fingerprint,"warnings":warnings,"extent":s.map.extent}))
	return true
