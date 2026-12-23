extends RefCounted
# On WebGL each CanvasItem polygon can allocate a temporary mesh, VAO and
# buffers. Submit small convex shapes as primitives, and stamp the same
# alpha masks for every shadow, selection ring and minimap marker.
const EDGE:=128
static var masks:Dictionary={}

static func mask_for(band:int)->ImageTexture:
	if masks.has(band): return masks[band]
	var img:=Image.create(EDGE,EDGE,false,Image.FORMAT_RGBA8)
	var center:=Vector2.ONE*((EDGE-1.)/2.)
	for x in EDGE:
		for y in EDGE:
			var d:=center.distance_to(Vector2(x,y))
			var alpha:=clampf(EDGE*.5+.5-d,0.,1.)
			if band: alpha*=clampf(d-EDGE*.5+band+.5,0.,1.)
			img.set_pixel(x,y,Color(1,1,1,alpha))
	var texture:=ImageTexture.create_from_image(img)
	masks[band]=texture
	return texture

static func disc(canvas:CanvasItem,at:Vector2,r:float,color:Color,aspect:=1.,line:=0.)->void:
	var radius:=r+line*.5
	var size:=Vector2(radius,radius*aspect)
	var band:=0
	if line>0.:
		# Bound the cache even while an order marker expands.
		band=clampi(roundi(EDGE*.25*line/radius)*2,2,16)
	canvas.draw_texture_rect(mask_for(band),Rect2(at-size,size*2.),false,color)

static func convex(canvas:CanvasItem,points:PackedVector2Array,c:Color)->void:
	canvas.draw_primitive(points,PackedColorArray([c]),PackedVector2Array())

static func outline(canvas:CanvasItem,points:PackedVector2Array,c:Color,width:float)->void:
	for i in range(1,points.size()):
		canvas.draw_line(points[i-1],points[i],c,width)

# Seat order matches the five symbols in the room lobby.
static func badge(canvas:CanvasItem,at:Vector2,seat:int,r:float,tint:Color)->void:
	for outline in [true,false]:
		var a:=r+1.3 if outline else r
		var c:=Color("111e2a") if outline else tint
		var x:=Vector2(a,0)
		var y:=Vector2(0,a)
		match seat:
			0: disc(canvas,at,a,c)
			1: canvas.draw_rect(Rect2(at-x-y,2.*(x+y)),c)
			2: convex(canvas,PackedVector2Array([at-y,at+x+y,at-x+y]),c)
			3: convex(canvas,PackedVector2Array([at-y,at+x,at+y,at-x]),c)
			4:
				canvas.draw_line(at-x,at+x,c,a*.75)
				canvas.draw_line(at-y,at+y,c,a*.75)

# Original pixel-art parchment with gold rollers and a wax seal.
const SCROLL:=[
	"    ##############  ",
	"   #hwwwwwwwwwwwwh# ",
	"   #ybbyyyyyyyyybby#",
	"   #bhhbbbbbbbbbybb#",
	"    #ywwwwwwwwwh### ",
	"    #yhbbbbbbbhh#   ",
	"    #yhhhhhhhhhh#   ",
	"    #yhbbbbbhhhh#   ",
	"    #yhhhhhhhhhh#   ",
	"    #yhbbbbbbhhh#   ",
	"    #yhhhhhhh###h#  ",
	"    #yhhhyyh#rrr#h# ",
	"  ##########rppdr## ",
	" #hwwwwwwwyrpprrdr# ",
	" #yhhhhhhhhrprrrdr# ",
	" #byyyyyyyy#rdddr#  ",
	"  #bbbbbbbbb#rrr#   ",
	"   ########dr##rd#  ",
	"          #r#  #r#  ",
	"          ##    ##  "
]
static var scroll_texture:ImageTexture

static func scroll()->ImageTexture:
	if not scroll_texture:
		var palette:={"#":Color("261a20"),"h":Color("ffdb88"),"w":Color("fff9cb"),
			"y":Color("d99642"),"b":Color("875024"),"r":Color("e23930"),
			"p":Color("ff9a66"),"d":Color("941e28")}
		var image:=Image.create(20,20,false,Image.FORMAT_RGBA8)
		for y in SCROLL.size():
			for x in SCROLL[y].length():
				var ink:String=SCROLL[y][x]
				if ink!=" ": image.set_pixel(x,y,palette[ink])
		image.resize(80,80,Image.INTERPOLATE_NEAREST)
		scroll_texture=ImageTexture.create_from_image(image)
	return scroll_texture
