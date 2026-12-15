extends Node2D
const Sim=preload("res://sim/match.gd")
const V=Sim.Valley
const SHEET=preload("res://art/sprites.png")
const REALMS=preload("res://art/realms.png")
const FRAMES=preload("res://art/realm_cells.gd").CELLS
const RUINS={"Hall":0,"Cottage":1,"Farm":2,"Barracks":3,"Range":4,"Stable":5,"Forge":6,"Watchtower":7,"Wall":8,"Gate":9,"Rubble":13}
const SPANS=[135.,86.,92.,105.,98.,103.,95.,66.,41.,59.,135.,135.,70.,60.]
const WOOD=[Color("a55e2a"),Color("826329"),Color("bf5221")]
const BARK=[Color("e19948"),Color("d6b767"),Color("f3ae58")]

static func ruin_id(kind:String,realm:int)->int:
	if kind=="Hall" and realm: return 3009+realm
	var index:int=3000+RUINS[kind]
	return frame_id(index,realm)

static func frame_id(i:int,realm:int)->int:
	var key:=1000*realm+i
	return key if realm and FRAMES.has(key) else i

static func region(i:int)->Rect2i:
	return FRAMES[i] if i>=1000 else CELLS[i]

const Marks=preload("res://ui/marks.gd")
const Motion=preload("res://ui/motion.gd")
const RISE:=18.0
const CELLS=preload("res://art/regions.gd").CELLS
# One logical width per sprite. Preserve the source aspect ratio at every zoom.
const WIDTHS=[188,101,87,68,66,68,112,16,20,28,26,94,18,18,18,18,
	64,83,93,67,78,75,157,165,175,93,107,114,106,116,123,0,
	87,78,94,79,90,72,84,76,60,63,74,58,73,52,62,77]+[0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]+[124,115,90,116,24,30,27,51,25,35,34,54,57,105,145,40,94,106,124,115,84,116,105,65,65,0,0,0]

func height(i:int,realm:int=0)->float:
	var size:=region(frame_id(i,realm)).size
	return float(WIDTHS[i])*size.y/size.x

const GOLD:=Color("ffdc80")
const INK:=Color("111e2a")
const SKY:=Color("8aeaf6")
var sim:=Sim.new()
var selected:Array=[1]
var focus:=Sim.NONE
var placing:=false
var blueprint:="Farm"
var candidate:=Sim.NONE
var wall_line:Array=[]
var cursor:=Sim.NONE
var marker:=0.0
var camera:=Vector2(0,36*RISE+18)
var zoom:=1.0
var blend:=0.0
var screen:=Vector2.ZERO
var material_ground:=ShaderMaterial.new()
var fog:=ImageTexture.new()
var revision:=-1
var overview:=false
var final_cells:={}
var final_nodes:={}

func visible_at(p:Vector2i)->bool:
	return overview or sim.map.visible.has(p)

func map_scale()->float:
	return minf((screen.x-18.)/(64.*V.SIZE),(screen.y-106.)/(2.*V.SIZE*RISE+150.))

func fit_map()->void:
	zoom=maxf(.06,map_scale())
	camera=project(Vector2.ONE*(V.SIZE-1)*.5)-Vector2(0,40)

var mask:=Image.create(V.SIZE,V.SIZE,false,Image.FORMAT_R8)
var mini:=Image.create(V.SIZE,V.SIZE,false,Image.FORMAT_RGBA8)
var picks:Array=[]
var debug:=false
var minimap:=ImageTexture.new()

func _ready()->void:
	var ground:=Sprite2D.new()
	ground.texture=preload("res://art/grain.png")
	ground.scale=Vector2(64*V.SIZE,2*V.SIZE*RISE)/ground.texture.get_size()
	ground.position=Vector2(0,(V.SIZE-1)*RISE)
	material_ground.shader=preload("res://art/ground.gdshader")
	material_ground.set_shader_parameter("grain",ground.texture)
	material_ground.set_shader_parameter("meadow",preload("res://art/grass.png"))
	ground.material=material_ground
	ground.show_behind_parent=true
	add_child(ground)
	resize()

func resize()->void:
	screen=get_viewport_rect().size
	zoom=clampf(minf(screen.x/770.,screen.y/485.),1.12 if screen.y>screen.x else 0.82,2.25)

