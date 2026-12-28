extends RefCounted
const Mission=preload("res://ui/mission.gd")
const Scenario=Mission.Scenario
const TASKS={
	"timber":"Deliver %d timber to the Hall",
	"food":"Harvest %d food from a Farm",
	"beds":"Finish a Cottage",
	"people":"Grow to %d people",
	"scout":"Reach the marked ford",
	"supply":"Deliver %d gold from the mine",
	"barracks":"Finish a Barracks",
	"range":"Finish a Range",
	"company":"Field 2 Guards and 2 Archers",
	"escort":"Field %d soldiers",
	"camp":"Destroy the enemy barracks"
}

static func title(s:RefCounted)->String:
	if s.river: return "Beyond the River"
	return "Reclaim the Ford" if s.scenario else "A New Home"

static func completed(s:RefCounted)->int:
	if s.scenario: return s.scenario.done.size()
	var count:=0
	for item in checklist(s):
		if item.done: count+=1
	return count

static func task(rule:Dictionary)->String:
	var text:String=TASKS[rule.id]
	return text%rule.amount if rule.has("amount") else text

static func checklist(s:RefCounted)->Array[Dictionary]:
	if s.scenario:
		var tasks:={}
		for rule in s.scenario.definition.objectives: tasks[rule.id]=task(rule)
		if tasks.has("company"): tasks.camp="Defeat the Guards and raze their barracks"
		return Mission.checklist(s,tasks)
	# Standalone settlement saves predate the scenario runner.
	var beds:bool=s.levels.keys().any(func(p:Vector2i)->bool: return s.kind_at(p)=="Cottage")
	return [Mission.row("Harvest food",s.earned[3]>0),Mission.row("Deliver timber",s.earned[0]>0),
		Mission.row("Finish a Cottage",beds),Mission.row("Train two recruits",s.trained>=2)]

static func delivery(s:RefCounted,goal:int,cache:Vector2i,clock:String="")->Array:
	var delivered:int=s.scenario.delivered.get(cache,0)
	var loads:=ceili(float(goal-delivered)/s.carry_limit())
	var assigned:bool=s.units.values().any(func(u:Dictionary)->bool: return u.job=="Gather" and u.goal==cache)
	return ["%d/%d gold delivered"%[delivered,goal]+clock,
		"Leave the miner gathering. Trips repeat." if assigned else "Select a steward. Locate the mine and tap gold.",
		"%d trip%s left • Up to %d gold per load to the Hall"%[loads,"s" if loads!=1 else "",s.carry_limit()],"Skip"]

static func finished(s:RefCounted,kind:String)->bool:
	for p in s.levels:
		if s.kind_at(p)==kind: return true
	return false

static func build(s:RefCounted,kind:String)->Array:
	if s.structures.keys().any(func(p:Vector2i)->bool: return s.kind_at(p)==kind and not s.levels.has(p)):
		return ["Finish the "+kind,"If work stops, select a steward and tap the site.","The foundation alone does not count.","Skip"]
	var price:int=s.BUILDINGS[kind].timber
	if s.bank[0]<price:
		return ["%s • %d/%d timber"%[kind,s.bank[0],price],"Select a steward and tap a tree.","Leave them gathering until you have enough.","Skip"]
	var tab:="Military" if kind in ["Barracks","Range"] else "Settlement"
	return ["Build a %s • %d timber"%[kind,price],"Select a steward. Tap Build, %s, then %s."%[tab,kind],"Choose open ground and confirm Build.","Skip"]

# Read quantities from the saved rules, including when resuming an older target.
static func crossing(s:RefCounted)->Array:
	var state:Dictionary=s.scenario
	var done:Dictionary=state.done
	if state.outcome=="complete":
		return ["The ford is safe • Complete","Your settlement is safe.","Choose Free play in the menu to keep building.","Free play"]
	var party:Array=[]
	var targets:={}
	for rule in state.definition.objectives:
		if rule.when=="muster": party=rule.party
		if rule.has("amount"): targets[rule.id]=int(rule.amount)
	if not done.has("timber"):
		return ["%d/%d timber delivered"%[s.earned[0],targets.timber],"Select a steward, then tap a tree.","They return automatically. Keep them logging.","Skip"]
	if not done.has("food") or (not done.has("company") and not done.has("escort") and not finished(s,"Farm")):
		if not finished(s,"Farm"): return build(s,"Farm")
		return ["Wait for the harvest","A finished Farm produces food every 10 seconds.","Tap Idle to find a free steward for the next task.","Skip"]
	if not done.has("beds") or (not done.has("people") and s.cap<targets.people): return build(s,"Cottage")
	if not done.has("people"):
		if s.units.size()+s.queued>=targets.people:
			return ["%d/%d people • Training"%[s.units.size(),targets.people],"Wait for recruits to leave the Hall.","Only people in the field count.","Skip"]
		return ["%d/%d people • Train stewards"%[s.units.size(),targets.people],"Tap the Hall, then Steward. Each costs 30 food.","%d food ready • %d in training"%[s.bank[3],s.queued] if s.bank[3]>=30 else "Wait for the Farm • %d/30 food ready"%s.bank[3],"Skip"]
	if not done.has("scout"):
		return ["Scout the ford","Select a steward. Open Mission and tap Locate.","Tap the mint ring to reach the crossing.","Skip"]
	if not done.has("supply"): return delivery(s,targets.supply,state.cells.mine)
	if not done.has("barracks"): return build(s,"Barracks")
	if party:
		if not done.has("range"): return build(s,"Range")
		if not done.has("company") or s.troops(false).is_empty(): return muster(s,party)
		if not s.rival.units:
			return ["Destroy the enemy barracks","Tap Army, open Mission and tap Locate.","Move close, then tap the barracks to attack.","Skip"]
		var title:="Defeat the remaining Guards" if not s.rival.structures.has(state.cells.camp) else "Attack the outpost"
		return [title,"Tap Army, then Mission and Locate.","Choose Advance and tap beside the outpost.","Skip"]
	if not done.has("escort") or s.troops(false).is_empty():
		if s.units.size()+s.queued>=s.cap and not s.queued: return build(s,"Cottage")
		if not finished(s,"Barracks"): return build(s,"Barracks")
		var waiting:=0
		for queue in s.queues.values(): waiting+=queue.roles.count("Guard")
		if Scenario.soldiers(s)+waiting>=targets.escort:
			return ["Training the escort","Wait for the Guards to leave the Barracks.","%d in the field • %d in training"%[Scenario.soldiers(s),waiting],"Skip"]
		if s.bank[2]<s.ROLES.Guard.cost[2]:
			return ["Gather gold for the escort","Send a steward back to the mine.","Each Guard costs 5 gold and 35 food.","Skip"]
		return ["%d/%d soldiers • Train Guards"%[Scenario.soldiers(s),targets.escort],"Tap your Barracks, then Guard • 35 food, 5 gold.","The gold you brought home pays for the escort." if s.bank[3]>=35 else "Wait for the Farm • %d/35 food ready"%s.bank[3],"Skip"]
	return ["Clear the crossing","Tap Army, open Mission and tap Locate.","Move beside the ring. Tap the barracks to attack.","Skip"]

