extends RefCounted
const Store=preload("res://sim/storage.gd")
const Sim=Store.Sim
var path:String
var data:={"version":1,"name":"Commander","crest":0,"matches":{}}
var warning:=""
var unreadable:=false

static func valid(d:Dictionary)->bool:
	if d.get("version")!=1 or not d.get("name") is String or d.get("crest") not in [0,1,2]: return false
	if not d.get("matches") is Dictionary: return false
	for row in d.matches.values():
		if not row is Dictionary or row.get("realm") not in [0,1,2]: return false
		if row.get("result") not in ["Victory","Defeat"] or row.get("route") not in ["Crown","Conquest"]: return false
		for key in ["ticks","trained","crowns"]:
			if not row.get(key) is int or row[key]<0: return false
	return true

func _init(file:="user://career")->void:
	path=file
	for source in [path,path+".bak"]:
		if not FileAccess.file_exists(source): continue
		warning="History unreadable"
		var saved:=Store.read_record(source,valid)
		if saved:
			data=saved
			warning="" if source==path else "Recovered previous history"
			return
	if warning:
		unreadable=true

func write(next:Dictionary)->bool:
	if unreadable: return false
	data=next
	var ok:=Store.commit(path,data,valid)
	warning="" if ok else "Session only • check local storage"
	return ok

func identify(title:String,crest:int)->bool:
	var next:=data.duplicate()
	next.name=title.strip_edges().left(16) if title.strip_edges() else "Commander"
	next.crest=crest
	return write(next)

func finish(s:Sim)->void:
	if not s.result or not s.match_id or data.matches.has(s.match_id): return
	var next:=data.duplicate()
	next.matches=data.matches.duplicate()
	next.matches[s.match_id]={"realm":s.faction,"result":s.result,"ticks":s.ticks,
		"route":"Crown" if s.crown.get("winner",-1)>=0 else "Conquest",
		"trained":s.trained,"crowns":s.crown.get("captures",{}).get(s.seat,0)}
	write(next)

func totals()->Dictionary:
	var stats:={"Victory":0,"Defeat":0,"trained":0,"crowns":0,"favorite":"—"}
	var counts:=[0,0,0]
	var most:=0
	for row in data.matches.values():
		stats[row.result]+=1
		stats.trained+=row.trained
		stats.crowns+=row.crowns
		counts[row.realm]+=1
		if counts[row.realm]>most:
			most=counts[row.realm]
			stats.favorite=Sim.Roster.REALMS[row.realm].name
	return stats
