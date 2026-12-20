extends SceneTree

func _init()->void:
	var file:=FileAccess.open("res://build/web/GODOT-NOTICES.txt",FileAccess.WRITE)
	if not file:
		quit(1)
		return
	file.store_line("Godot Engine "+str(Engine.get_version_info().string))
	file.store_line(Engine.get_license_text())
	for component in Engine.get_copyright_info():
		file.store_line("\n"+component.name)
		for part in component.parts:
			file.store_line("   "+", ".join(part.files))
			file.store_line("   "+", ".join(part.copyright))
			file.store_line("   "+part.license)
	var licenses:=Engine.get_license_info()
	for key:String in licenses:
		file.store_line("\n"+key+"\n"+licenses[key])
	file.close()
	quit()
