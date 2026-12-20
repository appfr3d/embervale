extends SceneTree
# Long-running paired trials. Use room starts for equal deposits and keep
# playing to the last seat even when the host is knocked out.
const Online=preload("res://sim/online.gd")
const Sim=Online.Sim
const CASES:=[
	[73,60,0,[0,1]],
	[42,80,1,[1,2]],
	[109,100,3,[2,0]],
	[117,80,2,[0,1,2,0,1]],
	[73,60,0,[0,1]],
]

func contact(teams:Array)->bool:
	for a:Sim in teams:
		for b:Sim in teams:
			if a==b: continue
			if a.map.visible.has(b.home): return true
			for u:Dictionary in b.units.values():
				if a.map.visible.has(b.cell(u)): return true
	return false

func trial(level:int,royal:bool,swap:int)->void:
	var row:Array=CASES[level]
	var realms:Array=row[3].duplicate()
	if swap: realms.push_back(realms.pop_front())
	var room:=Online.new({"humans":1,"bots":realms.size()-1,"names":["Host"],
		"seed":row[0],"size":row[1],"map":row[2],"realms":realms,"difficulty":level,"crown":royal},0)
	var s:=room.root
	var first:=-1
	var last:=0
	var quiet:=0
	var previous:=0
	var depleted:={}
	var winner:=-1
	var waves:=[]
	var gold:=[]
	for tick in 30000:
		if not s.eliminated:
			for foe:Sim in s.rivals:
				if not foe.eliminated:
					Sim.War.think(s,foe)
					break
		room.tick()
		if tick%20==0:
			if first<0 and contact(room.teams): first=tick/20
			var activity:=0
			for team:Sim in room.teams:
				if team.eliminated: continue
				if team.earned[2]>0 and team.bank[2]==0 and not depleted.has(team.seat):
					depleted[team.seat]=tick/20
				activity+=team.kills+team.razed+team.health[team.home]
				for amount:int in team.earned: activity+=amount
			if activity!=previous:
				last=tick
				previous=activity
			quiet=maxi(quiet,(tick-last)/20)
		if s.result!="": break
	for team:Sim in room.teams:
		if team.won: winner=team.seat
		waves.append(team.tactics.get("waves",0))
		gold.append(team.bank[2])
	if s.result=="":
		for team:Sim in room.teams:
			print("CAP ",team.seat," Hall ",team.health[team.home]," troops ",team.troops().size(),
				" gold delivered ",team.earned[2]," bank ",team.bank," waves ",team.tactics.waves,
				" kills ",team.kills," razed ",team.razed," rams ",team.units.values().filter(
					func(u:Dictionary)->bool: return u.role=="Ram").size())
	var route:="cap" if s.result=="" else "hold" if s.crown.get("winner",-1)>=0 else "halls"
	print("TRIAL ",JSON.stringify({"level":level,"crown":royal,"swap":swap,"realms":realms,
		"winner":winner,"route":route,"contact":first,"seconds":room.clock/20.,"quiet":quiet,
		"first_empty":depleted,"gold":gold,"waves":waves,"checksum":room.checksum()}))

func _init()->void:
	var args:=OS.get_cmdline_user_args()
	for level in CASES.size():
		if args.size()>1 and str(level) not in args.slice(1): continue
		for royal:bool in [false,true]:
			if args and args[0]!=("crown" if royal else "conquest"): continue
			for swap in 2: trial(level,royal,swap)
	quit()
