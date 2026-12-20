extends RefCounted
# A terrain document has no units, fog, simulation clock or network state.
const Sim=preload("res://sim/match.gd")
const V=Sim.Valley
const MAX_BYTES:=32768
const VERSION:=1
const TREES:="abcdefghijklmnop"
const GLYPHS:=".~=SG"+TREES
const TOOLS:=["Pan","Grass","Water","Road","Grove","Pines","Stone","Gold"]
var preview:Sim
var reserved:={}
var history:Array[Dictionary]=[]
var future:Array[Dictionary]=[]
var stroke:={}
var dirty:={}
var saved:={}
var slot:=0

func create(seed_id:int,n:int,layout:int,foes:int,realm:int,foe:int,blank:=false)->void:
	preview=Sim.new(seed_id,n,layout,foes)
	preview.start_war(realm,foe)
	var m:=preview.map
	for team in preview.sides():
		team.map.handmade=true
		team.map.roads=m.roads
		for x in range(-7,8):
			for y in range(-7,8):
				if x*x+y*y<=39: reserved[team.home+Vector2i(x,y)]=true
	if blank:
		for p in m.nodes.keys()+m.water_cells.keys():
			if not reserved.has(p): write(p,".")
	dirty.clear()

func read(p:Vector2i)->String:
	var m:=preview.map
	if m.water(p): return "~"
	if m.roads.has(p): return "="
	if not m.nodes.has(p): return "."
	var sprite:int=m.nodes[p].sprite
	if sprite==4: return "S"
	if sprite==5: return "G"
	return TREES[clampi(sprite-32,0,15)]

func write(p:Vector2i,glyph:String)->void:
	var m:=preview.map
	dirty[p]=true
	m.water_cells.erase(p)
	m.nodes.erase(p)
	m.roads.erase(p)
	m.block(p,glyph=="~")
	match glyph:
		"~": m.water_cells[p]=true
		"=": m.roads[p]=true
		"S": m.add_node(p,1,4)
		"G": m.add_node(p,2,5)
		".": pass
		_: m.add_node(p,0,32+TREES.find(glyph))

func line(a:Vector2i,b:Vector2i,tool:int,radius:int)->bool:
	var touched:=false
	var length:=maxi(1,maxi(absi(b.x-a.x),absi(b.y-a.y)))
	for i in length+1:
		var center:=Vector2i(Vector2(a).lerp(b,float(i)/length).round())
		for x in range(-radius,radius+1):
			for y in range(-radius,radius+1):
				var p:=center+Vector2i(x,y)
				if not preview.map.bounds.has_point(p) or reserved.has(p): continue
				var glyph:String=["",".","~","=","","","S","G"][tool]
				if tool==4 or tool==5:
					glyph=TREES[(tool-4)*8+posmod(hash(Vector3i(p.x,p.y,preview.map.seed_value)),8)]
				var old:=read(p)
				if old==glyph: continue
				if not stroke.has(p): stroke[p]=[old,glyph]
				write(p,glyph)
				touched=true
	return touched

func commit()->void:
	if not stroke: return
	future.clear()
	history.append(stroke)
	if history.size()>40: history.pop_front()
	stroke={}

func replay(redo:bool)->void:
	commit()
	var source:=future if redo else history
	if not source: return
	var patch:Dictionary=source.pop_back()
	for p in patch: write(p,patch[p][int(redo)])
	if redo: history.append(patch)
	else: future.append(patch)

func document()->Dictionary:
	var m:=preview.map
	var rows:=[]
	for y in m.extent:
		var row:=""
		for x in m.extent: row+=read(Vector2i(x,y))
		rows.append(row)
	return {"version":VERSION,"size":m.extent,"seed":m.seed_value,"layout":m.layout,"players":m.seats.size(),"rows":rows}

static func valid(doc:Variant)->bool:
	if not doc is Dictionary or doc.size()!=6: return false
	for key in ["version","size","seed","layout","players"]:
		var v:Variant=doc.get(key)
		if not (v is float or v is int) or not is_finite(v) or absf(v)>99999 or v!=int(v): return false
	if doc.version!=VERSION or int(doc.size) not in V.SIZES or doc.seed<1 or doc.seed>99999: return false
	if doc.layout<0 or doc.layout>=V.LANDS.size() or doc.players<2 or doc.players>5: return false
	if doc.size==60 and doc.players>3: return false
	if not doc.get("rows") is Array or doc.rows.size()!=doc.size: return false
	for row in doc.rows:
		if not row is String or row.length()!=doc.size: return false
		for glyph in row:
			if not GLYPHS.contains(glyph): return false
	return true

func import_map(raw:String,realm:int,foe:int)->String:
	if raw.to_utf8_buffer().size()>MAX_BYTES: return "Map exceeds 32 KiB"
	var parser:=JSON.new()
	if parser.parse(raw)!=OK or not valid(parser.data): return "Invalid terrain or map version"
	if not restore(parser.data,realm,foe): return "Protected starting area changed"
	saved={} # Imported terrain has no local slot until explicitly saved.
	return issue()

func restore(doc:Dictionary,realm:int,foe:int)->bool:
	if not valid(doc): return false
	create(int(doc.seed),int(doc.size),int(doc.layout),int(doc.players)-1,realm,foe)
	for y in int(doc.size):
		for x in int(doc.size):
			var p:=Vector2i(x,y)
			var glyph:String=doc.rows[y][x]
			if read(p)==glyph: continue
			if reserved.has(p): return false
			write(p,glyph)
	for team in preview.sides():
		team.vision_nodes.clear()
		team.map.explored.clear()
		team.refresh()
	dirty.clear()
	saved=document()
	return true

func issue()->String:
	var m:=preview.map
	# Four-way connectivity agrees with the game's no-corner-cutting grid.
	m.remember_area(V.SPAWN[0])
	for team in preview.sides():
		if not m.connected.has(team.home+Vector2i(1,2)):
			return "Open a path to Hall %d before playing"%(team.seat+1)
	return ""

static func path(number:int)->String:
	return "user://cartography-%d.json"%number

static func fetch(number:int)->Dictionary:
	if not FileAccess.file_exists(path(number)): return {}
	var data:Variant=JSON.parse_string(FileAccess.get_file_as_string(path(number)))
	return data if valid(data) else {}

func save(number:int)->bool:
	var doc:=document()
	var file:=FileAccess.open(path(number)+".tmp",FileAccess.WRITE)
	if not file: return false
	file.store_string(JSON.stringify(doc))
	file.flush()
	if file.get_error()!=OK: return false
	file.close()
	if DirAccess.rename_absolute(path(number)+".tmp",path(number))!=OK: return false
	saved=doc
	slot=number
	return true
