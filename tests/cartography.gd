extends SceneTree
const Atlas=preload("res://sim/cartography.gd")
const Save=preload("res://sim/storage.gd")
const Online=preload("res://sim/online.gd")
var failures:=0

func check(ok:bool,msg:String)->void:
	if not ok:
		failures+=1
		printerr("FAILED ",msg)

func editing()->void:
	var a:=Atlas.new()
	a.create(117,80,2,4,1,0,true)
	check(a.issue()=="","open ground")
	var p:=Vector2i(36,36)
	check(not a.line(a.preview.home,a.preview.home,2,2),"protected seat")
	for tool in range(2,8):
		check(a.line(p,p,tool,1),"paint %s"%tool)
		a.commit()
		check(a.preview.map.grid.is_point_solid(p)==(tool!=3),"solid state")
		p.x+=3
	var before:=a.document()
	a.line(Vector2i(30,0),Vector2i(30,79),2,0)
	a.commit()
	check(a.issue()!="","stranded Hall")
	check(Atlas.new().import_map(JSON.stringify(a.document()),1,0)!="","reject stranded Hall")
	a.replay(false)
	check(a.issue()=="" and a.document()==before,"undo entire stroke")
	a.replay(true)
	check(a.issue()!="","redo")
	a.replay(false)
	check(a.save(98) and a.save(98),"atomic write and overwrite")
	var b:=Atlas.new()
	check(b.restore(Atlas.fetch(98),0,2),"load with different realm")
	check(b.document()==before and b.preview.map.roads==a.preview.map.roads,"terrain round trip")
	check(not b.preview.map.explored.has(p),"no editor fog leak")
	var bad:=before.duplicate(true)
	bad.rows[0]="!"
	check(not Atlas.valid(bad) and not Atlas.valid({}),"reject malformed map")
	bad=before.duplicate(true)
	bad.rows[18][18]="~"
	check(not Atlas.new().restore(bad,1,0),"reject changed Hall")
	var imported:=Atlas.new()
	check(imported.import_map(JSON.stringify(before),2,1)=="" and imported.document()==before and imported.saved.is_empty(),"five-seat file preview")
	for raw in ["{","[]"," ".repeat(Atlas.MAX_BYTES)+JSON.stringify(before),JSON.stringify(bad)]:
		check(Atlas.new().import_map(raw,1,0)!="","reject invalid file")
	for change in [{"version":2},{"players":3.5},{"size":60},{"room":"secret"},{"rows":["!"]}]:
		check(Atlas.new().import_map(JSON.stringify(before.merged(change,true)),1,0)!="","reject invalid fields")
	check(FileAccess.get_file_as_string(Atlas.path(98))==JSON.stringify(before),"preview preserves draft")
	DirAccess.remove_absolute(Atlas.path(98))

func grand_melee()->void:
	var options:={"humans":5,"bots":0,"realm":1,"realms":[1,1,1,1,1],"map":1,"seed":75,"difficulty":2,"size":80,"names":["Oak","Ash","Elm","Fir","Ivy"],"crown":true}
	var games:=[]
	for i in 5:
		var game:=Online.new(options,i)
		games.append(game)
		check(game.local.seat==i and game.local.faction==1 and game.local.sides().size()==5,"seat assignment")
		var colors:={}
		for team in game.teams:
			colors[team.side_color]=true
			var p:Vector2i=team.home+Vector2i(0,3)
			check(game.execute(team.seat,["build",team.workers(),p.x,p.y,"Farm",0])=="Foundation placed","each player builds")
		check(colors.size()==5,"independent heraldry")
		for tick in 500: game.tick()
		check(game.local.bank[3]>0 and game.checksum()==games[0].checksum(),"five-way synchronization")
	for game in games:
		for i in 4:
			game.execute(i,["resign",[],-1,-1,"",0])
			game.tick()
			if i<3: check(game.local.result=="","match continues")
		check(game.local.won==(game.local.seat==4) and game.local.result!="","fifth player victory")
	for count in [3,4]:
		for n in [80,100]:
			for style in 4:
				var a:=Atlas.new()
				a.create(n*701+style,n,style,count,0,1)
				check(a.issue()=="","connected starts")
				var s:=a.preview
				s.Crown.setup(s)
				for team in s.sides():
					for unit in team.units.values(): check(not s.map.blocked(team.cell(unit)),"spawn")
					var route:=s.map.route(s.Valley.SPAWN[0],team.home+Vector2i(1,2),0)
					check(route.size()>0 and route.all(func(cell:Vector2i)->bool: return cell.distance_to(s.crown.fort)>s.Crown.RANGE_CELLS),"safe passage")
	var solo:=Atlas.Sim.new(17,80,0,4)
	solo.start_war(1,2)
	for tick in 810: solo.step()
	check(solo.enemies_left()==4 and solo.rivals[3].earned[0]>0,"four active NPCs")
	check(Save.save(solo,"grand-check"),"save")
	var loaded:=Save.load_slot("grand-check")
	check(loaded.sides().size()==5 and loaded.rivals[3].bank==solo.rivals[3].bank and loaded.side_color==solo.side_color,"restore large match")
	DirAccess.remove_absolute("user://grand-check")

func _init()->void:
	editing()
	grand_melee()
	if not failures: print("ALL PASSED")
	quit(failures)
