extends SceneTree
# Pack the straight-on panels and pillars separately. Only the panels
# shear along the isometric axes at runtime. Keep pillar silhouettes upright.
func _init()->void:
	var source:=Image.load_from_file("res://art/palisade.png")
	var atlas:=Image.create(288,288,false,Image.FORMAT_RGBA8)
	var rows:=[0,352,727,1254]
	for i in 9:
		var row:=i/3
		var piece:=source.get_region(Rect2i(i%3*418,rows[row],418,rows[row+1]-rows[row]))
		piece.convert(Image.FORMAT_RGBA8)
		for y in piece.get_height():
			for x in piece.get_width():
				var c:=piece.get_pixel(x,y)
				if minf(c.r,c.b)>c.g*1.4+.09 and c.r>.24: piece.set_pixel(x,y,Color.TRANSPARENT)
		piece=piece.get_region(piece.get_used_rect())
		piece.resize([84,46,30][row],92,Image.INTERPOLATE_LANCZOS)
		atlas.blit_rect(piece,Rect2i(Vector2i.ZERO,piece.get_size()),Vector2i(i%3,row)*96+Vector2i(2,2))
	atlas.save_png("res://art/ramparts.png")
	quit()
