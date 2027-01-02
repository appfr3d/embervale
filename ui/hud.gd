extends Control
const Mission=preload("res://ui/mission.gd")
const Lesson=preload("res://ui/lesson.gd")
const Mixer=preload("res://ui/mixer.gd")
const World=preload("res://ui/world.gd")
const Marks=World.Marks
const Sim=World.Sim
const V=World.V
const GOLD=World.GOLD
const TEXT:=Color("fff5d8")
const MUTED:=Color("e6d1ac")
const EDGE:=Color("b59355")
const NAVY:=Color("272527")
const BUTTON:=Color("523422")
var game:World
const Campaign=preload("res://ui/campaign.gd")
var campaign:Campaign

func in_campaign()->bool:
	return campaign!=null and campaign.active!=null and campaign.active==game.sim

func read_mission()->void:
	if game.sim.guided: game.sim.lesson_seen=Lesson.completed(game.sim)
	else: campaign.mark_read()

var zones:Dictionary={}
var choices:Array=[]
var choice_page:=0
var group_mode:=""
var recruit_page:=0
var chart:Rect2
var font:=ThemeDB.fallback_font
var toast:=""
var timeout:=0.
var menu:=false
var can_continue:=false
var setup:=false:
	set(value):
		setup=value
		if value: can_continue=career.Store.resumable("auto",career.data.matches)
var home_page:=""
const CATEGORIES={
	"Settlement":["Cottage","Farm","Sawmill","Stone Quarry","Gold Mine"],
	"Military":["Barracks","Range","Stable","Forge"],
	"Structures":["Wall","Gate","Bridge","Watchtower"]
}
var category:="Settlement"
var palette:=false
var demolition:=""
var lock_notice:=""
var difficulty:=1
var faction:=0
var opponent:=1
var foes:=1
var map_choice:=0
var size_choice:=0
var atlas_open:=false
var crown_open:=false
var thumbnails:={}

var ceremony:=0.
var timeline_page:=-1
var inspect_result:=false
const HEADING=preload("res://art/display.ttf")
const STONE:=Color("211a1b")
const OAK:=Color("503324")
var speed:=1
var paused:=false
var mixing:=false
var styles:Dictionary={}
var box:=Rect2()
var select_radius:=0.
var select_center:=Vector2.ZERO
var select_marks:=PackedVector2Array()
var box_mode:=false
var hover:=""
var goal_open:=false
var mission_open:=false

func say(s:String)->void:
	toast=s
	timeout=2.1

func frame(r:Rect2,c:=NAVY,border:=EDGE,radius:=8)->void:
	r=Rect2(r.position.round(),r.size.round())
	draw_rect(r.grow(2),Color("181319"))
	draw_rect(r.grow(1),Color("85532a"))
	draw_rect(r,Color("e4ae59"))
	draw_rect(r.grow(-2),Color("452b1b"))
	draw_rect(r.grow(-4),c)
	draw_rect(Rect2(r.position+Vector2(4,4),Vector2(r.size.x-8,3)),c.lightened(.15))
	draw_rect(Rect2(r.position+Vector2(4,r.size.y-8),Vector2(r.size.x-8,4)),c.darkened(.38))
	for v in [r.position,r.end,Vector2(r.end.x,r.position.y),Vector2(r.position.x,r.end.y)]:
		var corner:Vector2=v+(r.get_center()-v).sign()*4.
		draw_rect(Rect2(corner-Vector2(3,3),Vector2(6,6)),Color("6a411e"))
		draw_rect(Rect2(corner-Vector2(2,2),Vector2(4,4)),border)
		draw_rect(Rect2(corner-Vector2(2,2),Vector2(2,2)),TEXT)

func label(t:String,x:float,y:float,w:float,sz:=16,c:=TEXT,align:=HORIZONTAL_ALIGNMENT_CENTER)->void:
	var face:Font=HEADING if sz>=16 or c==GOLD and sz==15 else font
	while sz>10 and face.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>w: sz-=1
	draw_string(face,Vector2(x,y+sz*.35).round(),t,align,w,sz,c)

func wall_icon(center:Vector2,side:float,tint:Color)->void:
	var realm:=game.sim.faction
	draw_texture_rect_region(World.PALISADE,Rect2(center-Vector2(side*.45,side*.36),Vector2(side*.88,side*.8)),World.timber_region(realm))
	draw_texture_rect_region(World.PALISADE,Rect2(center-Vector2(side*.14,side*.53),Vector2(side*.3,side)),World.timber_region(6+realm))

func icon(i:int,x:float,y:float,s:float,realm:=-1)->void:
	if i==11:
		wall_icon(Vector2(x+s/2,y+s/2),s*.8,game.sim.side_color)
		return
	var key:=World.frame_id(i,game.sim.faction if realm<0 else realm) if i<1000 else i
	var region:=Rect2(World.region(key))
	var dims:=region.size*s/maxf(region.size.x,region.size.y)
	var box:=Rect2(Vector2(x,y)+(Vector2.ONE*s-dims)*.5,dims)
	draw_texture_rect_region(World.REALMS if key>=1000 else World.SHEET,box,region)
	if realm<0 and game.sim.heraldry and World.Dye.pose(i)>=0:
		draw_texture_rect_region(World.CLOTH,box,World.Dye.cell(World.Dye.pose(i),game.sim.faction,Vector2i(region.size)),game.sim.side_color)

