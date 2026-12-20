extends RefCounted
const Atlas=preload("res://sim/cartography.gd")
const Sim=Atlas.Sim
const V=Sim.Valley
const Hud=preload("res://ui/hud.gd")
const GOLD=Hud.GOLD
var game
var h:Hud
var atlas:Atlas
var panel:="library"
var receiver:JavaScriptObject
var slots:={}
var swatches:={}
var tool:=0
var radius:=0
var anchor:=Sim.NONE
var overwrite:=0
var saved_camera:=Vector2.ZERO
var saved_zoom:=1.

func _init(host:Node)->void:
	game=host
	h=game.hud
	h.setup=false
	h.timeout=0.
	h.box_mode=false
	game.editing=true
	game.choose([])
	library()

func library()->void:
	slots.clear()
	swatches.clear()
	for i in range(1,4):
		var doc:=Atlas.fetch(i)
		if doc.is_empty(): continue
		slots[i]=doc
		var n:=int(doc.size)
		var pic:=Image.create(n,n,false,Image.FORMAT_RGB8)
		pic.fill(Color("326040"))
		for y in n:
			for x in n:
				match doc.rows[y][x]:
					".": pic.set_pixel(x,y,Color("9aba62"))
					"~": pic.set_pixel(x,y,Color("50afcc"))
					"=": pic.set_pixel(x,y,Color("dfbd86"))
					"S": pic.set_pixel(x,y,Color.GRAY)
					"G": pic.set_pixel(x,y,GOLD)
		swatches[i]=ImageTexture.create_from_image(pic)

func show_map(resuming:=false)->void:
	panel=""
	h.timeout=0.
	game.testing=false
	game.editing=true
	game.reset(atlas.preview)
	game.choose([])
	game.marker=0.
	h.box_mode=false
	if resuming:
		game.camera=saved_camera
		game.zoom=saved_zoom
	else:
		tool=0
		radius=0
		game.camera=game.project(Vector2.ONE*(atlas.preview.map.extent-1)*.5)
		game.zoom=clampf(h.size.x/1190.,.5,1.25)
		h.say("Drag to pan  •  Choose a brush to paint")

func play()->void:
	var reason:=atlas.issue()
	if reason:
		h.say(reason)
		return
	var test:=Atlas.new()
	if not test.restore(atlas.document(),h.faction,h.opponent):
		h.say("This map could not be opened")
		return
	for team in test.preview.sides(): team.tactics.difficulty=h.difficulty
	saved_camera=game.camera
	saved_zoom=game.zoom
	game.editing=false
	game.testing=true
	game.reset(test.preview)
	h.say("Playtest  •  Return via Menu")

func leave()->void:
	game.editing=false
	game.reset(Sim.new(game.fresh_seed))
	h.setup=true
	h.home_page="main"
	h.timeout=0.
	game.preview_realm()
	game.editor=null

func receive_map(args:Array)->void:
	if game.editor!=self or panel!="library": return
	var candidate:=Atlas.new()
	var error:String=args[1]
	if not error: error=candidate.import_map(args[0],h.faction,h.opponent)
	if error:
		h.say(error)
	else:
		atlas=candidate
		show_map()
		game.fit_map()
		h.say("%d × %d  •  %d connected starts  •  Unsaved"%[atlas.preview.map.extent,atlas.preview.map.extent,atlas.preview.sides().size()])
		h.timeout=6.
	game.redraw_needed=true

func command(key:String)->void:
	h.timeout=0.
	if key.begins_with("brush"):
		tool=int(key[-1])
		return
	if key.begins_with("folio"):
		var i:=int(key[-1])
		if panel=="library":
			if not slots.has(i):
				h.say("Choose a new map above")
				return
			var draft:=Atlas.new()
			if not draft.restore(slots[i],h.faction,h.opponent):
				h.say("This map could not be opened")
				return
			atlas=draft
			atlas.slot=i
			show_map()
		elif panel=="save":
			if slots.has(i) and overwrite!=i:
				overwrite=i
				h.say("Tap slot %d again to replace it"%i)
				return
			if atlas.save(i):
				library()
				panel=""
				h.say("Map saved on this device  •  Slot %d"%i)
			else: h.say("Storage unavailable")
		return
	match key:
		"import_map":
			if not receiver: receiver=JavaScriptBridge.create_callback(receive_map)
			JavaScriptBridge.get_interface("emberMaps").pick(Atlas.MAX_BYTES,receiver)
		"export_map":
			var error:=atlas.issue()
			if error:
				h.say(error)
				return
			JavaScriptBridge.download_buffer(JSON.stringify(atlas.document()).to_utf8_buffer(),"embervale-map.json","application/json")
		"new_land","plain":
			var layout:int=h.map_choice if h.map_choice<4 else game.fresh_seed%4
			atlas=Atlas.new()
			atlas.create(game.fresh_seed,V.SIZES[h.size_choice],layout,h.foes,h.faction,h.opponent,key=="plain")
			show_map()
		"back":
			if panel=="library": leave()
			elif panel: panel=""
			elif atlas.document()!=atlas.saved: panel="discard"
			else: panel="library"
		"discard": panel="library"
		"save":
			overwrite=0
			panel="save"
		"fit": game.fit_map()
		"test": play()
		"width": radius=(radius+1)%3
		"undo","redo":
			var stack:=atlas.future if key=="redo" else atlas.history
			if not stack: return
			atlas.replay(key=="redo")

