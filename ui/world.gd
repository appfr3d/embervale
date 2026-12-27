extends Node2D
const Sim=preload("res://sim/match.gd")
const V=Sim.Valley
const SHEET=preload("res://art/sprites.png")
const REALMS=preload("res://art/realms.png")
const CLOTH=preload("res://art/livery.png")
const Dye=preload("res://art/livery.gd")
const FRAMES=preload("res://art/realm_cells.gd").CELLS
const RUINS={"Hall":0,"Cottage":1,"Farm":2,"Barracks":3,"Range":4,"Stable":5,"Forge":6,"Watchtower":7,"Wall":8,"Gate":9,"Stone Quarry":3,"Gold Mine":6,"Sawmill":5,"Rubble":13}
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

const Strike=preload("res://ui/strike.gd")
const Marks=preload("res://ui/marks.gd")
const Motion=preload("res://ui/motion.gd")
const RISE:=18.0
const CELLS=preload("res://art/regions.gd").CELLS
# One logical width per sprite. Preserve the source aspect ratio at every zoom.
const WIDTHS=[188,101,87,68,66,68,112,16,20,28,26,94,18,18,18,18,
	64,83,93,67,78,75,157,165,175,93,107,114,106,116,123,0,
	87,78,94,79,90,72,84,76,60,63,74,58,73,52,62,77]+[0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]+[124,115,90,116,24,30,27,51,25,35,34,54,57,105,145,40,94,106,124,115,84,116,105,65,65,100,100,96]

func height(i:int,realm:int=0)->float:
	var size:=region(frame_id(i,realm)).size
	return float(WIDTHS[i])*size.y/size.x

const GOLD:=Color("ffdc80")
const INK:=Color("111e2a")
const SKY:=Color("8aeaf6")
var sim:=Sim.new()
var selected:Array=[1]
var focus:=Sim.NONE
var formation:=""
var formation_goal:=Sim.NONE
var facing:=0
var places:Dictionary={}
var placing:=false
var blueprint:="Farm"
var candidate:=Sim.NONE
var wall_points:Array=[]
var wall_line:Array=[]
var wall_errors:Dictionary={}
var cursor:=Sim.NONE
var marker:=0.0
var camera:=Vector2(0,36*RISE+18)
var zoom:=1.0
var blend:=0.0
var screen:=Vector2.ZERO
var material_ground:=ShaderMaterial.new()
var reduced_effects:=false
var battery_saver:=false
var simple_effects:bool:
	get: return reduced_effects or battery_saver

var fog:=ImageTexture.new()
var revision:=-1
var overview:=false
var editing:=false
var coast_map:Image
var coast_texture:ImageTexture

func change_tile(p:Vector2i)->void:
	if not terrain or not terrain.handmade: return
	coast_map.set_pixelv(p,Color(.24 if terrain.water(p) else .76,1. if terrain.roads.has(p) else 0.,0.))
	if terrain.nodes.has(p): final_nodes[p]=terrain.nodes[p].sprite
	else: final_nodes.erase(p)
	mini.set_pixelv(p,mini_color(p,final_nodes))

func mini_color(p:Vector2i,nodes:Dictionary)->Color:
	if terrain.water(p): return Color("499cb4")
	if terrain.roads.has(p): return Color("dec385")
	if nodes.has(p): return Color.GRAY if nodes[p]==4 else (GOLD if nodes[p]==5 else Color("326040"))
	return Color("94aa53")

var final_cells:={}
var final_nodes:={}

func visible_at(p:Vector2i)->bool:
	return overview or sim.map.visible.has(p)

func map_scale()->float:
	return minf((screen.x-18.)/(64.*sim.map.extent),(screen.y-106.)/(2.*sim.map.extent*RISE+150.))

func fit_map()->void:
	zoom=maxf(.06,map_scale())
	camera=project(Vector2.ONE*(sim.map.extent-1)*.5)-Vector2(0,40)

var mask:Image
var mini:Image
var terrain:V
var ground:Sprite2D
var picks:Array=[]
var debug:=false
var minimap:=ImageTexture.new()

func _ready()->void:
	ground=Sprite2D.new()
	ground.texture=preload("res://art/grain.png")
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

func zoom_at(point:Vector2,amount:float,previous:Vector2=point)->void:
	var anchor:=(previous-screen/2)/zoom
	zoom=clampf(zoom*amount,maxf(.06,map_scale()) if overview else 0.55,3.6)
	camera+=anchor-(point-screen/2)/zoom

func configure_map()->void:
	terrain=sim.map
	var n:=terrain.extent
	mask=Image.create(n,n,false,Image.FORMAT_R8)
	mini=Image.create(n,n,false,Image.FORMAT_RGBA8)
	if ground:
		ground.scale=Vector2(64*sim.map.extent,2*sim.map.extent*RISE)/ground.texture.get_size()
		ground.position=Vector2(0,(sim.map.extent-1)*RISE)
		material_ground.set_shader_parameter("handmade",terrain.handmade)
		if terrain.handmade:
			coast_map=Image.create(n,n,false,Image.FORMAT_RG8)
			coast_map.fill(Color(.76,0.,0.))
			for p in terrain.water_cells: change_tile(p)
			for p in terrain.roads: change_tile(p)
		else:
			coast_map=Image.create(n*2,n*2,false,Image.FORMAT_R8)
			for y in n*2:
				for x in n*2:
					var depth:=terrain.shore(Vector2(x,y)*.5-Vector2.ONE*.25)
					coast_map.set_pixel(x,y,Color(clampf(.5+depth/6.,0.,1.),0,0))
		coast_texture=ImageTexture.create_from_image(coast_map)
		material_ground.set_shader_parameter("coast",coast_texture)
		material_ground.set_shader_parameter("extent",float(n))
		var bypass:=terrain.keep_radius>=Sim.Crown.CLEARING
		material_ground.set_shader_parameter("bastion",Vector2(terrain.keep) if bypass else Vector2(-100,-100))

func refresh_fog()->void:
	if terrain!=sim.map: configure_map()
	revision=sim.sight_version
	mask.fill(Color.BLACK)
	mini.fill(INK)
	overview=editing or sim.result!=""
	final_cells.clear()
	final_nodes.clear()
	if overview:
		for x in sim.map.extent:
			for y in sim.map.extent: final_cells[Vector2i(x,y)]=true
		for p in sim.map.nodes: final_nodes[p]=sim.map.nodes[p].sprite
	var nodes:=final_nodes if overview else sim.vision_nodes
	for p in (final_cells if overview else sim.map.explored):
		var live:=visible_at(p)
		mask.set_pixelv(p,Color(1 if live else 0.45,0,0))
		var c:=mini_color(p,nodes)
		mini.set_pixelv(p,c if live else c.darkened(.55))
	if fog.get_width()!=sim.map.extent:
		fog.set_image(mask)
		minimap.set_image(mini)
	else:
		fog.update(mask)
		minimap.update(mini)
	material_ground.set_shader_parameter("sight",fog)


