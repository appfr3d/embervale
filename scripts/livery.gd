extends SceneTree
const L=preload("res://art/livery.gd")
const A=preload("res://art/regions.gd").CELLS
const B=preload("res://art/realm_cells.gd").CELLS

func cloth(c:Color,realm:int)->bool:
	if c.a<.3 or c.s<.31 or c.v<.12: return false
	match realm:
		0: return c.h>.51 and c.h<.72
		1: return c.h>.17 and c.h<.48
		_: return (c.h>.90 or c.h<.032) and c.s>.56

func _init()->void:
	var atlas:=Image.create(14*L.EDGE,9*L.EDGE,false,Image.FORMAT_RGBA8)
	var slate:=Image.load_from_file("res://art/sprites.png")
	var others:=Image.load_from_file("res://art/realms.png")
	for realm in 3:
		for i in 108:
			var pose:=L.pose(i)
			if pose<0: continue
			var img:=others.get_region(B[1000*realm+i]) if realm else slate.get_region(A[i])
			var tile:=L.cell(pose,realm,img.get_size())
			assert(maxi(img.get_width(),img.get_height())<=L.EDGE)
			for x in img.get_width():
				for y in img.get_height():
					var c:=img.get_pixel(x,y)
					if cloth(c,realm):
						var light:=clampf(c.v*[1.36,1.2,1.15][realm],.17,1.)
						var v:=snappedf(light,.05)
						atlas.set_pixelv(tile.position+Vector2i(x,y),Color(v,v,v,c.a))
	quit(atlas.save_png("res://art/livery.png"))
