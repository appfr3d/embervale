extends SceneTree
func _init()->void:
	var tower:=Image.load_from_file("res://art/bastion_source.png")
	tower.resize(206,roundi(206.*tower.get_height()/tower.get_width()),Image.INTERPOLATE_LANCZOS)
	tower.save_png("res://art/bastion.png")
	var src:=Image.load_from_file("res://art/wolves_source.png")
	var w:=src.get_width()/2
	var wolves:=Image.create(112,40,false,Image.FORMAT_RGBA8)
	for i in 2:
		var slice:=src.get_region(Rect2i(i*w,0,w,src.get_height()))
		var piece:=slice.get_region(slice.get_used_rect())
		piece.convert(Image.FORMAT_RGBA8)
		piece.resize(51,roundi(51.*piece.get_height()/piece.get_width()),Image.INTERPOLATE_LANCZOS)
		wolves.blit_rect(piece,Rect2i(Vector2i.ZERO,piece.get_size()),Vector2i(56*i+2,39-piece.get_height()))
	wolves.save_png("res://art/nightwolves.png")
	var glow:=Image.create(96,96,false,Image.FORMAT_RGBA8)
	for x in 96:
		for y in 96:
			var d:=Vector2(x,y).distance_to(Vector2(47.5,47.5))/48.
			glow.set_pixel(x,y,Color(1,1,1,pow(maxf(0.,1.-d*d),4)))
	glow.save_png("res://art/lantern.png")
	var icon:=Image.create(17,13,false,Image.FORMAT_RGBA8)
	var rows:=["        #        ","       #y#       ","  #    #f#    #  "," #y#  #fyf#  #y# ","#yf#  #yry#  #fy#"," #yf##fyryf##fy# "," #yffyfyryfyyfy# ","  #ybyyyyyyyby#  ","  #oyyoooooyyo#  ","   #ooooooooo#   ","  #fffffffffff#  ","  #oyyyryyyyyo#  ","   ###########   "]
	var colors:={"#":"341832","y":"ffc32f","o":"b25c19","f":"fff4ab","r":"cc2c37","b":"3688df"}
	for y in rows.size():
		for x in 17:
			var letter:String=rows[y][x]
			if colors.has(letter): icon.set_pixel(x,y,Color(colors[letter]))
	icon.save_png("res://art/crown.png")
	quit()