func update_view(delta:float)->void:
	if screen!=get_viewport_rect().size: resize()
	if terrain!=sim.map or sim.sight_version!=revision or overview!=(editing or sim.result!=""): refresh_fog()
	camera=project(inverse(camera).clamp(Vector2.ZERO,Vector2.ONE*(sim.map.extent-1)))
	moon=Sim.Night.amount(sim.ticks) if not overview else 0.
	material_ground.set_shader_parameter("moon",moon)
	material_ground.set_shader_parameter("water_time",-1. if simple_effects else float(sim.ticks)/20.)
	scale=Vector2.ONE*zoom
	position=(screen/2-camera*zoom).round()
	marker=maxf(0,marker-delta)
	queue_redraw()

func sprite(i:int,base:Vector2,w:float,h:float,tint:=Color.WHITE,flip:=false,owner:Sim=null)->void:
	var rect:=Rect2((base-Vector2(w/2,h)).round(),Vector2(-w if flip else w,h))
	draw_texture_rect_region(REALMS if i>=1000 else SHEET,rect,Rect2(region(i)),tint)
	if owner and owner.heraldry:
		var pose:=Dye.pose(i%1000)
		if pose>=0:
			draw_texture_rect_region(CLOTH,rect,Dye.cell(pose,owner.faction,region(i).size),owner.side_color*tint)

func ellipse(at:Vector2,r:float,color:Color,line:=0.0)->void:
	Marks.disc(self,at,r,color,.48,line)

func diamond(p:Vector2i,c:Color)->void:
	var pts:=PackedVector2Array()
	for v in [Vector2(0,-RISE),Vector2(32,0),Vector2(0,RISE),Vector2(-32,0)]: pts.append(project(p)+v)
	Marks.convex(self,pts,Color(c,.24))
	pts.append(pts[0])
	Marks.outline(self,pts,c,1.5)

const BASTION=preload("res://art/bastion.png")
const WOLVES=preload("res://art/nightwolves.png")
const GLOW=preload("res://art/lantern.png")
const CROWN=preload("res://art/crown.png")
var moon:=0.
var crown_hit:=Rect2()
var keep_hit:=Rect2()

func light(at:Vector2,r:float,alpha:float,color:=Color("ff9e36"))->void:
	draw_texture_rect(GLOW,Rect2(at-Vector2.ONE*r,Vector2.ONE*r*2.),false,Color(color,alpha))

func torch(at:Vector2,r:float,time:float)->void:
	var pulse:=sin(at.x+.33*time)*.07+cos(.57*time)*.05
	at=at.round()
	light(at,r*(1.+pulse),moon*.56)
	draw_rect(Rect2(at-Vector2(2,4),Vector2(4,7)),Color(1,.38,.04,moon))
	draw_rect(Rect2(at-Vector2(1,3+roundf(pulse*15)),Vector2(2,5)),Color(1,.97,.55,moon))

func draw_bastion(at:Vector2,positions:PackedVector2Array,time:float)->void:
	var box:=Rect2(at-Vector2(103,136),BASTION.get_size())
	var seen:=visible_at(sim.crown.fort)
	var shade:=Color.WHITE if seen else Color(.51,.5,.6)
	for pos in positions:
		if pos.y<at.y and box.has_point(pos-Vector2(0,17)): shade.a=.52
	draw_texture_rect(BASTION,box,false,shade.lerp(Color(.64,.66,1.,shade.a),moon))
	keep_hit=box.grow(-10)
	if seen:
		if moon>0. and shade.a==1.:
			for v in [Vector2(-65,6),Vector2(-30,22),Vector2(0,-56)]: torch(at+v,39,time)
		var bar:=at-Vector2(54,148)
		draw_rect(Rect2(bar,Vector2(108,8)),INK)
		draw_rect(Rect2(bar+Vector2.ONE,Vector2(106.*sim.crown.hp/Sim.Crown.HP,6)),Color("cf92ff"))
		if time-sim.crown.shot<5 and sim.crown.shot:
			light(at-Vector2(74,49),34,.78)
			light(at+Vector2(74,-49),34,.78)

func crown_marker(time:float)->void:
	var c:=sim.crown
	var base:=project(c.pos)
	var lift:=42.
	if c.hp:
		if sim.map.explored.has(c.fort) or overview: return
		# Public objective in the shroud. Keep terrain, defenders and HP private.
		var box:=Rect2(base-Vector2(103,136),BASTION.get_size())
		light(base-Vector2(0,40),158,.23,Color("ad78ff"))
		draw_texture_rect(BASTION,box,false,Color(.64,.62,.88,.85))
		keep_hit=box.grow(-10)
		lift=28.
	elif c.owner>=0:
		# Public cell and banner only. Never look up the private unit pose.
		var owner:Sim=sim if c.owner==sim.seat else sim.opponent(c.owner)
		var tint:=owner.side_color
		if c.unit:
			lift=68.
			light(base-Vector2(0,18),45,.58,tint)
			ellipse(base,21.,INK,5.)
			ellipse(base,21.,tint,3.)
			ellipse(base,25.+sin(time*.2)*2.,GOLD,1.5)
		else: lift=160.
		var seal:=base-Vector2(0,lift+sin(time*.17)*3)
		Marks.disc(self,seal,21.,INK)
		Marks.disc(self,seal,19.,tint)
		Marks.disc(self,seal,15.,INK)
	var at:=base-Vector2(0,lift+sin(time*.17)*3)
	light(at,41,.8)
	crown_hit=Rect2(at-Vector2(17,13),Vector2(34,26))
	draw_texture_rect(CROWN,crown_hit,false)
	draw_line(at+Vector2(-5,15),at+Vector2(0,20),GOLD,3.)
	draw_line(at+Vector2(0,20),at+Vector2(5,15),GOLD,3.)

# Height is visual only. Interpolate at each actor's fractional map position
# so feet, shadows, selection rings and hit boxes climb the same ramp.
var deck_heights:={}

static func joint_height(joint:int,length:int)->float:
	if length==1: return 5.
	return 3. if joint==0 or joint==length else 11.

static func deck_height(i:int,length:int)->float:
	return (joint_height(i-1,length)+joint_height(i,length))*.5

