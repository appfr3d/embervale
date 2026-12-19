extends RefCounted
const Marks=preload("res://ui/marks.gd")
const INK:=Color("311f24")
const FIRE:=Color("ffb548")
const LIGHT:=Color("fff5bd")

# Use the hit snapshot. A moving rider or a removed unit must never drag a shot.
static func revealed(event:Array,sight:Dictionary)->bool:
	var a:Vector2=event[1]
	var b:Vector2=event[2]
	var steps:=maxi(1,ceili(a.distance_to(b)*2.))
	for i in steps+1:
		if not sight.has(Vector2i(a.lerp(b,float(i)/steps).round())): return false
	return true

static func paint(canvas:CanvasItem,event:Array,start:Vector2,end:Vector2,age:float,zoom:float)->void:
	if age<0. or age>=8.: return
	var role:String=event[3] if event.size()>3 else ""
	var t:=age/8.
	var fade:=1.-t
	var scale:=clampf(1./zoom,1.,1.65)
	var direction:=start.direction_to(end)
	if direction==Vector2.ZERO: direction=Vector2.RIGHT
	var cross:=direction.orthogonal()
	# Damage has already landed. Retract the trail toward the embedded head.
	if role in ["Archer","Thornbow"]:
		var tail:=end-direction*minf(17.*scale,start.distance_to(end))
		canvas.draw_line(start.lerp(tail,t),tail,Color(LIGHT,.54*fade),1.4*scale)
		canvas.draw_line(tail,end,Color(INK,fade),4.*scale)
		canvas.draw_line(tail,end,Color(FIRE,fade),2.*scale)
		var neck:=end-direction*7.*scale
		Marks.convex(canvas,PackedVector2Array([end,neck+cross*4.*scale,neck-cross*4.*scale]),Color(LIGHT,fade))
	elif role=="Ram":
		Marks.disc(canvas,end,(7.+18.*t)*scale,Color(FIRE,fade),.72,3.*scale)
		canvas.draw_line(start,end,Color(INK,fade),6.*scale)
		canvas.draw_line(start,end,Color(FIRE,fade),3.*scale)
	else:
		canvas.draw_line(start,end,Color(LIGHT,fade),2.*scale)
	var reach:float=(19. if role=="Ram" else 10.)*scale
	for ray:Vector2 in [cross,-cross,direction]:
		canvas.draw_line(end+ray*t*reach,end+ray*reach*(.65+.5*t),Color(LIGHT,fade),2.*scale)