func project(p:Vector2)->Vector2:
	return Vector2(32*(p.x-p.y),RISE*(p.x+p.y))

func inverse(p:Vector2)->Vector2:
	return Vector2(p.x/64+p.y/(2*RISE),p.y/(2*RISE)-p.x/64)

func tile(point:Vector2)->Vector2i:
	return Vector2i(inverse((point-screen/2)/zoom+camera).round())

func zoom_at(point:Vector2,amount:float)->void:
	var anchor:=(point-screen/2)/zoom
	zoom=clampf(zoom*amount,maxf(.06,map_scale()) if overview else 0.55,3.6)
	camera+=anchor-(point-screen/2)/zoom

func refresh_fog()->void:
	revision=sim.sight_version
	mask.fill(Color.BLACK)
	mini.fill(INK)
	overview=sim.result!=""
	final_cells.clear()
	final_nodes.clear()
	if overview:
		for x in V.SIZE:
			for y in V.SIZE: final_cells[Vector2i(x,y)]=true
		for p in sim.map.nodes: final_nodes[p]=sim.map.nodes[p].sprite
	var nodes:=final_nodes if overview else sim.vision_nodes
	for p in (final_cells if overview else sim.map.explored):
		var live:=visible_at(p)
		mask.set_pixelv(p,Color(1 if live else 0.45,0,0))
		var c:=Color("94aa53")
		if sim.map.water(p): c=Color("499cb4")
		if nodes.has(p):
			c=Color.GRAY if nodes[p]==4 else (GOLD if nodes[p]==5 else Color("326040"))
		mini.set_pixelv(p,c if live else c.darkened(.55))
	if fog.get_width()==0:
		fog.set_image(mask)
		minimap.set_image(mini)
	else:
		fog.update(mask)
		minimap.update(mini)
	material_ground.set_shader_parameter("sight",fog)
	material_ground.set_shader_parameter("phase",float(sim.map.seed_value%4))

func update_view(delta:float)->void:
	if screen!=get_viewport_rect().size: resize()
	if sim.sight_version!=revision or overview!=(sim.result!=""): refresh_fog()
	camera=project(inverse(camera).clamp(Vector2.ZERO,Vector2.ONE*(V.SIZE-1)))
	material_ground.set_shader_parameter("water_time",float(sim.ticks)/20.)
	scale=Vector2.ONE*zoom
	position=(screen/2-camera*zoom).round()
	marker=maxf(0,marker-delta)
	queue_redraw()

func sprite(i:int,base:Vector2,w:float,h:float,tint:=Color.WHITE,flip:=false)->void:
	var rect:=Rect2((base-Vector2(w/2,h)).round(),Vector2(-w if flip else w,h))
	draw_texture_rect_region(REALMS if i>=1000 else SHEET,rect,Rect2(region(i)),tint)

func ellipse(at:Vector2,r:float,color:Color,line:=0.0)->void:
	Marks.disc(self,at,r,color,.48,line)

func diamond(p:Vector2i,c:Color)->void:
	var pts:=PackedVector2Array()
	for v in [Vector2(0,-RISE),Vector2(32,0),Vector2(0,RISE),Vector2(-32,0)]: pts.append(project(p)+v)
	Marks.convex(self,pts,Color(c,.24))
	pts.append(pts[0])
	Marks.outline(self,pts,c,1.5)

