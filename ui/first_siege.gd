extends RefCounted
# A disposable duel. Stop the simulation at decision points so reading costs no time.
const Sim=preload("res://sim/match.gd")
enum {SCOUT, DUSK, STAFF, ATTACK, DROP, RECOVER, RAID, DEFEND, DONE}
const CARDS=[
	["Scout the outer road","Explorers can approach the Bastion safely.","Scout ahead"],
	["Watch the fog at dusk","Night shortens sight. Watch the forest edge.","Wait for night"],
	["Staff the Watchtower","Towers keep long sight. Archers add fire.","Send Archer"],
	["Break the weakened Bastion","Guards counter Riders and escort the Ram.","March together"],
	["Ambush on the road","A fallen bearer drops the Crown in the open.","Play ambush"],
	["Recover the dropped Crown","Who can carry the Crown back to your Hall?","Send Rider"],
	["Protect your Hall","An enemy alone at the door steals it in 8s.","Start raid"],
	["Stop the theft","Who can interrupt the raid at the door?","Send Guard"],
	["Theft stopped • First Siege complete","Hold for 5 minutes or destroy all rival Halls.","Finish"]
]
var s:=Sim.new(73)
var stage:=SCOUT
var running:=false
var hint:=""

func alternative()->String:
	if stage==RECOVER: return "Ram"
	if stage==DEFEND: return "Tower"
	return ""

func reconsider()->void:
	if stage==RECOVER: hint="Rams break walls. Only fighters carry the Crown."
	if stage==DEFEND: hint="Tower fire helps, but only ground troops contest theft."

var tower:Vector2i
var focus:Vector2
var scout:int
var archer:int
var guard:int

func _init()->void:
	s.start_war(0,1)
	s.human_seats=2
	Sim.Crown.setup(s)
	var fort:Vector2i=s.crown.fort
	tower=fort+Vector2i(-9,0)
	s.map.block(tower)
	s.structures[tower]="Watchtower"
	s.levels[tower]=1
	s.map.sites[tower]=s.BUILD_TIME
	s.health[tower]=s.capacity(tower)
	scout=add(tower+Vector2i(0,3),"Explorer")
	archer=add(tower+Vector2i(0,2),"Archer")
	s.refresh()
	focus=Vector2(tower)

func add(p:Vector2i,role:String)->int:
	s.spawn(p,role)
	return s.next_id-1

func act()->void:
	if running or stage==DONE: return
	hint=""
	running=true
	var c:=s.crown
	match stage:
		SCOUT: s.order([scout],"Move",tower+Vector2i(5,0))
		DUSK:
			for team in s.sides(): team.ticks=Sim.Night.DUSK
		STAFF: s.order([archer],"Station",tower)
		ATTACK:
			c.hp=240
			var party:=[]
			for i in 4:
				party.append(add(tower+Vector2i(1,i-2),"Ram" if i==0 else "Guard"))
			Sim.Crown.send(s,party)
			focus=Vector2(c.fort)
		DROP:
			s.units.erase(c.unit)
		RECOVER:
			Sim.Crown.send(s,[add(c.pos+Vector2i(4,0),"Rider")])
		RAID:
			s.rival.spawn(s.home+Vector2i(2,0),"Guard")
		DEFEND:
			guard=add(s.home+Vector2i(1,5),"Guard")
			s.order([guard],"Move",s.home+Vector2i(1,2))

func advance()->void:
	if not running: return
	s.step()
	var c:=s.crown
	match stage:
		SCOUT:
			focus=s.units[scout].pos
			if s.units[scout].job!="Idle": return
		DUSK:
			if s.ticks<Sim.Night.DARK: return
			focus=Vector2(tower)
		STAFF:
			if not s.garrison.has(tower): return
		ATTACK:
			if not c.unit: return
			# Leave the bearer alone for the scripted ambush.
			for id in s.units.keys():
				if id!=c.unit and s.units[id].role=="Guard": s.units.erase(id)
		DROP:
			if c.owner!=-1: return
		RECOVER:
			focus=Vector2(c.pos)
			if c.owner!=0 or c.unit: return
			for id in s.units.keys():
				if s.units[id].role=="Rider": s.units.erase(id)
		RAID:
			if c.raid<15: return
		DEFEND:
			if c.raid: return
	stage+=1
	running=false
