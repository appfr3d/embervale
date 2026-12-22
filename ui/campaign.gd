extends RefCounted

# Only this local controller can grant progress. Scenarios never receive the profile.
const Store=preload("res://sim/storage.gd")
const Sim=Store.Sim
const MANIFEST="res://scenarios/preview.json"
const MODES=["Normal","Story"]
var book:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
var path:String
var profile:Dictionary
var entry:Dictionary={}
var active:Sim
var selected:=0
var difficulty:=0
var replay:=false
var committed:=false
var discard_pending:=false
var error:=""

func _init(prefix:String="user://campaign_")->void:
	path=prefix+book.id
	# Progress is a completed prefix. Refuse inconsistent links or duplicate IDs.
	var seen:={}
	for i in book.missions.size():
		var m:Dictionary=book.missions[i]
		var following:String=book.missions[i+1].id if i+1<book.missions.size() else ""
		if seen.has(m.id) or m.next!=following:
			error="Invalid mission sequence"
		seen[m.id]=true
	profile=Store.read_record(path,valid)
	if profile.is_empty(): profile=Store.read_record(path+".bak",valid)
	if profile.is_empty():
		if FileAccess.file_exists(path) or FileAccess.file_exists(path+".bak"):
			error="Campaign save unavailable"
		profile={"version":1,"id":book.id,"revision":book.revision,"wins":{},"run":{}}
	selected=mini(profile.wins.size(),book.missions.size()-1)
	if profile.run: difficulty=profile.run.entry.mode

func rewards(m:Dictionary,ticks:int)->Dictionary:
	var flags:={}
	if m.has("reward") and ticks<=m.reward.by_tick: flags[m.reward.flag]=true
	return flags

func valid(data:Dictionary)->bool:
	if data.get("version")!=1 or data.get("id")!=book.id or data.get("revision")!=book.revision: return false
	if not data.get("wins") is Dictionary or not data.get("run") is Dictionary: return false
	if data.wins.size()>book.missions.size(): return false
	for i in data.wins.size():
		var win:Variant=data.wins.get(book.missions[i].id)
		if not win is Dictionary or not win.get("flags") is Dictionary or win.get("mode") not in [0,1] or not win.get("ticks") is int: return false
		if win.ticks<1 or win.flags!=rewards(book.missions[i],win.ticks): return false
	if not data.run: return true
	if data.wins.size()==book.missions.size(): return false
	var start:Variant=data.run.get("entry")
	var save:Variant=data.run.get("save")
	if not start is Dictionary or start.get("mode") not in [0,1] or not start.get("flags") is Dictionary: return false
	if start.get("id")!=book.missions[data.wins.size()].id or not save is Dictionary or not Store.valid_match(save): return false
	var expected:Dictionary={}
	if data.wins:
		expected=data.wins[book.missions[data.wins.size()-1].id].flags
	if start.flags!=expected: return false
	var state:Variant=save.player.get("scenario")
	return state is Dictionary and state.get("outcome")=="" and save.player.result=="" and state.get("definition")==definition(data.wins.size(),start.mode,start.flags)

func definition(index:int,mode:int,flags:Dictionary)->Dictionary:
	var m:Dictionary=book.missions[index]
	var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://scenarios/"+m.scenario+".json"))
	if d.id!=m.scenario or d.revision!=m.revision: return {}
	if mode==1:
		if m.story.has("deadline"): d.deadline=m.story.deadline
		if m.story.has("unit"): d.seats[0].units.append(m.story.unit)
	for key in m.get("incoming",{}):
		if flags.get(key)==true: d.seats[0].units.append(m.incoming[key])
	return d

# Standalone runs have no commit capability, including copies of official fixtures.
func standalone(id:String,flags:Dictionary={},mode:int=0)->Sim:
	for i in book.missions.size():
		if book.missions[i].id!=id: continue
		var s:=Sim.new()
		if Sim.Scenario.prepare(s,definition(i,mode,flags))=="": return s
	return null

func incoming(index:int)->Dictionary:
	if index==0: return {}
	return profile.wins.get(book.missions[index-1].id,{}).get("flags",{}).duplicate()

func launch(resuming:=false)->Sim:
	if error or selected>profile.wins.size() or selected>=book.missions.size() or selected<0: return null
	var m:Dictionary=book.missions[selected]
	replay=profile.wins.has(m.id)
	committed=false
	discard_pending=false
	if resuming:
		if not profile.run or profile.run.entry.id!=m.id: return null
		entry=profile.run.entry.duplicate(true)
		difficulty=entry.mode
		active=Store.from_snapshot(profile.run.save.duplicate(true))
	else:
		entry={"id":m.id,"mode":difficulty,"flags":incoming(selected)}
		active=standalone(entry.id,entry.flags,entry.mode)
	return active

func retry()->Sim:
	committed=false
	discard_pending=false
	active=standalone(entry.id,entry.flags,entry.mode)
	return active

func save()->bool:
	if replay or committed: return true
	if not active or error or selected!=profile.wins.size(): return false
	var m:Dictionary=book.missions[selected]
	if entry.id!=m.id or active.scenario.definition!=definition(selected,entry.mode,entry.flags): return false
	var next:=profile.duplicate()
	next.wins=profile.wins.duplicate()
	if active.result=="":
		next.run={"entry":entry.duplicate(true),"save":Store.snapshot(active).duplicate(true)}
	else:
		next.run={}
		if active.won and active.scenario.outcome=="complete":
			next.wins[m.id]={"flags":rewards(m,active.ticks),"ticks":active.ticks,"mode":entry.mode}
	if not Store.commit(path,next,valid): return false
	profile=next
	committed=active.result!=""
	return true

func goal()->Array:
	var m:Dictionary=book.missions[selected]
	var state:=active.scenario
	var d:Dictionary=state.definition
	var text:String=m.title
	for rule in d.objectives:
		if state.done.has(rule.id): continue
		text=m.goals.get(rule.id,m.title)
		if rule.when=="deliver": text+=" • %d/%d"%[state.delivered.get(state.cells[rule.region],0),rule.amount]
		text+=" • %ds"%ceili((rule.get("tick",d.deadline)-active.ticks)/20.)
		break
	return [text,m.intro,m.objective]
