extends RefCounted
# Guidance observes the current settlement. It never injects resources or
# assumes a particular sequence of button presses.
static func lesson(s:RefCounted)->Array:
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
