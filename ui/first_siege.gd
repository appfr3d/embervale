extends RefCounted
# A disposable duel. Stop the simulation at decision points so reading costs no time.
const Sim=preload("res://sim/match.gd")
enum {SCOUT, DUSK, STAFF, ATTACK, DROP, RECOVER, RAID, DEFEND, DONE}
const SPEED:=1.5
const CARDS=[
	["Scout the outer road","Explorers can approach the Bastion safely.","Select the Explorer","Tap the marked road"],
	["Watch the fog at dusk","Night shortens sight. Watch the forest edge."],
	["Staff the Watchtower","Towers keep long sight. Archers add fire.","Select the Archer","Tap the Watchtower"],
	["Break the weakened Bastion","Guards counter Riders and escort your Ram.","Select the Ram and its escort","Tap the Bastion to attack"],
	["Ambush on the road","A fallen bearer drops the Crown in the open."],
	["Recover the dropped Crown","A fighter can carry it home. A Ram cannot.","Select the Rider","Tap the dropped Crown"],
	["Protect your Hall","An enemy alone at the door steals it in 8s."],
	["Stop the theft","Only ground troops can contest a theft.","Select the Guard","Tap the marked doorstep"],
	["Theft stopped • First Siege complete","Hold for 5 minutes or destroy all rival Halls."]
]
var s:=Sim.new(73)
var stage:=SCOUT
var running:=false
var picked:=false
var party:Array=[]
var origin:Vector2
var destination:Vector2i
var lift:=0.
var pause_ticks:=0
var tower:Vector2i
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
	scout=add(tower+Vector2i(0,4),"Explorer")
	archer=add(tower+Vector2i(0,2),"Archer")
	s.refresh()
	prepare()

func add(p:Vector2i,role:String)->int:
	s.spawn(p,role)
	return s.next_id-1

# Stage the next group before accepting either half of an order.
func prepare()->void:
	picked=false
	running=false
	party=[]
	lift=0.
	var c:=s.crown
	match stage:
		SCOUT:
			party=[scout]
			destination=tower+Vector2i(5,0)
		STAFF:
			party=[archer]
			destination=tower
			lift=55.
		ATTACK:
			c.hp=240
			for i in 4:
				party.append(add(tower+Vector2i(1,i-2),"Ram" if i==0 else "Guard"))
			destination=c.fort
			lift=65.
		RECOVER:
			party=[add(c.pos+Vector2i(4,0),"Rider")]
			destination=c.pos
			lift=42.
		DEFEND:
			guard=add(s.home+Vector2i(1,5),"Guard")
			party=[guard]
			destination=s.home+Vector2i(2,2)
		DUSK, DROP, RAID:
			pause_ticks=70
	if party: origin=s.units[party[0]].pos
	s.refresh()

func select_group()->void:
	if not running and party: picked=true

func commit_order()->void:
	if not picked or running: return
	match stage:
		SCOUT, DEFEND: s.order(party,"Move",destination)
		STAFF: s.order(party,"Station",destination)
		ATTACK, RECOVER: Sim.Crown.send(s,party)
	running=true

func advance()->void:
	if not running:
		if pause_ticks==0: return
		pause_ticks-=1
		if pause_ticks: return
		match stage:
			DUSK:
				for team in s.sides(): team.ticks=Sim.Night.DUSK+100
			DROP: s.units.erase(s.crown.unit)
			RAID: s.rival.spawn(s.home+Vector2i(2,0),"Guard")
		running=true
	s.step()
	var c:=s.crown
	match stage:
		SCOUT:
			if s.units[scout].job!="Idle": return
		DUSK:
			if s.ticks<Sim.Night.DARK: return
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
			if c.owner!=0 or c.unit: return
			for id in s.units.keys():
				if s.units[id].role=="Rider": s.units.erase(id)
		RAID:
			if c.raid<15: return
		DEFEND:
			if c.raid: return
	stage+=1
	prepare()
