extends RefCounted
# Guidance observes the current settlement. It never injects resources or
# assumes a particular sequence of button presses.
static func lesson(s:RefCounted)->Array:
	if s.river:
		var r:Dictionary=s.river
		if r.outcome=="complete":
			return ["Beyond the River • Complete","The embers and supplies are safe.","The Long Night • unlocked, coming soon" if s.Chronicles.unlocked(s)==3 else "Standalone run complete.","Free play"]
		if r.outcome=="failed":
			return ["Route lost • time expired","The caravan left without its supplies.","Menu → Restart lesson to try again.","Free play"]
		var progress:="%d/%d gold • %ds"%[s.scenario.delivered.get(r.rules.cache,0),r.rules.goal,ceili((r.rules.limit-s.ticks)/20.)]
		if not r.scouted:
			return ["Scout the ford • "+progress,"Pan up from the Hall to the mint ring.","Send a steward onto the dry crossing.","Skip"]
		return ["Supply run • "+progress,"Follow the ford up-right. Tap gold with a steward.","Keep the path clear for deliveries to the Hall.","Skip"]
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