func paint(point:Vector2)->void:
	if tool==0 or panel or game.hud.action(point)!="": return
	var p:Vector2i=game.tile(point)
	if anchor==p: return
	var painted:=atlas.line(p if anchor==Sim.NONE else anchor,p,tool,radius)
	if not painted and atlas.reserved.has(p): h.say("Halls and starting supplies are protected")
	anchor=p

func end_stroke()->void:
	if atlas: atlas.commit()
	anchor=Sim.NONE

func flush()->void:
	if atlas and atlas.dirty and game.terrain==atlas.preview.map:
		for p in atlas.dirty: game.change_tile(p)
		game.coast_texture.update(game.coast_map)
		game.minimap.update(game.mini)
		atlas.dirty.clear()

func draw_panel()->void:
	var w:=h.size.x
	var height:=h.size.y
	if panel:
		dialog(w,height)
		return
	if tool and anchor!=Sim.NONE:
		outline_brush()
	var span:=minf(536.,w-14.)
	var top:=(w-span)*.5
	var cell:=(span+5.)/6.
	for i in 6:
		var key:String=["back","undo","redo","fit","save","test"][i]
		var rect:=Rect2(top+i*cell,7,cell-5,44)
		if (i==1 and not atlas.history) or (i==2 and not atlas.future):
			h.zones["disabled"+key]=rect
			h.frame(rect,Hud.STONE)
			h.label(key.capitalize(),rect.position.x+3,29,cell-11,15,Color("998775"))
		else: h.button(key,rect,"Play" if i==5 else key.capitalize(),"",i==5)
	var narrow:=w<555.
	var cols:=5 if narrow else 9
	var width:=minf(725.,w-14.)
	var left:=(w-width)/2.
	var cw:=(width+5)/cols
	var y:=height-70.-(67 if narrow else 0)
	for i in 9:
		var rect:=Rect2(left+(i%cols)*cw,y+(i/cols)*67,cw-5,62)
		if i==8:
			h.button("width",rect,"Brush","%d × %d"%[radius*2+1,radius*2+1])
			continue
		h.frame(rect,Color("305d48") if i==tool else Hud.OAK)
		h.zones["brush"+str(i)]=rect
		var mid:=rect.get_center()-Vector2(0,9)
		if i>=4: h.icon([32,40,4,5][i-4],mid.x-17,mid.y-17,34)
		elif i==0:
			for axis in [Vector2.RIGHT,Vector2.DOWN]:
				h.draw_line(mid-axis*12,mid+axis*12,GOLD,2)
				for signum in [-1,1]:
					for d in [-1,1]:
						h.draw_line(mid+axis*12*signum,mid+axis*7*signum+axis.orthogonal()*5*d,GOLD,2)
		else:
			var color:Color=[GOLD,Color("aacc5a"),Color("5ac8da"),Color("e2ba7a")][i]
			for row in range(-5,6):
				var half:=18-absi(row)*3
				h.draw_rect(Rect2(mid.x-half,mid.y+row*2+3,half*2,3),color.darkened(.52))
				h.draw_rect(Rect2(mid.x-half,mid.y+row*2,half*2,2),color.darkened(.1*posmod(row,3)))
			for shift in [-1,1]:
				h.draw_rect(Rect2(mid+Vector2(shift*5-3,shift*3),Vector2(7,2)),color.lightened(.38))
		h.label(Atlas.TOOLS[i],rect.position.x+2,rect.end.y-14,rect.size.x-4,14,GOLD if i==tool else Hud.TEXT)
	var edge:=minf(128.,maxf(76.,minf(w,height)*.235))
	h.chart=Rect2(8,y-edge-9,edge,edge)
	h.frame(h.chart)
	var rect:=h.chart.grow(-4)
	h.draw_texture_rect(game.minimap,rect,false)
	h.zones["map"]=h.chart
	var scale:=rect.size.x/atlas.preview.map.extent
	for team in atlas.preview.sides():
		var spot:=rect.position+(Vector2(team.home)+Vector2.ONE*.5)*scale
		Hud.Marks.disc(h,spot,5,Hud.STONE)
		Hud.Marks.disc(h,spot,3.5,team.side_color)
	var frame:=PackedVector2Array()
	for corner in [Vector2.ZERO,Vector2(w,0),h.size,Vector2(0,height),Vector2.ZERO]:
		var p:Vector2=game.inverse(game.camera+(corner-h.size*.5)/game.zoom)
		frame.append(rect.position+(p+Vector2.ONE*.5).clamp(Vector2.ZERO,Vector2.ONE*atlas.preview.map.extent)*scale)
	Hud.Marks.outline(h,frame,Color.WHITE,1.3)
	if h.timeout>0:
		var size_px:=minf(377.,w-22)
		h.frame(Rect2((w-size_px)/2,58,size_px,34),Hud.STONE)
		h.label(h.toast,(w-size_px)/2+6,75,size_px-12,14,GOLD)

