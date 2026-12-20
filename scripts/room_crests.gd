extends SceneTree

# Use the same crest cells as the Skirmish realm button.
func _init()->void:
	const World=preload("res://ui/world.gd")
	for realm in 3:
		var atlas:=World.REALMS if realm else World.SHEET
		var crest:=atlas.get_image().get_region(World.region(World.frame_id(79,realm)))
		crest.resize(64,64,Image.INTERPOLATE_LANCZOS)
		if crest.save_png("res://build/web/crest%d.png"%realm)!=OK:
			quit(1)
			return
	quit()
