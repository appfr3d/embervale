extends SceneTree
const Career=preload("res://ui/career.gd")
const Store=Career.Store
const PATH:="user://test_career"

func _init()->void:
	for suffix in ["",".bak",".tmp"]: DirAccess.remove_absolute(PATH+suffix)
	var book:=Career.new(PATH)
	assert(book.identify(" Ada ",2))
	var s:=Store.Sim.new(73)
	s.start_war(1,0)
	s.earned[3]=10
	s.match_id="one"
	s.trained=8
	s.result="Victory"
	s.crown={"winner":0,"captures":{0:2,1:1}}
	book.finish(s)
	book.finish(s)
	book=Career.new(PATH)
	book.finish(s)
	assert(book.honors()==1)
	assert(book.data.name=="Ada" and book.data.crest==2)
	assert(book.totals()=={"Victory":1,"Defeat":0,"trained":8,"crowns":2,"favorite":"Rowan Kin"})
	s.result=""
	s.crown={}
	s.match_id="two"
	s.note("Stole Crown",0)
	assert(Store.save(s,"test_history_match"))
	assert(Store.resumable("test_history_match",book.data.matches))
	for i in 2:
		var restored:=Store.load_slot("test_history_match")
		restored.result="Defeat"
		book.finish(restored)
	assert(Career.new(PATH).totals().Defeat==1 and book.honors()==3)
	assert(not Store.resumable("test_history_match",book.data.matches))
	s.result="Victory"
	assert(Store.save(s,"test_history_match"))
	assert(not Store.resumable("test_history_match",{}))
	s.result=""
	var battle:=Store.Sim.new(73,100,0,4)
	battle.start_war(0,0,[0,0,0,0,0])
	for side in battle.sides(): side.tactics.difficulty=4
	battle.result="Victory"
	battle.health[battle.home]=ceili(battle.hall_hp()/10.)
	battle.note("Stole Crown",1)
	assert(Career.medals(battle)==8)
	battle.health[battle.home]-=1
	assert(Career.medals(battle)==12)
	battle.human_seats=2
	assert(Career.medals(battle)==4)
	battle.human_seats=0
	for id in ["three","four"]:
		battle.match_id=id
		book.finish(battle)
	assert(Career.new(PATH).honors()==15 and book.totals().Victory==3)
	var offline:=Career.new("user://missing_directory/history")
	offline.finish(s)
	assert(offline.data.matches.is_empty())
	s.result="Victory"
	offline.finish(s)
	assert(offline.warning and offline.totals().Victory==1)
	var game:=preload("res://ui/game.gd").new()
	game.hud.career=book
	game.sim=s
	s.match_id="excluded"
	game.testing=true
	game.record_result()
	game.testing=false
	game.demo=game.Siege.new()
	game.record_result()
	assert(book.data.matches.size()==4)
	game.hud.free()
	game.mixer.free()
	game.free()
	s.milestones.clear()
	s.rival.health[s.rival.home]=0
	s.result=""
	assert(Store.save(s,"history_fixture"))
	assert(DirAccess.copy_absolute("user://history_fixture","res://build/history.save")==OK)
	print("CAREER ALL PASSED")
	quit()
