extends Node2D
const Sim=preload("res://sim/match.gd")
const V=Sim.Valley
const SHEET=preload("res://art/sprites.png")
const Motion=preload("res://ui/motion.gd")
const RISE:=18.0
const CELLS=preload("res://art/regions.gd").CELLS
# One logical width per sprite. Preserve the source aspect ratio at every zoom.
const WIDTHS=[188,101,87,68,66,68,112,16,20,28,26,94,18,18,18,18,
	64,83,93,67,78,75,157,165,175,93,107,114,106,116,123,0,
	87,78,94,79,90,72,84,76,60,63,74,58,73,52,62,77]+[0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]+[124,115,90,116,24,30,27,51,25,35,34,54,57,105,145,40]

func height(i:int)->float:
	return float(WIDTHS[i])*CELLS[i].size.y/CELLS[i].size.x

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
	zoom=clampf(zoom*amount,0.55,3.6)
	camera+=anchor-(point-screen/2)/zoom

func refresh_fog()->void:
	revision=sim.sight_version
	var mask:=Image.create(V.SIZE,V.SIZE,false,Image.FORMAT_R8)
	var mini:=Image.create(V.SIZE,V.SIZE,false,Image.FORMAT_RGBA8)
	mini.fill(INK)
	for p in sim.map.explored:
		var live:bool=sim.map.visible.has(p)
		mask.set_pixelv(p,Color(1 if live else 0.45,0,0))
		var c:=Color("94aa53")
		if sim.map.water(p): c=Color("499cb4")
		if sim.vision_nodes.has(p):
			c=Color.GRAY if sim.vision_nodes[p]==4 else (GOLD if sim.vision_nodes[p]==5 else Color("326040"))
		mini.set_pixelv(p,c if live else c.darkened(.55))
	fog.set_image(mask)
	minimap.set_image(mini)
	material_ground.set_shader_parameter("sight",fog)
	material_ground.set_shader_parameter("phase",float(sim.map.seed_value%4))

func update_view(delta:float)->void:
	if screen!=get_viewport_rect().size: resize()
	if sim.sight_version!=revision: refresh_fog()
	camera=project(inverse(camera).clamp(Vector2.ZERO,Vector2.ONE*(V.SIZE-1)))
	scale=Vector2.ONE*zoom
	position=(screen/2-camera*zoom).round()
	marker=maxf(0,marker-delta)
	queue_redraw()

func sprite(i:int,base:Vector2,w:float,h:float,tint:=Color.WHITE,flip:=false)->void:
	var rect:=Rect2((base-Vector2(w/2,h)).round(),Vector2(-w if flip else w,h))
	var region:=Rect2(CELLS[i])
	draw_texture_rect_region(SHEET,rect,region,tint)

func ellipse(at:Vector2,r:float,color:Color,line:=0.0)->void:
	draw_set_transform(at,0,Vector2(1,0.48))
	draw_circle(Vector2.ZERO,r,color,line<=0,line if line>0 else -1.0)
	draw_set_transform(Vector2.ZERO)

func diamond(p:Vector2i,c:Color)->void:
	var pts:=PackedVector2Array()
	for v in [Vector2(0,-RISE),Vector2(32,0),Vector2(0,RISE),Vector2(-32,0),Vector2(0,-RISE)]: pts.append(project(p)+v)
	draw_colored_polygon(pts,Color(c,.24))
	draw_polyline(pts,c,1.5)

