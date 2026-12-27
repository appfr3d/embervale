extends RefCounted
const Scenario=preload("res://sim/scenario.gd")

static func badge(completed:int,seen:int)->String:
	var unread:=completed-maxi(0,seen)
	if unread>0: return str(unread)
	return "!" if seen<0 else ""

static func row(title:String,done:bool,locked:=false,optional:=false)->Dictionary:
	return {"title":"????" if locked else title,"optional":optional,"done":done,
		"failed":false,"status":"Locked" if locked else "Complete" if done else "Pending","region":""}

static func checklist(s:RefCounted,tasks:Dictionary,goals:Dictionary={})->Array[Dictionary]:
	var state:Dictionary=s.scenario
	var rows:Array[Dictionary]=[]
	for rule in state.definition.objectives:
		var done:bool=state.done.has(rule.id)
		var locked:=Scenario.locked(state.done,rule)
		var item:=row(tasks.get(rule.id,goals.get(rule.id,rule.id)),done,locked,rule.get("optional",false))
		rows.append(item)
		if done or locked: continue
		if state.outcome=="failed":
			item.failed=true
			item.status="Failed"
			continue
		match rule.when:
			"earn": item.status="%d / %d"%[s.earned[int(rule.resource)],rule.amount]
			"population": item.status="%d / %d"%[s.units.size(),rule.amount]
			"army": item.status="%d / %d"%[Scenario.soldiers(s),rule.amount]
			"deliver":
				item.status="%d / %d"%[state.delivered.get(state.cells[rule.region],0),rule.amount]
				if s.guided: item.region=rule.region
			"enter":
				if s.guided:
					item.region=rule.region
					item.status="Locate"
			"raze":
				item.region=rule.region
				item.status="Locate"
			"preserve":
				item.failed=not Scenario.preserved(s,rule)
				item.status="Lost" if item.failed else "Alive"
			"tick": item.status="%ds left"%ceili((rule.tick-s.ticks)/20.)
	return rows