func actor_position(pos:Vector2)->Vector2:
	var at:=project(pos)
	if deck_heights.is_empty(): return at
	var tile:=Vector2i(pos.floor())
	var offset:=pos-pos.floor()
	var top:=lerpf(deck_heights.get(tile,0.),deck_heights.get(tile+Vector2i.RIGHT,0.),offset.x)
	var bottom:=lerpf(deck_heights.get(tile+Vector2i.DOWN,0.),deck_heights.get(tile+Vector2i.ONE,0.),offset.x)
	return at-Vector2(0,lerpf(top,bottom,offset.y))

func _draw()->void:
	deck_heights.clear()
	for owner_side in sim.sides():
		if not owner_side: continue
		for anchor in owner_side.bridges:
			if owner_side.map.sites.has(anchor): continue
			var path:Array=owner_side.bridges[anchor]
			for i in range(1,path.size()-1):
				deck_heights[path[i]]=deck_height(i,path.size()-2)
	picks.clear()
	var things:Array=[]
	var time:=float(sim.ticks)+blend
	var active:={}
	var work_sites:=PackedVector2Array()
	var selected_positions:=PackedVector2Array()
	for id in selected:
		if sim.units.has(id):
			selected_positions.append(actor_position(sim.units[id].pos))
			if sim.units[id].job=="Build": work_sites.append(project(sim.units[id].goal))
	var meters:Array=[]
	var construction_bars:Array=[]
	for u in sim.units.values():
		if u.route.is_empty() and u.job in ["Gather","Build"]: active[u.goal]=u.id
	# Allow tall sprites to extend up from below the window, without
	# submitting a full 200-pixel border on every side of a phone screen.
	var view:=Rect2(camera-screen/(2*zoom),screen/zoom).grow_individual(108,52,108,218)
	var world:=sim.map
	var nodes:=final_nodes if overview else sim.vision_nodes
	var corners:=[inverse(view.position),inverse(view.end),inverse(Vector2(view.position.x,view.end.y)),inverse(Vector2(view.end.x,view.position.y))]
	var low:=Vector2i(maxi(0,floori(corners[0].x)),maxi(0,floori(corners[3].y)))
	var high:=Vector2i(mini(sim.map.extent,ceili(corners[1].x)+1),mini(sim.map.extent,ceili(corners[2].y)+1))
	for x in range(low.x,high.x):
		for y in range(low.y,high.y):
			var p:=Vector2i(x,y)
			if not overview and not world.explored.has(p): continue
			var pos:=project(p)
			if not view.has_point(pos): continue
			var live:bool=visible_at(p)
			if nodes.has(p):
				things.append([pos.y,pos,nodes[p],p,0,live])
			elif world.flowers.has(p) and absf(world.shore(Vector2(p)))<1.2 and not world.grid.is_point_solid(p):
				var w:float=world.flowers[p]
				sprite(7,pos,w,w,Color.WHITE if live else Color(.4,.4,.4))
			if debug and world.grid.is_point_solid(p): diamond(p,Color.CORAL)
	for side in sim.sides():
		if side==null: continue
		var hostile:bool=side!=sim
		for anchor in side.bridges:
			draw_bridge(side,anchor,view)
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
			if not overview and visible_at(p): collapse(side,at,wreck,time-wreck.tick)
		if not overview:
			for loss in side.casualties: fallen(side,loss,time,view)
		for p in side.health:
			if side.health[p]<=0 or (hostile and not visible_at(p)): continue
			var pos:=project(p)
			if not view.has_point(pos): continue
			var kind:String=side.kind_at(p)
			if kind=="Bridge": continue
			var building:int=side.art_at(p) if side.levels.has(p) else Sim.BUILDINGS[kind].get("site",11)
			things.append([pos.y,pos,building,p,0,true,hostile,side])
		for u in side.units.values():
			if u.job=="Garrison" or (hostile and not visible_at(side.cell(u))): continue
			var pos:=actor_position(u.prev.lerp(u.pos,blend))
			if not view.has_point(pos): continue
			var frame:int=Motion.attack_pose(u,Sim.ROLES[u.role].delay)
			if frame<0:
				frame=Sim.ROLES[u.role].art
				if u.role=="Steward": frame=Motion.pose(u,time)
				elif frame!=76 and u.route.size() and int(time/4)%2==0: frame+=4
			things.append([pos.y+1,pos,frame,side.cell(u),-u.id if hostile else u.id,true,hostile,side])
			if debug and not hostile:
				var prev:=pos
				for next in u.route:
					draw_line(prev,project(next),SKY,2)
					prev=project(next)
	crown_hit=Rect2()
	keep_hit=Rect2()
	if sim.crown:
		var at:=project(sim.crown.fort)
		if view.has_point(at) and (overview or world.explored.has(sim.crown.fort)):
			if sim.crown.hp: things.append([at.y,at,-1,sim.crown.fort,0,true])
			else: sprite(ruin_id("Hall",0),at+Vector2(0,25),166,91,Color(.8,.72,.94))
	for wolf in sim.wolves:
		var at:=actor_position(wolf.prev.lerp(wolf.pos,blend))
		if view.has_point(at) and visible_at(Vector2i(wolf.pos.round())):
			things.append([at.y,at,-2,wolf,0,true])
	things.sort_custom(func(a:Array,b:Array)->bool:return a[0]<b[0])
	for item in things:
		var base:Vector2=item[1]
		var i:int=item[2]
		if i<0:
			if i==-1:
				ellipse(base+Vector2(10,9),108,Color(.08,.08,.15,.37))
				ellipse(base,97,Color(.05,.03,.14,.36))
			else: ellipse(base,17,Color(0,0,.1,.44))
			continue
		if i==11 and item.size()>6:
			var owner_side:RefCounted=item[7]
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
		if i==-1:
			draw_bastion(base,selected_positions,time)
			continue
		if i==-2:
			var wolf:Dictionary=item[3]
			var moving:bool=wolf.path.size()>0
			var pose:=1 if wolf.cool>17 or (moving and int(time/4)%2==1) else 0
			light(base-Vector2(0,14),32,.24,Color("71eaff"))
			draw_texture_rect_region(WOLVES,Rect2(base-Vector2(28,36),Vector2(-56 if wolf.left else 56,40)),Rect2(56*pose,0,56,40))
			continue
		var p:Vector2i=item[3]
		var id:int=item[4]
		var hostile:bool=item.size()>6 and item[6]
		var side:RefCounted=item[7] if hostile else sim
		var actor:Dictionary=side.units[absi(id)] if id else {}
		var site:bool=not id and item.size()>6 and not side.levels.has(p)
		var realm:int=side.faction if item.size()>6 else 0
		var art:=frame_id(i,realm)
		var h:=0.
		if i>=92: h=Motion.ATTACK_HEIGHT[i-92]
		elif i>=48 and i<64: h=Motion.ACTION_HEIGHTS[i-48]
		elif i>=68 and id: h=47. if actor.role in ["Rider","Windrider"] else (31. if i==76 else 37.)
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
		if hostile and not side.heraldry: color=Color(1,.9,.86)
		if moon>0.:
			color*=Color.WHITE.lerp(Color(.70,.74,1.) if id else Color(.47,.54,.85),moon)
			if not id and item[5] and not site and item.size()>6 and not wall:
				light(base,103. if p==side.home else 68.,moon*.32)
				color=color.lerp(Color(.82,.66,.68,color.a),moon*.54)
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
			var angle:=0. if simple_effects else .015*sin(time*.062+p.x*.9+p.y)
			for work in work_sites:
				if absf(work.x-base.x)<w*.55 and work.y<=base.y and work.y>base.y-h: color.a=.38
			if active.has(p): angle+=.07*sin(phase*TAU*2.)*exp(-phase*5.)
			draw_set_transform(base,angle)
		var rect:=Rect2(base-Vector2(w/2,h+lift),Vector2(w,h))
		if not id and not hostile and p==sim.home:
			var behind:=candidate if placing else focus
			if behind!=Sim.NONE and behind!=p and (placing or sim.map.sites.has(behind) or sim.fell.has(behind)):
				var anchor:=project(behind)
				if anchor.y<base.y and rect.grow(25.).has_point(anchor): color.a=.34
		if not id:
			if focus!=p and (sim.fell.has(focus) or (i>=32 and i<48 and (sim.map.sites.has(focus) or active.has(focus)))) and rect.has_point(project(focus)):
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
			if (not hostile or visible_at(p)) and side.Keystone.braced(side,p,sim if hostile else null):
				var mark:=base+Vector2(0,-21)
				draw_rect(Rect2(mark-Vector2(8,5),Vector2(16,10)),INK)
				draw_rect(Rect2(mark-Vector2(6,3),Vector2(12,6)),GOLD)
				draw_rect(Rect2(mark-Vector2(2,3),Vector2(4,6)),side.side_color)
		elif not id and i>=32 and i<48:
			sprite(i,Vector2(0,-lift),w,h,color,flip)
			draw_set_transform(Vector2.ZERO)
			if not simple_effects and active.has(p): Motion.leaves(self,base-Vector2(0,h*.62),time)
		else:
			sprite(art,base-Vector2(0,lift),w,h,color,flip,side if id else null)
		if id and actor.role=="Windrider":
			pennant(base-Vector2(0,lift),flip,side.side_color,time)
		if id and actor.role=="Thornbow":
			longbow(base-Vector2(0,lift),flip,side.side_color)
		if id and actor.role=="Warden":
			iron_shield(base+Vector2(6 if flip else -6,-14-lift),side.side_color)
		if moon>0. and item[5] and item.size()>6 and not site and color.a>.8:
			if id and actor.role!="Ram":
				var flame:=base+Vector2(10 if flip else -10,-29-lift)
				var behind_keep:=false
				if sim.crown and sim.crown.hp:
					var fort:=project(sim.crown.fort)
					behind_keep=base.y<fort.y and absf(flame.x-fort.x)<99 and flame.y>fort.y-154 and id not in selected
				if not behind_keep: torch(flame,28,time)
			elif not id and p==side.home:
				for signum in [-1,1]: torch(base+Vector2(28*signum,-21),50,time)
			elif not id and i==66: torch(base-Vector2(0,h*.57),78,time)
			elif not id and i in [25,26,27,64,65,67,77,87]: torch(base+Vector2(-12,-17),39,time)
		if i==66 and side.garrison.has(p):
			var archer:Dictionary=side.units.get(side.garrison[p],{})
			var pose:=Motion.attack_pose(archer,Sim.ROLES.Archer.delay) if not archer.is_empty() else -1
			sprite(frame_id(70 if pose<0 else pose,realm),base-Vector2(0,h*.48),20,23,color,archer.get("left",false),side)
		if id and actor.load>0 and (i<52 or i>=64):
			sprite(12+actor.kind,base+Vector2(-6 if flip else 6,-7-lift),14,14)
		if not id and item[5]:
			if not simple_effects and active.has(p):
				var debris:=Color("e5bd71") if i>=32 or site else (GOLD if i==5 else Color("d4d8e5"))
				Motion.chips(self,base-Vector2(0,10),phase,debris)
			if not simple_effects and i==5: Motion.sparkle(self,base-Vector2(9,20),maxf(0.,sin(time*.08+p.x)*8.-7.))
			if not simple_effects and i in [1,26,27]: Motion.smoke(self,base-Vector2(w*.29,h-20),time)
			if item.size()>6 and not site and side.map.farms.has(p): Motion.harvest(self,base-Vector2(0,12),side.map.farms[p])
			if p==sim.home:
				var glow:=.25+sin(time*.37)*.08
				Marks.disc(self,base-Vector2(5,10),10,Color(1.,.56,.14,glow))
				if not simple_effects and sim.queues.has(p): Motion.smoke(self,base+Vector2(w*.13,-h*.7),time)
		if item[5]:
			var padding:=maxf(6.,(48./zoom-w)/2.) if id else 4.
			if i>=32 and i<48:
				# A narrower crown and stem leave usable ground around the tree.
				var stem:=maxf(13.,minf(22.,19./zoom))
				picks.append([Rect2(base-Vector2(stem,h*.48),Vector2(2*stem,h*.48+5)),p,0,false,side])
				picks.append([Rect2(base-Vector2(w*.32,h*.86),Vector2(w*.64,h*.52)),p,0,false,side])
			elif not id and i in [87,88]:
				# Posts sit 16px either side of the centre, below the roof.
				picks.append([Rect2(base-Vector2(24,54),Vector2(48,72)),p,0,hostile,side])
			elif not id and i==66:
				picks.append([Rect2(rect.position+Vector2(w*.2,0),Vector2(w*.6,h)).grow(4.),p,0,hostile,side])
			elif id:
				var pad:=Vector2(padding,maxf(4.,(48./zoom-h)/2.))
				picks.append([Rect2(rect.position-pad,rect.size+pad*2.),p,id,hostile,side])
			else: picks.append([rect.grow(padding),p,id,hostile,side])
		if not id and not hostile and sim.queues.has(p):
			var top:=base+Vector2(-27,10 if sim.upgrades.has(p) else 2)
			draw_rect(Rect2(top,Vector2(54,5)),INK)
			draw_rect(Rect2(top+Vector2.ONE,Vector2(52*sim.training_fraction(p),3)),GOLD)
		if not id and not hostile and sim.upgrades.has(p):
			draw_rect(Rect2(base-Vector2(32,1),Vector2(64,6)),INK)
			draw_rect(Rect2(base-Vector2(31,0),Vector2(62*(1.-float(sim.upgrades[p])/Sim.UPGRADE_TIME),4)),SKY)
		if site:
			var half:=14 if wall else 29
			var track:=base-Vector2(half,50 if wall else 1)
			construction_bars.append([track,2*half,side.map.sites[p]/Sim.BUILD_TIME])
		if sim.conquest and item.size()>6:
			var life:float=actor.hp if id else side.health[p]
			var maximum:float=actor.max_hp if id else side.capacity(p)
			var length:=24. if id else (74. if p==side.home else 44.)
			var start:=(base-Vector2(length/2,h+lift+7)).round()
			if side.heraldry or hostile or life<maximum or (id and actor.role!="Steward") or p==side.home:
				meters.append([start,length,life/maximum,side.side_color,side.seat if side.heraldry else -1])
	# Keep the atlas bound through a group of units. Draw their bars together.
	for bar in construction_bars:
		draw_rect(Rect2(bar[0],Vector2(bar[1],6)),INK)
		draw_rect(Rect2(bar[0]+Vector2.ONE,Vector2((bar[1]-2)*bar[2],4)),GOLD)
	for bar in meters:
		if bar[4]>=0: Marks.badge(self,bar[0]+Vector2(-6.,1.5),bar[4],4.,bar[3])
		draw_rect(Rect2(bar[0]-Vector2.ONE,Vector2(bar[1]+2,5)),INK)
		draw_rect(Rect2(bar[0],Vector2(bar[1]*bar[2],3)),bar[3])
	for side in sim.sides():
		if side==null: continue
		for effect in side.impacts:
			var start:=project(effect[1])-Vector2(0,20)
			var end:=project(effect[2])-Vector2(0,16)
			if not view.has_point(end) and not view.has_point(start): continue
			if not overview and not Strike.revealed(effect,sim.map.visible): continue
			Strike.paint(self,effect,start,end,time-effect[0],zoom)
	if not sim.opponents.is_empty() and not overview:
		for p in sim.memory:
			if visible_at(p) or not view.has_point(project(p)): continue
			var owner:=sim.opponent(sim.memory_owner.get(p,1))
			if not owner: continue
			if sim.memory[p]=="Bridge": continue
			if sim.memory[p]=="Wall":
				wall_piece(owner.faction,project(p)+Vector2(0,5),32.,35.,.5625,Color(.45,.4,.4,.62))
				continue
			var known:int=22 if sim.memory[p]=="Hall" else Sim.BUILDINGS[sim.memory[p]].sprite
			sprite(frame_id(known,owner.faction),project(p)+Vector2(0,12),WIDTHS[known],height(known,owner.faction),Color(.42,.34,.32,.65))
	if sim.crown: crown_marker(time)
	if sim.scenario and not sim.river and sim.result=="":
		for rule in sim.scenario.definition.objectives:
			if sim.scenario.done.has(rule.id) or Sim.Scenario.locked(sim.scenario.done,rule): continue
			if rule.when=="raze":
				var target:Vector2i=sim.scenario.cells[rule.region]
				ellipse(project(target),34,INK,6)
				ellipse(project(target),34,Color("ffaf52"),3)
				continue
			if rule.get("optional",false): continue
			if not rule.has("region"): continue
			var point:Vector2i=sim.scenario.cells[rule.region]
			if rule.when=="enter" or world.visible.has(point):
				ellipse(project(point),26,INK,6)
				ellipse(project(point),26,Color("86ffcb"),3)
			break
	if sim.guided and sim.river and sim.river.outcome=="":
		var waypoint:Vector2i=sim.river.rules.ford
		if sim.river.scouted and world.visible.has(sim.river.rules.cache): waypoint=sim.river.rules.cache
		ellipse(project(waypoint),26,INK,6)
		ellipse(project(waypoint),26,Color("86ffcb"),3)
	if sim.rallies.has(focus) and not placing:
		var flag:=project(sim.rallies[focus])
		ellipse(flag,9,SKY,2)
		draw_rect(Rect2(flag-Vector2(1,27),Vector2(2,27)),INK)
		Marks.convex(self,PackedVector2Array([flag+Vector2(1,-27),flag+Vector2(16,-22),flag+Vector2(1,-17)]),SKY)
	if formation!="" and formation_goal!=Sim.NONE:
		for id in places:
			var slot:Vector2i=places[id]
			if not sim.units.has(id): continue
			var color:=GOLD if sim.units[id].role in ["Archer","Thornbow"] else SKY
			if not visible_at(slot): color=Color(.7,.72,.78,.75)
			diamond(slot,color)
			ellipse(project(slot),7.,color,3.)
		var center:=project(formation_goal)
		var dir:=project(Sim.Formation.AXES[facing]).normalized()
		var tip:=center+dir*26.
		draw_line(center,tip,INK,6.)
		draw_line(center,tip,GOLD,3.)
		Marks.convex(self,PackedVector2Array([tip+dir*6,tip+dir.orthogonal()*6,tip-dir.orthogonal()*6]),GOLD)
	if placing and blueprint=="Bridge":
		var tint:=Color("98ffaf") if wall_errors.is_empty() else Color("ff6955")
		for p in wall_line: diamond(p,tint)
		if wall_line.size()>1: draw_line(project(wall_line.front()),project(wall_line.back()),tint,3.)
	elif placing and blueprint=="Wall":
		var footprint:={}
		for p in wall_line: footprint[p]=true
		for p:Vector2i in wall_line:
			var existing:bool=sim.structures.get(p) in ["Gate","Wall"]
			var available:=wall_line.size()<=Sim.WALL_LIMIT and not wall_errors.has(p) and sim.valid(p,"Wall")
			var tint:=SKY if existing else (GOLD if available else Color.RED)
			diamond(p,tint)
			for step:Vector2i in [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.UP,Vector2i.LEFT]:
				var q:=p+step
				if sim.structures.get(q) in ["Gate","Wall"]:
					draw_line(project(p),project(q),SKY,3.)
				elif footprint.has(q):
					draw_line(project(p),(project(p)+project(q))/2,tint,3.)
		for corner in wall_points:
			ellipse(project(corner),6.,INK,5.)
			ellipse(project(corner),5.,Color.WHITE,3.)
	elif placing and candidate!=Sim.NONE:
		var tint:=Color("adff97") if sim.valid(candidate,blueprint) else Color("ff6257")
		diamond(candidate,tint)
		var building:int=Sim.BUILDINGS[blueprint].sprite
		if blueprint=="Gate": draw_gate(project(candidate),sim.gate_flipped(candidate),Color(tint,.65),sim.faction)
		else: sprite(frame_id(building,sim.faction),project(candidate)+Vector2(0,26 if blueprint=="Farm" else 18),WIDTHS[building],height(building,sim.faction),Color(tint,.65))