func _draw()->void:
	picks.clear()
	var things:Array=[]
	var time:=float(sim.ticks)+blend
	var active:={}
	for u in sim.units.values():
		if u.route.is_empty() and u.job in ["Gather","Build"]: active[u.goal]=u.id
	var view:=Rect2(camera-screen/(2*zoom),screen/zoom).grow(200)
	var world:=sim.map
	for p in world.explored:
		var pos:=project(p)
		if not view.has_point(pos): continue
		var live:bool=world.visible.has(p)
		if sim.vision_nodes.has(p):
			things.append([pos.y,pos,sim.vision_nodes[p],p,0,live])
		elif world.flowers.has(p) and absf(p.y-world.river(p.x))<2.5 and not world.grid.is_point_solid(p):
			var w:float=world.flowers[p]
			sprite(7,pos,w,w,Color.WHITE if live else Color(.4,.4,.4))
		if debug and world.grid.is_point_solid(p): diamond(p,Color.CORAL)
	for side in [sim,sim.rival]:
		if side==null: continue
		var hostile:bool=side!=sim
		for p in side.fell:
			if world.visible.has(p):
				var at:=project(p)
				sprite(78,at+Vector2(0,15),102,84)
				Motion.smoke(self,at-Vector2(8,30),time)
		for p in side.health:
			if side.health[p]<=0 or (hostile and not world.visible.has(p)): continue
			var pos:=project(p)
			things.append([pos.y,pos,side.art_at(p) if side.levels.has(p) else 11,p,0,true,hostile])
		for u in side.units.values():
			if u.job=="Garrison" or (hostile and not world.visible.has(side.cell(u))): continue
			var pos:=project(u.prev.lerp(u.pos,blend))
			var frame:int=Sim.ROLES[u.role].art
			if u.role=="Steward": frame=Motion.pose(u,time)
			elif frame!=76 and (u.cool>Sim.ROLES[u.role].delay-7 or (u.route.size() and int(time/4)%2==0)): frame+=4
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
			if owner_side.levels.has(item[3]) and owner_side.kind_at(item[3])=="Wall":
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
		var h:float=Motion.ACTION_HEIGHTS[i-48] if i>=48 and i<64 else height(i)
		if i>=68 and id: h=47. if actor.role=="Rider" else (31. if i==76 else 37.)
		var w:float=h*CELLS[i].size.x/CELLS[i].size.y if i>=48 else WIDTHS[i]
		var wall:bool=not id and item.size()>6 and side.levels.has(p) and side.kind_at(p)=="Wall"
		if wall:
			w=39
			h=47
		var lift:=0.
		var flip:=false
		var color:=Color.WHITE if item[5] else Color(.42,.47,.54)
		if i in [64,77]: color=Color(1.,.96,.87)
		if hostile: color=Color(1,.68,.62)
		if id and side.ticks-actor.hit<4: color=Color(1.8,.6,.45)
		if id:
			var u:Dictionary=actor
			flip=u.left
			if i>=68:
				lift=absf(sin(time*.34))*2.5 if u.route.size() else 0.
				if u.cool>Sim.ROLES[u.role].delay-5: base.x+=-4 if flip else 4
			elif i>=52:
				flip=project(u.goal).x<base.x
				base.x+=Motion.TOOL_OFFSETS[i-48]*(-1 if flip else 1)
			elif i>=48: lift=1.5 if i%2==1 else 0.
			else: lift=roundf(sin(time*.14+id)*.7)
			if id in selected:
				draw_colored_polygon(PackedVector2Array([base+Vector2(-5,-47),base+Vector2(5,-47),base+Vector2(0,-41)]),GOLD)
		elif i==6 or i in [28,29,30]: lift=-26.
		elif wall: lift=-6.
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
		if not id:
			for sid in selected:
				if item[0]>project(sim.units[sid].pos).y and rect.has_point(project(sim.units[sid].pos)-Vector2(0,18)): color.a=.48
		if wall:
			palisade(side,p,hostile)
		elif not id and i>=32 and i<48:
			sprite(i,Vector2(0,-lift),w,h,color,flip)
			draw_set_transform(Vector2.ZERO)
			if active.has(p): Motion.leaves(self,base-Vector2(0,h*.62),time)
		else:
			sprite(i,base-Vector2(0,lift),w,h,color,flip)
		if i==66 and side.garrison.has(p):
			sprite(70,base-Vector2(0,h*.48),18,23,color)
		if id and actor.load>0 and (i<52 or i>=64):
			sprite(12+actor.kind,base+Vector2(-6 if flip else 6,-7-lift),14,14)
		if not id and item[5]:
			if active.has(p):
				var debris:=Color("e5bd71") if i>=32 or i==11 else (GOLD if i==5 else Color("d4d8e5"))
				Motion.chips(self,base-Vector2(0,10),phase,debris)
			if i==5: Motion.sparkle(self,base-Vector2(9,20),maxf(0.,sin(time*.08+p.x)*8.-7.))
			if i in [1,26,27]: Motion.smoke(self,base-Vector2(w*.29,h-20),time)
			if i in [6,28,29,30]: Motion.harvest(self,base-Vector2(0,12),side.map.farms[p])
			if p==V.HOME:
				var glow:=.25+sin(time*.37)*.08
				draw_circle(base-Vector2(5,10),10,Color(1.,.56,.14,glow))
				if sim.queued: Motion.smoke(self,base+Vector2(w*.13,-h*.7),time)
		if item[5]:
			var padding:=maxf(6.,(48./zoom-w)/2.) if id else 4.
			picks.append([rect.grow(padding),p,id,hostile])
		if not id and sim.upgrades.has(p):
			draw_rect(Rect2(base-Vector2(32,1),Vector2(64,6)),INK)
			draw_rect(Rect2(base-Vector2(31,0),Vector2(62*(1.-float(sim.upgrades[p])/Sim.UPGRADE_TIME),4)),SKY)
		if i==11 and not wall:
			draw_rect(Rect2(base-Vector2(32,1),Vector2(64,6)),INK)
			draw_rect(Rect2(base-Vector2(31,0),Vector2(62*side.map.sites[p]/Sim.BUILD_TIME,4)),GOLD)
		if sim.conquest and item.size()>6:
			var life:float=actor.hp if id else side.health[p]
			var maximum:float=actor.max_hp if id else side.capacity(p)
			var length:=24. if id else (74. if p==side.home else 44.)
			var start:=(base-Vector2(length/2,h+lift+7)).round()
			if hostile or life<maximum or (id and actor.role!="Steward") or p==side.home:
				draw_rect(Rect2(start-Vector2.ONE,Vector2(length+2,5)),INK)
				draw_rect(Rect2(start,Vector2(length*life/maximum,3)),side.side_color)
	for side in [sim,sim.rival]:
		if side==null: continue
		for effect in side.impacts:
			if not world.visible.has(Vector2i(effect[1].round())) or not world.visible.has(Vector2i(effect[2].round())): continue
			var t:=clampf((time-effect[0])/8.,0.,1.)
			var start:=project(effect[1])-Vector2(0,20)
			var end:=project(effect[2])-Vector2(0,16)
			var dot:=start.lerp(end,t)-Vector2(0,sin(t*PI)*16)
			if start.distance_to(end)>63: draw_line(dot,dot+start.direction_to(end)*9,GOLD,2.)
			Motion.sparkle(self,end,1.-absf(t-.65)*3.)
	if sim.rival:
		for p in sim.memory:
			if world.visible.has(p): continue
			if sim.memory[p]=="Wall":
				for n in range(-2,3): post(project(p)+Vector2(n*5,n*3),30,true)
				continue
			var known:int=22 if sim.memory[p]=="Hall" else Sim.BUILDINGS[sim.memory[p]].sprite
			sprite(known,project(p)+Vector2(0,12),WIDTHS[known],height(known),Color(.42,.34,.32,.65))
	if placing and blueprint=="Wall":
		for p in wall_line:
			diamond(p,GOLD if sim.valid(p,"Wall") else Color.RED)
	elif placing and candidate!=Sim.NONE:
		var tint:=Color("adff97") if sim.valid(candidate) else Color("ff6257")
		diamond(candidate,tint)
		var building:int=Sim.BUILDINGS[blueprint].sprite
		sprite(building,project(candidate)+Vector2(0,26 if blueprint=="Farm" else 18),WIDTHS[building],height(building),Color(tint,.65))

