extends RefCounted
# IDs are stored in saves and online orders. Append new studies at the end.
const OPTIONS:=[
	{"name":"Pack frames","effect":"Stewards carry 12 instead of 10","cost":[35,0,0],"seconds":15},
	{"name":"Iron hinges","effect":"Gates take 2 less per hit (min 1)","cost":[20,20,0],"seconds":20},
	{"name":"Honed blades","effect":"Guards deal +2 against troops","cost":[20,0,25],"seconds":25},
	{"name":"Siege heads","effect":"Rams deal +20 against buildings","cost":[35,20,30],"seconds":30},
	{"name":"Remounts","effect":"Windrider training time −25%","cost":[30,0,15],"seconds":20},
	{"name":"Crop rotation","effect":"Farms yield +3 food","cost":[35,0,0],"seconds":15},
	{"name":"Pathfinders","effect":"Stewards see 2 tiles farther","cost":[25,0,5],"seconds":15},
	{"name":"Steel picks","effect":"Stone and gold take 0.1s less per unit","cost":[30,10,0],"seconds":20},
	{"name":"Apprentices","effect":"Steward training time −25%","cost":[30,0,15],"seconds":20},
	{"name":"Deep shafts","effect":"Mines yield +2 gold","cost":[30,25,0],"seconds":25},
	{"name":"Twin saws","effect":"Sawmills yield +4 timber","cost":[20,15,15],"seconds":25},
	{"name":"Guild charter","effect":"All buildings yield +50% (rounded down)","cost":[45,20,25],"seconds":30},
	{"name":"Fletching","effect":"Bows deal +3 against troops","cost":[50,0,35],"seconds":30}
]
const PACKS:=0
const HINGES:=1
const BLADES:=2
const SIEGE:=3
const REMOUNTS:=4

const CROPS:=5
const PATHFINDERS:=6
const PICKS:=7
const APPRENTICES:=8
const SHAFTS:=9
const SAWS:=10
const GUILD:=11
const FLETCHING:=12
const TIERS:=[
	[PACKS,CROPS,PATHFINDERS],
	[HINGES,PICKS,APPRENTICES],
	[BLADES,SHAFTS,SAWS],
	[SIEGE,GUILD,FLETCHING]
]

static func choices(tier:int,faction:int)->Array:
	if tier==2 and faction==2: return [HINGES,PICKS,REMOUNTS]
	return TIERS[tier-1]

static func level(i:int)->int:
	if i==REMOUNTS: return 2
	for n in TIERS.size():
		if i in TIERS[n]: return n+1
	return 0

static func reason(s:RefCounted,i:int)->String:
	if s.eliminated or i<0 or i>=OPTIONS.size(): return "Unavailable"
	if i not in choices(level(i),s.faction): return "Unavailable"
	if i in s.studies.done: return "Learned"
	if s.levels[s.home]<level(i): return "Locked"
	if s.studies.active==i: return "%ds left"%ceili(s.studies.ticks/20.)
	for other in choices(level(i),s.faction):
		if other in s.studies.done or s.studies.active==other: return "Excluded"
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
		if i==PATHFINDERS: s.refresh()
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
	var defensive:bool=s.tactics.get("plan",0)==1
	for i in [PACKS,HINGES,SHAFTS if defensive else BLADES,GUILD if defensive else SIEGE]:
		if reason(s,i): continue
		var cost:Array=OPTIONS[i].cost
		if s.bank[0]<cost[0]+60 or s.bank[1]<cost[1]+25 or s.bank[2]<cost[2]+40: continue
		start(s,i)
		return