func _draw()->void:
	picks.clear()
	var things:Array=[]
	var time:=float(sim.ticks)+blend
	var active:={}
	var selected_positions:=PackedVector2Array()
	for id in selected:
		if sim.units.has(id): selected_positions.append(project(sim.units[id].pos))
	var meters:Array=[]
	for u in sim.units.values():
		if u.route.is_empty() and u.job in ["Gather","Build"]: active[u.goal]=u.id
	# Allow tall sprites to extend up from below the window, without
	# submitting a full 200-pixel border on every side of a phone screen.
	var view:=Rect2(camera-screen/(2*zoom),screen/zoom).grow_individual(108,52,108,218)
	var world:=sim.map
	var nodes:=final_nodes if overview else sim.vision_nodes
	var corners:=[inverse(view.position),inverse(view.end),inverse(Vector2(view.position.x,view.end.y)),inverse(Vector2(view.end.x,view.position.y))]
	var low:=Vector2i(maxi(0,floori(corners[0].x)),maxi(0,floori(corners[3].y)))
	var high:=Vector2i(mini(V.SIZE,ceili(corners[1].x)+1),mini(V.SIZE,ceili(corners[2].y)+1))
	for x in range(low.x,high.x):
		for y in range(low.y,high.y):
			var p:=Vector2i(x,y)
			if not overview and not world.explored.has(p): continue
			var pos:=project(p)
			if not view.has_point(pos): continue
			var live:bool=visible_at(p)
			if nodes.has(p):
				things.append([pos.y,pos,nodes[p],p,0,live])
			elif world.flowers.has(p) and absf(p.y-world.river(p.x))<2.5 and not world.grid.is_point_solid(p):
				var w:float=world.flowers[p]
				sprite(7,pos,w,w,Color.WHITE if live else Color(.4,.4,.4))
			if debug and world.grid.is_point_solid(p): diamond(p,Color.CORAL)
	for side in [sim,sim.rival]:
		if side==null: continue
		var hostile:bool=side!=sim
		for p in side.fell:
			if (hostile and not visible_at(p)) or not view.has_point(project(p)): continue
			var at:=project(p)
			var wreck:Dictionary=side.fell[p]
			var art:=ruin_id(wreck.kind,side.faction)
			var span:float=SPANS[art%1000]
			var shape:=region(art).size
			var rise:float=span*shape.y/shape.x
			var foot:=at+Vector2(0,6 if wreck.kind in ["Wall","Gate"] else 15)
			if not hostile:
				if p==focus: ellipse(at,span*.52,GOLD,2.)
				picks.append([Rect2(foot-Vector2(span/2,rise),Vector2(span,rise)).grow(5.),p,0,false])
			sprite(art,foot,span,rise,Color.WHITE if visible_at(p) else Color(.5,.5,.5),wreck.flip if wreck.kind in ["Wall","Gate"] else false)
			if time-wreck.tick<180 and visible_at(p): Motion.smoke(self,at-Vector2(4,rise*.42),time)
		for p in side.health:
			if side.health[p]<=0 or (hostile and not visible_at(p)): continue
			var pos:=project(p)
			if not view.has_point(pos): continue
			var kind:String=side.kind_at(p)
			var building:int=side.art_at(p) if side.levels.has(p) else Sim.BUILDINGS[kind].get("site",11)
			things.append([pos.y,pos,building,p,0,true,hostile])
		for u in side.units.values():
			if u.job=="Garrison" or (hostile and not visible_at(side.cell(u))): continue
			var pos:=project(u.prev.lerp(u.pos,blend))
			if not view.has_point(pos): continue
			var frame:int=Motion.attack_pose(u,Sim.ROLES[u.role].delay)
			if frame<0:
				frame=Sim.ROLES[u.role].art
				if u.role=="Steward": frame=Motion.pose(u,time)
				elif frame!=76 and u.route.size() and int(time/4)%2==0: frame+=4
			things.append([pos.y+1,pos,frame,side.cell(u),-u.id if hostile else u.id,true,hostile])
			if debug and not hostile:
				var prev:=pos
				for next in u.route:
					draw_line(prev,project(next),SKY,2)
					prev=project(next)
	things.sort_custom(func(a:Array,b:Array)->bool:return a[0]<b[0])
	for item in things:
		var base:Vector2=item[1]
		var i:int=item[2]
		if i==11 and item.size()>6:
			var owner_side:RefCounted=sim.rival if item[6] else sim
			if owner_side.kind_at(item[3])=="Wall":
				wall_shadow(owner_side,item[3],item[6])
				if focus==item[3]: diamond(item[3],GOLD)
				continue
		var r:float=11.0 if item[4] else WIDTHS[i]*.48
		if i==77: ellipse(base+Vector2(13,7),r*.91,Color(.1,.08,.13,.17))
		ellipse(base+Vector2(r*.23,1),r*.87,Color(.08,.11,.13,.27 if item[5] else .14))
		ellipse(base,r*.62,Color(.08,.09,.11,.22))
		if item[4] in selected or (not item[4] and focus==item[3]):
			ellipse(base,r+5,INK,4)
			ellipse(base,r+5,Color("ffed92"),2.2)
	if marker>0: ellipse(project(cursor),10+marker*14,Color(GOLD,marker),2)
	for item in things:
		var base:Vector2=item[1]
		var i:int=item[2]
		var p:Vector2i=item[3]
		var id:int=item[4]
		var hostile:bool=item.size()>6 and item[6]
		var side:RefCounted=sim.rival if hostile else sim
		var actor:Dictionary=side.units[absi(id)] if id else {}
		var site:bool=not id and item.size()>6 and not side.levels.has(p)
		var realm:int=side.faction if item.size()>6 else 0
		var art:=frame_id(i,realm)
		var h:=0.
		if i>=92: h=Motion.ATTACK_HEIGHT[i-92]
		elif i>=48 and i<64: h=Motion.ACTION_HEIGHTS[i-48]
		elif i>=68 and id: h=47. if actor.role=="Rider" else (31. if i==76 else 37.)
		else: h=height(i,realm) if not id else height(i)
		var size:=region(art).size
		var w:float=h*size.x/size.y if id else WIDTHS[i]
		var wall:bool=i==11
		if wall:
			w=39
			h=47
		var lift:=0.
		var flip:bool=i in [87,88] and gate_mirror(side,p,hostile)
		var color:=Color.WHITE if item[5] else Color(.42,.47,.54)
		if i in [64,77]: color=Color(1.,.96,.87)
		if hostile: color=Color(1,.9,.86)
		if id and side.ticks-actor.hit<4: color=Color(1.8,.6,.45)
		if id:
			var u:Dictionary=actor
			flip=u.left
			if i>=92:
				base.x+=Motion.ATTACK_SHIFT[i-92]*(-1 if flip else 1)
			elif i>=68:
				lift=absf(sin(time*.34))*2.5 if u.route.size() else 0.
				if u.cool>Sim.ROLES[u.role].delay-5: base.x+=-4 if flip else 4
			elif i>=52:
				flip=project(u.goal).x<base.x
				base.x+=Motion.TOOL_OFFSETS[i-48]*(-1 if flip else 1)
			elif i>=48: lift=1.5 if i%2==1 else 0.
			else: lift=roundf(sin(time*.14+id)*.7)
			if id in selected:
				Marks.convex(self,PackedVector2Array([base+Vector2(-5,-47),base+Vector2(5,-47),base+Vector2(0,-41)]),GOLD)
		elif i==6 or i in [28,29,30,81]: lift=-26.
		elif wall: lift=-6.
		elif i in [87,88]: lift=-8.
		elif i>=64 or i in [0,1,11] or i in [22,23,24,25,26,27]: lift=-18.
		elif i in [2,3] or i>=16: lift=-6.
		else: lift=-9.
		var phase:=fposmod(time+4.*active.get(p,0)-8.,16.)/16.
		if not id and i>=32 and i<48:
			# Pivot around the roots. A chop produces a short damped recoil.
			var angle:=.015*sin(time*.062+p.x*.9+p.y)
			if active.has(p): angle+=.07*sin(phase*TAU*2.)*exp(-phase*5.)
			draw_set_transform(base,angle)
		var rect:=Rect2(base-Vector2(w/2,h+lift),Vector2(w,h))
		if not id and not hostile and p==sim.home:
			var behind:=candidate if placing else focus
			if behind!=Sim.NONE and behind!=p and (placing or sim.map.sites.has(behind) or sim.fell.has(behind)):
				var anchor:=project(behind)
				if anchor.y<base.y and rect.grow(25.).has_point(anchor): color.a=.34
		if not id:
			if sim.fell.has(focus) and focus!=p and rect.has_point(project(focus)):
				color.a=.42
			for foot in selected_positions:
				if item[0]>foot.y and rect.has_point(foot-Vector2(0,18)):
					color.a=.48
					break
		if i in [87,88] and not site:
			var state:Vector3=side.gate_motion.get(p,Vector3.ZERO)
			draw_gate(base,flip,color,realm,lerpf(state.x,state.y,blend))
		elif site and (wall or i==88):
			timber_site(base,i==88,gate_mirror(side,p,hostile),realm)
		elif wall:
			palisade(side,p,hostile)
		elif not id and i>=32 and i<48:
			sprite(i,Vector2(0,-lift),w,h,color,flip)
			draw_set_transform(Vector2.ZERO)
			if active.has(p): Motion.leaves(self,base-Vector2(0,h*.62),time)
		else:
			sprite(art,base-Vector2(0,lift),w,h,color,flip)
		if i==66 and side.garrison.has(p):
			var archer:Dictionary=side.units.get(side.garrison[p],{})
			var pose:=Motion.attack_pose(archer,Sim.ROLES.Archer.delay) if not archer.is_empty() else -1
			sprite(frame_id(70 if pose<0 else pose,realm),base-Vector2(0,h*.48),20,23,color,archer.get("left",false))
		if id and actor.load>0 and (i<52 or i>=64):
			sprite(12+actor.kind,base+Vector2(-6 if flip else 6,-7-lift),14,14)
		if not id and item[5]:
			if active.has(p):
				var debris:=Color("e5bd71") if i>=32 or site else (GOLD if i==5 else Color("d4d8e5"))
				Motion.chips(self,base-Vector2(0,10),phase,debris)
			if i==5: Motion.sparkle(self,base-Vector2(9,20),maxf(0.,sin(time*.08+p.x)*8.-7.))
			if i in [1,26,27]: Motion.smoke(self,base-Vector2(w*.29,h-20),time)
			if i in [6,28,29,30]: Motion.harvest(self,base-Vector2(0,12),side.map.farms[p])
			if p==V.HOME:
				var glow:=.25+sin(time*.37)*.08
				Marks.disc(self,base-Vector2(5,10),10,Color(1.,.56,.14,glow))
				if sim.queues.has(p): Motion.smoke(self,base+Vector2(w*.13,-h*.7),time)
		if item[5]:
			var padding:=maxf(6.,(48./zoom-w)/2.) if id else 4.
			picks.append([rect.grow(padding),p,id,hostile])
		if not id and not hostile and sim.queues.has(p):
			var top:=base+Vector2(-27,10 if sim.upgrades.has(p) else 2)
			draw_rect(Rect2(top,Vector2(54,5)),INK)
			draw_rect(Rect2(top+Vector2.ONE,Vector2(52*sim.training_fraction(p),3)),GOLD)
		if not id and not hostile and sim.upgrades.has(p):
			draw_rect(Rect2(base-Vector2(32,1),Vector2(64,6)),INK)
			draw_rect(Rect2(base-Vector2(31,0),Vector2(62*(1.-float(sim.upgrades[p])/Sim.UPGRADE_TIME),4)),SKY)
		if site:
			var half:=14 if wall else 29
			draw_rect(Rect2(base-Vector2(half,1),Vector2(2*half,6)),INK)
			draw_rect(Rect2(base-Vector2(half-1,0),Vector2((2*half-2)*side.map.sites[p]/Sim.BUILD_TIME,4)),GOLD)
		if sim.conquest and item.size()>6:
			var life:float=actor.hp if id else side.health[p]
			var maximum:float=actor.max_hp if id else side.capacity(p)
			var length:=24. if id else (74. if p==side.home else 44.)
			var start:=(base-Vector2(length/2,h+lift+7)).round()
			if hostile or life<maximum or (id and actor.role!="Steward") or p==side.home:
				meters.append([start,length,life/maximum,side.side_color])
	# Keep the atlas bound through a group of units. Draw their bars together.
	for bar in meters:
		draw_rect(Rect2(bar[0]-Vector2.ONE,Vector2(bar[1]+2,5)),INK)
		draw_rect(Rect2(bar[0],Vector2(bar[1]*bar[2],3)),bar[3])
	for side in [sim,sim.rival]:
		if side==null: continue
		for effect in side.impacts:
			if not visible_at(Vector2i(effect[1].round())) or not visible_at(Vector2i(effect[2].round())): continue
			var t:=clampf((time-effect[0])/8.,0.,1.)
			var start:=project(effect[1])-Vector2(0,20)
			var end:=project(effect[2])-Vector2(0,16)
			var dot:=start.lerp(end,t)-Vector2(0,sin(t*PI)*16)
			if start.distance_to(end)>63: draw_line(dot,dot+start.direction_to(end)*9,GOLD,2.)
			Motion.sparkle(self,end,1.-absf(t-.65)*3.)
	if sim.rival and not overview:
		for p in sim.memory:
			if visible_at(p) or not view.has_point(project(p)): continue
			if sim.memory[p]=="Wall":
				for n in range(-2,3): post(project(p)+Vector2(n*5,n*3),30,true)
				continue
			var known:int=22 if sim.memory[p]=="Hall" else Sim.BUILDINGS[sim.memory[p]].sprite
			sprite(frame_id(known,sim.rival.faction),project(p)+Vector2(0,12),WIDTHS[known],height(known,sim.rival.faction),Color(.42,.34,.32,.65))
	if sim.rallies.has(focus) and not placing:
		var flag:=project(sim.rallies[focus])
		ellipse(flag,9,SKY,2)
		draw_rect(Rect2(flag-Vector2(1,27),Vector2(2,27)),INK)
		Marks.convex(self,PackedVector2Array([flag+Vector2(1,-27),flag+Vector2(16,-22),flag+Vector2(1,-17)]),SKY)
	if placing and blueprint=="Wall":
		for p in wall_line:
			diamond(p,GOLD if sim.valid(p,"Wall") else Color.RED)
	elif placing and candidate!=Sim.NONE:
		var tint:=Color("adff97") if sim.valid(candidate,blueprint) else Color("ff6257")
		diamond(candidate,tint)
		var building:int=Sim.BUILDINGS[blueprint].sprite
		if blueprint=="Gate": draw_gate(project(candidate),sim.gate_flipped(candidate),Color(tint,.65),sim.faction)
		else: sprite(frame_id(building,sim.faction),project(candidate)+Vector2(0,26 if blueprint=="Farm" else 18),WIDTHS[building],height(building,sim.faction),Color(tint,.65))

