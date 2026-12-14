extends Control
const World=preload("res://ui/world.gd")
const Sim=World.Sim
const V=World.V
const GOLD=World.GOLD
const TEXT:=Color("fff5d8")
const MUTED:=Color("b6cccf")
const EDGE:=Color("b59355")
const NAVY:=Color("142332")
const BUTTON:=Color("263d50")
var game:World
var zones:Dictionary={}
var chart:Rect2
var font:=ThemeDB.fallback_font
var toast:=""
var timeout:=0.
var menu:=false
var speed:=1
var paused:=false
var muted:=false
var styles:Dictionary={}
var box:=Rect2()
var box_mode:=false
var hover:=""
var goal_open:=false

func say(s:String)->void:
	toast=s
	timeout=2.1

func frame(r:Rect2,c:=NAVY,border:=EDGE,radius:=8)->void:
	var key:=str(c,border,radius)
	if not styles.has(key):
		var box:=StyleBoxFlat.new()
		box.bg_color=c
		box.set_corner_radius_all(radius)
		box.border_color=border
		box.set_border_width_all(1)
		box.shadow_color=Color(0,0,0,.42)
		box.shadow_size=4
		box.shadow_offset=Vector2(0,2)
		styles[key]=box
	draw_style_box(styles[key],r)

func label(t:String,x:float,y:float,w:float,sz:=16,c:=TEXT,align:=HORIZONTAL_ALIGNMENT_CENTER)->void:
	while sz>10 and font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>w: sz-=1
	draw_string(font,Vector2(x,y+sz*.35).round(),t,align,w,sz,c)

func icon(i:int,x:float,y:float,s:float)->void:
	draw_texture_rect_region(World.SHEET,Rect2(x,y,s,s),Rect2(i%4*192,i/4*192,192,192))

func button(key:String,r:Rect2,title:String,sub:="",highlight:=false)->void:
	zones[key]=r
	var c:=Color("276158") if highlight else BUTTON
	frame(r,c.lightened(.14) if key==hover else c,EDGE if highlight else Color("587082"),6)
	label(title,r.position.x+4,r.get_center().y-(8 if sub else 0),r.size.x-8,16,TEXT)
	if sub: label(sub,r.position.x+3,r.get_center().y+10,r.size.x-6,14,GOLD)

func action(p:Vector2)->String:
	for key in zones:
		if zones[key].has_point(p): return key
	return "block" if menu else ""

