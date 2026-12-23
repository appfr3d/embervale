extends RefCounted

# Only this local controller can grant progress. Scenarios never receive the profile.
const Store=preload("res://sim/storage.gd")
const Sim=Store.Sim
const MANIFEST="res://scenarios/fall.json"
const MODES=["Normal","Story"]
var book:Dictionary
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

func _init(prefix:String="user://campaign_",manifest:String=MANIFEST)->void:
	book=JSON.parse_string(FileAccess.get_file_as_string(manifest))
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

func rewards(m:Dictionary,ticks:int,done:Dictionary)->Dictionary:
	var flags:={}
	if not m.has("reward"): return flags
	if ticks<=m.reward.get("by_tick",ticks) and done.has_all(m.reward.get("requires",[])):
		flags[m.reward.flag]=true
	return flags

func valid(data:Dictionary)->bool:
	if data.get("version")!=1 or data.get("id")!=book.id or data.get("revision")!=book.revision: return false
	if not data.get("wins") is Dictionary or not data.get("run") is Dictionary: return false
	if data.wins.size()>book.missions.size(): return false
	for i in data.wins.size():
		var win:Variant=data.wins.get(book.missions[i].id)
		if not win is Dictionary or not win.get("flags") is Dictionary or win.get("mode") not in [0,1] or not win.get("ticks") is int: return false
		if not win.get("done",{}) is Dictionary or win.ticks<1 or win.flags!=rewards(book.missions[i],win.ticks,win.get("done",{})): return false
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
		if m.story.has("bank"): d.seats[0].bank=m.story.bank.duplicate()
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
			next.wins[m.id]={"flags":rewards(m,active.ticks,active.scenario.done),"done":active.scenario.done.duplicate(),"ticks":active.ticks,"mode":entry.mode}
	if not Store.commit(path,next,valid): return false
	profile=next
	committed=active.result!=""
	return true

func goal()->Array:
	var m:Dictionary=book.missions[selected]
	var state:=active.scenario
	var d:Dictionary=state.definition
	var text:String=m.title
	var counts:=[]
	var targets:=0
	var destroyed:=0
	for rule in d.objectives:
		if rule.when in ["army","population"]:
			var current:int=active.units.size() if rule.when=="population" else Sim.Scenario.soldiers(active)
			var value:="done" if state.done.has(rule.id) else "%d/%d"%[current,rule.amount]
			counts.append(m.goals[rule.id]+" "+value)
		if rule.when=="raze":
			targets+=1
			if state.done.has(rule.id): destroyed+=1
	if targets:
		counts.append("Posts %d/%d"%[destroyed,targets])
		return ["  •  ".join(counts),raid_notice()]
	for rule in d.objectives:
		if state.done.has(rule.id): continue
		text=m.goals.get(rule.id,m.title)
		if rule.when=="deliver": text+=" • %d/%d"%[state.delivered.get(state.cells[rule.region],0),rule.amount]
		text+=" • %ds"%ceili((rule.get("tick",d.deadline)-active.ticks)/20.)
		break
	return [text,m.intro]

func raid_notice()->String:
	var state:=active.scenario
	var m:Dictionary=book.missions[selected]
	var soon:Dictionary={}
	for wave in state.definition.waves:
		if not wave.has("source") or not Sim.Scenario.supplied(state,active.sides()[int(wave.seat)],wave): continue
		if active.ticks-wave.tick>=400: continue
		if not soon or wave.tick<soon.tick: soon=wave
	if not soon:
		var remaining:=ceili((state.definition.deadline-active.ticks)/20.)
		return "Time left • %02d:%02d"%[remaining/60,remaining%60]
	var seconds:=ceili((soon.tick-active.ticks)/20.)
	var origin:String=m.goals.get(soon.source,soon.source)
	var force:String="Siege column" if "Ram" in soon.get("party",[]) else "Raid"
	return "%s from %s • %s"%[force,origin,"incoming" if seconds<=0 else "%ds"%seconds]

func bonus_status()->String:
	var m:Dictionary=book.missions[selected]
	var details:=[]
	for rule in active.scenario.definition.objectives:
		if not rule.get("optional",false): continue
		var status:String=m.goals[rule.id]
		if active.scenario.done.has(rule.id): status=m.get("completed",{}).get(rule.id,"Complete")
		elif rule.when=="preserve" and not Sim.Scenario.preserved(active,rule): status="Veteran lost"
		details.append(status)
	return "  •  ".join(details)

# The simulation latches headcount milestones even if the army later takes losses.
func checklist()->Array[Dictionary]:
	var m:Dictionary=book.missions[selected]
	var state:=active.scenario
	var rows:Array[Dictionary]=[]
	for rule in state.definition.objectives:
		var done:bool=state.done.has(rule.id)
		var row:={"title":m.get("tasks",{}).get(rule.id,m.goals.get(rule.id,rule.id)),
			"optional":rule.get("optional",false),"done":done,"failed":false,
			"status":"Complete" if done else "Pending","region":""}
		if not done:
			match rule.when:
				"population": row.status="%d / %d"%[active.units.size(),rule.amount]
				"army": row.status="%d / %d"%[Sim.Scenario.soldiers(active),rule.amount]
				"deliver": row.status="%d / %d"%[state.delivered.get(state.cells[rule.region],0),rule.amount]
				"raze":
					row.region=rule.region
					row.status="Locate"
				"preserve":
					row.failed=not Sim.Scenario.preserved(active,rule)
					row.status="Lost" if row.failed else "Alive"
				"tick": row.status="%ds left"%ceili((rule.tick-active.ticks)/20.)
		rows.append(row)
	return rows