func wall_shadow(side:RefCounted,p:Vector2i,hostile:bool)->void:
	var at:=project(p)+Vector2(6,3)
	var shade:=Color(.08,.09,.12,.34)
	ellipse(at,11,shade)
	for dir in [Vector2i.RIGHT,Vector2i.DOWN]:
		var q:Vector2i=p+dir
		if hostile and not visible_at(q): continue
		if side.levels.has(q) and side.kind_at(q)=="Wall":
			draw_line(at,project(q)+Vector2(6,3),shade,10)

func palisade(side:RefCounted,p:Vector2i,hostile:bool)->void:
	var center:=project(p)
	var links:=0
	for dir in [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.UP,Vector2i.LEFT]:
		var next:Vector2i=p+dir
		if hostile and not visible_at(next): continue
		if side.structures.get(next) not in ["Wall","Gate"]: continue
		links+=1
		for n in range(1,3 if side.kind_at(next)=="Gate" else 4):
			post(center.lerp(project(next),n/6.),30+n%2,false,side.faction)
	if links==0:
		for n in [-2,-1,1,2]: post(center+Vector2(n*5,n*3),30,false,side.faction)
	post(center,38,false,side.faction)
	var trim:=Color(side.realm().color)
	draw_rect(Rect2(center-Vector2(4,31),Vector2(9,5)),trim)
	if side.faction==1:
		# Leaf-shaped vanes on the central Rowan stake.
		var top:=center-Vector2(0,36)
		for k in [-1.,1.]:
			Marks.convex(self,PackedVector2Array([top,top+Vector2(7*k,-6),top+Vector2(4*k,1)]),trim.darkened(.25))
	elif side.faction==2:
		var top:=center-Vector2(0,40)
		Marks.convex(self,PackedVector2Array([top,top+Vector2(13,2),top+Vector2(0,8)]),Color("cf3926"))
		draw_line(top,top+Vector2(13,2),trim,1.5)