# Draw below moving units. The two projected tile axes define the deck.
func draw_bridge(side:RefCounted,anchor:Vector2i,view:Rect2)->void:
	var path:Array=side.bridges[anchor]
	var axis:=project(anchor-path[0])
	var progress:float=side.map.sites.get(anchor,Sim.BUILD_TIME)/float(Sim.BUILD_TIME)
	for i in range(1,path.size()-1):
		var p:Vector2i=path[i]
		var center:=project(p)
		if not view.has_point(center) or (side!=sim and not visible_at(p)): continue
		bridge_section(self,side,center,axis,i,path.size()-2,progress)
		if progress<1.:
			picks.append([Rect2(center-Vector2(23,13+deck_height(i,path.size()-2)),Vector2(46,31)),anchor,0,side!=sim,side])
	if progress<1. and (side==sim or visible_at(anchor)):
		var start:=project(anchor)-Vector2(22,71)
		draw_rect(Rect2(start,Vector2(44,7)),INK)
		draw_rect(Rect2(start+Vector2.ONE,Vector2(42*progress,5)),GOLD)

# Reuse the palisade's wood grain, iron straps, stone sills and heraldry.
# Only beams and boards shear along the tile axes. Keep the posts upright.
static func bridge_section(canvas:CanvasItem,side:RefCounted,center:Vector2,axis:Vector2,i:int,length:int,progress:float,base:=Transform2D.IDENTITY)->void:
	var cross:=Vector2(-axis.x,axis.y)*.46
	var realm:int=side.faction
	var a:=center-axis*.5
	var b:=center+axis*.5
	var shadow:=Vector2(4,8)
	canvas.draw_set_transform_matrix(base)
	Marks.convex(canvas,PackedVector2Array([a-cross+shadow,b-cross+shadow,b+cross+shadow,a+cross+shadow]),Color("132338a8"))
	# Stone piers finish at the waterline while the rail follows the deck.
	for joint in [i-1,i]:
		if joint==i and i<length: continue
		var point:=a if joint==i-1 else b
		for edge in [-cross,cross]:
			var foot:Vector2=point+edge
			var pier:=joint_height(joint,length)+5.
			Marks.disc(canvas,foot+Vector2(1,4),9.,Color("1026389c"),.38)
			canvas.draw_texture_rect_region(PALISADE,Rect2(foot-Vector2(6,pier-4),Vector2(12,pier)),Rect2(6,161,36,27),Color("c9bbbd"))
			canvas.draw_line(foot+Vector2(-7,4),foot+Vector2(-2,4),Color("a7e7dd"),1.)
	a.y-=joint_height(i-1,length)
	b.y-=joint_height(i,length)
	axis=b-a
	center=(a+b)*.5
	var beam:=Transform2D(Vector2(1,axis.y/axis.x),Vector2.DOWN,center)
	var rail:=Rect2(2+96*realm,28,84,14)
	for edge in [-cross,cross]:
		beam.origin=center+edge
		canvas.draw_set_transform_matrix(base*beam)
		canvas.draw_texture_rect_region(PALISADE,Rect2(-16.5,-2,33,8),rail,Color("b4a09b"))
	# Each plank has a bevel, a dark joint and two recessed nail heads.
	var boards:=5
	var grain:Color=[Color("ffe2bd"),Color("eec99a"),Color("ffb961")][realm]
	for j in boards:
		if i-1+float(j)/boards>=progress*length: break
		var start:=a+axis*(float(j)/boards)-cross
		var board:=Transform2D(axis/(boards*12.),cross/17.,start)
		canvas.draw_set_transform_matrix(base*board)
		canvas.draw_rect(Rect2(0,0,13,34),Color("482416"))
		canvas.draw_texture_rect_region(PALISADE,Rect2(1,0,10.5,34),Rect2(8+6*((i+j)%3),138,8,24),grain)
		canvas.draw_rect(Rect2(1,0,1.5,34),Color("ffdb89"))
		for y in [4,28]: canvas.draw_rect(Rect2(5,y,2.5,2),Color("402322"))
	for edge in [-cross,cross]:
		beam.origin=center+edge
		canvas.draw_set_transform_matrix(base*beam)
		if realm==1:
			canvas.draw_texture_rect_region(PALISADE,Rect2(-16,-10,32,11),Rect2(99,36,81,36))
		canvas.draw_texture_rect_region(PALISADE,Rect2(-16.5,-12,33,6),rail)
		canvas.draw_set_transform_matrix(base)
		for end in [a,b]:
			var landing:bool=(end==a and i==1) or (end==b and i==length)
			var foot:Vector2=end+edge+Vector2(0,6)
			var post:=6+realm if landing else (5 if realm==2 else 3)
			var size:=Vector2(12,35) if landing else Vector2(11,22)
			if landing and edge.y<0: bridge_flag(canvas,foot-Vector2(0,30),side.side_color)
			canvas.draw_texture_rect_region(PALISADE,Rect2(foot-Vector2(size.x*.5,size.y),size),timber_region(post))
	canvas.draw_set_transform(Vector2.ZERO)