func wall_shadow(side:RefCounted,p:Vector2i,hostile:bool)->void:
	var at:=project(p)+Vector2(6,3)
	var shade:=Color(.08,.09,.12,.34)
	ellipse(at,11,shade)
	for dir in [Vector2i.RIGHT,Vector2i.DOWN]:
		var q:Vector2i=p+dir
		if hostile and not sim.map.visible.has(q): continue
		if side.levels.has(q) and side.kind_at(q)=="Wall":
			draw_line(at,project(q)+Vector2(6,3),shade,10)

func palisade(side:RefCounted,p:Vector2i,hostile:bool)->void:
	var center:=project(p)
	var links:=0
	for dir in [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.UP,Vector2i.LEFT]:
		var next:Vector2i=p+dir
		if hostile and not sim.map.visible.has(next): continue
		if not side.levels.has(next) or side.kind_at(next)!="Wall": continue
		links+=1
		for n in range(1,4):
			post(center.lerp(project(next),n/6.),30+n%2)
	if links==0:
		for n in [-2,-1,1,2]: post(center+Vector2(n*5,n*3),30)
	post(center,38)
	draw_rect(Rect2(center-Vector2(4,31),Vector2(9,5)),Color("bc4432") if hostile else sim.side_color)

func post(at:Vector2,height_px:int,memory:=false)->void:
	var point:=at.round()
	if memory:
		draw_rect(Rect2(point-Vector2(3,height_px),Vector2(6,height_px)),Color("483632aa"))
		return
	draw_rect(Rect2(point-Vector2(4,height_px),Vector2(8,height_px)),Color("381e18"))
	draw_rect(Rect2(point-Vector2(3,height_px),Vector2(5,height_px-2)),Color("a55e2a"))
	draw_rect(Rect2(point-Vector2(3,height_px),Vector2(2,height_px-3)),Color("e19948"))
	draw_colored_polygon(PackedVector2Array([point-Vector2(4,height_px),point-Vector2(0,height_px+6),point-Vector2(-3,height_px)]),Color("f0c37a"))
	var tip:=point-Vector2(0,height_px)
	draw_colored_polygon(PackedVector2Array([tip,tip-Vector2(0,6),tip+Vector2(3,0)]),Color("ab6631"))
	draw_rect(Rect2(tip+Vector2(0,4+posmod(int(point.x+point.y),7)),Vector2(1,9)),Color("713321"))
	draw_rect(Rect2(point-Vector2(4,9),Vector2(8,3)),Color("382935"))
