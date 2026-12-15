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