func post(at:Vector2,height_px:int,memory:=false,realm:=0)->void:
	var point:=at.round()
	if memory:
		draw_rect(Rect2(point-Vector2(3,height_px),Vector2(6,height_px)),Color("483632aa"))
		return
	draw_rect(Rect2(point-Vector2(4,height_px),Vector2(8,height_px)),Color("381e18"))
	draw_rect(Rect2(point-Vector2(3,height_px),Vector2(5,height_px-2)),WOOD[realm])
	draw_rect(Rect2(point-Vector2(3,height_px),Vector2(2,height_px-3)),BARK[realm])
	Marks.convex(self,PackedVector2Array([point-Vector2(4,height_px),point-Vector2(0,height_px+6),point-Vector2(-3,height_px)]),Color("f0c37a"))
	var tip:=point-Vector2(0,height_px)
	Marks.convex(self,PackedVector2Array([tip,tip-Vector2(0,6),tip+Vector2(3,0)]),Color("ab6631"))
	draw_rect(Rect2(tip+Vector2(0,4+posmod(int(point.x+point.y),7)),Vector2(1,9)),Color("713321"))
	draw_rect(Rect2(point-Vector2(4,9),Vector2(8,3)),Color("382935"))

func draw_gate(at:Vector2,mirror:bool,tint:Color,realm:int,travel:float=0.)->void:
	# Rotate each leaf around its fixed post in map space. Project the hinge
	# and free edge separately so the crossbars recede with the doors.
	var sign_x:float=-1. if mirror else 1.
	var theta:=smoothstep(0.,1.,travel)*2.23
	var across:=Vector2(sign_x,RISE/32.)
	var back:=Vector2(sign_x,-RISE/32.)
	var texture:=REALMS if realm else SHEET
	var atlas:=Vector2(texture.get_size())
	var source:=Vector2(region(frame_id(87,realm)).position)
	for leaf in [-1.,1.]:
		var hinge:Vector2=at+Vector2(0,-2.5)+across*leaf*16.3
		var end:Vector2=hinge+(back*sin(theta)-across*leaf*cos(theta))*16.5
		var rise:=Vector2(0,40.)
		var edge:=Vector2(0,35.)
		var u:=36. if leaf<0 else 104.
		var v:=124. if leaf<0 else 144.
		var uv:=PackedVector2Array([(source+Vector2(u,v))/atlas,(source+Vector2(70,134))/atlas,(source+Vector2(70,66))/atlas,(source+Vector2(u,v-68))/atlas])
		var light:=tint.darkened(.28*absf(sin(theta)))
		Marks.convex(self,PackedVector2Array([hinge-rise,end-rise,end-edge+Vector2.DOWN,hinge-edge+Vector2.DOWN]),Color("83411e")*light)
		if absf(end.x-hinge.x)>.12:
			draw_primitive(PackedVector2Array([hinge,end,end-edge,hinge-edge]),PackedColorArray([light]),uv,texture)
		draw_line(end-rise,end,Color("492414")*tint,2.0)
		draw_line(hinge-rise,end-rise,Color("edac52")*tint,1.25)
	# Fixed lintel and jambs occlude the hinges as the leaves swing inward.
	draw_set_transform_matrix(Transform2D(Vector2(1,-.24 if mirror else .24),Vector2.DOWN,at.round()))
	sprite(frame_id(88,realm),Vector2(0,8),WIDTHS[88],height(88)*1.12,tint,mirror)
	draw_set_transform(Vector2.ZERO)

