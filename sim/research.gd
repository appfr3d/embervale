extends RefCounted
# Core studies correspond to Hall levels. Remounts is Saffron-only.
const OPTIONS:=[
	{"name":"Pack frames","effect":"Stewards carry 12 instead of 10","cost":[35,0,0],"seconds":15},
	{"name":"Iron hinges","effect":"Gates take 2 less per hit (min 1)","cost":[20,20,0],"seconds":20},
	{"name":"Honed blades","effect":"Guards deal +2 against troops","cost":[20,0,25],"seconds":25},
	{"name":"Siege heads","effect":"Rams deal +20 against buildings","cost":[35,20,30],"seconds":30},
	{"name":"Remounts","effect":"Windrider training time −25%","cost":[30,0,15],"seconds":20}
]
const PACKS:=0
const HINGES:=1
const BLADES:=2
const SIEGE:=3
const REMOUNTS:=4

static func level(i:int)->int:
	return 2 if i==REMOUNTS else i+1

static func reason(s:RefCounted,i:int)->String:
	if s.eliminated or i<0 or i>=OPTIONS.size(): return "Unavailable"
	if i==REMOUNTS and s.faction!=2: return "Unavailable"
	if i in s.studies.done: return "Learned"
	if s.levels[s.home]<level(i): return "Locked"
	if s.studies.active==i: return "%ds left"%ceili(s.studies.ticks/20.)
	if s.studies.active>=0: return "Busy"
	for k in 3:
		if s.bank[k]<OPTIONS[i].cost[k]: return "Need goods"
	return ""

static func start(s:RefCounted,i:int)->String:
	var why:=reason(s,i)
	if why: return why
	for k in 3: s.bank[k]-=OPTIONS[i].cost[k]
	s.studies.active=i
	s.studies.ticks=20*OPTIONS[i].seconds
	return "Studying "+OPTIONS[i].name

static func step(s:RefCounted)->void:
	var i:int=s.studies.active
	if i<0: return
	s.studies.ticks-=1
	if s.studies.ticks==0:
		s.studies.done.append(i)
		s.studies.active=-1
		s.event=OPTIONS[i].name+" learned"

static func consider(s:RefCounted)->void:
	if s.studies.active>=0: return
	if s.faction==2 and s.bank[0]>=60 and s.bank[2]>=35 and "Stable" in s.structures.values() and not reason(s,REMOUNTS):
		start(s,REMOUNTS)
		return
	if s.faction==1 and s.levels[s.home]>=2 and s.bank[0]>=60 and not reason(s,PACKS):
		start(s,PACKS)
		return
	# Preserve stock for cottages, towers and siege recruitment.
	for i in OPTIONS.size():
		if reason(s,i): continue
		var cost:Array=OPTIONS[i].cost
		if s.bank[0]<cost[0]+60 or s.bank[1]<cost[1]+25 or s.bank[2]<cost[2]+40: continue
		start(s,i)
		return
