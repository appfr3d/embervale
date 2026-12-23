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
# Completed objectives only accumulate within a run. -1 means no briefing read yet.
var seen_completed:=-1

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
	var seen:Variant=data.run.get("seen_completed",-1)
	var state:Variant=save.player.get("scenario")
	if not state is Dictionary or not state.get("done") is Dictionary: return false
	if not seen is int or seen< -1 or seen>state.done.size(): return false
	return state.get("outcome")=="" and save.player.result=="" and state.get("definition")==definition(data.wins.size(),start.mode,start.flags)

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
		seen_completed=profile.run.get("seen_completed",-1)
		entry=profile.run.entry.duplicate(true)
		difficulty=entry.mode
		active=Store.from_snapshot(profile.run.save.duplicate(true))
	else:
		seen_completed=-1
		entry={"id":m.id,"mode":difficulty,"flags":incoming(selected)}
		active=standalone(entry.id,entry.flags,entry.mode)
	return active

func retry()->Sim:
	seen_completed=-1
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
		next.run={"seen_completed":seen_completed,"entry":entry.duplicate(true),"save":Store.snapshot(active).duplicate(true)}
	else:
		next.run={}
		if active.won and active.scenario.outcome=="complete":
			next.wins[m.id]={"flags":rewards(m,active.ticks,active.scenario.done),"done":active.scenario.done.duplicate(),"ticks":active.ticks,"mode":entry.mode}
	if not Store.commit(path,next,valid): return false
	profile=next
	committed=active.result!=""
	return true

func mark_read()->void:
	seen_completed=active.scenario.done.size()

func mission_badge()->String:
	var unread:int=active.scenario.done.size()-maxi(0,seen_completed)
	if unread>0: return str(unread)
	return "!" if seen_completed<0 else ""

func raid_notice()->String:
	var state:=active.scenario
	var m:Dictionary=book.missions[selected]
	var next_tick:=-1
	var directions:Dictionary=m.get("fronts",{})
	var fronts:Array[String]=[]
	var siege:=false
	for wave in state.definition.waves:
		if not wave.has("source") or active.ticks-wave.tick>=400: continue
		if not Sim.Scenario.supplied(state,active.sides()[int(wave.seat)],wave): continue
		if next_tick<0 or wave.tick<next_tick:
			next_tick=int(wave.tick)
			fronts.clear()
			siege=false
		if wave.tick!=next_tick: continue
		var front:String=directions.get(wave.source,m.goals.get(wave.source,wave.source))
		if front not in fronts: fronts.append(front)
		if "Ram" in wave.get("party",[]): siege=true
	if fronts.is_empty(): return ""
	var origin:="from the "+fronts[0]
	if fronts.size()>1: origin="• "+" + ".join(fronts)
	var seconds:=ceili((next_tick-active.ticks)/20.)
	var force:="siege" if siege else "raid"
	if seconds<=0: return "Incoming %s %s"%[force,origin]
	return "%s %s in %ds"%[force.capitalize(),origin,seconds]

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