func gate_mirror(side:RefCounted,p:Vector2i,hostile:bool)->bool:
	if not hostile: return side.gate_flipped(p)
	var score:=0
	for d in [Vector2i.UP,Vector2i.DOWN,Vector2i.RIGHT,Vector2i.LEFT]:
		if visible_at(p+d) and side.structures.get(p+d) in ["Wall","Gate"]:
			score+=1 if d.x==0 else -1
	return score>0

func timber_site(at:Vector2,gate:bool,mirror:bool,realm:int)->void:
	var axis:=Vector2(-1 if mirror else 1,.56)
	var span:=17 if gate else 11
	for n in [-1,1]:
		var foot:Vector2=at+axis*n*span
		var timber:=Vector2(0,40 if gate else 18)
		draw_line(foot,foot-timber,Color("3e2318"),10)
		draw_line(foot-Vector2(1,0),foot-timber-Vector2(1,0),WOOD[realm],6)
		draw_rect(Rect2(foot-timber-Vector2(5,2),Vector2(10,4)),BARK[realm])
	if gate:
		draw_line(at-axis*span-Vector2(0,32),at+axis*span-Vector2(0,5),Color("4e271c"),7)
		draw_line(at-axis*span-Vector2(0,33),at+axis*span-Vector2(0,6),Color("d78543"),4)
	for n in 3:
		var root:=at+Vector2(-5,4-n*4)
		draw_line(root-axis*12,root+axis*12,Color("542a1e"),5)
		draw_line(root-axis*12-Vector2.UP,root+axis*12-Vector2.UP,Color("d58d4c"),2)