func outline_brush()->void:
	var points:=PackedVector2Array()
	var half:=float(radius)+.5
	for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1),Vector2(-1,-1)]:
		var at:Vector2=game.project(Vector2(anchor)+corner*half)
		points.append((at-game.camera)*game.zoom+h.size*.5)
	Hud.Marks.outline(h,points,Hud.STONE,3.)
	Hud.Marks.outline(h,points,Color.CORAL if atlas.reserved.has(anchor) else GOLD,1.5)

func dialog(w:float,height:float)->void:
	h.draw_rect(Rect2(Vector2.ZERO,h.size),Color(.03,.05,.08,.73))
	var width:=minf(w-20,520)
	var x:=(w-width)*.5
	var y:=(height-312.)*.5
	if panel=="discard":
		h.frame(Rect2(x,y+79,width,154))
		h.label("Leave without saving?",x+8,y+115,width-16,22,GOLD)
		h.label("Unsaved brush strokes will be lost.",x+10,y+147,width-20,14)
		h.button("back",Rect2(x+16,y+167,width*.5-20,48),"Keep editing","",true)
		h.button("discard",Rect2(x+width*.5+4,y+167,width*.5-20,48),"Discard")
		return
	h.frame(Rect2(x,y,width,312),Hud.STONE)
	h.label("Cartographer’s Guild" if panel=="library" else "Save map",x+14,y+35,width-200 if OS.has_feature("web") else width-110,23,GOLD)
	if OS.has_feature("web"):
		var importing:=panel=="library"
		h.button("import_map" if importing else "export_map",Rect2(x+width-177,y+13,82,44),"Import" if importing else "Export")
	h.button("back",Rect2(x+width-88,y+13,73,44),"Back")
	if panel=="library":
		var layout:=h.map_choice if h.map_choice<4 else int(game.fresh_seed)%4
		h.label("%s   •   %d × %d   •   %d players   •   Seed %d"%[V.LANDS[layout],V.SIZES[h.size_choice],V.SIZES[h.size_choice],h.foes+1,game.fresh_seed],x+14,y+76,width-28,15,Hud.MUTED)
		h.button("new_land",Rect2(x+16,y+95,width*.5-20,51),"From setup","Generated terrain",true)
		h.button("plain",Rect2(x+width*.5+4,y+95,width*.5-20,51),"Blank","Keep starting areas")
	else:
		h.label("Choose a slot on this device",x+12,y+88,width-24,20)
		h.label("Maps are separate from saved matches.",x+14,y+121,width-28,15)
	h.label(h.toast if h.timeout>0 else "Local maps   •   Conquest",x+12,y+169,width-24,15,GOLD)
	var cell:=(width-25)/3.
	for i in range(1,4):
		var r:=Rect2(x+16+(i-1)*cell,y+189,cell-7,106)
		h.frame(r,Color("79362a") if i==overwrite else Hud.OAK)
		h.zones["folio"+str(i)]=r
		h.label(("Replace " if overwrite==i else "Slot ")+str(i),r.position.x+6,r.position.y+17,r.size.x-12,16,GOLD)
		if slots.has(i):
			h.draw_texture_rect(swatches[i],Rect2(r.get_center()-Vector2(25,22),Vector2(50,50)),false)
			h.label("%d²  •  %d players"%[slots[i].size,slots[i].players],r.position.x+6,r.end.y-14,r.size.x-12,13)
		else: h.label("Empty",r.position.x+6,r.get_center().y+8,r.size.x-12,14,Hud.MUTED)