static func bridge_flag(canvas:CanvasItem,base:Vector2,color:Color)->void:
	var peak:=base-Vector2(0,18)
	canvas.draw_line(base,peak,INK,3.)
	canvas.draw_line(base,peak,GOLD,1.)
	var fold:=peak+Vector2(10,2)
	var tip:=peak+Vector2(18,1)
	Marks.convex(canvas,PackedVector2Array([peak,fold,fold+Vector2(0,9),peak+Vector2(0,9)]),color)
	Marks.convex(canvas,PackedVector2Array([fold,tip,tip+Vector2(0,8),fold+Vector2(0,9)]),color.darkened(.3))
	canvas.draw_polyline(PackedVector2Array([peak,fold,tip]),GOLD,1.)
	Marks.disc(canvas,peak,2.,GOLD)

func wall_shadow(side:RefCounted,p:Vector2i,hostile:bool)->void:
	var at:=project(p)+Vector2(6,3)
	var shade:=Color(.08,.09,.12,.34)
	ellipse(at,11,shade)
	for dir in [Vector2i.RIGHT,Vector2i.DOWN]:
		var q:Vector2i=p+dir
		if hostile and not visible_at(q): continue
		if side.levels.has(q) and side.kind_at(q)=="Wall":
			draw_line(at,project(q)+Vector2(6,3),shade,10)
	if side.levels.has(p):
		for dir in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			if hostile and not visible_at(p+dir): continue
			if side.structures.get(p+dir) in ["Gate","Wall"]: return
		draw_line(at-Vector2(16,9),at+Vector2(16,9),shade,10)