static func muster(s:RefCounted,party:Array)->Array:
	var missing:=Scenario.needed(s,party)
	var count:=missing.size()
	for queue in s.queues.values():
		for role in queue.roles: missing.erase(role)
	if not missing:
		return ["Training your army","Wait for the soldiers to finish training.","%d of %d ready"%[party.size()-count,party.size()],"Skip"]
	if s.units.size()+s.queued>=s.cap: return build(s,"Cottage")
	var role:String=missing.front()
	var site:String=s.ROLES[role].from
	if not finished(s,site): return build(s,site)
	var cost:Array=s.ROLES[role].cost
	var hint:="Each costs %d food and %d %s."%[cost[3],maxi(cost[0],cost[2]),"timber" if cost[0] else "gold"]
	if s.bank[0]<cost[0]: hint="Gather timber • %d/%d ready"%[s.bank[0],cost[0]]
	elif s.bank[2]<cost[2]: hint="Gather gold • %d/%d ready"%[s.bank[2],cost[2]]
	elif s.bank[3]<cost[3]: hint="Wait for food • %d/%d ready"%[s.bank[3],cost[3]]
	return ["Train %d more %s%s"%[missing.count(role),role,"s" if missing.count(role)>1 else ""],"Tap your %s, then %s."%[site,role],hint,"Skip"]

static func lesson(s:RefCounted)->Array:
	if s.scenario and not s.river: return crossing(s)
	if s.river:
		var r:Dictionary=s.river
		if r.outcome=="complete":
			return ["Beyond the River • Complete","The embers and supplies are safe.","Choose Free play in the menu to keep building.","Free play"]
		if r.outcome=="failed":
			return ["Route lost • time expired","The caravan left without its supplies.","Choose Restart lesson in the menu to try again.","Free play"]
		var progress:="%ds"%ceili((r.rules.limit-s.ticks)/20.)
		if not r.scouted:
			return ["Scout the ford • "+progress,"Pan up from the Hall to the mint ring.","Send a steward onto the dry crossing.","Skip"]
		return delivery(s,r.rules.goal,r.rules.cache," • "+progress)
	# Legacy A New Home saves keep the peaceful settlement controls.
	var farm:=false
	var beds:=false
	var house:=false
	for p in s.structures:
		if s.kind_at(p)=="Farm": farm=true
		if s.kind_at(p)=="Cottage":
			house=true
			if s.levels.has(p): beds=true
	if s.earned[3]>0 and s.earned[0]>0 and beds and s.trained>=2:
		return ["A New Home • Complete","Two new stewards have joined your valley.","Continue building freely, or restart the lesson.","Free play"]
	if farm and s.earned[3]==0:
		return ["Wait for the first harvest","Only a finished Farm produces food.","A level-one Farm gives 10 food every five seconds.","Skip"]
	if (s.bank[0]<40 and not farm) or (s.earned[0]==0 and farm) or (farm and not house and s.bank[0]<50):
		for u in s.units.values():
			if u.kind==0 and u.returning:
				return ["Watch the delivery","Timber counts when it reaches the Hall.","Watch the worker carry the load home.","Skip"]
		return ["Deliver timber","Tap Idle to select a free steward, then a tree.","Stewards must carry timber back to the Hall.","Skip"]
	if not farm:
		return ["Place a Farm","Food starts at zero. Select a steward and tap Farm.","Choose open ground, then confirm Build.","Skip"]
	if not house:
		return ["Add four beds","Select a steward, tap Cottage and place it.","A finished Cottage raises the bed limit by four.","Skip"]
	if not beds:
		return ["Finish the Cottage","If work stops, select a steward and tap the site.","Idle cycles through workers without orders.","Skip"]
	if s.trained+s.queued>=2:
		return ["Welcome the recruits","Keep time running until both stewards arrive.","The Hall trains one recruit at a time.","Skip"]
	if s.bank[3]<30:
		return ["Wait for food","Each new steward needs 30 food from Farms.","Check the food count in the top bar.","Skip"]
	return ["Train at the Hall","Tap the Hall and choose Train. Recruit two in total.","%d trained • %d in training"%[s.trained,s.queued],"Skip"]
