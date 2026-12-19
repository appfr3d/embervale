extends RefCounted
# A disposable duel. Stop the simulation at decision points so reading costs no time.
const Sim=preload("res://sim/match.gd")
enum {EXPOSE, SCOUT, DUSK, STAFF, TRAIN, ATTACK, DROP, RECOVER, RAID, DEFEND, DONE}
const SPEED:=1.5
const CARDS=[
	["Test the Bastion’s range","Watch what its arrows do to a lone Guard.","Select the Guard","Tap the marked road"],
	["Scout the same road","The Guard fell here. The Bastion ignores Explorers.","Select the Explorer","Tap the marked road"],
	["Watch the fog at dusk","Night shortens sight. Watch the forest edge."],
	["Staff the Watchtower","Towers keep long sight. Archers add fire.","Select the Archer","Tap the Watchtower"],
	["Train a Hall defender","A Guard costs 35 food and 5 gold at the Barracks.","Select the Barracks","Train Guard"],
	["Break the weakened Bastion","Guards counter Riders. Your Rider joins the siege.","Select the Ram and its escort","Tap the Bastion to attack"],
	["Ambush on the road","A fallen bearer drops the Crown in the open."],
	["Recover the dropped Crown","Send your surviving Rider to carry it home.","Select the Rider","Tap the dropped Crown"],
	["Protect your Hall","An enemy alone at the door steals it in 8s."],
	["Stop the theft","Attack the raider. Your Guard must reach the door.","Select your trained Guard","Tap the enemy Guard"],
	["Guard reached the door • Theft stopped","Hold for 5 minutes or destroy all rival Halls."]
]
var s:=Sim.new(73)
var stage:=EXPOSE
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
var rider:int
var raider:int
var exposed:int
var barracks:Vector2i
var source_lift:=18.
var ready_tick:=0

func interactive()->bool:
	return stage==TRAIN or not party.is_empty()

func _init()->void:
	s.start_war(0,1)
	s.human_seats=2
	Sim.Crown.setup(s)
	var fort:Vector2i=s.crown.fort
	tower=fort+Vector2i(-9,0)
	building(tower,"Watchtower")
	barracks=s.home+Vector2i(-3,2)
	building(barracks,"Barracks")
	for x in [-4,-2]:
		var farm:=s.home+Vector2i(x,-2)
		building(farm,"Farm")
		s.map.farms[farm]=0
	for x in [-3,0,3]:
		building(s.home+Vector2i(x,-3),"Cottage")
		s.cap+=4
	# A returning steward supplies the gold. Food still starts at zero.
	var miner:Dictionary=s.units[1]
	miner.kind=2
	miner.load=5
	s.order([miner.id],"Deliver",s.home)
	for id in [2,3,4]: s.order([id],"Move",s.home+Vector2i(5,id-5))
	exposed=add(tower+Vector2i(0,4),"Guard")
	scout=add(tower+Vector2i(0,6),"Explorer")
	archer=add(tower+Vector2i(0,2),"Archer")
	prepare()

func building(at:Vector2i,kind:String)->void:
	s.map.block(at)
	s.structures[at]=kind
	s.levels[at]=1
	s.map.sites[at]=s.BUILD_TIME
	s.health[at]=s.capacity(at)

func add(p:Vector2i,role:String)->int:
	s.spawn(p,role)
	return s.next_id-1

# Stage the next group before accepting either half of an order.
func prepare()->void:
	picked=false
	running=false
	party=[]
	lift=0.
	source_lift=18.
	var c:=s.crown
	match stage:
		EXPOSE, SCOUT:
			party=[exposed if stage==EXPOSE else scout]
			destination=tower+Vector2i(5,0)
		STAFF:
			party=[archer]
			destination=tower
			lift=55.
		TRAIN:
			destination=barracks
			origin=Vector2(barracks)
			lift=42.
			source_lift=42.
		ATTACK:
			c.hp=240
			for i in 4:
				party.append(add(tower+Vector2i(1,i-2),"Ram" if i==0 else "Guard"))
			rider=add(tower+Vector2i(1,3),"Rider")
			party.append(rider)
			destination=c.fort
			lift=65.
		RECOVER:
			party=[rider]
			destination=c.pos
			lift=42.
		DEFEND:
			party=[guard]
			destination=s.rival.cell(s.rival.units[raider])
			lift=18.
		DUSK, DROP, RAID:
			pause_ticks=70
	if party: origin=s.units[party[0]].pos
	s.refresh()

func select_group()->void:
	if not running and interactive(): picked=true

func commit_order()->void:
	if not picked or running: return
	match stage:
		EXPOSE, SCOUT: s.order(party,"Move",destination)
		DEFEND: Sim.War.attack(s,s.rival,party,raider)
		TRAIN:
			if s.train("Guard",barracks)!="Guard queued": return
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
			RAID:
				s.rival.spawn(s.home+Vector2i(2,0),"Guard")
				raider=s.rival.next_id-1
		running=true
	s.step()
	var c:=s.crown
	match stage:
		EXPOSE:
			if s.units.has(exposed) or s.casualties: return
		SCOUT:
			if s.units[scout].job!="Idle": return
		DUSK:
			if s.ticks<Sim.Night.DARK: return
		STAFF:
			if not s.garrison.has(tower): return
		TRAIN:
			if not s.trained: return
			if not guard:
				guard=s.next_id-1
				s.units[guard].job="Hold"
				ready_tick=s.ticks
			if s.ticks-ready_tick<76: return
		ATTACK:
			# Keep the Rider at the breach for the player's recovery order.
			if not c.hp and s.units.has(rider) and s.units[rider].job=="Recover":
				s.idle(s.units[rider])
			if not c.unit: return
			for id in party:
				if id!=c.unit and s.units.has(id) and s.units[id].job=="Recover": s.idle(s.units[id])
			if c.pos.distance_to(c.fort)<4.: return
		DROP:
			if c.owner!=-1: return
		RECOVER:
			if c.owner!=0 or c.unit: return
			s.order([rider],"Move",s.home+Vector2i(5,2))
		RAID:
			if c.raid<15 or s.units[rider].job=="Move": return
			# Keep the returning escort from chasing the thief on its own.
			s.targets.erase(rider)
			s.units[rider].job="Hold"
		DEFEND:
			if c.raid or not s.units[guard].cool: return
	stage+=1
	prepare()