const PALISADE=preload("res://art/ramparts.png")

static func timber_region(i:int)->Rect2:
	return Rect2(Vector2(i%3,i/3)*96+Vector2(2,2),Vector2([84,46,30][i/3],92))

func wall_piece(i:int,foot:Vector2,w:float,h:float,slope:float=0.,color:=Color.WHITE)->void:
	draw_set_transform_matrix(Transform2D(Vector2(1,slope),Vector2.DOWN,foot.round()))
	draw_texture_rect_region(PALISADE,Rect2(-w/2,-h,w,h),timber_region(i),color)
	draw_set_transform(Vector2.ZERO)

func pennant(foot:Vector2,flip:bool,cloth:Color,time:float)->void:
	var back:=1. if flip else -1.
	var peak:=foot+Vector2(9*back,-51)
	var tip:=peak+Vector2(25*back,7+sin(time*.19)*3)
	draw_line(foot+Vector2(5*back,-22),peak,INK,3.)
	draw_line(foot+Vector2(5*back,-22),peak,GOLD,1.)
	var fabric:=PackedVector2Array([peak,tip,peak+Vector2(13*back,7),tip+Vector2(0,5),peak+Vector2(0,10)])
	Marks.convex(self,PackedVector2Array([fabric[0],fabric[1],fabric[2],fabric[4]]),cloth)
	Marks.convex(self,PackedVector2Array([fabric[2],fabric[3],fabric[4]]),cloth.darkened(.2))
	draw_line(peak,tip,GOLD,1.)