func _draw()->void:
	zones.clear()
	if box.has_area():
		draw_rect(box,Color(GOLD,.13))
		draw_rect(box,GOLD,false,2)
	var s:=game.sim
	var w:=size.x
	var h:=size.y
	var tight:=w<780 or h<490
	var portrait:=w<595
	var pad:=7. if tight else 14.
	var top:=46. if tight else 56.
	var span:=minf(w-2*pad-(0 if portrait else 202),565)
	var x:float=(w-span)/2 if not portrait else pad
	frame(Rect2(x,pad,span,top))
	for i in 5:
		var width:=span/5
		var a:float=x+i*width
		var art:=minf(width*.4,top-13)
		if i: draw_line(Vector2(a,pad+10),Vector2(a,pad+top-10),Color("53606a"))
		icon(12+i if i<4 else 1,a+width*.07,pad+(top-art)/2-3,art)
		var amount:=str(s.bank[i]) if i<4 else "%d/%d"%[s.units.size(),s.cap]
		label(amount,a+art+width*.06,pad+top/2,width-art-width*.1,19,GOLD if i==4 else TEXT)
	zones["goods"]=Rect2(x,pad,span,top)
	var row:=pad if not portrait else pad+top+6
	button("menu",Rect2(pad,row,48,top),"")
	for dy in [-7,0,7]:
		draw_rect(Rect2(pad+14,row+top*.5+dy-1,20,3),GOLD)
	button("pause",Rect2(w-pad-48,row,48,top),"")
	var center:=Vector2(w-pad-24,row+top*.5)
	if paused:
		draw_colored_polygon(PackedVector2Array([center+Vector2(-6,-10),center+Vector2(10,0),center+Vector2(-6,10)]),GOLD)
	else:
		for dx in [-7,3]: draw_rect(Rect2(center+Vector2(dx,-9),Vector2(4,18)),GOLD)
	button("speed",Rect2(w-pad-102,row,49,top),str(speed)+"×")
	if not portrait: label("%02d:%02d"%[s.ticks/1200,s.ticks/20%60],pad+52,row+top*.5,55,14)
	var y:=pad+top+7
	var gw:=minf(320,w-2*pad-(165 if portrait else 0))
	var gx:=pad+55 if portrait else pad
	var goal:="%d/6 stewards    •    %d/20 each"%( [mini(s.units.size(),6),mini(s.earned.min(),20)] )
	if s.map.farms.is_empty(): goal="Tap Farm, then choose open ground"
	elif s.cap==4: goal="Build a cottage for four more beds"
	elif s.units.size()+s.queued<6 and s.bank[3]>=30: goal="Train at the hall   •   30 food"
	if s.won: goal="Valley settled!   •   Continue freely"
	var gr:=Rect2(gx,y,gw,top if portrait else 39)
	frame(gr,Color("162834e9"),Color("887449"))
	label(goal,gx+7,gr.get_center().y,gw-14,15,GOLD)
	zones["goal"]=gr
	if goal_open:
		zones["detail"]=Rect2(pad,gr.end.y+4,minf(w-pad*2,355),83)
		frame(zones["detail"])
		label("Build a farm and cottage. Train two at the hall.",pad+6,gr.end.y+24,minf(w-pad*2,355)-12,15)
		label("Deliver 20 of each material. Farms produce food.",pad+6,gr.end.y+45,minf(w-pad*2,355)-12,14)
		label("Totals    %d wood   %d stone   %d gold   %d food"%s.earned,pad+6,gr.end.y+67,minf(w-pad*2,355)-12,13,GOLD)
	var bar:=68 if tight else 90
	var ms:=92. if tight else 150.
	chart=Rect2(pad,h-pad-ms-(bar+8 if portrait else 0),ms,ms)
	button("box",Rect2(pad,chart.position.y-52,ms,44),"Drag box" if box_mode else "Select", "",box_mode)
	frame(chart)
	draw_texture_rect(game.minimap,chart.grow(-4),false)
	zones["map"]=chart
	var f:float=(ms-8)/36.
	var origin:=chart.position+Vector2(4+f*.5,4+f*.5)
	draw_circle(origin+Vector2(V.HOME)*f,4,GOLD)
	for p in s.map.sites: draw_circle(origin+Vector2(p)*f,2,GOLD)
	for u in s.units.values(): draw_circle(origin+u.pos*f,2,Color.WHITE)
	var points:=PackedVector2Array()
	for v in [Vector2.ZERO,Vector2(w,0),size,Vector2(0,h),Vector2.ZERO]:
		points.append(origin+game.inverse(game.camera+(v-size/2)/game.zoom).clamp(Vector2.ZERO,Vector2(35,35))*f)
	draw_polyline(points,TEXT,1.2)
	var left:=pad if portrait else chart.end.x+10
	var bw:=minf(740.,w-left-pad)
	left=maxf(left,(w-bw)/2)
	y=h-pad-bar
	frame(Rect2(left,y,bw,bar))
	var title:="Hearth Hall"
	var status:="Select a steward"
	var face:=s.art_at(V.HOME)
	var cmds:Array=[]
	var point:=game.focus
	var idle:=0
	for u in s.units.values():
		if u.job=="Idle": idle+=1
	if game.placing:
		title="New "+game.blueprint
		status="Tap a clear site"
		face=Sim.BUILDINGS[game.blueprint].sprite
		cmds=[["confirm","Build","%d timber"%Sim.BUILDINGS[game.blueprint].timber],["cancel","Cancel",""]]
	elif game.selected.size():
		var u:Dictionary=s.units[game.selected[0]]
		face=8
		title="Steward" if game.selected.size()==1 else "%d stewards"%game.selected.size()
		status="Returning" if u.returning else str(u.job)
		if u.load: status+="  •  %d/10 %s"%[u.load,V.NAMES[u.kind]]
		elif u.job=="Idle": status+="  •  Tap a resource"
		elif u.job=="Gather" and s.map.nodes.has(u.goal): status+="  •  %d left"%s.map.nodes[u.goal].amount
		cmds=[["farm","Farm","30 timber"],["house","Cottage","40 timber"],["idle","Idle",str(idle)+" free"],["hall","Hall","Train"]]
		if u.job!="Idle": cmds[2]=["stop","Stop","Orders"]
		if u.load and u.job=="Idle": cmds[2]=["deliver","Return","Cargo"]
	else:
		if s.map.nodes.has(point) and s.map.visible.has(point):
			var n:Dictionary=s.map.nodes[point]
			title=V.NAMES[n.kind]
			status="%d remaining"%n.amount
			face=n.sprite
		elif s.map.sites.has(point):
			title="Farm" if s.map.farms.has(point) else "Cottage"
			status="+4 beds" if s.map.sites[point]>=Sim.BUILD_TIME else "Building %d%%"%int(100*s.map.sites[point]/Sim.BUILD_TIME)
			face=Sim.BUILDINGS[title].sprite
			if title=="Farm" and s.map.sites[point]>=Sim.BUILD_TIME:
				status="+10 food in %ds"%ceili((Sim.HARVEST_TICKS-s.map.farms[point])/20.)
		elif point==V.HOME:
			status="Tap land to set rally" if s.bank[3]>=30 else "Farms give 10 food every 5s"
			if s.queued: status="Training %d%% • %d queued"%[s.training*100/s.train_ticks(),s.queued]
		cmds=[["train","Train","30 food"],["idle","Idle",str(idle)+" free"],["all","All","Stewards"]]
		if s.levels.has(point):
			var level:int=s.levels[point]
			title+="  •  Lv %d"%level
			face=s.art_at(point)
			if s.kind_at(point)=="Farm": status="+%d food every 5s"%(10+(level-1)*5)
			if s.kind_at(point)=="Cottage": status="+%d beds"%(4+(level-1)*2)
			if s.upgrades.has(point): status="Upgrading %d%%"%int(100*(1.-float(s.upgrades[point])/Sim.UPGRADE_TIME))
			elif level<4:
				var hint:="%dW %dS %dG"%s.price(point)
				if point!=V.HOME and level>=s.levels[V.HOME]: hint="Hall Lv %d"%(level+1)
				cmds[1]=["upgrade","Upgrade",hint]
	if portrait and cmds.size()>3: cmds.remove_at(2)
	var button_width:=minf(110.,bw*.61/cmds.size())
	var split:=left+bw-button_width*cmds.size()-6
	var fs:=bar-16
	if not portrait:
		frame(Rect2(left+8,y+8,fs,fs),World.INK,EDGE,5)
		icon(face,left+10,y+9,fs-4)
	var start:=left+(10 if portrait else fs+19)
	label(title,start,y+bar*.36,split-start-6,19,GOLD,HORIZONTAL_ALIGNMENT_LEFT)
	label(status,start,y+bar*.66,split-start-6,15,MUTED,HORIZONTAL_ALIGNMENT_LEFT)
	for i in cmds.size():
		var c:Array=cmds[i]
		button(c[0],Rect2(split+i*button_width,y+8,button_width-5,bar-16),c[1],c[2],i==0)
	zones["panel"]=Rect2(left,y,bw,bar)
	if timeout>0 or paused:
		var msg:=toast if timeout>0 else "Paused   •   Orders enabled"
		var length:=minf(w-16,maxf(140,font.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+40))
		frame(Rect2((w-length)/2,y-51,length,38))
		label(msg,(w-length)/2,y-32,length,16,GOLD)
	if game.debug:
		label("%d fps   tick %d   %d units   %d%% explored"%[Engine.get_frames_per_second(),s.ticks,s.units.size(),100*s.map.explored.size()/1296],0,h/2,w)
	if menu:
		zones.clear()
		draw_rect(Rect2(Vector2.ZERO,size),Color(0.02,.06,.11,.71))
		var side:=minf(w-16,426)
		x=(w-side)/2
		y=h/2-157
		frame(Rect2(x,y,side,314))
		label("E M B E R V A L E",x,y+32,side,25,GOLD)
		label("River valley    •    Seed %d    •    %d%% explored"%[s.map.seed_value,100*s.map.explored.size()/1296],x,y+63,side,14,MUTED)
		button("resume",Rect2(x+15,y+76,side-30,43),"Resume", "",true)
		for i in 8:
			var key:String=["save","load","sound","debug","new","help","auto","slot"][i]
			var text:String=["Save","Load","Sound off" if muted else "Sound on","Debug","Confirm restart" if game.get("new_pending") else "New valley","Controls","Load autosave","Slot %d / 3"%game.get("slot")][i]
			button(key,Rect2(x+15+(i%2)*(side-25)/2,y+124+(i/2)*46,(side-35)/2,42),text)