func costs(values:Array,at:Vector2,width:float,height_px:float=20.)->void:
	var count:=0
	for n in values:
		if n>0: count+=1
	if count==0: return
	# Reserve the actual digit widths before sizing icons. A three-digit
	# Hall price needs more room than the two other costs beside it.
	var size_px:=14
	var text_width:=0.
	while size_px>=10:
		text_width=0.
		for n in values:
			if n>0: text_width+=ceilf(font.get_string_size(str(n),HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x)+2
		if size_px==10 or text_width+count*14<=width: break
		size_px-=1
	var side:=minf(height_px,floorf((width-text_width)/count))
	var x:=at.x-(text_width+count*side)*.5
	for i in values.size():
		if values[i]<=0: continue
		var number:=str(values[i])
		var span:=ceilf(font.get_string_size(number,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x)+2
		icon(12+i,x,at.y-side*.5-1,side)
		label(number,x+side,at.y,span,size_px,Color("ff997b") if game.sim.bank[i]<values[i] else GOLD)
		x+=side+span

func building_price(kind:String,count:int=1)->Array:
	var def:Dictionary=Sim.BUILDINGS[kind]
	return [def.timber*count,def.get("stone",0)*count]

func button(key:String,r:Rect2,title:String,sub:="",highlight:=false)->void:
	zones[key]=r
	var c:=Color("285540") if highlight else BUTTON
	if key in ["demolish","confirm_demolition"]: c=Color("762f26")
	frame(r,c.lightened(.14) if key==hover else c,EDGE if highlight else Color("c69048"),6)
	label(title,r.position.x+4,r.get_center().y-(8 if sub else 0),r.size.x-8,16,TEXT)
	if sub: label(sub,r.position.x+3,r.get_center().y+10,r.size.x-6,14,GOLD)

func warning_ring(at:Vector2)->void:
	Marks.disc(self,at,10,Color("ff4839"),1.,3.)
	Marks.disc(self,at,12,GOLD,1.,1.)

var study_tier:=1

func study_panel(s:Sim)->void:
	zones.clear()
	draw_rect(Rect2(Vector2.ZERO,size),Color(.02,.05,.09,.55))
	var w:=minf(510.,size.x-16.)
	var at:=((size-Vector2(w,306.))*.5).round()
	frame(Rect2(at,Vector2(w,306.)))
	label("Hall %d • Research"%s.levels[s.home],at.x+8,at.y+20,w-104,18,GOLD)
	label("Choose one per level • Permanent",at.x+8,at.y+41,w-104,14)
	button("close_groups",Rect2(at.x+w-88,8+at.y,80,44),"Close")
	var span:=(w-16)/4.
	for tier in range(1,5):
		var state:="Locked" if tier>s.levels[s.home] else "Open"
		for option in Sim.Research.choices(tier,s.faction):
			if option in s.studies.done: state="Learned"
			if option==s.studies.active: state="Studying"
		button("tier:%d"%tier,Rect2(at.x+10+(tier-1)*span,at.y+57,span-4,47),"Hall %d"%tier,state,tier==study_tier)
	var y:=at.y+113
	for i in Sim.Research.choices(study_tier,s.faction):
		var row:Dictionary=Sim.Research.OPTIONS[i]
		var why:=Sim.Research.reason(s,i)
		var effect:String=row.effect
		if i==Sim.Research.PACKS and s.faction==1: effect="Carry 12 • Thornbows at Hall 2"
		if i==Sim.Research.HINGES and s.faction==0: effect="Gates take −2 • Unlock Wardens"
		var ink:=MUTED if why=="Excluded" else GOLD
		label("%s • %ds"%[row.name,row.seconds],at.x+8,y+13,w-112,16,ink)
		label(effect,at.x+8,y+37,w-112,14,MUTED if why=="Excluded" else TEXT)
		var r:=Rect2(at.x+w-104,y,94,52)
		button("study:"+str(i),r,why if why else "Study"," ",why=="" or why=="Learned")
		costs(row.cost,r.get_center()+Vector2(0,11),86.,16.)
		y+=62

func recruit_panel(s:Sim,p:Vector2i)->void:
	zones.clear()
	draw_rect(Rect2(Vector2.ZERO,size),Color(.02,.05,.09,.55))
	var w:=minf(430.,size.x-16.)
	var at:=((size-Vector2(w,296.))*.5).round()
	frame(Rect2(at,Vector2(w,296.)))
	button("close_groups",Rect2(at+Vector2(w-88,8),Vector2(80,44)),"Close")
	if not s.queues.has(p):
		label("Queue empty",at.x+10,at.y+34,w-110)
		return
	var q:Dictionary=s.queues[p]
	var pages:=ceili(q.roles.size()/3.)
	recruit_page=mini(recruit_page,pages-1)
	label("%s • %ds to clear"%[s.kind_at(p),ceili(s.queue_ticks(p)/20.)],at.x+10,at.y+33,w-106,18,GOLD)
	label("%d beds reserved here • Full refund shown"%q.roles.size(),at.x+8,at.y+69,w-16,14)
	for i in 3:
		var index:=3*recruit_page+i
		if index>=q.roles.size(): break
		var role:String=q.roles[index]
		var y:=at.y+79+i*54
		var state:="%d%%"%int(100*s.training_fraction(p)) if index==0 else "Waiting"
		label(role,at.x+8,y+17,w-205,16,GOLD)
		label(state,at.x+8,y+37,w-205,14)
		costs(Sim.ROLES[role].cost,Vector2(at.x+w-146,y+23),96.)
		button("refund:"+str(q.tickets[index]),Rect2(at.x+w-90,y,82,46),"Cancel")
	if pages>1:
		button("more_recruits",Rect2(at.x+10,at.y+242,w-20,44),"More • %d/%d"%[recruit_page+1,pages])

func group_panel(s:Sim)->void:
	zones.clear()
	draw_rect(Rect2(Vector2.ZERO,size),Color(.02,.05,.09,.55))
	var w:=minf(420.,size.x-16.)
	var at:=((size-Vector2(w,298.))*.5).round()
	frame(Rect2(at,Vector2(w,298.)))
	button("orders",Rect2(at+Vector2(10,10),Vector2(w-212,40)),"Orders")
	button("form",Rect2(at+Vector2(w-196,10),Vector2(96,40)),"Formation")
	button("close_groups",Rect2(at+Vector2(w-94,10),Vector2(84,40)),"Close")
	if group_mode=="Orders":
		var hints:=["Tap two endpoints","Protect a place","Follow a friendly unit","Disengage and fall back"]
		for i in Sim.Tactic.MODES.size():
			var mode:String=Sim.Tactic.MODES[i]
			button("tactic:"+mode,Rect2(at+Vector2(10,59+i*58),Vector2(w-20,51)),mode,hints[i])
		return
	var actions:=["Recall","Center","Assign","Clear"]
	var step:=(w-14.)/4.
	for i in actions.size():
		var action:String=actions[i]
		button("mode:"+action,Rect2(at+Vector2(10+i*step,59),Vector2(step-6,44)),action,"",group_mode==action)
	step=(w-14.)/3.
	for i in 9:
		var n:=i+1
		var ids:Array=s.groups.get(n,[])
		var detail:="Empty"
		if ids.size():
			var role:String=s.units[ids[0]].role
			if ids.any(func(id:int)->bool:return s.units[id].role!=role): role="Mixed"
			detail="%d • %s"%[ids.size(),role]
		var row:=Rect2(at+Vector2(10+(i%3)*step,112+(i/3)*59),Vector2(step-6,52))
		button("group:"+str(n),row,"Group %d"%n,detail,not ids.is_empty())

func target_panel()->void:
	zones.clear()
	draw_rect(Rect2(Vector2.ZERO,size),Color(.02,.05,.09,.5))
	var count:=mini(4,choices.size()-choice_page)
	var w:=minf(314.,size.x-20.)
	var h:=60.+count*49.
	var at:=((size-Vector2(w,h))*.5).round()
	frame(Rect2(at,Vector2(w,h)))
	label("Choose target",at.x+10,at.y+27,w-(175 if choices.size()>4 else 110),18,GOLD)
	button("dismiss_pick",Rect2(at+Vector2(w-92,8),Vector2(83,38)),"Cancel")
	for i in count:
		var n:=choice_page+i
		var item:Array=choices[n]
		var row:=Rect2(at+Vector2(10,49+i*49),Vector2(w-20,44))
		var p:Vector2i=item[1]
		button("pick:"+str(n),row,item[0],"Cell %d, %d"%[p.x,p.y],i==0)
	if choices.size()>4:
		button("more_picks",Rect2(at+Vector2(w-158,8),Vector2(62,38)),"Next")

var showing_match:=false
var scale_index:=1
const SCALES:=[.90,1.,1.15]

func to_panel(p:Vector2)->Vector2:
	return (p-position)/scale

func layout()->void:
	showing_match=not setup and not game.editing
	var bounds:=get_viewport_rect()
	if not game.editing:
		if OS.has_feature("web"):
			var edges:Variant=JSON.parse_string(JavaScriptBridge.eval("""(()=>{
				const el=document.createElement('div');
				el.style.cssText='position:fixed;padding:env(safe-area-inset-top) env(safe-area-inset-right) env(safe-area-inset-bottom) env(safe-area-inset-left)';
				document.body.append(el);
				const css=getComputedStyle(el);
				const inset=[css.paddingLeft,css.paddingTop,css.paddingRight,css.paddingBottom].map(parseFloat);
				el.remove();
				return JSON.stringify(inset);
			})()"""))
			if edges is Array: bounds=bounds.grow_individual(-edges[0],-edges[1],-edges[2],-edges[3])
		elif OS.has_feature("mobile"):
			bounds=bounds.intersection(Rect2(DisplayServer.get_display_safe_area()))
	var requested:float=1. if setup or game.editing else SCALES[scale_index]
	var floor_size:=Vector2(344,530) if bounds.size.y>bounds.size.x else Vector2(640,332)
	if not bounds.has_area(): return
	var fit:=minf(bounds.size.x/floor_size.x,bounds.size.y/floor_size.y)
	var factor:=1. if game.editing else minf(requested,fit)
	position=bounds.position
	scale=Vector2.ONE*factor
	size=bounds.size/factor
	queue_redraw()

func action(p:Vector2)->String:
	p=to_panel(p)
	for key in zones:
		if zones[key].has_point(p): return "menu" if key=="menu_online" else key
	if mission_open: return "mission_close"
	if group_mode: return "close_groups"
	if choices: return "dismiss_pick"
	return "block" if (game.editing and game.get("editor").panel) or menu or setup or palette or demolition or (game.sim.result!="" and not inspect_result) else ""

func map_mark(at:Vector2,team:Sim,color:Color)->void:
	if team.heraldry: Marks.badge(self,at,team.seat,2.8,team.side_color)
	else: Marks.disc(self,at,2,color)

func title_screen()->void:
	var portrait:=size.y>size.x
	var w:=minf(size.x-24,352.)
	var x:=roundf(size.x*(.5 if portrait else .70)-w*.5)
	var y:=roundf(clampf(size.y*(.66 if portrait else .5)-157,8,size.y-322))
	# Keep the entire edit row above a mobile keyboard, even when the
	# browser leaves the canvas at its original height. Avoid moving on tap.
	if home_page=="career" and not rewards:
		y=minf(y,maxf(8.,roundf(size.y*.2)-88.))
	draw_rect(Rect2(Vector2.ZERO,size),Color(.02,.035,.06,.18))
	frame(Rect2(x,y,w,314),Color("211d1c"))
	frame(Rect2(x+6,y+6,w-12,302),Color("302620"))
	if mixing:
		mix_panel(x,y,w)
		return
	var cell:=(w-44.)*.5
	var left:=x+18
	var right:=left+cell+8
	if home_page=="campaigns":
		campaign_panel(left,y,w-36)
	elif home_page=="settings":
		if OS.has_feature("web"):
			label("Settings",left,y+36,cell,23,GOLD)
			button("credits",Rect2(right,y+15,cell,43),"Credits & data")
		else:
			label("Settings",x,y+36,w,25,GOLD)
		button("hud_scale",Rect2(left,y+65,cell,50),"Interface",["Compact","Standard","Large"][scale_index])
		button("effects",Rect2(right,y+65,cell,50),"Effects","Reduced" if game.simple_effects else "Full")
		button("sound",Rect2(left,y+123,cell,48),"Audio")
		button("battery",Rect2(right,y+123,cell,48),"Battery saver","On" if game.battery_saver else "Off",game.battery_saver)
		button("slot",Rect2(left,y+179,cell,48),"Save slot %d"%game.get("slot"))
		button("load",Rect2(right,y+179,cell,48),"Load game")
		button("home_page",Rect2(left,y+246,cell,48),"Back")
		button("career",Rect2(right,y+246,cell,48),"Local history","Name & crest",true)
	elif home_page=="career":
		history_panel(left,y,cell)
	elif home_page=="learn":
		label("Learn to Play",x,y+35,w,24,GOLD)
		label("Reclaim the Ford",x+14,y+85,w-28,20,GOLD)
		label("Your people have settled by the ford.",x+14,y+118,w-28,16)
		label("Raise an army to destroy the rival outpost.",x+14,y+141,w-28,16)
		label("Tap Mission to pause and check your goals.",x+14,y+189,w-28,15)
		label("Complete objectives to reveal the next steps.",x+14,y+211,w-28,15,MUTED)
		button("home_page",Rect2(left,y+243,cell,50),"Back")
		button("practice",Rect2(right,y+243,cell,50),"Begin lesson","",true)
	else:
		if can_continue:
			icon(79,left,y+18,42,faction)
			label("EMBERVALE",left+44,y+39,w-206,21,GOLD)
			button("auto",Rect2(x+w-142,y+16,124,48),"Continue","Autosave",true)
		else:
			icon(79,x+w*.5-114,y+15,48,faction)
			label("EMBERVALE",x+w*.5-64,y+39,180,25,GOLD)
		button("learn",Rect2(left,y+78,w-36,48),"Learn to Play","Reclaim the Ford",true)
		button("peace",Rect2(left,y+134,cell,46),"Settlement","Free play")
		button("skirmish",Rect2(right,y+134,cell,46),"Skirmish")
		button("online",Rect2(left,y+188,cell,46),"Multiplayer")
		button("campaigns",Rect2(right,y+188,cell,46),"Campaign","The Exiles")
		button("editor",Rect2(left,y+242,cell,46),"Map Editor")
		button("settings",Rect2(right,y+242,cell,46),"Settings","Local history")
	if timeout>0:
		frame(Rect2(x+12,y+10,w-24,48))
		label(toast,x+16,y+34,w-32,15,GOLD)

const Drill=preload("res://ui/first_siege.gd")

func draw_drill(drill:Drill)->void:
	var card:Array=drill.CARDS[drill.stage]
	var width:=minf(size.x-16,444.)
	var left:=(size.x-width)/2
	frame(Rect2(left,7,width,61),Color("142033"))
	label(card[0],left+6,26,width-12,18,GOLD)
	label(card[1],left+6,48,width-12,15)
	for i in drill.CARDS.size():
		var segment:float=(width-20)/drill.CARDS.size()
		draw_rect(Rect2(left+10+i*segment,61,segment-3,3),GOLD if i<=drill.stage else EDGE.darkened(.55))
	var row:=size.y-55
	button("again",Rect2(left,row,58,48),"Exit")
	button("siege_lesson",Rect2(left+64,row,76,48),"Restart")
	var prompt:=Rect2(left+146,row,width-146,48)
	if drill.stage==drill.DONE:
		button("practice_finish",prompt,"Finish","",true)
		return
	draw_rect(prompt,Color("142033ed"))
	draw_rect(Rect2(prompt.position,Vector2(3,48)),GOLD)
	var waiting:bool=drill.interactive() and not drill.running and game.get("drill_ready")
	var instruction:String="Watch the action"
	if drill.stage==drill.TRAIN and drill.picked:
		if not drill.running:
			button("practice_target",prompt,"Train Guard","35 food • 5 gold",true)
			return
		if drill.guard:
			instruction="Guard ready • Defend here"
			var at:=to_panel(game.to_global(game.project(drill.s.units[drill.guard].pos)-Vector2(0,18)))
			draw_circle(at,26,GOLD,false,3,true)
		else:
			var fraction:float=drill.s.training_fraction(drill.barracks)
			draw_rect(Rect2(prompt.position,Vector2(prompt.size.x*fraction,48)),Color("28574c"))
			instruction="Training Guard • %d%%"%int(fraction*100)
	elif waiting:
		instruction=card[3 if drill.picked else 2]
		var source:=to_panel(game.to_global(game.project(drill.origin)-Vector2(0,drill.source_lift)))
		var target:=to_panel(game.to_global(game.project(drill.destination)-Vector2(0,drill.lift)))
		var at:=target if drill.picked else source
		var ink:=Color("101a2b")
		var accent:=Color("62ffdf") if drill.picked else Color("ffdb61")
		var pulse:=sin(Time.get_ticks_msec()*.005)
		if drill.picked:
			var dir:=source.direction_to(target)
			draw_dashed_line(source+dir*18,target-dir*30,ink,5,8)
			draw_dashed_line(source+dir*18,target-dir*30,accent,2,8)
		draw_circle(at,26,ink,false,6,true)
		draw_circle(at,26,accent,false,3,true)
		draw_circle(at,32+pulse*3,Color(accent,.48),false,2,true)
		var tip:=at-Vector2(0,32+pulse*3)
		if tip.y>86:
			var arrow:=PackedVector2Array([tip+Vector2(-10,-10),tip,tip+Vector2(10,-10)])
			draw_polyline(arrow,ink,9,true)
			draw_polyline(arrow,accent,5,true)
		zones["practice_target" if drill.picked else "practice_select"]=Rect2(at-Vector2(30,30),Vector2(60,60))
	elif drill.stage==drill.DUSK:
		instruction="Dusk falls…"
	elif drill.stage==drill.RAID:
		instruction="Raid at the Hall"
	elif drill.stage==drill.DROP:
		instruction="Bearer under attack"
	elif drill.running:
		match drill.stage:
			Drill.EXPOSE: instruction="Under Bastion fire"
			Drill.SCOUT: instruction="Scouting…"
			Drill.STAFF: instruction="Staffing the tower…"
			Drill.ATTACK: instruction="Escort home" if drill.s.crown.unit else "Besieging…"
			Drill.RECOVER: instruction="Returning home…"
			Drill.DEFEND: instruction="Attacking the raider" if drill.s.crown.raid else "At the door • Theft stopped"
	else:
		instruction="Find your troops…"
	if drill.stage==Drill.DEFEND:
		var raid:float=drill.s.crown.raid/float(Sim.Crown.THEFT)
		draw_rect(Rect2(left+8,70,(width-16)*raid,5),Color("ff6944"))
	label(instruction,prompt.position.x+7,prompt.get_center().y,prompt.size.x-14,16,TEXT)

func _draw()->void:
	zones.clear()
	if game.editing:
		game.get("editor").draw_panel()
		return
	if setup:
		if home_page: title_screen()
		else: dialog(game.sim)
		return
	if mission_open:
		if game.sim.guided and game.sim.won and game.sim.scenario: lesson_result()
		else: mission_sheet()
		return
	if game.get("drill"):
		draw_drill(game.get("drill"))
		return
	if box.has_area():
		draw_rect(box,Color(GOLD,.13))
		draw_rect(box,GOLD,false,2)
	if select_radius>0.:
		draw_circle(select_center,select_radius,Color(GOLD,.13))
		draw_arc(select_center,select_radius,0.,TAU,96,GOLD,2.,true)
	if select_radius>0. or box.has_area():
		for at in select_marks:
			draw_circle(at,13.,Color("272527"),false,4.,true)
			draw_circle(at,13.,GOLD,false,2.,true)
		var anchor:=select_center-Vector2(0,select_radius) if select_radius>0. else Vector2(box.get_center().x,box.position.y)
		var badge:=Rect2(clampf(anchor.x-53,5,size.x-111),clampf(anchor.y-36,58,size.y-115),106,30)
		frame(badge)
		label("%d selected"%select_marks.size(),badge.position.x+3,badge.get_center().y,100,14,GOLD)
	var s:=game.sim
	var w:=size.x
	var h:=size.y
	var tight:=w<780 or h<490
	var watching:bool=game.get("demo")!=null
	if s.result!="":
		if in_campaign():
			campaign_result(s)
			return
		if not inspect_result:
			dialog(s)
			return
		var bar_width:=minf(w-12,366.)
		var left_edge:=(w-bar_width)/2
		button("goal",Rect2(left_edge,6,bar_width*.38-3,44),s.result+"  •  Stats","",true)
		button("fit",Rect2(left_edge+bar_width*.38,6,bar_width*.27-3,44),"Fit map")
		button("again",Rect2(left_edge+bar_width*.65,6,bar_width*.35,44),"Editor" if game.get("testing") else "New match")
		var side:=minf(125.,h*.21)
		chart=Rect2(8,h-side-8,side,side)
		frame(chart)
		draw_texture_rect(game.minimap,chart.grow(-4),false)
		zones["map"]=chart
		for team in s.sides():
			if team==null: continue
			var unit:float=(side-8)/s.map.extent
			var origin:=chart.position+Vector2.ONE*(4+unit*.5)
			for p in team.health:
				if team.health[p]>0: Marks.disc(self,origin+Vector2(p)*unit,3.,team.side_color)
			for u in team.units.values(): Marks.disc(self,origin+u.pos*unit,2.,team.side_color)
		return
	var portrait:=w<595
	var pad:=7. if tight else 14.
	var top:=46. if tight else 56.
	var span:=minf(w-2*pad-(0 if portrait else 226),565)
	var x:float=(w-span)/2 if not portrait else pad
	frame(Rect2(x,pad,span,top))
	var assigned:=s.resource_workers()
	for i in 5:
		var width:=span/5
		var a:float=x+i*width
		var art:=minf(width*.4,top-13)
		if i: draw_line(Vector2(a,pad+10),Vector2(a,pad+top-10),Color("53606a"))
		icon(12+i if i<4 else 1,a+width*.07,pad+(top-art)/2-3,art)
		var amount:=str(s.bank[i]) if i<4 else "%d/%d"%[s.units.size(),s.cap]
		if i<3:
			zones["workers:"+str(i)]=Rect2(a,pad,width,top)
			var room:=width-art-width*.10
			var number_x:=a+art+width*.06
			label(amount,number_x,pad+top*.32,room,17,TEXT)
			var badge:=minf(18,room*.48)
			var start_x:=number_x+maxf(0,(room-badge-19)/2)
			icon(8,start_x,pad+top*.69-badge/2,badge)
			label(str(assigned[i].size()),start_x+badge,pad+top*.69,minf(20,room-badge),14,GOLD)
			continue
		if i==4 and s.queued:
			if width<100. or s.units.size()>=100 or s.queued>=100:
				# Keep the capacity visible on narrow phones. Put reservations below.
				var number_x:=a+art+width*.06
				var room:=width-art-width*.10
				label(amount,number_x,pad+top*.33,room,15,GOLD)
				label("+%d"%s.queued,number_x,pad+top*.69,room,14,TEXT)
				continue
			amount="%d+%d/%d"%[s.units.size(),s.queued,s.cap]
		label(amount,a+art+width*.06,pad+top/2,width-art-width*.1,19,GOLD if i==4 else TEXT)
	zones["goods"]=Rect2(x,pad,span,top)
	var row:=pad if not portrait else pad+top+6
	button("menu",Rect2(pad,row,48,top),"")
	for dy in [-7,0,7]:
		draw_rect(Rect2(pad+14,row+top*.5+dy-1,20,3),GOLD)
	if s.human_seats:
		button("menu_online",Rect2(w-pad-102,row,102,top),"Live • 1×",s.banner())
	else:
		button("pause",Rect2(w-pad-48,row,48,top),"")
		var center:=Vector2(w-pad-24,row+top*.5)
		if paused:
			Marks.convex(self,PackedVector2Array([center+Vector2(-6,-10),center+Vector2(10,0),center+Vector2(-6,10)]),GOLD)
		else:
			for dx in [-7,3]: draw_rect(Rect2(center+Vector2(dx,-9),Vector2(4,18)),GOLD)
		button("speed",Rect2(w-pad-102,row,49,top),"12×" if watching else str(speed)+"×")
	if not portrait:
		label("%02d:%02d"%[s.ticks/1200,s.ticks/20%60],pad+50,row+top*.32,55,14)
		label(Sim.Night.stage(s.ticks),pad+50,row+top*.71,55,13,Color("abd9ff") if s.darkness else GOLD)
		zones["time"]=Rect2(pad+50,row,54,top)
	var y:=pad+top+7
	var gw:=minf(320,w-2*pad-(165 if portrait else 0))
	var gx:=pad+55 if portrait else pad
	if s.crown and not portrait: gw=minf(gw,w-291)
	if portrait:
		var small:=Rect2(pad,row+top+6,85,40)
		frame(small)
		label(Sim.Night.stage(s.ticks)+" %d:%02d"%[s.ticks/1200,s.ticks/20%60],pad+4,small.get_center().y,77,13,GOLD)
		zones["time"]=small
	var goal:="%d/6 stewards    •    %d/20 each"%[mini(s.units.size(),6),mini(s.earned.min(),20)]
	var has_farm:=s.structures.values().has("Farm")
	if not has_farm: goal="Build a farm for food"
	elif s.cap==4: goal="Build a cottage for four more beds"
	elif s.units.size()+s.queued<6 and s.bank[3]>=30: goal="Train at the hall   •   30 food"
	if s.won: goal="Valley settled!   •   Continue freely"
	if s.conquest:
		goal="Scout for rival halls" if s.opponents.size()>=2 else "Find the rival Hall"
		if not has_farm: goal="Build a farm for food"
		elif s.cap==5: goal="Build a cottage for beds" if s.bank[0]>=Sim.BUILDINGS.Cottage.timber else "Cut timber for a cottage"
		elif not s.structures.values().has("Barracks"): goal="Build your barracks"
		elif s.levels[s.home]==1: goal="Upgrade your hall to unlock rams"
		elif s.opponents.size()>=2: goal="%d rival Hall%s left"%[s.enemies_left(),"s" if s.enemies_left()>1 else ""]
		elif s.tactics.has("keep"): goal="Destroy the rival hall"
		if s.eliminated: goal="Your Hall fell • awaiting the final battle"
		if s.result!="": goal=s.result+"  •  Results"
	var lesson:Array=Lesson.lesson(s) if s.guided else []

	var gr:=Rect2(gx,y,gw,top if portrait else 39)
	if in_campaign() or lesson:
		mission_button(gr,portrait,lesson)
	elif s.hall_warning:
		frame(gr,Color("80271e"),GOLD)
		label("!  Hall under attack",gx+5,gr.get_center().y,gw-10,16,TEXT)
		zones["hall_alarm"]=gr
	else:
		frame(gr,Color("162834e9"),Color("887449"))
		label(goal,gx+7,gr.get_center().y,gw-14,15,GOLD)
		zones["goal"]=gr
	if s.crown:
		var pos:=Vector2(pad+91,gr.end.y+6) if portrait else Vector2(gr.end.x+7,y)
		var tile:=Rect2(pos,Vector2(minf(166,w-207) if portrait else 163.,40))
		var urgent:=Sim.Crown.urgent(s.crown)
		var detail:=Sim.Crown.detail(s)
		frame(tile,Color("80271e") if s.theft_warning or urgent else Color("392449"),GOLD)
		draw_texture_rect(World.CROWN,Rect2(pos+Vector2(8,10),Vector2(25,19)),false)
		if detail:
			var owner:Sim=s if s.crown.owner==s.seat else s.opponent(s.crown.owner)
			draw_rect(Rect2(pos+Vector2(9,30),Vector2(23,3)),owner.side_color)
			label(detail,pos.x+34,pos.y+12,tile.size.x-39,13,TEXT)
		label(Sim.Crown.status(s),pos.x+34,pos.y+(27 if detail else 20),tile.size.x-39,15,GOLD)
		if urgent:
			draw_rect(Rect2(pos+Vector2(36,34),Vector2((tile.size.x-45)*Sim.Crown.seconds(s.crown)/60.,2)),GOLD)
		zones["beacon"]=tile
	if goal_open and lesson and not game.placing:
		gr.position.y+=52 if portrait else 13
		var help_x:=pad+101 if s.conquest and not portrait and h<390 else pad
		var help_width:=minf(w-help_x-pad-(103 if portrait and s.conquest else 0),362.)
		var help_y:=gr.end.y+4
		zones["detail"]=Rect2(help_x,help_y,help_width,50)
		frame(zones["detail"])
		label(lesson[1],help_x+6,help_y+15,help_width-12,14)
		label(lesson[2],help_x+6,help_y+35,help_width-12,14)
	elif goal_open and not s.hall_warning and not lesson and not in_campaign():
		if portrait: gr.position.y+=46
		zones["detail"]=Rect2(pad,gr.end.y+4,minf(w-pad*2,355),83)
		frame(zones["detail"])
		label("Breach the Bastion. Bring the Crown home." if s.crown else "Scout the map. Destroy every rival Hall." if s.conquest else "Build a farm and cottage. Train two at the hall.",pad+6,gr.end.y+24,minf(w-pad*2,355)-12,15)
		label("Hold for 5 min or destroy all rival Halls." if s.crown else "Archers can occupy towers. Rams break walls." if s.conquest else "Deliver 20 of each material. Farms produce food.",pad+6,gr.end.y+45,minf(w-pad*2,355)-12,14)
		label("Totals    %d wood   %d stone   %d gold   %d food"%s.earned,pad+6,gr.end.y+67,minf(w-pad*2,355)-12,13,GOLD)
	var bar:=68 if tight else 90
	var ms:=92. if tight else 150.
	chart=Rect2(pad,h-pad-ms-(bar+8 if portrait else 0),ms,ms)
	if not watching and not s.eliminated and s.conquest:
		button("groups",Rect2(pad,chart.position.y-103,ms,44),"Groups")
	if not watching: button("box",Rect2(pad,chart.position.y-52,ms,44),"Drag box" if box_mode else "Select", "",box_mode)
	frame(chart)
	draw_texture_rect(game.minimap,chart.grow(-4),false)
	zones["map"]=chart
	var f:float=(ms-8)/s.map.extent
	var origin:=chart.position+Vector2(4+f*.5,4+f*.5)
	Marks.disc(self,origin+Vector2(s.home)*f,4,s.side_color if s.heraldry else GOLD)
	for p in s.map.sites: Marks.disc(self,origin+Vector2(p)*f,2,s.side_color if s.heraldry else GOLD)
	for u in s.units.values(): map_mark(origin+u.pos*f,s,Color.WHITE)
	if not s.opponents.is_empty():
		for p in s.memory:
			var owner:=s.opponent(s.memory_owner.get(p,1))
			if owner: Marks.disc(self,origin+Vector2(p)*f,3,owner.side_color)
		for ref in s.opponents:
			var foe:RefCounted=ref.get_ref()
			for u in foe.units.values():
				if u.job!="Garrison" and s.map.visible.has(foe.cell(u)): map_mark(origin+u.pos*f,foe,foe.side_color)
		var military_row:=row+top+8 if portrait else y
		if not watching:
			var army_button:=Rect2(w-pad-94,military_row+102,94,44)
			if game.get("previous_army"): button("back_army",army_button,"Back","Army")
			else: button("army",army_button,"Army %d"%s.troops(false).size())
			var orders:=Sim.Formation.options(s,game.selected)
			if orders.size()>1:
				var active:=Sim.Formation.current(s,game.selected,orders)
				button("formations",Rect2(w-pad-94,military_row+153,94,44),"Formations",order_title(active,orders),active!="Free")
		if not watching: button("scout",Rect2(w-pad-94,military_row+51,94,44),"Scout")
	var points:=PackedVector2Array()
	for v in [Vector2.ZERO,Vector2(w,0),size,Vector2(0,h),Vector2.ZERO]:
		points.append(origin+game.inverse(game.camera+(v-size/2)*scale/game.zoom).clamp(Vector2.ZERO,Vector2.ONE*(s.map.extent-1))*f)
	Marks.outline(self,points,TEXT,1.2)
	if s.crown:
		var mark:=origin+Vector2(s.crown.pos)*f
		if s.crown.owner>=0:
			var bearer:Sim=s if s.crown.owner==s.seat else s.opponent(s.crown.owner)
			Marks.disc(self,mark,10.,bearer.side_color)
		Marks.disc(self,mark,8,Color("39163a"))
		draw_texture_rect(World.CROWN,Rect2(mark-Vector2(8,6),Vector2(17,13)),false)
	if in_campaign() or (s.guided and s.scenario):
		for rule in s.scenario.definition.objectives:
			if rule.when!="raze" or s.scenario.done.has(rule.id) or Sim.Scenario.locked(s.scenario.done,rule): continue
			var cell:Vector2i=s.scenario.cells[rule.region]
			var pin:=origin+Vector2(cell)*f
			Marks.disc(self,pin,5,Color("ffdb85"))
			Marks.disc(self,pin,3,Color("b32015"))
			if not s.map.explored.has(cell):
				var center:=to_panel(game.screen*.5+(game.project(cell)-game.camera)*game.zoom)
				if center.y>165 and center.y<h-bar-18 and center.x>145 and center.x<w-100:
					var tag:=Rect2(center.x-78,center.y-74,156,48)
					if zones.has("detail") and tag.intersects(zones["detail"]):
						tag.position.x=zones["detail"].end.x+5
						if tag.position.x>center.x-5 or tag.end.x>w-105: continue
					frame(tag,Color("45281d"))
					label("Enemy camp" if s.guided else campaign.book.missions[campaign.selected].goals[rule.id],tag.position.x+4,center.y-60,148,16,GOLD)
					label("Unscouted",tag.position.x+4,center.y-39,148,14)
					draw_line(center-Vector2(0,26),center-Vector2(0,6),GOLD,2.0)
	if s.hall_warning: warning_ring(origin+Vector2(s.home)*f)
	if s.theft_warning and (not s.hall_warning or s.crown.pos!=s.home):
		warning_ring(origin+Vector2(s.crown.pos)*f)
	var left:=pad if portrait else chart.end.x+10
	var bw:=minf(740.,w-left-pad)
	left=maxf(left,(w-bw)/2)
	y=h-pad-bar
	frame(Rect2(left,y,bw,bar))
	if watching:
		label("Siege replay   •   Easy",left+5,y+bar*.34,bw-126,17,GOLD)
		label("Paused" if paused else ("Storm the southern hall" if game.get("demo").launched else "Gather supplies and train six rams"),left+5,y+bar*.68,bw-126,14)
		button("again",Rect2(left+bw-116,y+8,108,bar-16),"Exit replay")
		if s.result!="" and not inspect_result: dialog(s)
		return
	var title:="Hearth Hall"
	var status:="Select a steward"
	var face:=s.art_at(s.home)
	var cmds:Array=[]
	var point:=game.focus
	var idle:=s.free_workers().size()
	var idle_count:="%d/%d"%[idle,s.workers().size()]
	if not watching and not s.eliminated:
		var anchor_y:=row+top+(8. if portrait else 7.)
		button("idle_cycle",Rect2(w-pad-94,anchor_y,94,44),"Idle "+idle_count,"",idle>0)
	if game.get("tactic")!="":
		title=game.get("tactic")
		status="Tap a destination"
		if title=="Escort": status="Tap a friendly unit"
		if title=="Patrol": status="Tap start" if game.get("patrol_start")==Sim.NONE else "Tap end"
		face=69
		cmds=[["cancel_form","Cancel",""]]
	elif game.formation!="":
		title="Formation"
		status="Tap ground" if game.places.is_empty() else "%d positions"%game.places.size()
		face=69
		cmds=[["shape",game.formation,"Shape"],["rotate","Turn","90°"],["deploy","Move","Confirm"],["cancel_form","Cancel",""]]
	elif game.placing:
		title="New "+game.blueprint
		status="Tap a clear site"
		if game.blueprint=="Gate": status="Tap a wall or clear site"
		face=Sim.BUILDINGS[game.blueprint].sprite
		cmds=[["confirm","Build",building_price(game.blueprint)],["cancel","Cancel",""]]
		if game.blueprint=="Bridge":
			var length:=maxi(0,game.wall_line.size()-2)
			status=game.wall_errors.get(0,"Drag bank to bank" if not length else "%d water tiles"%length)
			cmds[0][2]=building_price("Bridge",length)
			cmds.insert(1,["undo_wall","Undo","Last bank"])
		if game.blueprint=="Wall":
			var count:=s.new_walls(game.wall_line).size()
			title="%d / %d tiles"%[game.wall_line.size(),Sim.WALL_LIMIT]
			status="%d/%d points"%[game.wall_points.size(),Sim.WALL_POINTS] if count else "Tap corners"
			if game.wall_line.size()>Sim.WALL_LIMIT: status="Too long"
			elif count*Sim.BUILDINGS.Wall.timber>s.bank[0]: status="Need timber"
			cmds[0][2]=building_price("Wall",count)
			cmds.insert(1,["undo_wall","Undo","Last point"])
	elif game.get("rubble_focus") and s.fell.has(point):
		var record:Dictionary=s.fell[point]
		title=record.kind+" ruins"
		face=World.ruin_id(record.kind,s.faction)
		status="Clear for free"
		cmds=[["clear","Clear","Free"],["hall","Hall","Home"]]
		if Sim.BUILDINGS.has(record.kind):
			status="Restore Lv %d  •  Needs a steward"%record.level
			cmds.push_front(["repair","Rebuild",s.repair_price(point)])
	elif game.selected.size():
		var u:Dictionary=s.units[game.selected[0]]
		face=8
		title="Steward" if game.selected.size()==1 else "%d stewards"%game.selected.size()
		if game.selected.any(func(id:int)->bool:return s.units[id].role!="Steward"):
			title="%d selected"%game.selected.size()
		status="Returning" if u.returning else str(u.job)
		if u.load: status+="  •  %d/%d %s"%[u.load,s.carry_limit(),V.NAMES[u.kind]]
		elif u.job=="Idle": status+="  •  Tap a resource"
		elif u.job=="Gather" and s.map.nodes.has(u.goal): status+="  •  %d left"%s.map.nodes[u.goal].amount
		if u.role=="Steward":
			if u.job=="Idle" or u.hp<u.max_hp: status="%d/%d HP  •  "%[u.hp,u.max_hp]+u.job
		else:
			face=Sim.ROLES[u.role].art
			title=u.role if game.selected.size()==1 else "%d selected"%game.selected.size()
			status="%d/%d HP  •  %s"%[u.hp,u.max_hp,"Fighting" if s.targets.has(u.id) else u.job]
			if u.has("tactic"): status=u.tactic.mode+" • "+str(u.hp)+" HP"
			cmds=[["march","Advance","Tap target"],["hold","Hold","Position"],["stop","Stop","Orders"],["hall","Hall","Train"]]
			if u.role=="Thornbow" and s.canopy(s.cell(u)): status="Canopy • +30% speed"
			if u.role=="Warden":
				title="Iron Warden" if game.selected.size()==1 else title
				cmds[1]=["hold","Hold","Brace wall"]
				if s.Keystone.post(s,u)!=Sim.NONE: status="Keystone • −30% wall damage"
			if s.crown and u.role!="Explorer":
				var action:="Siege" if s.crown.hp else ("Escort" if s.crown.owner==s.seat else "Recover" if s.crown.owner<0 else "Hunt")
				cmds[3]=["crown_order",action,"Crown"]
				if Sim.Crown.carrying(s,u.id): status="Crown bearer • return home"
		if u.role=="Steward":
			var resource: String=V.NAMES[u.auto_kind] if u.job=="Gather" and u.has("auto_kind") else ""
			var gather:=["gather_menu","Gather",resource if resource!="" else "Auto"]
			if s.conquest or (s.levels[s.home]>=2 and not s.guided):
				cmds=[["build","Build","Structures"],gather,["all","Workers","Select all"]]
			else:
				cmds=[["farm","Farm",building_price("Farm")],["house","Cottage",building_price("Cottage")]]
				if u.job=="Idle": cmds.append(["deliver","Return","Cargo"] if u.load else ["idle","Idle",str(idle)+" free"])
				cmds.append(gather)
			if resource!="": status="Auto • "+resource+(" • Returning" if u.returning else "")
			elif u.job=="Gather" and s.map.nodes.has(u.goal):
				status=V.NAMES[s.map.nodes[u.goal].kind]+" • "+status
			if game.get("gathering"):
				title="Auto gather"
				cmds=[]
				for kind in 3:
					cmds.append(["gather:"+str(kind),V.NAMES[kind],"Active" if resource==V.NAMES[kind] else "Nearest"])
	else:
		if s.map.nodes.has(point) and s.map.visible.has(point):
			var n:Dictionary=s.map.nodes[point]
			title=V.NAMES[n.kind]
			status="%d remaining"%n.amount
			face=n.sprite
		elif s.map.sites.has(point):
			title=s.kind_at(point)
			status="%d HP"%s.health[point] if s.map.sites[point]>=Sim.BUILD_TIME else "Building %d%%"%int(100*s.map.sites[point]/Sim.BUILD_TIME)
			face=Sim.BUILDINGS[title].sprite
			if s.restoring.has(point):
				title+=" Lv %d"%s.restoring[point]
				status="Rebuilding %d%%"%int(100*s.map.sites[point]/Sim.BUILD_TIME)
		elif point==s.home:
			status="Tap land to set rally" if s.bank[3]>=30 else "Farm • "+yield_text(s,"Farm",1)
		cmds=[["train","Train",Sim.ROLES.Steward.cost],["idle","Idle",str(idle)+" free"],["all","All","Stewards"]]
		if s.levels.has(point):
			var level:int=s.levels[point]
			if title=="Wall" and level>=3: title="Stone wall"
			if s.conquest:
				if point==s.home: cmds=[["train","Steward",Sim.ROLES.Steward.cost],["idle","Idle","Workers"],["hire:Explorer","Explorer",Sim.ROLES.Explorer.cost]]
				elif Sim.BUILDINGS[s.kind_at(point)].has("train"):
					var role:String=Sim.BUILDINGS[s.kind_at(point)].train
					var unitcost:Array=Sim.ROLES[role].cost
					cmds=[["hire:"+role,role,unitcost],["idle","Idle","Workers"],["hall","Hall","Train"]]
				else:
					cmds=[["hall","Hall","Train"],["idle","Idle","Workers"],["all","Workers","Select all"]]
				if s.kind_at(point)=="Watchtower":
					status=("Staffed" if s.garrison.has(point) else "Empty")+" • Sight 12 / 9 at night"
					if s.garrison.has(point): cmds[0]=["release","Release","Archer"]
			if portrait:
				title=("Hall" if point==s.home else title)+" Lv %d"%level
			else: title+="  •  Lv %d"%level
			face=s.art_at(point)
			if s.map.farms.has(point): status=yield_text(s,s.kind_at(point),level)
			if point==s.home and level==2: status="Hall 3 unlocks timber, stone and gold production"
			if s.kind_at(point)=="Gate": status="Friendly passage only"
			if s.kind_at(point)=="Cottage": status="+%d beds"%(4+(level-1)*2)
			if s.upgrades.has(point): status="Upgrading %d%%"%int(100*(1.-float(s.upgrades[point])/Sim.UPGRADE_TIME))
			elif level<4:
				var hint:Variant=s.price(point)
				if point!=s.home and level>=s.levels[s.home]: hint="Hall Lv %d"%(level+1)
				cmds[1]=["upgrade","Stone wall" if level==2 and s.kind_at(point)=="Wall" else "Upgrade",hint]
			if s.queues.has(point):
				var line:Dictionary=s.queues[point]
				var waiting:int=line.roles.size()-1
				status="%s %d%%"%[line.roles[0],int(100*s.training_fraction(point))]
				if portrait:
					if waiting: status+=" +%d"%waiting
				else: status+="  •  %d waiting"%waiting
			elif s.producer(point) and point!=s.home and not s.upgrades.has(point):
				status="Tap land to set rally"
			if s.mend_cost(point)>0:
				var crew:int=s.mend_crew(point)
				status="%d/%d HP • %d fixing"%[s.health[point],s.capacity(point),crew]
				if point!=s.home and cmds[2][0] in ["hall","all"]: cmds.pop_back()
				cmds.insert(1,["mend","Repair" if not crew else "+ Hand",[s.mend_cost(point),0,0]])
		if s.structures.has(point) and point!=s.home and not s.eliminated:
			if not s.levels.has(point): cmds=[["idle","Idle","Workers"],["hall","Hall","Home"]]
			cmds.append(["demolish","Demolish",""])
	if portrait and status=="Tap land to set rally": status="Tap to rally"
	if portrait and cmds.size()>3 and cmds[1][0]!="mend": cmds.remove_at(2)
	# Keep Build and Gather anchored across idle and working states.
	var wide_commands:bool=not portrait and game.selected and not game.placing and cmds.size()==3 and (cmds[0][0]=="build" or cmds[0][0]=="gather:0")
	var button_width:=minf(156. if wide_commands else 116.,bw*(.68 if portrait else .61)/cmds.size())
	var split:=left+bw-button_width*cmds.size()-6
	var fs:=bar-16
	if not portrait:
		frame(Rect2(left+8,y+8,fs,fs),World.INK,EDGE,5)
		if (game.placing and game.blueprint=="Bridge") or (not game.placing and title=="Bridge"):
			bridge_icon(Vector2(left+8,y+8)+Vector2.ONE*fs*.5,fs-6)
		else: icon(face,left+10,y+9,fs-4)
	var start:=left+(10 if portrait else fs+19)
	if s.heraldry and (game.selected or s.health.has(point)):
		Marks.badge(self,Vector2(start+5,y+bar*.35),s.seat,5.,s.side_color)
		start+=15
	label(title,start,y+bar*.36,split-start-6,19,GOLD,HORIZONTAL_ALIGNMENT_LEFT)
	label(status,start,y+bar*.66,split-start-6,15,MUTED,HORIZONTAL_ALIGNMENT_LEFT)
	if s.queues.has(point) and not game.placing:
		var track:=Rect2(start,y+bar-12,split-start-12,4)
		draw_rect(track,World.INK)
		track.size.x*=s.training_fraction(point)
		draw_rect(track,GOLD)
	for i in cmds.size():
		var c:Array=cmds[i]
		if c[0]=="idle": c[2]=idle_count
		var rect:=Rect2(split+i*button_width,y+8,button_width-5,bar-16)
		if c[2] is Array:
			button(c[0],rect,c[1]," ",i==0)
			costs(c[2],rect.get_center()+Vector2(0,11),rect.size.x-6,19.)
		else: button(c[0],rect,c[1],c[2],i==0 and not c[0].begins_with("gather:"))
	zones["panel"]=Rect2(left,y,bw,bar)
	var show_queue:bool=game.selected.size()>0 and not game.placing and not game.get("gathering") and game.formation=="" and game.get("tactic")=="" and not game.get("drill") and not s.eliminated
	# Leave the Formations button reachable on short landscape displays.
	var queue_right:=left+bw
	if zones.has("formations") and zones.formations.end.y>y-54:
		queue_right=minf(queue_right,w-pad-100)
	if show_queue:
		var pending:=0
		for id in game.selected:
			pending=maxi(pending,s.units[id].get("pending",[]).size())
		var enabled:bool=game.get("queue_orders")==true
		button("queue_orders",Rect2(queue_right-111,y-50,105,44),"Queue "+("ON" if enabled else "off"),str(pending)+" waiting" if pending else "",enabled)
	if (timeout>0 or paused) and select_radius==0. and not box.has_area():
		var msg:=toast if timeout>0 else "Paused   •   Orders enabled"
		var length:=minf(w-16,maxf(140,font.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+40))
		var center:=w/2
		if show_queue:
			var l:=chart.end.x+4
			var r:=queue_right-116
			center=(l+r)/2
			length=minf(length,r-l)
		frame(Rect2(center-length/2,y-51,length,38))
		label(msg,center-length/2,y-32,length,16,GOLD)
	if game.debug:
		label("%d fps   tick %d   %d units   %d%% explored"%[Engine.get_frames_per_second(),s.ticks,s.units.size(),100*s.map.explored.size()/(s.map.extent*s.map.extent)],0,h/2,w)
	if not watching and not s.eliminated and game.selected.is_empty() and not game.placing and s.queues.has(point):
		button("recruits",Rect2(left+bw-111,y-50,105,44),"Queue %d"%s.queues[point].roles.size())
	if not watching and not s.eliminated and game.selected.is_empty() and not game.placing and s.levels.has(point) and s.kind_at(point)=="Stable" and s.faction==2:
		var shift:=111 if s.queues.has(point) else 0
		var rect:=Rect2(left+bw-142-shift,y-50,136,44)
		button("hire:Windrider",rect,"Windrider %.1fs"%(s.role_ticks(point,"Windrider")/20.)," ")
		costs(Sim.ROLES.Windrider.cost,rect.get_center()+Vector2(0,10),118.,16.)
	if not watching and not s.eliminated and game.selected.is_empty() and not game.placing and s.levels.has(point) and s.kind_at(point)=="Range" and s.faction==1:
		var shift:=111 if s.queues.has(point) else 0
		var rect:=Rect2(left+bw-123-shift,y-50,117,44)
		if s.thornbows():
			button("hire:Thornbow",rect,"Thornbow"," ")
			costs(Sim.ROLES.Thornbow.cost,rect.get_center()+Vector2(0,10),104.,16.)
		else: button("hire:Thornbow",rect,"Hall 2","Pack frames")
	if not watching and not s.eliminated and game.selected.is_empty() and not game.placing and s.levels.has(point) and s.kind_at(point)=="Barracks" and s.faction==0:
		var shift:=111 if s.queues.has(point) else 0
		var rect:=Rect2(left+bw-123-shift,y-50,117,44)
		if s.Keystone.unlocked(s):
			button("hire:Warden",rect,"Warden"," ")
			costs(Sim.ROLES.Warden.cost,rect.get_center()+Vector2(0,10),104.,16.)
		else: button("hire:Warden",rect,"Warden","Iron hinges")
	if not watching and not s.eliminated and game.selected.is_empty() and not game.placing and point==s.home:
		var shift:=111 if s.queues.has(point) else 0
		var study:="Research" if s.studies.active<0 else "Study %ds"%ceili(s.studies.ticks/20.)
		button("research",Rect2(left+bw-111-shift,y-50,105,44),study)
	if group_mode=="Formations":
		formation_panel(s)
		return
	if group_mode=="Research":
		study_panel(s)
		return
	if group_mode=="Queue":
		recruit_panel(s,point)
		return
	if group_mode:
		group_panel(s)
		return
	if choices:
		target_panel()
		return
	if demolition:
		demolition_dialog(s,point)
		return
	if setup or palette or (s.result!="" and not inspect_result):
		dialog(s)
		return
	if menu:
		zones.clear()
		draw_rect(Rect2(Vector2.ZERO,size),Color(0.02,.06,.11,.71))
		var side:=minf(w-16,426)
		x=(w-side)/2
		y=h/2-157
		frame(Rect2(x,y,side,314))
		if mixing:
			mix_panel(x,y,side)
			return
		if OS.has_feature("web"):
			button("report",Rect2(x+15,y+7,side-30,40),"Report a bug")
		else:
			label("E M B E R V A L E",x,y+32,side,25,GOLD)
		if not OS.has_feature("web") or game.get("testing") or game.get("online"): label("%s %d  •  Seed %d  •  %d%% explored"%[V.LANDS[s.map.layout],s.map.extent,s.map.seed_value,100*s.map.explored.size()/(s.map.extent*s.map.extent)],x,y+63,side,14,MUTED)
		button("resume",Rect2(x+15,y+76,side-155,43),"Resume", "",true)
		button("hud_scale",Rect2(x+side-135,y+76,120,43),"Interface",["Compact","Standard","Large"][scale_index])
		if in_campaign():
			label(campaign.book.missions[campaign.selected].title+"  •  "+Campaign.MODES[campaign.entry.mode],x+12,y+145,side-24,16,GOLD)
			button("mission_retry",Rect2(x+15,y+173,side-30,50),"Restart mission")
			button("mission_exit",Rect2(x+15,y+236,side-30,54),"Exit without saving" if campaign.discard_pending else "Leave replay" if campaign.replay else "Save & exit","Campaigns")
			if timeout>0: label(toast,x+15,y+62,side-30,14,GOLD)
			return
		if game.get("testing"):
			label("Conquest playtest",x+15,y+154,side-30,22,GOLD)
			label("Your draft and regular saves are untouched.",x+15,y+185,side-30,14)
			button("return_editor",Rect2(x+15,y+226,side-30,54),"Return to editor")
			return
		if s.human_seats:
			label(game.get("room_name")+"  •  Live match",x+10,y+140,side-20,17,GOLD)
			var names:Array=game.get("online").names
			for team in game.get("online").teams:
				var i:int=team.seat
				var who:String=names[i] if i<names.size() else "NPC"
				Marks.badge(self,Vector2(x+24,y+165+i*18),i,5.,team.side_color)
				label(("%s  •  %s"%[who,team.banner()])+("  ×" if team.eliminated else "  (you)" if team==s else ""),x+35,y+165+i*18,side-50,14,team.side_color)
			button("sound",Rect2(x+15,y+250,(side-35)/2,47),"Audio")
			var exit_text:="End for all" if s.seat==0 else "Leave match"
			button("new",Rect2(x+20+(side-35)/2,y+250,(side-35)/2,47),"Confirm exit" if game.get("new_pending") else exit_text)
			return
		if OS.has_feature("web"):
			label("Site data only. Clearing or eviction removes saves.",x+5,y+65,side-10,13,MUTED)
		for i in 8:
			var key:String=["save","load","sound","debug","new","help","auto","slot"][i]
			var text:String=["Save","Load","Audio","Debug","Confirm restart" if game.get("new_pending") else "New valley","Controls","Load autosave","Slot %d / 3"%game.get("slot")][i]
			if s.guided and i==3:
				key="restart_lesson"
				text="Confirm restart" if game.get("restart_lesson") else "Restart lesson"
			if s.guided and i==5:
				key="skip_lesson"
				text="Free play" if Lesson.lesson(s)[3]=="Free play" else "Skip lesson"
			button(key,Rect2(x+15+(i%2)*(side-25)/2,y+124+(i/2)*46,(side-35)/2,42),text)


func mix_panel(x:float,y:float,width:float)->void:
	var mix:Mixer=game.get("mixer")
	label("Audio",x,y+32,width,24,GOLD)
	for i in mix.CHANNELS.size():
		var row:=y+77+i*48
		var track:=Rect2(x+106,row-21,width-180,42)
		zones["level:"+str(i)]=track
		var fill:float=track.size.x*mix.levels[i]/100.
		label(mix.CHANNELS[i],x+12,row,86,16,TEXT,HORIZONTAL_ALIGNMENT_LEFT)
		draw_rect(Rect2(track.position.x,row-3,track.size.x,6),Color("544536"))
		draw_rect(Rect2(track.position.x,row-3,fill,6),GOLD)
		Marks.disc(self,Vector2(track.position.x+fill,row),10,Color("78451f"))
		Marks.disc(self,Vector2(track.position.x+fill,row),7,GOLD)
		label(str(mix.levels[i])+"%",track.end.x+9,row,60,15,TEXT)
	button("mute",Rect2(x+15,y+250,(width-35)/2,47),"Unmute all" if mix.muted else "Mute all")
	button("mix_done",Rect2(x+20+(width-35)/2,y+250,(width-35)/2,47),"Done","",true)

func demolition_dialog(s:Sim,point:Vector2i)->void:
	zones.clear()
	draw_rect(Rect2(Vector2.ZERO,size),Color(.026,.041,.067,.64))
	var w:=minf(size.x-20,402.)
	var x:=roundf((size.x-w)*.5)
	var y:=roundf((size.y-220.)*.5)
	frame(Rect2(x,y,w,220),Color("241e1b"))
	frame(Rect2(x+7,y+7,w-14,206),Color("22242a"))
	icon(s.art_at(point),x+18,y+17,61)
	label("Demolish "+demolition+"?",x+81,y+47,w-102,22,GOLD)
	var detail:="The ground will be cleared immediately."
	if not s.levels.has(point): detail="Work stops and the site is cleared."
	elif s.queues.has(point):
		var count:int=s.queues[point].roles.size()
		detail="Lose %d training order%s."%[count,"s" if count!=1 else ""]
	elif s.garrison.has(point): detail="The archer will leave the tower safely."
	elif demolition=="Cottage": detail="Lose %d beds. Everyone stays alive."%(4+2*(s.levels[point]-1))
	elif s.map.farms.has(point): detail="This will stop producing "+V.NAMES[Sim.BUILDINGS[demolition].output].to_lower()+"."
	elif demolition in ["Gate","Wall"]: detail="Enemies can pass through the gap."
	elif demolition=="Watchtower": detail="You will lose this tower’s vision."
	label(detail,x+17,y+95,w-34,16)
	label("No refunds. This cannot be undone.",x+17,y+123,w-34,15,Color("ffbd99"))
	button("keep_building",Rect2(x+21,y+151,w*.5-25,48),"Cancel","",true)
	button("confirm_demolition",Rect2(x+w*.5+4,y+151,w*.5-25,48),"Demolish")

static func stamp(ticks:int)->String:
	return "%02d:%02d"%[ticks/1200,ticks/20%60]

func bridge_icon(center:Vector2,side:float)->void:
	var axis:=Vector2(32,18)
	var base:=Transform2D(0,Vector2.ONE*side/114.,0,center+Vector2(-3,17)*side/114.)
	for i in [1,2]: World.bridge_section(self,game.sim,axis*(i-1.5),axis,i,2,1.,base)

func yield_text(s:Sim,kind:String,level:int)->String:
	var resource:String=V.NAMES[Sim.BUILDINGS[kind].output]
	return "+%d %s every %ds"%[s.harvest_amount(kind,level),resource.to_lower(),s.harvest_ticks()/20]

func construction(s:Sim,box:Rect2)->void:
	var x:=box.position.x+16
	var y:=box.position.y+15
	var width:=box.size.x-32
	var gap:=7.
	var groups:=CATEGORIES.keys() if s.conquest else ["Settlement"]
	var tab_width:=(width-(groups.size()-1)*gap)/groups.size()
	label(lock_notice if lock_notice else "Construction",x+6,y+21,width-94,21,GOLD,HORIZONTAL_ALIGNMENT_LEFT)
	button("cancel",Rect2(box.end.x-96,y,80,43),"Back")
	for i in groups.size():
		var group:String=groups[i]
		var tab:=Rect2(x+i*(tab_width+gap),y+51,tab_width,45)
		var key:="category:"+group
		zones[key]=tab
		frame(tab,Color("285540") if group==category else (BUTTON.lightened(.14) if key==hover else BUTTON))
		label(group,tab.position.x+9,tab.get_center().y,tab_width-18,16,TEXT)
	var buildings:Array=CATEGORIES[category]
	var rows:=[2,2]
	if category=="Settlement": rows=[1,2,2] if width<450 else [2,3]
	var row_height:=(box.size.y-137-gap*(rows.size()-1))/rows.size()
	var index:=0
	y+=106
	for columns:int in rows:
		var cell_width:=(width-gap*(columns-1))/columns
		for column in columns:
			var cell:=Rect2(x+column*(cell_width+gap),y,cell_width,row_height)
			building_card(s,buildings[index],cell)
			index+=1
		y+=row_height+gap

func building_card(s:Sim,kind:String,r:Rect2)->void:
	var locked:=not s.unlocked(kind)
	var key:=("locked:" if locked else "plan:")+kind
	zones[key]=r
	frame(r,STONE if locked else (OAK.lightened(.12) if key==hover else OAK))
	var settlement:=category=="Settlement"
	var stacked:=not settlement and r.size.y>=138
	var compact:=settlement and r.size.x<210
	var mid:=r.get_center()
	var side:=minf(100.,r.size.y-74 if stacked else minf(r.size.y-18,r.size.x*.39))
	var center:=Vector2(mid.x,r.position.y+12+side*.5) if stacked else Vector2(r.position.x+10+side*.5,mid.y)
	if compact: center.y-=r.size.y*.10
	if kind=="Bridge": bridge_icon(center,side)
	elif kind=="Wall": wall_icon(center,side,s.side_color)
	else: icon(Sim.BUILDINGS[kind].sprite,center.x-side/2,center.y-side/2,side)
	var left:=r.position.x+8 if stacked else center.x+side*.5+3
	var width:=r.end.x-left-8
	var line:=r.end.y-47 if stacked else mid.y-14
	if settlement:
		line=mid.y-minf(30.,r.size.y*.27)
		var benefit:="+%d beds"%Sim.BUILDINGS.Cottage.beds if kind=="Cottage" else yield_text(s,kind,1)
		if compact: label(benefit,r.position.x+6,r.end.y-18,r.size.x-12,14,MUTED)
		else: label(benefit,left,mid.y+(mid.y-line),width,15,MUTED)
	label(kind,left,line,width,18,MUTED if locked else TEXT)
	var price:=Vector2(left+width*.5,mid.y if settlement else line+25)
	var unit:=kind in ["Bridge","Wall"]
	costs(building_price(kind),price-Vector2(19 if unit else 0,0),width,22)
	if unit: label("/ tile",price.x+2,price.y,40,13,GOLD)
	if locked:
		var badge:=Vector2(center.x,center.y+side*.34)
		draw_rect(Rect2(badge-Vector2(26,10),Vector2(52,20)),Color("211911"))
		label("Hall "+str(Sim.BUILDINGS[kind].hall),badge.x-26,badge.y,52,13,GOLD)

func dialog(s:Sim)->void:
	zones.clear()
	var screen:=size
	var w:=minf(screen.x-20,566.)
	var h:=minf(screen.y-14,376.)
	if palette:
		h=minf(screen.y-14,492. if w<470 else 432.)
	var x:float=roundf((screen.x-w)*.5)
	var y:float=roundf((screen.y-h)*.5)
	var unit:=h/376.
	draw_rect(Rect2(Vector2.ZERO,screen),Color(.026,.041,.067,.64))
	frame(Rect2(x,y,w,h),Color("241e1b"))
	frame(Rect2(x+7,y+7,w-14,h-14),Color("22242a"))
	if palette:
		construction(s,Rect2(x,y,w,h))
	elif setup and crown_open:
		label("Crown of Embervale",x+10,y+39*unit,w-20,25,GOLD)
		var span:=minf(131.*unit,w*.36)
		draw_texture_rect(World.BASTION,Rect2(x+w*.5-span/2,y+57*unit,span,span*.925),false)
		label("Breach the Bastion with rams and fighters.",x+12,y+201*unit,w-24,17)
		label("Escort the bearer home. Everyone can track it.",x+12,y+230*unit,w-24,16)
		label("Hold for 5 minutes or destroy all rival Halls.",x+12,y+257*unit,w-24,16,GOLD)
		label("Leave the Hall unguarded and raiders can steal it in 8s.",x+12,y+280*unit,w-24,13,MUTED)
		var cell:=(w-56)/3.
		button("back_crown",Rect2(x+20,y+297*unit,cell,54*unit),"Back")
		button("siege_lesson",Rect2(x+28+cell,y+297*unit,cell,54*unit),"Practice","First Siege")
		button("royal",Rect2(x+36+2*cell,y+297*unit,cell,54*unit),"Start Crown","%d rival%s"%[foes,"s" if foes>1 else ""],true)
	elif setup and atlas_open:
		map_dialog(x,y,w,unit)
	elif setup:
		icon(79,x+21,y+12*unit,46*unit,faction)
		label("Skirmish",x+96,y+35*unit,w-192,29,GOLD)
		button("home_page",Rect2(x+w-98,y+11*unit,78,48*unit),"Back")
		var cell:=(w-36)/3.
		for i in 3:
			var realm:Dictionary=Sim.Roster.REALMS[i]
			var r:=Rect2(x+20+i*cell,y+66*unit,cell-5,103*unit)
			var accent:=Color(realm.color)
			frame(r,STONE.lerp(accent,.34 if i==faction else .09),accent)
			var side:=minf(56*unit,cell*.43)
			var mid:=r.get_center().x
			icon(79,mid-side-2,r.position.y+34*unit-side/2,side,i)
			icon(69+i,mid+2,r.position.y+34*unit-side/2,side,i)
			if i==faction: draw_rect(Rect2(r.position+Vector2(7,4),Vector2(r.size.x-14,3)),accent)
			label(realm.name,r.position.x+5,r.position.y+80*unit,r.size.x-10,17,accent if i==faction else TEXT)
			zones["realm"+str(i)]=r
		label(toast if timeout>0 else Sim.Roster.REALMS[faction].bonus,x+15,y+186*unit,w-30,15,GOLD if timeout>0 else Color(Sim.Roster.REALMS[faction].color))
		var col:=(w-32.)/4.
		var map_name:String=V.LANDS[map_choice] if map_choice<4 else "Random"
		var opponent_name:String=Sim.Roster.REALMS[opponent].name if foes==1 else ("Both realms" if foes==2 else "Grand melee")
		var side:int=V.SIZES[size_choice]
		button("map_options",Rect2(x+19,y+204*unit,col-6,62*unit),map_name,"Map")
		button("size",Rect2(x+19+col,y+204*unit,col-6,62*unit),"%d × %d"%[side,side],"Size")
		button("opponent",Rect2(x+19+2*col,y+204*unit,col-6,62*unit),opponent_name,"1 rival" if foes==1 else "%d rivals"%foes)
		button("difficulty",Rect2(x+19+3*col,y+204*unit,col-6,62*unit),["Relaxed","Easy","Normal","Hard","Expert"][difficulty],"Difficulty")
		label("Choose a mode to start",x+18,y+284*unit,w-36,16,GOLD)
		var sw:=(w-54.)/3.
		button("peace",Rect2(x+20,y+301*unit,sw,59*unit),"Settlement","Peaceful")
		var throne:=Rect2(x+27+sw,y+301*unit,sw,59*unit)
		frame(throne,Color("53315b").lightened(.1 if hover=="show_crown" else 0.),GOLD)
		zones["show_crown"]=throne
		draw_texture_rect(World.CROWN,Rect2(throne.get_center()-Vector2(12,21),Vector2(24,18)),false)
		label("Crown",throne.position.x,throne.get_center().y+10,sw,16,GOLD)
		button("start",Rect2(x+34+2*sw,y+301*unit,sw,59*unit),"Conquest","Free-for-all" if foes>=2 else "Destroy their hall",true)
	else:
		var royal:bool=s.crown.get("winner",-1)>=0
		var outcome:="Coronation" if royal else "Hall destruction"
		var victor:="No surviving Hall"
		for side in s.sides():
			if side.won: victor="Seat %d • %s"%[side.seat+1,side.realm().name]
		if royal: victor+=" • held 5:00"
		elif s.crown.get("held",0)>0:
			victor+=" • S%d hold %s"%[s.crown.owner+1,stamp(s.crown.held)]
		if ceremony>0:
			var span:=(112.-ceremony*24.)*unit
			if royal and s.won:
				draw_texture_rect(World.CROWN,Rect2(x+(w-span)/2,y+64*unit,span,span*.75),false)
			else: icon(79 if s.won else World.ruin_id("Hall",s.faction),x+(w-span)/2,y+40*unit,span)
			label(s.result,x,y+191*unit,w,36,GOLD)
			label(outcome,x,y+235*unit,w,21)
			button("skip",Rect2(x+w/2-74,y+291*unit,148,52*unit),"Skip")
			return
		label(s.result+" • "+outcome,x+15,y+38*unit,w-30,25,GOLD)
		label(victor if s.won or royal or s.human_seats else "Your Hall fell",x+15,y+72*unit,w-30,17)
		var next:="Timeline"
		if timeline_page<0:
			icon(79 if s.won else World.ruin_id("Hall",s.faction),x+w/2-33*unit,y+85*unit,66*unit)
			label("%s     •     %d trained     •     %d lost"%[stamp(s.battle_ticks()),s.trained,s.losses],x+12,y+173*unit,w-24,16)
			label("%d defeated     •     %d %s razed"%[s.kills,s.razed,"building" if s.razed==1 else "buildings"],x+12,y+201*unit,w-24,16)
		else:
			var start:=timeline_page*5
			for i in range(start,mini(start+5,s.milestones.size())):
				var row:Array=s.milestones[i]
				var who:="Seat %d • "%[row[1]+1] if row[1]>=0 else ""
				var duration:=" • "+stamp(row[3]) if row[3] else ""
				label(stamp(row[0])+"    "+who+row[2]+duration,x+18,y+(104+27*(i-start))*unit,w-36,16)
			next="More" if start+5<s.milestones.size() else "Totals"
		if s.milestones: button("timeline",Rect2(x+w/2-82,y+228*unit,164,46*unit),next)
		if s.match_id and career.warning: label(career.warning,x,y+287*unit,w,14,GOLD)
		button("review",Rect2(x+20,y+301*unit,(w-48)/2.,54*unit),"View map")
		button("again",Rect2(x+w/2+3,y+301*unit,(w-48)/2.,54*unit),"Return to editor" if game.get("testing") else "New match","",true)

func map_dialog(x:float,y:float,w:float,unit:float)->void:
	var seed_id:int=game.get("fresh_seed")
	var side:int=V.SIZES[size_choice]
	var stamp:=Vector3i(seed_id,side,foes)
	if thumbnails.get("stamp")!=stamp:
		thumbnails={"stamp":stamp}
		for i in 4:
			var sample:=V.new(seed_id,side,i,foes)
			var image:=Image.create(side,side,false,Image.FORMAT_RGB8)
			image.fill(Color("95b860"))
			for p in sample.water_cells: image.set_pixelv(p,Color("419ac0"))
			for p in sample.nodes:
				if sample.nodes[p].kind==0: image.set_pixelv(p,Color("295332"))
			thumbnails[i]=ImageTexture.create_from_image(image)
	label("Choose a map",x+16,y+39*unit,w-116,22,GOLD,HORIZONTAL_ALIGNMENT_LEFT)
	button("map_back",Rect2(x+w-95,y+15*unit,76,45*unit),"Back")
	var cell:=(w-34)/2
	for i in 4:
		var r:=Rect2(x+20+(i%2)*cell,y+(75+i/2*110)*unit,cell-7,102*unit)
		frame(r,Color("305644") if i==map_choice else OAK)
		var span:=minf(80.*unit,r.size.x*.36)
		var swatch:=Rect2(r.position.x+10,r.get_center().y-span*.5,span,span)
		draw_rect(swatch.grow(2),EDGE)
		draw_texture_rect(thumbnails[i],swatch,false)
		var start:=swatch.end.x+4
		label(V.LANDS[i],start,r.get_center().y-10,r.end.x-start-6,17,GOLD)
		label(["Winding fords","Open shores","Dense forest","Wild wetlands"][i],start,r.get_center().y+12,r.end.x-start-6,14,TEXT)
		zones["land"+str(i)]=r
	button("reroll",Rect2(x+20,y+301*unit,cell-7,55*unit),"Reroll","Seed %d"%seed_id)
	button("random_map",Rect2(x+20+cell,y+301*unit,cell-7,55*unit),"Random map","Pick for me",true)

var rewards:=false
var career:=preload("res://ui/career.gd").new()
var commander:=LineEdit.new()
var crest:=0
var history_index:=0

func _init()->void:
	add_child(commander)
	commander.hide()
	commander.max_length=16
	commander.text_submitted.connect(func(_text:String)->void: career_command("save_name"))

func career_command(key:String)->bool:
	if key=="career":
		home_page="career"
		rewards=false
		history_index=career.data.matches.size()-1
		commander.text=career.data.name
		crest=career.data.crest
		commander.show()
		timeout=0.
	elif home_page=="career":
		match key:
			"rewards":
				rewards=not rewards
				commander.visible=not rewards
			"crest": crest=(crest+1)%3
			"older": history_index-=1
			"newer": history_index+=1
			"save_name":
				career.identify(commander.text,crest)
				commander.text=career.data.name
				commander.release_focus()
			"history_back":
				commander.hide()
				home_page="settings"
			_: return true
	else: return false
	queue_redraw()
	return true

func history_panel(left:float,y:float,cell:float)->void:
	var width:=cell*2+8
	var mask:=career.honors()
	var count:=0
	for i in 4:
		if mask & (1<<i): count+=1
	if rewards:
		label("Level %d   •   %d/4 banners"%[count+1,count],left,y+25,width,21,GOLD)
		for i in 4:
			var prize:Array=career.HONORS[i]
			var earned:bool=(mask & (1<<i))!=0
			var top:=y+48+i*48
			var tint:Color=[Color("997032"),Color("694578"),Color("36684c"),Color("923e38")][i] if earned else BUTTON
			frame(Rect2(left,top,78,38),tint,GOLD if earned else MUTED)
			label(prize[2] if earned else "Locked",left,top+19,78,15)
			label(prize[0],left+86,top+9,width-86,16,GOLD)
			label(prize[1],left+86,top+29,width-86,14)
		button("rewards",Rect2(left,y+246,width,48),"Local history","Awarded after battle")
		return
	var stats:=career.totals()
	label(career.warning if career.warning else "Local history • shared on this device",left,y+25,width,15,GOLD)
	commander.position=Vector2(left,y+44)
	commander.size=Vector2(width-134,44)
	button("crest",Rect2(left+width-126,y+44,52,44),"")
	icon(79,left+width-120,y+46,40,crest)
	button("save_name",Rect2(left+width-66,y+44,66,44),"Save","",true)
	label("Wins %d   •   Defeats %d"%[stats.Victory,stats.Defeat],left,y+109,width,17)
	label("%d trained • %d Crowns"%[stats.trained,stats.crowns],left,y+132,width*.6,15)
	label("Favorite • "+stats.favorite,left,y+155,width*.6,15,GOLD)
	button("rewards",Rect2(left+width*.62,y+130,width*.38,44),"Banners • Lv %d"%(count+1),"",true)
	var matches:Dictionary=career.data.matches
	if history_index>=0:
		var row:Dictionary=matches[matches.keys()[history_index]]
		label("%s • %s • %02d:%02d"%[row.result,row.route,row.ticks/1200,row.ticks/20%60],left,y+190,width,17,GOLD)
		label("%s • %d trained • Crowns %d"%[Sim.Roster.REALMS[row.realm].name,row.trained,row.crowns],left,y+216,width,14)
	else: label("Finish a battle to record your first reign.",left,y+200,width,15)
	var third:=(width-12)/3
	button("history_back",Rect2(left,y+246,third,48),"Back")
	if history_index>0: button("older",Rect2(left+third+6,y+246,third,48),"Older")
	if history_index+1<matches.size(): button("newer",Rect2(left+2*third+12,y+246,third,48),"Newer")

func campaign_panel(left:float,y:float,w:float)->void:
	var c:=campaign
	var m:Dictionary=c.book.missions[c.selected]
	var count:int=c.book.missions.size()
	var done:bool=c.profile.wins.has(m.id)
	var locked:bool=c.selected>c.profile.wins.size()
	var resumable:bool=c.profile.run and c.profile.run.entry.id==m.id
	var status:="Complete" if done else "Locked" if locked else "In progress" if resumable else "Available"
	label(c.book.title,left,y+31,w,20,GOLD)
	if c.selected>0: button("mission_prev",Rect2(left,y+53,46,50),"‹")
	if c.selected<count-1: button("mission_next",Rect2(left+w-46,y+53,46,50),"›")
	label(m.title,left+48,y+66,w-96,19)
	label("Mission %d  •  %s"%[c.selected+1,status],left+48,y+91,w-96,14,GOLD)
	label(m.intro,left,y+125,w,15)
	label(m.objective,left,y+146,w,15)
	var hint:String="Bonus • "+m.reward.label if m.has("reward") else ""
	label(c.error if c.error else hint,left,y+172,w,14,GOLD)
	var cell:=(w-8)/2
	button("home_page",Rect2(left,y+246,cell,48),"Back")
	button("mission_mode",Rect2(left+cell+8,y+246,cell,48),Campaign.MODES[c.difficulty],m.story.label if c.difficulty else "Standard rules")
	if locked:
		label("Finish "+c.book.missions[c.selected-1].title+" first",left,y+214,w,16,MUTED)
	elif not c.error:
		if resumable:
			button("mission_continue",Rect2(left,y+191,cell,47),"Continue",Campaign.MODES[c.profile.run.entry.mode],true)
			button("mission_begin",Rect2(left+cell+8,y+191,cell,47),"Restart")
		else:
			button("mission_begin",Rect2(left,y+191,w,47),"Replay" if done else "Begin mission","",true)

func campaign_result(s:Sim)->void:
	var c:=campaign
	var m:Dictionary=c.book.missions[c.selected]
	var final:bool=s.won and m.next==""
	var w:=minf(size.x-24,410.)
	var x:=(size.x-w)/2
	var y:=(size.y-276)/2
	draw_rect(Rect2(Vector2.ZERO,size),Color(.02,.04,.06,.65))
	frame(Rect2(x,y,w,276),Color("241e1b"))
	label(m.title+"  •  "+Campaign.MODES[c.entry.mode],x+14,y+29,w-28,16,MUTED)
	label("Mission complete" if final else s.result,x+14,y+69,w-28,26,GOLD)
	var summary:String=m.victory if s.won else m.defeat
	if s.won and c.bonus_status(): summary=c.bonus_status()
	label(summary,x+12,y+105,w-24,15)
	var detail:="Time  "+stamp(s.ticks)
	if c.replay: detail+="  •  Replay"
	elif not c.committed: detail="Save failed • progress will be lost" if c.discard_pending else "Save failed • exit to retry saving"
	elif final:
		var total:=0
		for win in c.profile.wins.values(): total+=win.ticks
		if c.profile.wins.size()>1: detail+="  •  Total  "+stamp(total)
		else: detail+="  •  %d trained  •  %d lost"%[s.trained,s.losses]
	elif s.won and c.profile.wins[m.id].flags: detail+="  •  Bonus earned"
	label(detail,x+14,y+141,w-28,16,GOLD)
	if final: label(c.book.ending,x+12,y+173,w-24,15)
	elif s.won and not c.replay and c.committed:
		label("Unlocked • "+c.book.missions[c.selected+1].title,x+12,y+173,w-24,15)
	var cell:=(w-42)/2
	var single:bool=s.won and not c.replay and (final or not c.committed)
	button("mission_exit",Rect2(x+17,y+202,w-34 if single else cell,52),"Discard & exit" if c.discard_pending else "Campaigns")
	if s.won and not final and not c.replay and c.committed:
		button("mission_next",Rect2(x+25+cell,y+202,cell,52),"Next mission","",true)
	elif not s.won or c.replay:
		button("mission_retry",Rect2(x+25+cell,y+202,cell,52),"Retry" if not s.won else "Replay","",true)

func mission_icon(r:Rect2,badge:String)->void:
	zones["mission"]=r
	frame(r,Color("336884") if hover=="mission" else Color("204e6a"),GOLD)
	var x:=r.get_center().x
	var y:=r.get_center().y
	draw_texture_rect(Marks.scroll(),Rect2(x-60,y-19,38,38),false)
	label("Mission",x-20,y,78,18,TEXT)
	if badge:
		zones["mission"]=r.grow_individual(0,6,5,0)
		var center:=Vector2(r.end.x-8,r.position.y+7)
		Marks.disc(self,center,13,World.INK)
		Marks.disc(self,center,11.5,GOLD)
		Marks.disc(self,center,10,Color("b52b26"))
		label(badge,center.x-9,center.y,18,16,TEXT)

func mission_button(slot:Rect2,portrait:bool,lesson:Array)->void:
	var s:=game.sim
	var alert:=s.hall_warning
	var r:=Rect2(slot.position,Vector2(slot.size.x if portrait else 136.,48))
	if lesson:
		mission_icon(r,Mission.badge(Lesson.completed(s),s.lesson_seen))
		var hint:=Rect2(r.end.x+8,r.position.y,264,48)
		if portrait: hint=Rect2(r.position.x+36,r.end.y+6,size.x-r.position.x-(146 if s.conquest else 46),40)
		frame(hint,Color("162834e9"))
		label(lesson[0],hint.position.x+6,hint.get_center().y,hint.size.x-12,16,GOLD)
		zones["goal"]=hint
		return
	mission_icon(r,campaign.mission_badge())
	var warning:="Hall under attack" if alert else campaign.raid_notice()
	if not warning: return
	var notice:=Rect2(r.end.x+8,r.position.y,264,48)
	if portrait: notice=Rect2(r.position.x-55,r.end.y+49,slot.size.x+61,32)
	frame(notice,Color("80271e") if alert else Color("20242b"))
	label(warning,notice.position.x+8,notice.get_center().y,notice.size.x-16,16,GOLD)
	zones["hall_alarm" if alert else "raid_notice"]=notice

func lesson_result()->void:
	draw_rect(Rect2(Vector2.ZERO,size),Color(.015,.035,.07,.75))
	var w:=minf(430.,size.x-24)
	var x:=(size.x-w)/2
	var y:=(size.y-278)/2
	frame(Rect2(x,y,w,278),Color("211d1d"))
	draw_texture_rect(Marks.scroll(),Rect2(x+w/2-26,y+12,52,52),false)
	label("Congratulations!",x+10,y+86,w-20,28,GOLD)
	label("You’ve completed the tutorial.",x+12,y+120,w-24,19)
	label("The outpost has fallen. Your settlement is safe.",x+12,y+149,w-24,15,MUTED)
	label("What would you like to do next?",x+12,y+184,w-24,16,GOLD)
	var cell:=(w-42)/2
	button("lesson_free",Rect2(x+16,y+207,cell,54),"Continue free play","",true)
	button("lesson_home",Rect2(x+26+cell,y+207,cell,54),"Main menu")
	zones["block"]=Rect2(Vector2.ZERO,size)

func mission_sheet()->void:
	var s:=game.sim
	var title:String=Lesson.title(s) if s.guided else campaign.book.missions[campaign.selected].title
	var rows:=Lesson.checklist(s) if s.guided else campaign.checklist()
	var subtitle:="Paused"
	if s.scenario:
		if s.scenario.outcome=="failed": subtitle+="  •  Time expired"
		elif s.scenario.outcome=="complete": subtitle+="  •  Complete"
		elif s.scenario.definition.deadline!=null: subtitle+="  •  %s left"%stamp(maxi(0,s.scenario.definition.deadline-s.ticks))
		else: subtitle+="  •  No time limit"
	var total:=0
	var complete:=0
	for row in rows:
		if not row.optional:
			total+=1
			if row.done: complete+=1
	var w:=minf(476.,size.x-20)
	var h:=minf(size.y-16,136.+rows.size()*50.)
	var x:=roundf((size.x-w)/2)
	var y:=roundf((size.y-h)/2)
	# Keep the outpost rows easy to tap even in short landscape viewports.
	var links:=0
	for row in rows:
		if row.region: links+=1
	var available:=h-(100 if s.guided else 124)
	var height:=floorf(available/rows.size())
	var link_height:=maxf(48.,height)
	if links>0 and links<rows.size():
		height=floorf((available-links*link_height)/(rows.size()-links))
	draw_rect(Rect2(Vector2.ZERO,size),Color(.015,.035,.07,.72))
	var panel:=Rect2(x,y,w,h)
	frame(panel,Color("211d1d"))
	draw_rect(Rect2(x+6,y+7,w-12,55),Color("193446"))
	draw_texture_rect(Marks.scroll(),Rect2(x+13,y+11,46,46),false)
	label(title,x+65,y+24,w-163,21,GOLD,HORIZONTAL_ALIGNMENT_LEFT)
	label(subtitle,x+65,y+47,w-163,14,TEXT,HORIZONTAL_ALIGNMENT_LEFT)
	button("mission_close",Rect2(x+w-89,y+11,76,46),"Close")
	var top:=y+62
	for optional in ([false,true] if in_campaign() else [false]):
		var heading:="Optional" if optional else "Objectives  •  %d / %d"%[complete,total]
		label(heading,x+18,top+14,w-36,16,GOLD,HORIZONTAL_ALIGNMENT_LEFT)
		if in_campaign() and not optional: label("Protect your Hall",x+w-164,top+14,146,14,MUTED,HORIZONTAL_ALIGNMENT_RIGHT)
		top+=27
		for row in rows:
			if row.optional!=optional: continue
			var row_height:=link_height if row.region else height
			mission_row(row,Rect2(x+12,top,w-24,row_height))
			top+=row_height
	zones["block"]=panel

func mission_row(row:Dictionary,r:Rect2)->void:
	var at:=r.position
	var y:=r.get_center().y
	var ink:=Color("8de8b8") if row.done else Color("ff9580") if row.failed else MUTED
	draw_rect(r.grow(-1),Color("24382e") if row.done else Color("332b27"))
	var mark:=Vector2(at.x+17,y)
	draw_rect(Rect2(mark-Vector2(8,8),Vector2(16,16)),ink,false,1.5)
	if row.done:
		draw_line(mark+Vector2(-5,0),mark+Vector2(-1,4),ink,2.5)
		draw_line(mark+Vector2(-1,4),mark+Vector2(6,-5),ink,2.5)
	elif row.failed:
		for dx in [-4,4]: draw_line(mark+Vector2(dx,-4),mark+Vector2(-dx,4),ink,2.)
	var progress:bool=row.has("detail") or (row.region!="" and row.status!="Locate")
	label(row.title,at.x+33,y-9 if progress else y,r.size.x-120,16 if r.size.x>375 else 14,TEXT,HORIZONTAL_ALIGNMENT_LEFT)
	if progress: label(row.get("detail",row.status+" delivered"),at.x+33,y+10,r.size.x-120,14,MUTED,HORIZONTAL_ALIGNMENT_LEFT)
	if row.region:
		var key:String="locate:"+row.region
		zones[key]=r
		var chip:=Rect2(r.end.x-79,y-14,72,28)
		draw_rect(chip,Color("396b83") if hover==key else Color("234c61"))
		draw_rect(chip,EDGE,false,1)
		label("Locate",chip.position.x,y,chip.size.x,15,GOLD)
	else:
		label(row.status,r.end.x-85,y,75,14,ink,HORIZONTAL_ALIGNMENT_RIGHT)


func order_title(key:String,orders:Dictionary)->String:
	if key=="Free": return "Free"
	var roles:Array=orders[key]
	if roles.size()==3: return roles[0]+" · "+roles[1]
	return roles[0]+" first"

func formation_panel(s:Sim)->void:
	zones.clear()
	draw_rect(Rect2(Vector2.ZERO,size),Color(.02,.05,.09,.6))
	var orders:=Sim.Formation.options(s,game.selected)
	var active:=Sim.Formation.current(s,game.selected,orders)
	var cols:=mini(3,orders.size())
	var rows:=ceili(float(orders.size())/cols)
	var w:=minf(size.x-16.,cols*192.+18.)
	var h:=minf(size.y-16.,70.+rows*80.)
	var at:=((size-Vector2(w,h))*.5).round()
	frame(Rect2(at,Vector2(w,h)))
	label("Formations",at.x+10,at.y+20,w-108,20,GOLD)
	label("Front on the left  •  Rear on the right",at.x+10,at.y+43,w-108,14)
	button("close_groups",Rect2(at.x+w-90,at.y+9,80,44),"Close")
	var step:=Vector2((w-16.)/cols,(h-66.)/rows)
	var i:=0
	for key:String in orders:
		var r:=Rect2(at+Vector2(8,58)+Vector2(i%cols,i/cols)*step,step).grow(-3)
		i+=1
		var roles:Array=orders[key]
		if roles.is_empty():
			button("priority:Free",r,"Free","Own pace",active==key)
			continue
		button("priority:"+key,r,"","",active==key)
		label(order_title(key,orders),r.position.x+4,r.position.y+16,r.size.x-8,16,GOLD)
		var stride:=minf(46.,(r.size.x-22)/roles.size())
		var side:=minf(stride,r.size.y-27)
		var front:=(r.get_center()+Vector2(7-(roles.size()-1)*.5*stride,11)).round()
		var tip:=front-Vector2(side*.5+11,0)
		draw_polyline(PackedVector2Array([tip+Vector2(6,-6),tip,tip+Vector2(6,6)]),GOLD,3.,true)
		# Face the lead troop toward the left edge, including its heraldry.
		for j in roles.size():
			draw_set_transform((front+Vector2(j*stride,0)).round(),0.,Vector2(-1,1))
			icon(Sim.ROLES[roles[j]].art,-side*.5,-side*.5,side)
		draw_set_transform(Vector2.ZERO)