func longbow(foot:Vector2,flip:bool,cloth:Color)->void:
	var facing:float=-1. if flip else 1.
	var grip:=foot+Vector2(facing*12,-19)
	var limb:=PackedVector2Array()
	for i in range(-4,5):
		limb.append(grip+Vector2(facing*(2.-.45*i*i),i*5.))
	draw_polyline(limb,INK,4.)
	draw_polyline(limb,Color("d6aa61"),2.)
	draw_line(limb[0],limb[8],Color("fff3c1"),1.)
	var sash:=foot+Vector2(-7*facing,-23)
	Marks.convex(self,PackedVector2Array([sash,sash+Vector2(8*facing,3),sash+Vector2(-4*facing,20)]),cloth)

func iron_shield(center:Vector2,cloth:Color)->void:
	# Stepped iron rim, inset livery and a brass central boss.
	draw_rect(Rect2(center-Vector2(8,13),Vector2(16,25)),Color("231f24"))
	draw_rect(Rect2(center-Vector2(7,12),Vector2(14,23)),Color("87909c"))
	draw_rect(Rect2(center-Vector2(6,11),Vector2(12,2)),Color("e8e2d3"))
	draw_rect(Rect2(center-Vector2(5,9),Vector2(10,18)),cloth.darkened(.25))
	draw_rect(Rect2(center-Vector2(5,9),Vector2(7,18)),cloth)
	draw_rect(Rect2(center-Vector2(1,9),Vector2(2,18)),Color("34424e"))
	draw_rect(Rect2(center-Vector2(6,1),Vector2(12,2)),Color("455365"))
	draw_rect(Rect2(center-Vector2(2,2),Vector2(4,4)),GOLD)

# Masonry follows the same half-cell joins as the timber posts. Faces
# advance along the projected map axes, with vertical mortar joints.
func ashlar(a:Vector2,b:Vector2,high:float,shade:float)->void:
	var rise:=Vector2.UP*high
	var top:=Vector2(signf((b.x-a.x)*(b.y-a.y))*5.,-2.8125)
	var face:=Color("948575").darkened(shade)
	for edge:Vector2 in [a,b]:
		Marks.convex(self,PackedVector2Array([edge,edge+top,edge+top+rise,edge+rise]),face.darkened(.34))
		draw_line(edge,edge+rise,INK,1.)
	Marks.convex(self,PackedVector2Array([a,b,b+rise,a+rise]),face.darkened(.42))
	for course in 5:
		var left:=0.
		while left<1.:
			var right:=minf(1.,left+(.25 if not left and course%2 else .5))
			var start:=a.lerp(b,left)+rise*(course*.2)
			var end:=a.lerp(b,right)+rise*(course*.2)
			var up:=rise*.17
			var gap:=(b-a).normalized()*.75
			var block:=face.lightened(.055*posmod(course+roundi(left*4),3))
			Marks.convex(self,PackedVector2Array([start+gap,end,end+up,start+gap+up]),block)
			draw_line(start+gap+up,end+up,block.lightened(.26),.65)
			left=right
	Marks.convex(self,PackedVector2Array([a+rise,b+rise,b+rise+top,a+rise+top]),Color("dfd2ae"))
	draw_line(a+rise,b+rise,Color("f7e8bd"),1.)

func masonry(side:RefCounted,p:Vector2i,hostile:bool)->void:
	var center:=project(p)+Vector2(0,3)
	var links:=0
	for dir:Vector2i in Sim.Formation.AXES:
		var q:=p+dir
		if hostile and not visible_at(q): continue
		if side.structures.get(q) not in ["Wall","Gate"] or not side.levels.has(q): continue
		links+=1
		var delta:=project(dir)
		var gate:bool=side.kind_at(q)=="Gate"
		if not gate and side.levels[q]>=3 and dir.x+dir.y>0: continue
		var reach:=.43 if gate else .85
		ashlar(center,center+delta*reach,31.,.18 if delta.x*delta.y<0 else .02)
	if not links:
		var d:=Vector2(15,8.44)
		ashlar(center-d,center+d,31.,.04)
	var foot:=center+Vector2(0,4)
	var left:=foot+Vector2(-9,-5)
	var right:=foot+Vector2(9,-5)
	ashlar(foot,left,39.,.02)
	ashlar(foot,right,39.,.24)
	var cap:=foot+Vector2(0,-44)
	var rim:=PackedVector2Array([cap+Vector2(-10,0),cap+Vector2(0,-6),cap+Vector2(10,0),cap+Vector2(0,6)])
	for i in [0,2]:
		var drop:=Vector2(0,3)
		Marks.convex(self,PackedVector2Array([rim[i],rim[3],rim[3]+drop,rim[i]+drop]),Color("ad9677") if not i else Color("665548"))
		draw_line(rim[i]+drop,rim[3]+drop,INK,1.)
	Marks.convex(self,rim,Color("d0bf9c"))
	draw_line(rim[0],rim[3],Color("fff1c3"),1.3)
	draw_line(rim[1],rim[3],Color("b59b79"),1.)
	var badge:=foot+Vector2(0,-27)
	for layer in 3:
		var w:=6.-layer
		var dye:Color=[INK,GOLD,side.side_color.darkened(.35)][layer]
		Marks.convex(self,PackedVector2Array([badge+Vector2(-w,-w),badge+Vector2(w,-w),badge+Vector2(w,w*.6),badge+Vector2(-w,w*.6)]),dye)
		Marks.convex(self,PackedVector2Array([badge+Vector2(-w,w*.6),badge+Vector2(w,w*.6),badge+Vector2(0,w*1.6)]),dye)
	draw_line(badge+Vector2.UP*2,badge+Vector2.DOWN*4,GOLD,1.6)
	draw_line(badge+Vector2.LEFT*2,badge+Vector2.RIGHT*2,GOLD,1.5)

