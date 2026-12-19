extends RefCounted
# All periods use simulation ticks. No wall clock state to restore from a save.
const ACTION_HEIGHTS=[35,35,35,35,39,34,31,34,39,34,31,34,38,34,30,34]
const TOOL_OFFSETS=[0,0,0,0,0,5,5,5,0,5,5,5,0,3,5,3]

static func pose(u:Dictionary,tick:float)->int:
	if u.route.size(): return 48+(int(tick/2.8)+u.id)%4
	var step:int=(int(tick/4.)+u.id)%4
	if u.job=="Build": return 60+step
	if u.job=="Gather": return (52 if u.kind==0 else 56)+step
	return 8

static func chips(canvas:CanvasItem,at:Vector2,phase:float,c:Color)->void:
	for i in 5:
		var x:float=(i-2)*6.*phase
		var y:float=phase*(phase*24.-30.-(i%3)*7.)
		canvas.draw_rect(Rect2((at+Vector2(x,y)).round(),Vector2(3,2)),Color(c,1.-phase))

static func smoke(canvas:CanvasItem,at:Vector2,t:float)->void:
	for i in 6:
		var k:=fposmod(t/57.+i/6.,1.)
		var center:=at+Vector2(k*14.+sin(k*8.+t*.06)*3.,-k*33.)
		var side:=3.+floorf(k*6.)
		canvas.draw_rect(Rect2(center.round(),Vector2(side,side)),Color(.92,.90,.78,.46*(1.-k)))

static func sparkle(canvas:CanvasItem,at:Vector2,strength:float)->void:
	if strength<=0: return
	var r:=ceilf(strength*5.)
	canvas.draw_line(at-Vector2(r,0),at+Vector2(r,0),Color(1.,.97,.73,strength),1.5)
	canvas.draw_line(at-Vector2(0,r),at+Vector2(0,r),Color(1.,1.,.91,strength),1.5)

static func harvest(canvas:CanvasItem,at:Vector2,age:float)->void:
	if age>24: return
	for i in 4:
		var offset:=Vector2((i-1.5)*10,-age*.8+sin(float(i)*2.)*4.)
		sparkle(canvas,at+offset,1.-absf(age-12.)/12.)

static func leaves(canvas:CanvasItem,at:Vector2,age:float)->void:
	for i in 3:
		var t:=fposmod(age/45.+i/3.,1.)
		var leaf:=at+Vector2(cos(i+t*5.)*13.+t*12.,t*40.)
		canvas.draw_rect(Rect2(leaf.round(),Vector2(3,2)),Color(.93,.81,.24,1.-t))

const ATTACK_START={"Steward":92,"Guard":96,"Warden":96,"Archer":100,"Thornbow":100,"Rider":104,"Windrider":104}
const ATTACK_HEIGHT=[35,39,32,33,37,44,34,36,36,36,37,37,47,52,42,47]
const ATTACK_SHIFT=[2,-3,6,5,1,-1,10,6,3,5,7,6,0,0,5,1]

static func attack_pose(u:Dictionary,delay:int)->int:
	if not u.cool or not ATTACK_START.has(u.role) or u.route.size(): return -1
	var t:int=delay-u.cool
	if t>=12: return -1
	return ATTACK_START[u.role]+mini(3,t/3)
