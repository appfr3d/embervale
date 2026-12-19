extends SceneTree
const Online=preload("res://sim/online.gd")
const Sim=Online.Sim
const Save=preload("res://sim/storage.gd")
const A:=Vector2i(15,16)
const B:=Vector2i(22,17)
const C:=Vector2i(22,21)

func exercise(game:Online)->void:
	var s:=game.root
	s.cap=9
	assert(s.train()!="Steward queued" and s.queued==0 and s.bank[3]==0)
	s.bank=[600,150,100,400]
	for p in [A,B,C]:
		var kind:="Cottage" if p==C else "Barracks"
		assert(s.build([1 if p==A else 2 if p==B else 3],p,kind)=="Foundation placed")
	for i in 320: s.economy()
	s.cap=s.units.size()+4
	var before:=s.bank.duplicate()
	for p in [A,A,A,B]: assert(s.train("Guard",p)=="Guard queued")
	assert(s.queued==4 and s.train()!="Steward queued")
	for i in 33: s.produce()
	var q:Dictionary=s.queues[A]
	var other:Dictionary=s.queues[B].duplicate(true)
	assert(s.queue_ticks(A)==3*s.train_ticks(A)-33)
	Sim.War.hit(s.rival,s,Vector2(C),C,9999)
	assert(s.cap==s.units.size())
	var waiting:=["cancel_recruit",[],A.x,A.y,"",q.tickets[1]]
	var active:=["cancel_recruit",[],A.x,A.y,"",q.tickets[0]]
	for packet in [waiting,active]:
		game.execute(0,packet)
		game.execute(0,packet)
		assert(s.queues[B]==other)
		if packet==waiting: assert(q.elapsed==33 and s.queued==3)
	assert(q.elapsed==0 and s.queued==2 and s.train()!="Steward queued")
	assert(s.bank==[before[0],before[1],before[2]-10,before[3]-70])
	assert(s.cancel_recruit(A,other.tickets[0])=="Recruit unavailable")
	var last:int=q.tickets[0]
	s.cancel_recruit(A,last)
	assert(not s.queues.has(A) and s.queued==1)
	s.cap+=4
	s.train("Guard",A)
	assert(s.cancel_recruit(A,last)=="Recruit unavailable" and s.queued==2)
	for i in s.train_ticks(A): s.produce()
	assert(s.queued==0 and s.trained==2)
	assert(s.cancel_recruit(B,other.tickets[0])=="Recruit unavailable")

func _init()->void:
	var opts:={"humans":2,"bots":0,"realm":0,"map":0,"seed":73,"difficulty":2,"size":60,"names":["A","B"]}
	var host:=Online.new(opts,0)
	var guest:=Online.new(opts,1)
	exercise(host)
	exercise(guest)
	assert(host.checksum()==guest.checksum())
	var s:=Sim.new()
	s.start_war(0,1)
	s.cap=12
	s.bank[3]=200
	for role in ["Steward","Explorer","Steward","Explorer"]: s.train(role)
	assert(Save.save(s,"recruit_test"))
	assert(DirAccess.copy_absolute(ProjectSettings.globalize_path("user://recruit_test"),ProjectSettings.globalize_path("res://build/recruits.save"))==OK)
	var loaded:=Save.load_slot("recruit_test")
	assert(loaded.next_ticket==s.next_ticket and loaded.queues==s.queues)
	var old:=Save.pack(loaded)
	old.erase("next_ticket")
	old.queues[s.home].erase("tickets")
	Save.restore(s,old)
	assert(s.next_ticket==5 and s.queues[s.home].tickets==[1,2,3,4])
	print("Recruit cancellations ALL PASSED")
	quit()