func palisade(side:RefCounted,p:Vector2i,hostile:bool)->void:
	if side.levels.get(p,1)>=3:
		masonry(side,p,hostile)
		return
	var center:=project(p)+Vector2(0,4)
	var links:=0
	var front:=Vector2i.ZERO
	var style:int=side.faction
	for dir in [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.UP,Vector2i.LEFT]:
		var next:Vector2i=p+dir
		if hostile and not visible_at(next): continue
		if side.structures.get(next) not in ["Wall","Gate"] or not side.levels.has(next): continue
		links+=1
		front+=dir
		var gate:bool=side.kind_at(next)=="Gate"
		if not gate and side.levels[next]>=3: continue
		if not gate and dir.x+dir.y>0: continue # draw each link at its nearer end
		var delta:=project(dir)
		# End the rail at the far post edge, keeping its shield visible.
		var reach:=.41 if gate else .84
		wall_piece(style,center+delta*reach*.5,32*reach+1.,36.,delta.y/delta.x)
	if links==0:
		wall_piece(style,center,33,36,.5625)
	if links<2 or front!=Vector2i.ZERO or posmod(p.x+p.y,4)==0:
		wall_piece(6+style,center+Vector2.DOWN*2,15,47)
	elif posmod(p.x+p.y,4)==2:
		wall_piece(5,center+Vector2.DOWN*2,19,43)
	else: wall_piece(3,center,15,39)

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
	var span:=17 if gate else 12
	if not gate:
		for level in [6,28]:
			var middle:=at-Vector2(0,level)
			draw_line(middle-axis*15,middle+axis*15,Color("402319"),6)
			draw_line(middle-axis*15,middle+axis*15,WOOD[realm],4)
			draw_line(middle-axis*15-Vector2.UP,middle+axis*15-Vector2.UP,BARK[realm],1.5)
		var a:=at-axis*11-Vector2(0,5)
		var b:=at+axis*11-Vector2(0,30)
		draw_line(a,b,Color("482518"),6)
		draw_line(a,b,BARK[realm],3)
	for n in [-1,1]:
		var foot:Vector2=at+axis*n*span
		if not gate:
			wall_piece(3,foot+Vector2(0,4),12,38)
			continue
		var timber:=Vector2(0,40)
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

# Render from value snapshots only. No unit, order target or pick rectangle survives.
func loss_visible(loss:Array,time:float)->bool:
	var age:float=time-loss[0]
	return age>=0. and age<16. and not overview and visible_at(Vector2i(loss[1].round()))

func fallen(side:Sim,loss:Array,time:float,view:Rect2)->void:
	if not loss_visible(loss,time): return
	var age:float=time-loss[0]
	var at:=project(loss[1])
	if not view.has_point(at): return
	var role:String=loss[2]
	var flip:bool=loss[3]
	var i:int=Sim.ROLES[role].art
	var art:=frame_id(i,side.faction)
	var size:=region(art).size
	var h:=47. if role in ["Rider","Windrider"] else (31. if role=="Ram" else (height(i) if i==8 else 37.))
	var fall:=smoothstep(0.,9.,age)
	var alpha:=1.-smoothstep(7.,16.,age)
	var hit:=1. if flip else -1.
	var angle:=.22 if role=="Ram" else 1.32
	var foot:=at+Vector2(hit*3.,4.)*fall
	ellipse(foot,10.+5.*fall,Color(INK,.42*alpha))
	draw_set_transform(foot,hit*angle*fall,Vector2(1.,1.-.34*fall))
	sprite(art,Vector2.ZERO,h*size.x/size.y,h,Color(1.,.75,.65,alpha),flip,side)
	draw_set_transform(Vector2.ZERO)

func collapse(side:Sim,at:Vector2,wreck:Dictionary,age:float)->void:
	if age<0. or age>=48. or wreck.kind=="Rubble": return
	var narrow:bool=wreck.kind in ["Wall","Gate"]
	if age<12.:
		var i:int
		if wreck.get("site",false): i=Sim.BUILDINGS[wreck.kind].get("site",11)
		elif Sim.STAGES.has(wreck.kind): i=Sim.STAGES[wreck.kind][wreck.level-1]
		else: i=Sim.BUILDINGS[wreck.kind].sprite
		var t:=smoothstep(0.,12.,age)
		var w:float=39. if i==11 else WIDTHS[i]
		var h:=47. if i==11 else height(i,side.faction)
		var lift:=7. if narrow else (26. if wreck.kind=="Farm" else 18.)
		var tint:=Color.WHITE.lerp(Color(.53,.29,.19),t)
		tint.a=1.-smoothstep(4.,11.,age)
		draw_set_transform(at+Vector2(0,lift),(.19 if wreck.flip else -.19)*t)
		sprite(frame_id(i,side.faction),Vector2.ZERO,w,h*(1.-.83*t),tint,wreck.flip if narrow else false)
		draw_set_transform(Vector2.ZERO)
	var edge:=10. if narrow else 24.
	for sign_x in [-1.,1.]:
		var base:=at+Vector2(sign_x*edge,-4.)
		var heat:=1.-smoothstep(6.,32.,age)
		if heat>0.:
			var tip:=base+Vector2(sin(age+sign_x)*3.,-(12.+3.*sin(age*1.7))*heat)
			Marks.convex(self,PackedVector2Array([base-Vector2(5,0),tip,base+Vector2(5,0)]),Color("ff6726",heat))
			draw_line(base,base.lerp(tip,.56),Color(GOLD,heat),3.)
		for j in 4:
			var t:float=(age-j*4.)/36.
			if t<0. or t>=1.: continue
			var center:=base+Vector2(sign_x*t*9.+sin(j+age*.17)*3.,-31.*t)
			Marks.disc(self,center,3.+6.*t,Color(.74,.65,.54,.48*(1.-t)))
